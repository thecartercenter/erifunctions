#### Tests for eri_link_by_gps (ADR-0029, #425) ####

.link_units <- function() {
  data.frame(unit = c("u1", "u2", "u3"), lon = c(-72.70, -72.71, -72.72), lat = c(18.45, 18.46, 18.47),
             stringsAsFactors = FALSE)
}

test_that("forms link to the nearest unit within max_dist, with distance and status", {
  forms <- data.frame(key = c("f1", "f2", "f3", "f4"),
                      lon = c(-72.7001, -72.7101, -72.75, NA),
                      lat = c(18.4501, 18.4600, 18.50, 18.45), stringsAsFactors = FALSE)
  lk <- eri_link_by_gps(forms, .link_units(), unit_id = "unit", form_id = "key", max_dist = 50)
  expect_s3_class(lk, "eri_gps_link")
  expect_equal(lk$links$gps_unit, c("u1", "u2", "u3", NA))
  expect_equal(lk$links$gps_status, c("linked", "linked", "too_far", "no_gps"))
  # 0.0001 degrees of longitude and latitude at 18.45 N is about 14.8 m.
  expect_equal(lk$links$gps_dist_m[1], 14.8, tolerance = 0.05)
  expect_equal(lk$links$gps_dist_m[2], 10.6, tolerance = 0.05)
  expect_gt(lk$links$gps_dist_m[3], 1000)
  expect_true(is.na(lk$links$gps_dist_m[4]))
  expect_equal(lk$unmatched$key, c("f3", "f4"))
  expect_equal(nrow(lk$multiple), 0L)
  expect_named(lk$links, c("key", "lon", "lat", "gps_unit", "gps_dist_m", "gps_status"))
})

test_that("units with more than one linked form are listed, with the form ids", {
  forms <- data.frame(key = c("a", "b", "c", "d"), lon = c(-72.7001, -72.7002, -72.7101, -72.7002),
                      lat = c(18.4501, 18.4500, 18.4600, 18.4502))
  lk <- eri_link_by_gps(forms, .link_units(), unit_id = "unit", form_id = "key")
  expect_equal(lk$multiple$gps_unit, "u1")
  expect_equal(lk$multiple$n_forms, 3L)
  expect_equal(lk$multiple$forms, "a, b, d")
  # Without form_id the row numbers are used; a too-far form does not count.
  lk2 <- eri_link_by_gps(forms, .link_units(), unit_id = "unit", max_dist = 25)
  expect_equal(lk2$multiple$forms, "1, 2")
  lk3 <- eri_link_by_gps(forms, .link_units(), unit_id = "unit", max_dist = 0)
  expect_equal(nrow(lk3$multiple), 0L)
  expect_true(all(lk3$links$gps_status == "too_far"))
})

test_that("sf inputs work in any CRS, and keep the form columns without geometry", {
  u <- sf::st_transform(sf::st_as_sf(.link_units(), coords = c("lon", "lat"), crs = 4326), 32618)
  f <- sf::st_as_sf(data.frame(key = c("f1", "f2"), lon = c(-72.7001, -72.7199), lat = c(18.4501, 18.4699)),
                    coords = c("lon", "lat"), crs = 4326)
  lk <- eri_link_by_gps(f, u, unit_id = "unit")
  expect_false(inherits(lk$links, "sf"))
  expect_equal(lk$links$gps_unit, c("u1", "u3"))
  expect_equal(lk$links$gps_status, c("linked", "linked"))
  f$geometry[2] <- sf::st_point()
  expect_equal(eri_link_by_gps(f, u, unit_id = "unit")$links$gps_status, c("linked", "no_gps"))
})

test_that("bad inputs are refused with a clear message", {
  forms <- data.frame(key = "f1", lon = -72.7, lat = 18.45)
  u <- .link_units()
  expect_error(eri_link_by_gps(forms, u, unit_id = "nope"), "must name one column")
  expect_error(eri_link_by_gps(forms, u, unit_id = "unit", max_dist = -1), "max_dist")
  expect_error(eri_link_by_gps(forms, u, unit_id = "unit", form_id = "x"), "form_id")
  u2 <- u
  u2$unit[2] <- "u1"
  expect_error(eri_link_by_gps(forms, u2, unit_id = "unit"), "unique")
  u3 <- u
  u3$lat[3] <- NA
  expect_error(eri_link_by_gps(forms, u3, unit_id = "unit"), "no location")
  expect_error(eri_link_by_gps(data.frame(lon = 18.45, lat = 100), u, unit_id = "unit"), "longitude, then latitude")
  expect_error(eri_link_by_gps(forms, u, unit_id = "unit", form_coords = c("x", "y")), "longitude and latitude")
  forms$gps_unit <- "x"
  expect_error(eri_link_by_gps(forms, u, unit_id = "unit"), "already has")
})

test_that("the print method summarises the link", {
  lk <- eri_link_by_gps(data.frame(lon = -72.7, lat = 18.45), .link_units(), unit_id = "unit")
  expect_message(print(lk), "Linked: 1")
})

test_that("factor coordinates are read as numbers, and s2 is used even when switched off", {
  u <- .link_units()
  forms <- data.frame(lon = factor(c("-72.7001", "-72.7101")), lat = factor(c("18.4501", "18.4600")))
  lk <- eri_link_by_gps(forms, u, unit_id = "unit")
  expect_equal(lk$links$gps_unit, c("u1", "u2"))
  # East-west 0.0005 degrees at 60 N is about 28 m; north-south 0.0004 degrees is about 45 m.
  # Planar degrees would pick the north unit.
  u2 <- data.frame(unit = c("east", "north"), lon = c(10.0005, 10), lat = c(60, 60.0004))
  old <- suppressMessages(sf::sf_use_s2(FALSE))
  withr::defer(suppressMessages(sf::sf_use_s2(old)))
  lk2 <- eri_link_by_gps(data.frame(lon = 10, lat = 60), u2, unit_id = "unit")
  expect_equal(lk2$links$gps_unit, "east")
  expect_false(sf::sf_use_s2())
})

test_that("no forms gives a character status; unreadable or swapped coordinates are flagged", {
  u <- .link_units()
  lk <- eri_link_by_gps(data.frame(lon = numeric(), lat = numeric()), u, unit_id = "unit")
  expect_type(lk$links$gps_status, "character")
  expect_equal(nrow(lk$multiple), 0L)
  # Text coordinates as ODK exports them: blank is missing, a comma decimal is refused.
  ok <- eri_link_by_gps(data.frame(lon = c("-72.7001", ""), lat = c("18.4501", "")), u, unit_id = "unit")
  expect_equal(ok$links$gps_status, c("linked", "no_gps"))
  expect_error(eri_link_by_gps(data.frame(lon = "-72,7001", lat = "18,4501"), u, unit_id = "unit"),
               "not a number")
  expect_warning(eri_link_by_gps(data.frame(lon = 18.4501, lat = -72.7001), u, unit_id = "unit"),
                 "longitude first")
})
