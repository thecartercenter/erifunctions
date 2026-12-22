#### Tests for recorded sampling draws (ADR-0030, #424) ####

.draw_project <- function(env = parent.frame()) {
  tmp <- withr::local_tempdir(.local_envir = env)
  yaml::write_yaml(list(project_name = "test_proj", country = "dr", disease = "lf",
                        azure_path = "research/test_proj/", pulled_data = list(), outputs = list()),
                   file.path(tmp, "research.yaml"))
  uploads <- new.env()
  uploads$paths <- character()
  local_mocked_bindings(
    .eri_research_con     = function(...) "mock_con",
    .eri_create_azure_dir = function(...) invisible(NULL),
    .eri_blob_write       = function(con, src, dest, ...) {
      uploads$paths <- c(uploads$paths, dest)
      invisible(NULL)
    },
    .eri_analyst_id       = function(...) "test.user",
    .package = "erifunctions", .env = env
  )
  uploads$on_azure <- character()
  uploads$deleted <- character()
  local_mocked_bindings(
    storage_file_exists = function(con, path, ...) path %in% uploads$on_azure,
    delete_storage_file = function(con, path, ...) {
      uploads$deleted <- c(uploads$deleted, path)
      invisible(NULL)
    },
    .package = "AzureStor", .env = env
  )
  list(path = tmp, uploads = uploads)
}

.unit_frame <- function() {
  data.frame(
    unit    = sprintf("u%03d", 1:120),
    barrio  = rep(sprintf("b%02d", 1:12), each = 10),
    area    = rep(c("urban", "rural"), each = 60),
    pop     = rep(c(500, 100, 50, 900, 20, 300, 80, 60, 40, 700, 10, 30), each = 10),
    kind    = rep(c("house", "house", "shop", "house", "yes"), length.out = 120),
    stringsAsFactors = FALSE
  )
}

test_that("eri_draw_srs draws n per stratum with n/N inclusion probabilities", {
  fr <- .unit_frame()
  s <- suppressMessages(eri_draw_srs(fr, n = c(urban = 6, rural = 9), id = "unit", strata = "area",
                                     label = "srs-test", seed = 42, dry_run = TRUE))
  expect_equal(nrow(s), 15L)
  expect_equal(sum(s$area == "urban"), 6L)
  expect_equal(unique(s$incl_prob[s$area == "urban"]), 6 / 60)
  expect_equal(unique(s$incl_prob[s$area == "rural"]), 9 / 60)
  expect_identical(s$draw_order, 1:15)
  # Same seed, same sample; a different seed, a different one.
  again <- suppressMessages(eri_draw_srs(fr, n = c(urban = 6, rural = 9), id = "unit", strata = "area",
                                         label = "srs-test", seed = 42, dry_run = TRUE))
  expect_identical(again$unit, s$unit)
  other <- suppressMessages(eri_draw_srs(fr, n = c(urban = 6, rural = 9), id = "unit", strata = "area",
                                         label = "srs-test", seed = 43, dry_run = TRUE))
  expect_false(identical(other$unit, s$unit))
})

test_that("eligibility applies, and probabilities use the eligible count", {
  fr <- .unit_frame()
  s <- suppressMessages(eri_draw_srs(fr, n = 10, id = "unit", eligible = kind %in% c("house", "yes"),
                                     label = "elig", seed = 1, dry_run = TRUE))
  expect_true(all(s$kind %in% c("house", "yes")))
  expect_equal(unique(s$incl_prob), 10 / sum(fr$kind %in% c("house", "yes")))
})

test_that("an eligibility rule that uses a variable outside the frame is refused", {
  fr <- .unit_frame()
  wanted <- c("house", "yes")
  expect_error(suppressMessages(eri_draw_srs(fr, n = 5, id = "unit", eligible = kind %in% wanted,
                                             label = "x", seed = 1, dry_run = TRUE)),
               "only the frame's columns")
})

test_that("a recorded draw saves frame, units and draw.yaml, uploads them and replays", {
  pj <- .draw_project()
  fr <- .unit_frame()
  s <- suppressMessages(eri_draw_srs(fr, n = c(urban = 5, rural = 5), id = "unit", strata = "area",
                                     eligible = kind != "shop", label = "phase1", seed = 2027,
                                     path = pj$path))
  dir <- file.path(pj$path, "sampling", "phase1")
  expect_setequal(list.files(dir), c("frame.parquet", "units.parquet", "draw.yaml"))
  expect_setequal(pj$uploads$paths, paste0("research/test_proj/sampling/phase1/",
                                           c("frame.parquet", "units.parquet", "draw.yaml")))

  rec <- yaml::read_yaml(file.path(dir, "draw.yaml"))
  expect_identical(rec$seed, 2027L)
  expect_identical(rec$rng$sample_kind, "Rejection")
  expect_identical(rec$eligibility$rule, 'kind != "shop"')
  expect_identical(rec$eligibility$n_eligible, sum(fr$kind != "shop"))
  expect_identical(rec$created_by, "test.user")
  expect_match(rec$units$md5, "^[0-9a-f]{32}$")

  frame <- arrow::read_parquet(file.path(dir, "frame.parquet"), mmap = FALSE)
  expect_identical(frame$.eligible, fr$kind != "shop")
  expect_false(any(frame$.excluded))

  m <- yaml::read_yaml(file.path(pj$path, "research.yaml"))
  expect_length(m$draws, 1L)
  expect_identical(m$draws[[1]]$label, "phase1")
  expect_identical(m$draws[[1]]$n_drawn, 10L)

  expect_true(suppressMessages(eri_draw_replay("phase1", path = pj$path)))

  expect_error(suppressMessages(eri_draw_srs(fr, n = 5, id = "unit", label = "phase1", seed = 1,
                                             path = pj$path)),
               "already exists")
})

test_that("eri_draw_replay catches a changed record", {
  pj <- .draw_project()
  suppressMessages(eri_draw_srs(.unit_frame(), n = 8, id = "unit", label = "d1", seed = 5, path = pj$path))
  f <- file.path(pj$path, "sampling", "d1", "units.parquet")
  u <- arrow::read_parquet(f, mmap = FALSE)
  u$unit[1] <- "u999"
  arrow::write_parquet(u, f)
  expect_error(suppressMessages(eri_draw_replay("d1", path = pj$path)), "does not reproduce")
  expect_error(eri_draw_replay("nope", path = pj$path), "No recorded draw")
})

test_that("a later phase excludes the units of earlier draws", {
  pj <- .draw_project()
  fr <- .unit_frame()
  p1 <- suppressMessages(eri_draw_srs(fr, n = 40, id = "unit", label = "p1", seed = 11, path = pj$path))
  p2 <- suppressMessages(eri_draw_srs(fr, n = 40, id = "unit", label = "p2", seed = 12, exclude = "p1",
                                      phase = 2, path = pj$path))
  expect_length(intersect(p1$unit, p2$unit), 0L)
  expect_equal(unique(p2$incl_prob), 40 / 80)
  rec <- attr(p2, "eri_draw")
  expect_identical(rec$phase, 2L)
  expect_identical(rec$eligibility$n_excluded, 40L)
  expect_true(suppressMessages(eri_draw_replay("p2", path = pj$path)))
})

test_that("two-stage PPS gives cluster x within probabilities and replays", {
  pj <- .draw_project()
  fr <- .unit_frame()
  s <- suppressMessages(eri_draw_clusters(fr, cluster = "barrio", n_clusters = 4, size = "pop",
                                          units_per_cluster = 3, id = "unit", label = "pps",
                                          seed = 7, path = pj$path))
  expect_equal(nrow(s), 12L)
  expect_equal(length(unique(s$barrio)), 4L)
  expect_equal(s$incl_prob, s$incl_prob_cluster * s$incl_prob_within)
  expect_equal(unique(s$incl_prob_within), 3 / 10)
  # Each cluster's probability is its size share of the stratum, times the clusters drawn,
  # with certainty clusters capped at 1.
  pik <- sampling::inclusionprobabilities(tapply(fr$pop, fr$barrio, sum)[unique(fr$barrio)], 4)
  names(pik) <- unique(fr$barrio)
  expect_equal(unname(s$incl_prob_cluster[!duplicated(s$barrio)]),
               unname(pik[unique(s$barrio)]))
  expect_true(suppressMessages(eri_draw_replay("pps", path = pj$path)))
})

test_that("PPS takes a dominant cluster with certainty", {
  fr <- .unit_frame()
  fr$pop[fr$barrio == "b04"] <- 1e6
  s <- suppressMessages(eri_draw_clusters(fr, cluster = "barrio", n_clusters = 3, size = "pop",
                                          label = "cert", seed = 3, dry_run = TRUE))
  expect_true("b04" %in% s$barrio)
  expect_equal(s$incl_prob[s$barrio == "b04"], 1)
})

test_that("equal-probability cluster draw by stratum from a cluster frame", {
  cl <- data.frame(barrio = sprintf("b%02d", 1:12), area = rep(c("urban", "rural"), 6))
  s <- suppressMessages(eri_draw_clusters(cl, cluster = "barrio", n_clusters = c(urban = 2, rural = 3),
                                          strata = "area", label = "eq", seed = 9, dry_run = TRUE))
  expect_equal(nrow(s), 5L)
  expect_equal(unique(s$incl_prob[s$area == "urban"]), 2 / 6)
  expect_equal(unique(s$incl_prob[s$area == "rural"]), 3 / 6)
})

test_that("short clusters give all their units, with a warning", {
  fr <- .unit_frame()
  expect_message(
    s <- eri_draw_clusters(fr, cluster = "barrio", n_clusters = 2, units_per_cluster = 15, id = "unit",
                           label = "short", seed = 1, dry_run = TRUE),
    "fewer eligible units"
  )
  expect_equal(nrow(s), 20L)
  expect_equal(unique(s$incl_prob_within), 1)
})

test_that("bad designs are refused with a clear message", {
  fr <- .unit_frame()
  expect_error(eri_draw_srs(fr, n = 61, id = "unit", strata = "area", label = "x", seed = 1, dry_run = TRUE),
               "fewer than")
  expect_error(eri_draw_srs(fr, n = c(urban = 2), id = "unit", strata = "area", label = "x", seed = 1,
                            dry_run = TRUE), "No sample size")
  expect_error(eri_draw_srs(fr, n = 2, id = "barrio", label = "x", seed = 1, dry_run = TRUE), "not unique")
  expect_error(eri_draw_srs(fr, n = 2, id = "unit", label = "bad label", seed = 1, dry_run = TRUE), "label")
  expect_error(eri_draw_srs(fr, n = 2, id = "unit", label = "x", seed = 1.5, dry_run = TRUE), "seed")
  expect_error(eri_draw_clusters(fr, cluster = "barrio", n_clusters = 2, units_per_cluster = 3,
                                 label = "x", seed = 1, dry_run = TRUE), "needs")
  fr$area[1] <- "rural"
  expect_error(eri_draw_clusters(fr, cluster = "barrio", n_clusters = 1, strata = "area", label = "x",
                                 seed = 1, dry_run = TRUE), "more than one stratum")
})

test_that("an sf frame is saved as GeoPackage and replays", {
  pj <- .draw_project()
  fr <- .unit_frame()
  fr$lon <- -71 + seq_len(nrow(fr)) / 1000
  fr$lat <- 18 + seq_len(nrow(fr)) / 1000
  frs <- sf::st_as_sf(fr, coords = c("lon", "lat"), crs = 4326)
  s <- suppressMessages(eri_draw_srs(frs, n = 6, id = "unit", label = "geo", seed = 8, path = pj$path))
  expect_s3_class(s, "sf")
  expect_true(file.exists(file.path(pj$path, "sampling", "geo", "frame.gpkg")))
  expect_true(suppressMessages(eri_draw_replay("geo", path = pj$path)))
})

test_that("eri_osm_buildings reads buildings with version and edit time, inside a boundary", {
  skip_if_not("OSM" %in% sf::st_drivers()$name, "GDAL has no OSM driver")
  osm <- withr::local_tempfile(fileext = ".osm")
  node <- function(id, lat, lon) sprintf('<node id="%d" version="1" timestamp="2026-01-01T00:00:00Z" lat="%s" lon="%s"/>', id, lat, lon)
  square <- function(first, lat, lon, d = 0.0001) {
    c(node(first, lat, lon), node(first + 1, lat, lon + d), node(first + 2, lat + d, lon + d),
      node(first + 3, lat + d, lon))
  }
  way <- function(id, first, version, ts, tag) {
    c(sprintf('<way id="%d" version="%d" timestamp="%s">', id, version, ts),
      sprintf('<nd ref="%d"/>', c(first, first + 1, first + 2, first + 3, first)),
      tag, "</way>")
  }
  writeLines(c('<?xml version="1.0" encoding="UTF-8"?>', '<osm version="0.6" generator="test">',
               square(1, 18.00, -71.00), square(11, 18.00, -71.01), square(21, 18.50, -71.50),
               way(101, 1, 3, "2025-06-01T10:00:00Z", '<tag k="building" v="house"/>'),
               way(102, 11, 1, "2024-02-01T10:00:00Z", '<tag k="building" v="yes"/>'),
               way(103, 21, 2, "2026-03-01T10:00:00Z", '<tag k="building" v="yes"/>'),
               "</osm>"), osm)
  area <- sf::st_sf(geometry = sf::st_sfc(sf::st_polygon(list(rbind(
    c(-71.02, 17.99), c(-70.99, 17.99), c(-70.99, 18.01), c(-71.02, 18.01), c(-71.02, 17.99)))), crs = 4326))

  b <- suppressMessages(eri_osm_buildings(osm, boundary = area))
  expect_s3_class(b, "sf")
  expect_setequal(b$osm_id, c("w101", "w102"))
  expect_identical(b$osm_version[b$osm_id == "w101"], 3L)
  expect_match(b$osm_timestamp[b$osm_id == "w101"], "^2025-06-01")
  expect_identical(b$building[b$osm_id == "w101"], "house")
  expect_true(all(abs(b$lat - 18) < 0.01))
  src <- attr(b, "eri_source")
  expect_identical(src$file, basename(osm))
  expect_match(src$md5, "^[0-9a-f]{32}$")

  all_b <- suppressMessages(eri_osm_buildings(osm))
  expect_equal(nrow(all_b), 3L)
  expect_error(eri_osm_buildings("missing.osm.pbf"), "existing")
})

test_that("a label already recorded on Azure from another clone is refused", {
  pj <- .draw_project()
  pj$uploads$on_azure <- "research/test_proj/sampling/phase1/draw.yaml"
  expect_error(suppressMessages(eri_draw_srs(.unit_frame(), n = 5, id = "unit", label = "phase1", seed = 1,
                                             path = pj$path)),
               "already exists on Azure")
  expect_false(dir.exists(file.path(pj$path, "sampling", "phase1")))
})

test_that("a save that fails partway removes what it wrote", {
  pj <- .draw_project()
  n <- 0L
  local_mocked_bindings(
    .eri_blob_write = function(con, src, dest, ...) {
      n <<- n + 1L
      if (n == 2L) stop("network dropped")
      invisible(NULL)
    },
    .package = "erifunctions"
  )
  expect_error(suppressMessages(eri_draw_srs(.unit_frame(), n = 5, id = "unit", label = "flaky", seed = 1,
                                             path = pj$path)),
               "was not saved")
  expect_identical(pj$uploads$deleted, "research/test_proj/sampling/flaky/frame.parquet")
  expect_false(dir.exists(file.path(pj$path, "sampling", "flaky")))
  expect_length(yaml::read_yaml(file.path(pj$path, "research.yaml"))$draws, 0L)
})

test_that("missing strata, ids or clusters are refused, and a constant rule is accepted", {
  fr <- .unit_frame()
  fr$area[3] <- NA
  expect_error(eri_draw_srs(fr, n = 2, id = "unit", strata = "area", label = "x", seed = 1, dry_run = TRUE),
               "no stratum")
  # Not refused when the row without a stratum is not eligible.
  ok <- suppressMessages(eri_draw_srs(fr, n = 2, id = "unit", strata = "area", eligible = !is.na(area),
                                      label = "x", seed = 1, dry_run = TRUE))
  expect_equal(nrow(ok), 4L)
  fr <- .unit_frame()
  fr$barrio[5] <- NA
  expect_error(eri_draw_clusters(fr, cluster = "barrio", n_clusters = 2, label = "x", seed = 1, dry_run = TRUE),
               "missing values")
  all_in <- suppressMessages(eri_draw_srs(.unit_frame(), n = 3, id = "unit", eligible = TRUE, label = "x",
                                          seed = 1, dry_run = TRUE))
  expect_equal(nrow(all_in), 3L)
})

test_that("the cluster stratum check looks only at rows that can be drawn", {
  fr <- .unit_frame()
  fr$area[3] <- NA
  s <- suppressMessages(eri_draw_clusters(fr, cluster = "barrio", n_clusters = 2, strata = "area",
                                          eligible = !is.na(area), label = "x", seed = 1, dry_run = TRUE))
  expect_equal(nrow(s), 4L)
})

test_that("a file another clone wrote meanwhile stops the save and is not deleted", {
  pj <- .draw_project()
  local_mocked_bindings(
    .eri_blob_write = function(con, src, dest, ...) {
      pj$uploads$paths <- c(pj$uploads$paths, dest)
      if (grepl("frame.parquet$", dest)) pj$uploads$on_azure <- c(pj$uploads$on_azure, sub("frame", "units", dest))
      invisible(NULL)
    },
    .package = "erifunctions"
  )
  expect_error(suppressMessages(eri_draw_srs(.unit_frame(), n = 5, id = "unit", label = "race", seed = 1,
                                             path = pj$path)),
               "same time")
  expect_identical(pj$uploads$deleted, "research/test_proj/sampling/race/frame.parquet")
})

test_that("the saved record names the analyst from the connection", {
  pj <- .draw_project()
  seen <- NULL
  local_mocked_bindings(.eri_analyst_id = function(con = NULL) {
    seen <<- con
    "signed.in@example.org"
  }, .package = "erifunctions")
  s <- suppressMessages(eri_draw_srs(.unit_frame(), n = 3, id = "unit", label = "who", seed = 1, path = pj$path))
  expect_identical(seen, "mock_con")
  expect_identical(attr(s, "eri_draw")$created_by, "signed.in@example.org")
  expect_match(attr(s, "eri_draw")$units$md5, "^[0-9a-f]{32}$")
  expect_identical(yaml::read_yaml(file.path(pj$path, "research.yaml"))$draws[[1]]$created_by, "signed.in@example.org")
})

test_that(".eri_osm_utc writes edit times as UTC ISO 8601", {
  x <- as.POSIXct(c("2025-05-31 22:00:00", "2026-01-01 00:00:00", NA), tz = "America/New_York")
  expect_identical(.eri_osm_utc(x), c("2025-06-01T02:00:00Z", "2026-01-01T05:00:00Z", NA))
  expect_identical(.eri_osm_utc(c("2025-06-01T10:00:00Z", "2024/02/01 10:00:00", NA)),
                   c("2025-06-01T10:00:00Z", "2024-02-01T10:00:00Z", NA))
})

test_that("a draw with nothing to draw, or an emptied stratum, is refused", {
  fr <- .unit_frame()
  expect_error(suppressMessages(eri_draw_srs(fr, n = 2, id = "unit", eligible = kind == "none",
                                             label = "e0", seed = 1, dry_run = TRUE)),
               "No unit can be drawn")
  expect_error(suppressMessages(eri_draw_srs(fr, n = c(urban = 2, rural = 2), id = "unit",
                                             strata = "area", eligible = area == "urban",
                                             label = "e1", seed = 1, dry_run = TRUE)),
               "no unit left to draw")
})

test_that("an eligibility rule may call only allowed functions, at draw time and at replay", {
  fr <- .unit_frame()
  expect_error(suppressMessages(eri_draw_srs(fr, n = 2, id = "unit", eligible = nchar(Sys.getenv("HOME")) > 0,
                                             label = "r0", seed = 1, dry_run = TRUE)),
               "Not allowed")
  pj <- .draw_project()
  suppressMessages(eri_draw_srs(fr, n = 4, id = "unit", eligible = kind != "shop", label = "r1",
                                seed = 2, path = pj$path))
  y <- file.path(pj$path, "sampling", "r1", "draw.yaml")
  rec <- yaml::read_yaml(y)
  rec$eligibility$rule <- "{ cat('ran', file = stderr()); TRUE }"
  yaml::write_yaml(rec, y)
  expect_error(suppressMessages(eri_draw_replay("r1", path = pj$path)), "Not allowed")
})

test_that("an sf frame with a fid column or names that differ only in case is refused", {
  fr <- .unit_frame()
  fr$lon <- -71 + seq_len(nrow(fr)) / 1000
  fr$lat <- 18 + seq_len(nrow(fr)) / 1000
  frs <- sf::st_as_sf(fr, coords = c("lon", "lat"), crs = 4326)
  f1 <- frs
  f1$fid <- 1
  expect_error(suppressMessages(eri_draw_srs(f1, n = 2, id = "unit", label = "g1", seed = 1, dry_run = TRUE)),
               "GeoPackage")
  f2 <- frs
  f2$Kind <- "x"
  expect_error(suppressMessages(eri_draw_srs(f2, n = 2, id = "unit", label = "g2", seed = 1, dry_run = TRUE)),
               "GeoPackage")
})
