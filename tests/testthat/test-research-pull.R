#### Tests for eri_research_pull ####

.base_manifest <- function(tmp) {
  list(
    project_name   = "test_proj",
    country        = "dr",
    disease        = "malaria",
    description    = "test",
    created_at     = "2026-06-04T00:00:00Z",
    created_by     = "test.user",
    azure_path     = "research/test_proj/",
    pulled_data    = list(),
    artifacts_used = list(),
    log            = list(),
    snapshots      = list(),
    outputs        = list()
  )
}

.write_manifest <- function(tmp, manifest = NULL) {
  if (is.null(manifest)) manifest <- .base_manifest(tmp)
  yaml::write_yaml(manifest, file.path(tmp, "research.yaml"))
}

# --- argument validation ------------------------------------------------------

test_that("eri_research_pull errors when no canonical args or path supplied", {
  expect_error(eri_research_pull(), "Supply either")
})

test_that("eri_research_pull errors when both canonical args and path supplied", {
  expect_error(
    eri_research_pull(country = "dr", disease = "malaria", data_type = "surveillance",
                      path = "spatial/foo"),
    "not both"
  )
})

test_that("eri_research_pull errors when only some canonical args supplied", {
  expect_error(eri_research_pull(country = "dr", disease = "malaria"), "Supply either")
})

# --- canonical pull -----------------------------------------------------------

test_that("eri_research_pull by canonical args resolves processed path and downloads files", {
  tmp <- withr::local_tempdir()
  dir.create(file.path(tmp, "data"))
  .write_manifest(tmp)

  downloaded <- character(0)

  local_mocked_bindings(
    get_azure_storage_connection = function(...) "mock_con",
    .package = "erifunctions"
  )
  local_mocked_bindings(
    list_storage_files = function(con, path, ...) {
      c("dr/malaria/surveillance/processed/2024_W01.parquet",
        "dr/malaria/surveillance/processed/2024_W02.parquet")
    },
    storage_download = function(con, src, dest, ...) {
      downloaded <<- c(downloaded, dest)
      invisible(NULL)
    },
    .package = "AzureStor"
  )

  withr::with_dir(tmp, {
    result <- eri_research_pull(
      country   = "dr",
      disease   = "malaria",
      data_type = "surveillance",
      dest      = file.path(tmp, "data")
    )
  })

  expect_equal(length(result), 2L)
  expect_true(any(grepl("2024_W01.parquet", downloaded)))
  expect_true(any(grepl("2024_W02.parquet", downloaded)))
})

test_that("eri_research_pull builds a five-axis processed path from data_source + data_type", {
  tmp <- withr::local_tempdir()
  dir.create(file.path(tmp, "data"))
  .write_manifest(tmp)

  listed_path <- NULL

  local_mocked_bindings(
    get_azure_storage_connection = function(...) "mock_con",
    .package = "erifunctions"
  )
  local_mocked_bindings(
    list_storage_files = function(con, path, ...) {
      listed_path <<- path
      c("uga/oncho/programmatic/treatment/processed/2024_06.parquet")
    },
    storage_download = function(...) invisible(NULL),
    .package = "AzureStor"
  )

  withr::with_dir(tmp, {
    result <- eri_research_pull(
      country     = "uga",
      disease     = "oncho",
      data_source = "programmatic",
      data_type   = "treatment",
      dest        = file.path(tmp, "data")
    )
  })

  expect_equal(listed_path, "uga/oncho/programmatic/treatment/processed")
  expect_equal(length(result), 1L)
})

test_that("eri_research_pull builds a four-axis path from data_source alone (no measure)", {
  tmp <- withr::local_tempdir()
  dir.create(file.path(tmp, "data"))
  .write_manifest(tmp)

  listed_path <- NULL

  local_mocked_bindings(
    get_azure_storage_connection = function(...) "mock_con",
    .package = "erifunctions"
  )
  local_mocked_bindings(
    list_storage_files = function(con, path, ...) {
      listed_path <<- path
      c("dr/malaria/surveillance/processed/2024_W01.parquet")
    },
    storage_download = function(...) invisible(NULL),
    .package = "AzureStor"
  )

  withr::with_dir(tmp, {
    eri_research_pull(country = "dr", disease = "malaria",
                      data_source = "surveillance", dest = file.path(tmp, "data"))
  })

  expect_equal(listed_path, "dr/malaria/surveillance/processed")
})

test_that("eri_research_pull back-compat: legacy data_type=<channel> resolves to the channel path", {
  tmp <- withr::local_tempdir()
  dir.create(file.path(tmp, "data"))
  .write_manifest(tmp)

  listed_path <- NULL

  local_mocked_bindings(
    get_azure_storage_connection = function(...) "mock_con",
    .package = "erifunctions"
  )
  local_mocked_bindings(
    list_storage_files = function(con, path, ...) {
      listed_path <<- path
      c("dr/malaria/surveillance/processed/2024_W01.parquet")
    },
    storage_download = function(...) invisible(NULL),
    .package = "AzureStor"
  )

  withr::with_dir(tmp, {
    # Pre-ADR-0012 form: the channel was passed as data_type.
    eri_research_pull(country = "dr", disease = "malaria",
                      data_type = "surveillance", dest = file.path(tmp, "data"))
  })

  expect_equal(listed_path, "dr/malaria/surveillance/processed")
})

test_that("eri_research_pull handles a single-file path directly (no directory listing)", {
  tmp <- withr::local_tempdir()
  dir.create(file.path(tmp, "data"))
  .write_manifest(tmp)

  downloaded <- character(0)
  listed     <- FALSE

  local_mocked_bindings(
    get_azure_storage_connection = function(...) "mock_con",
    .package = "erifunctions"
  )
  local_mocked_bindings(
    storage_file_exists = function(...) TRUE,                       # path is a single file
    list_storage_files  = function(...) { listed <<- TRUE; character(0) },
    storage_download    = function(con, src, dest, ...) {
      downloaded <<- c(downloaded, src); invisible(NULL)
    },
    .package = "AzureStor"
  )

  withr::with_dir(tmp, {
    result <- eri_research_pull(path = "spatial/dr/adm4.rds", dest = file.path(tmp, "data"))
  })

  expect_equal(length(result), 1L)
  expect_equal(downloaded, "spatial/dr/adm4.rds")
  expect_false(listed)  # single-file branch skips the directory listing
})

test_that("eri_research_pull records pull in research.yaml", {
  tmp <- withr::local_tempdir()
  dir.create(file.path(tmp, "data"))
  .write_manifest(tmp)

  local_mocked_bindings(
    get_azure_storage_connection = function(...) "mock_con",
    .package = "erifunctions"
  )
  local_mocked_bindings(
    list_storage_files = function(...) {
      c("dr/malaria/surveillance/processed/2024_W01.parquet")
    },
    storage_download = function(...) invisible(NULL),
    .package = "AzureStor"
  )

  withr::with_dir(tmp, {
    eri_research_pull(
      country   = "dr",
      disease   = "malaria",
      data_type = "surveillance",
      dest      = file.path(tmp, "data")
    )
  })

  updated <- yaml::read_yaml(file.path(tmp, "research.yaml"))
  expect_equal(length(updated$pulled_data), 1L)
  expect_equal(updated$pulled_data[[1L]]$azure_path, "dr/malaria/surveillance/processed")
  expect_true(nchar(updated$pulled_data[[1L]]$pulled_at) > 0L)
})

# --- path-based pull ----------------------------------------------------------

test_that("eri_research_pull by path downloads from explicit Azure path", {
  tmp <- withr::local_tempdir()
  dir.create(file.path(tmp, "data"))
  .write_manifest(tmp)

  pulled_from <- character(0)

  local_mocked_bindings(
    get_azure_storage_connection = function(...) "mock_con",
    .package = "erifunctions"
  )
  local_mocked_bindings(
    list_storage_files = function(con, path, ...) {
      pulled_from <<- path
      c("spatial/dom_admin_boundaries/adm0.shp",
        "spatial/dom_admin_boundaries/adm1.shp")
    },
    storage_download = function(...) invisible(NULL),
    .package = "AzureStor"
  )

  withr::with_dir(tmp, {
    result <- eri_research_pull(
      path = "spatial/dom_admin_boundaries",
      dest = file.path(tmp, "data")
    )
  })

  expect_equal(pulled_from, "spatial/dom_admin_boundaries")
  expect_equal(length(result), 2L)
})

test_that("eri_research_pull records path-based pull in research.yaml", {
  tmp <- withr::local_tempdir()
  dir.create(file.path(tmp, "data"))
  .write_manifest(tmp)

  local_mocked_bindings(
    get_azure_storage_connection = function(...) "mock_con",
    .package = "erifunctions"
  )
  local_mocked_bindings(
    list_storage_files = function(...) c("spatial/dom_admin_boundaries/adm0.shp"),
    storage_download   = function(...) invisible(NULL),
    .package = "AzureStor"
  )

  withr::with_dir(tmp, {
    eri_research_pull(path = "spatial/dom_admin_boundaries", dest = file.path(tmp, "data"))
  })

  updated <- yaml::read_yaml(file.path(tmp, "research.yaml"))
  expect_equal(updated$pulled_data[[1L]]$azure_path, "spatial/dom_admin_boundaries")
})

# --- appending to existing pulled_data ----------------------------------------

test_that("eri_research_pull appends when research.yaml has existing pulled_data", {
  tmp <- withr::local_tempdir()
  dir.create(file.path(tmp, "data"))

  existing_pull <- list(
    azure_path = "dr/malaria/surveillance/processed",
    files      = list("2024_W01.parquet"),
    local_dest = file.path(tmp, "data"),
    pulled_at  = "2026-06-01T00:00:00Z"
  )
  manifest <- .base_manifest(tmp)
  manifest$pulled_data <- list(existing_pull)
  .write_manifest(tmp, manifest)

  local_mocked_bindings(
    get_azure_storage_connection = function(...) "mock_con",
    .package = "erifunctions"
  )
  local_mocked_bindings(
    list_storage_files = function(...) c("dr/malaria/cmr/processed/2024_05.parquet"),
    storage_download   = function(...) invisible(NULL),
    .package = "AzureStor"
  )

  withr::with_dir(tmp, {
    eri_research_pull(country = "dr", disease = "malaria", data_type = "cmr",
                      dest = file.path(tmp, "data"))
  })

  updated <- yaml::read_yaml(file.path(tmp, "research.yaml"))
  expect_equal(length(updated$pulled_data), 2L)
})

# --- no files at path ---------------------------------------------------------

test_that("eri_research_pull warns and returns empty when no files found", {
  tmp <- withr::local_tempdir()

  local_mocked_bindings(
    get_azure_storage_connection = function(...) "mock_con",
    .package = "erifunctions"
  )
  local_mocked_bindings(
    list_storage_files = function(...) character(0L),
    .package = "AzureStor"
  )

  withr::with_dir(tmp, {
    expect_warning(
      result <- eri_research_pull(path = "spatial/nonexistent"),
      "No files found"
    )
    expect_equal(length(result), 0L)
  })
})

# --- no research.yaml present -------------------------------------------------

test_that("eri_research_pull succeeds without research.yaml (no provenance written)", {
  tmp <- withr::local_tempdir()

  local_mocked_bindings(
    get_azure_storage_connection = function(...) "mock_con",
    .package = "erifunctions"
  )
  local_mocked_bindings(
    list_storage_files = function(...) c("spatial/foo/bar.shp"),
    storage_download   = function(...) invisible(NULL),
    .package = "AzureStor"
  )

  withr::with_dir(tmp, {
    expect_no_error(
      eri_research_pull(path = "spatial/foo", dest = file.path(tmp, "data"))
    )
  })

  expect_false(file.exists(file.path(tmp, "research.yaml")))
})

# --- pattern (#415) -------------------------------------------------------------

.mock_shared_raw <- function(env) {
  local_mocked_bindings(
    get_azure_storage_connection = function(...) "mock_con",
    .package = "erifunctions", .env = env
  )
  local_mocked_bindings(
    storage_file_exists = function(...) FALSE,
    list_storage_files = function(con, path, ...) {
      file.path("ht/lf/research/raw",
                c("pvs_hh.parquet", "pvs_hh-members.parquet", "pvs_lab.parquet", "other_survey.parquet"))
    },
    storage_download = function(con, src, dest, ...) {
      writeLines("x", dest)
      invisible(NULL)
    },
    .package = "AzureStor", .env = env
  )
}

test_that("eri_research_pull(pattern =) pulls and records only matching files", {
  tmp <- withr::local_tempdir()
  .write_manifest(tmp)
  .mock_shared_raw(environment())

  withr::with_dir(tmp, {
    result <- suppressMessages(eri_research_pull(path = "ht/lf/research/raw", dest = file.path(tmp, "data"),
                                                 pattern = "^pvs_hh(-.*)?[.]parquet$"))
  })

  expect_setequal(basename(result), c("pvs_hh.parquet", "pvs_hh-members.parquet"))
  expect_setequal(list.files(file.path(tmp, "data")), c("pvs_hh.parquet", "pvs_hh-members.parquet"))
  m <- yaml::read_yaml(file.path(tmp, "research.yaml"))
  expect_length(m$pulled_data, 1L)
  expect_setequal(unlist(m$pulled_data[[1]]$files), c("pvs_hh.parquet", "pvs_hh-members.parquet"))
  expect_identical(m$pulled_data[[1]]$pattern, "^pvs_hh(-.*)?[.]parquet$")
})

test_that("pulls of one folder with different patterns keep separate records", {
  tmp <- withr::local_tempdir()
  .write_manifest(tmp)
  .mock_shared_raw(environment())
  dest <- file.path(tmp, "data")

  withr::with_dir(tmp, suppressMessages({
    eri_research_pull(path = "ht/lf/research/raw", dest = dest, pattern = "^pvs_hh")
    eri_research_pull(path = "ht/lf/research/raw", dest = dest, pattern = "^pvs_lab")
    eri_research_pull(path = "ht/lf/research/raw", dest = dest, pattern = "^pvs_lab")
  }))

  m <- yaml::read_yaml(file.path(tmp, "research.yaml"))
  expect_length(m$pulled_data, 2L)
  lab <- Filter(function(e) identical(e$pattern, "^pvs_lab"), m$pulled_data)
  expect_length(lab, 1L)
  expect_identical(lab[[1]]$update_count, 1L)
})

test_that("eri_research_pull(pattern =) warns and pulls nothing when no file matches", {
  tmp <- withr::local_tempdir()
  .write_manifest(tmp)
  .mock_shared_raw(environment())

  withr::with_dir(tmp, {
    expect_warning(result <- eri_research_pull(path = "ht/lf/research/raw", dest = file.path(tmp, "data"),
                                               pattern = "^nothing_here"),
                   "matches")
  })
  expect_length(result, 0L)
  expect_length(yaml::read_yaml(file.path(tmp, "research.yaml"))$pulled_data, 0L)
})

test_that("eri_research_pull rejects a pattern that is not one string", {
  expect_error(eri_research_pull(path = "x", pattern = c("a", "b")), "single regular expression")
  expect_error(eri_research_pull(path = "x", pattern = ""), "single regular expression")
})

test_that("eri_research_status(check_remote = TRUE) looks only at a pull's matching files (#415)", {
  tmp <- withr::local_tempdir()
  m <- .base_manifest(tmp)
  m$pulled_data <- list(
    list(azure_path = "ht/lf/research/raw", files = list("pvs_hh.parquet"), local_dest = "data",
         pulled_at = "2026-12-01T00:00:00Z", pattern = "^pvs_hh"),
    list(azure_path = "ht/lf/research/raw", files = list("pvs_lab.parquet"), local_dest = "data",
         pulled_at = "2026-12-01T00:00:00Z", pattern = "^pvs_lab")
  )
  .write_manifest(tmp, m)
  local_mocked_bindings(get_azure_storage_connection = function(...) "mock_con", .package = "erifunctions")
  local_mocked_bindings(
    list_storage_files = function(con, path, ...) {
      data.frame(name = file.path(path, c("pvs_hh.parquet", "pvs_lab.parquet")),
                 lastModified = c("2026-11-20 00:00:00", "2026-12-10 00:00:00"))
    },
    .package = "AzureStor"
  )
  out <- suppressMessages(utils::capture.output(res <- eri_research_status(path = tmp, check_remote = TRUE)))
  expect_identical(res$update_available, c(FALSE, TRUE))
})

test_that("a patterned pull takes its files off an earlier whole-folder record (#436 review)", {
  tmp <- withr::local_tempdir()
  .write_manifest(tmp)
  .mock_shared_raw(environment())
  dest <- file.path(tmp, "data")

  withr::with_dir(tmp, suppressMessages({
    eri_research_pull(path = "ht/lf/research/raw", dest = dest)
    eri_research_pull(path = "ht/lf/research/raw", dest = dest, pattern = "^pvs_hh")
  }))
  m <- yaml::read_yaml(file.path(tmp, "research.yaml"))
  expect_length(m$pulled_data, 2L)
  whole <- Filter(function(e) is.null(e$pattern), m$pulled_data)[[1]]
  hh <- Filter(function(e) identical(e$pattern, "^pvs_hh"), m$pulled_data)[[1]]
  expect_setequal(unlist(whole$files), c("pvs_lab.parquet", "other_survey.parquet"))
  expect_setequal(unlist(hh$files), c("pvs_hh.parquet", "pvs_hh-members.parquet"))

  # A record left with no files is dropped: no two records claim one file.
  withr::with_dir(tmp, suppressMessages(
    eri_research_pull(path = "ht/lf/research/raw", dest = dest, pattern = "^(pvs_lab|other)")
  ))
  m <- yaml::read_yaml(file.path(tmp, "research.yaml"))
  expect_length(m$pulled_data, 2L)
  expect_false(any(vapply(m$pulled_data, function(e) is.null(e$pattern), logical(1))))
  claimed <- unlist(lapply(m$pulled_data, function(e) unlist(e$files)))
  expect_false(anyDuplicated(claimed) > 0)
})

test_that("a whole-folder record's remote check skips files another pull owns (#436 review)", {
  tmp <- withr::local_tempdir()
  m <- .base_manifest(tmp)
  m$pulled_data <- list(
    list(azure_path = "ht/lf/research/raw", files = list("pvs_lab.parquet"), local_dest = "data",
         pulled_at = "2026-12-01T00:00:00Z"),
    list(azure_path = "ht/lf/research/raw", files = list("pvs_hh.parquet"), local_dest = "data",
         pulled_at = "2026-12-15T00:00:00Z", pattern = "^pvs_hh")
  )
  .write_manifest(tmp, m)
  local_mocked_bindings(get_azure_storage_connection = function(...) "mock_con", .package = "erifunctions")
  local_mocked_bindings(
    list_storage_files = function(con, path, ...) {
      data.frame(name = file.path(path, c("pvs_hh.parquet", "pvs_lab.parquet")),
                 lastModified = c("2026-12-10 00:00:00", "2026-11-20 00:00:00"))
    },
    .package = "AzureStor"
  )
  out <- suppressMessages(utils::capture.output(res <- eri_research_status(path = tmp, check_remote = TRUE)))
  expect_identical(res$update_available, c(FALSE, FALSE))
})

test_that("a patterned record's remote check also skips files a later pull owns (#436 review)", {
  tmp <- withr::local_tempdir()
  m <- .base_manifest(tmp)
  m$pulled_data <- list(
    list(azure_path = "ht/lf/research/raw", files = list("pvs_lab.parquet"), local_dest = "data",
         pulled_at = "2026-12-01T00:00:00Z", pattern = "^pvs"),
    list(azure_path = "ht/lf/research/raw", files = list("pvs_hh.parquet"), local_dest = "data",
         pulled_at = "2026-12-15T00:00:00Z", pattern = "^pvs_hh")
  )
  .write_manifest(tmp, m)
  local_mocked_bindings(get_azure_storage_connection = function(...) "mock_con", .package = "erifunctions")
  local_mocked_bindings(
    list_storage_files = function(con, path, ...) {
      data.frame(name = file.path(path, c("pvs_hh.parquet", "pvs_lab.parquet")),
                 lastModified = c("2026-12-10 00:00:00", "2026-11-20 00:00:00"))
    },
    .package = "AzureStor"
  )
  out <- suppressMessages(utils::capture.output(res <- eri_research_status(path = tmp, check_remote = TRUE)))
  expect_identical(res$update_available, c(FALSE, FALSE))
})

test_that("duplicate records from before #9 still report an update (#436 review)", {
  tmp <- withr::local_tempdir()
  m <- .base_manifest(tmp)
  rec <- list(azure_path = "ht/lf/research/raw", files = list("pvs_hh.parquet"), local_dest = "data",
              pulled_at = "2026-12-01T00:00:00Z")
  m$pulled_data <- list(rec, rec)
  .write_manifest(tmp, m)
  local_mocked_bindings(get_azure_storage_connection = function(...) "mock_con", .package = "erifunctions")
  local_mocked_bindings(
    list_storage_files = function(con, path, ...) {
      data.frame(name = file.path(path, "pvs_hh.parquet"), lastModified = "2026-12-10 00:00:00")
    },
    .package = "AzureStor"
  )
  out <- suppressMessages(utils::capture.output(res <- eri_research_status(path = tmp, check_remote = TRUE)))
  expect_identical(res$update_available, c(TRUE, TRUE))
})
