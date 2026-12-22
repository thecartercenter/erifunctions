#### Tests for eri_odk_sync ####

# --- helpers ------------------------------------------------------------------

make_sync_entry <- function(
    project_id = 7L,
    form_id    = "RiverProspection",
    country    = "uga",
    disease    = "oncho",
    server_url = "https://odk.example.org",
    active     = TRUE
) {
  list(
    server_url        = server_url,
    project_id        = project_id,
    form_id           = form_id,
    form_display_name = form_id,
    country           = country,
    disease           = disease,
    active            = active,
    added_by          = "test.user",
    added_at          = "2026-06-04",
    last_synced       = NULL,
    last_cursor       = NULL
  )
}

make_sync_reg <- function(...) list(forms = list(...))

# --- form not in registry -----------------------------------------------------

test_that("eri_odk_sync errors when form is not in the registry", {
  reg <- list(forms = list())

  local_mocked_bindings(
    storage_file_exists = function(...) FALSE,
    .package = "AzureStor"
  )

  expect_error(
    eri_odk_sync(project_id = 99L, form_id = "NoSuchForm", data_con = "mock"),
    "not in the ODK registry"
  )
})

test_that("eri_odk_sync errors when matching entry is inactive", {
  entry <- make_sync_entry(active = FALSE)
  reg   <- make_sync_reg(entry)

  local_mocked_bindings(
    storage_file_exists = function(...) TRUE,
    storage_download = function(container, src, dest, ...) {
      yaml::write_yaml(reg, dest)
    },
    .package = "AzureStor"
  )

  expect_error(
    eri_odk_sync(
      project_id = 7L, form_id = "RiverProspection",
      data_con = "mock"
    ),
    "not in the ODK registry"
  )
})

# --- zero submissions ---------------------------------------------------------

test_that("eri_odk_sync overwrites raw with the empty result on zero submissions (default)", {
  entry <- make_sync_entry()
  store <- new_yaml_store(make_sync_reg(entry))
  local_yaml_store(store)

  written_path  <- NULL
  written_obj   <- NULL
  deleted_paths <- character(0)

  local_mocked_bindings(
    .eri_log_session   = function(...) invisible(NULL),
    .odk_registry_read = function(data_con) store$data,
    download_odk_form  = function(...) list(RiverProspection = tibble::tibble()),
    eri_write = function(obj, file_loc, ...) {
      written_obj  <<- obj
      written_path <<- file_loc
      invisible(NULL)
    },
    eri_list = function(...) tibble::tibble(name = "uga/oncho/research/raw/RiverProspection.parquet"),
    eri_delete = function(file_loc, ...) { deleted_paths <<- c(deleted_paths, file_loc) },
    .eri_write_log = function(...) invisible(NULL),
    .package = "erifunctions"
  )

  result <- eri_odk_sync(
    project_id = 7L, form_id = "RiverProspection",
    data_con = "mock"
  )

  expect_equal(written_path, "uga/oncho/research/raw/RiverProspection.parquet")
  expect_equal(nrow(written_obj), 0L)
  expect_false(is.null(store$data$forms[[1]]$last_synced))
  expect_equal(nrow(result), 0L)
  # the only existing raw file is the one this pull just re-wrote -- nothing orphaned
  expect_length(deleted_paths, 0L)
})

test_that("eri_odk_sync deletes an orphaned repeat table when the parent goes to zero rows", {
  entry <- make_sync_entry(form_id = "RiverRepeat")
  store <- new_yaml_store(make_sync_reg(entry))
  local_yaml_store(store)

  written_paths <- character(0)
  deleted_paths <- character(0)

  local_mocked_bindings(
    .eri_log_session   = function(...) invisible(NULL),
    .odk_registry_read = function(data_con) store$data,
    # simulate ODK Central omitting the repeat group's CSV once the parent is empty
    download_odk_form  = function(...) list(RiverRepeat = tibble::tibble()),
    eri_write = function(obj, file_loc, ...) { written_paths <<- c(written_paths, file_loc) },
    # the repeat table from the last non-empty sync is still sitting in raw/
    eri_list = function(...) tibble::tibble(name = c(
      "uga/oncho/research/raw/RiverRepeat.parquet",
      "uga/oncho/research/raw/RiverRepeat-larva_sample.parquet"
    )),
    eri_delete = function(file_loc, ...) { deleted_paths <<- c(deleted_paths, file_loc) },
    .eri_write_log = function(...) invisible(NULL),
    .package = "erifunctions"
  )

  eri_odk_sync(project_id = 7L, form_id = "RiverRepeat", data_con = "mock")

  expect_equal(written_paths, "uga/oncho/research/raw/RiverRepeat.parquet")
  expect_equal(deleted_paths, "uga/oncho/research/raw/RiverRepeat-larva_sample.parquet")
})

test_that("eri_odk_sync(overwrite = FALSE) warns and leaves Azure untouched on zero submissions", {
  entry       <- make_sync_entry()
  reg         <- make_sync_reg(entry)
  eri_written <- FALSE

  local_mocked_bindings(
    storage_file_exists = function(...) TRUE,
    storage_download = function(container, src, dest, ...) {
      yaml::write_yaml(reg, dest)
    },
    .package = "AzureStor"
  )
  local_mocked_bindings(
    download_odk_form = function(...) list(RiverProspection = tibble::tibble()),
    eri_write         = function(...) { eri_written <<- TRUE },
    .package = "erifunctions"
  )

  expect_warning(
    result <- eri_odk_sync(
      project_id = 7L, form_id = "RiverProspection",
      data_con = "mock", overwrite = FALSE
    ),
    "No submissions"
  )
  expect_null(result)
  expect_false(eri_written)
})

# --- successful sync ----------------------------------------------------------

test_that("eri_odk_sync writes to correct blob path and updates last_synced", {
  entry <- make_sync_entry()
  store <- new_yaml_store(make_sync_reg(entry))
  local_yaml_store(store)

  written_path <- NULL
  written_obj  <- NULL

  fake_data <- tibble::tibble(id = 1:3, value = letters[1:3])

  local_mocked_bindings(
    .eri_log_session   = function(...) invisible(NULL),
    .odk_registry_read = function(data_con) store$data,
    download_odk_form  = function(...) list(RiverProspection = fake_data),
    eri_write = function(obj, file_loc, ...) {
      written_obj  <<- obj
      written_path <<- file_loc
      invisible(NULL)
    },
    .eri_write_log = function(...) invisible(NULL),
    .package = "erifunctions"
  )

  result <- eri_odk_sync(
    project_id = 7L, form_id = "RiverProspection",
    data_con = "mock"
  )

  expect_equal(written_path, "uga/oncho/research/raw/RiverProspection.parquet")
  expect_equal(written_obj, fake_data)
  expect_false(is.null(store$data$forms[[1]]$last_synced))
  expect_invisible(
    eri_odk_sync(
      project_id = 7L, form_id = "RiverProspection",
      data_con = "mock"
    )
  )
})

# --- blob path construction ---------------------------------------------------

test_that("eri_odk_sync uses correct blob path: {country}/{disease}/research/raw/{form_id}.parquet", {
  entry <- make_sync_entry(project_id = 3L, country = "nga", disease = "lf", form_id = "LFSurvey")
  store <- new_yaml_store(make_sync_reg(entry))
  local_yaml_store(store)

  written_path <- NULL

  local_mocked_bindings(
    .eri_log_session   = function(...) invisible(NULL),
    .odk_registry_read = function(data_con) store$data,
    download_odk_form  = function(...) list(LFSurvey = tibble::tibble(x = 1L)),
    eri_write = function(obj, file_loc, ...) {
      written_path <<- file_loc
      invisible(NULL)
    },
    .eri_write_log = function(...) invisible(NULL),
    .package = "erifunctions"
  )

  eri_odk_sync(project_id = 3L, form_id = "LFSurvey", data_con = "mock")

  expect_equal(written_path, "nga/lf/research/raw/LFSurvey.parquet")
})

# --- repeat groups: multiple tables -> multiple Parquets ----------------------

test_that("eri_odk_sync writes one Parquet per table for a repeat-group form", {
  entry <- make_sync_entry(form_id = "RiverRepeat")
  store <- new_yaml_store(make_sync_reg(entry))
  local_yaml_store(store)

  written_paths <- character(0)

  local_mocked_bindings(
    .eri_log_session   = function(...) invisible(NULL),
    .odk_registry_read = function(data_con) store$data,
    download_odk_form = function(...) list(
      RiverRepeat               = tibble::tibble(KEY = c("a", "b")),               # main: 2 submissions
      `RiverRepeat-larva_sample` = tibble::tibble(PARENT_KEY = c("a", "a", "b"))   # repeat: 3 rows
    ),
    eri_write = function(obj, file_loc, ...) {
      written_paths <<- c(written_paths, file_loc)
      invisible(NULL)
    },
    .eri_write_log = function(...) invisible(NULL),
    .package = "erifunctions"
  )

  res <- eri_odk_sync(project_id = 7L, form_id = "RiverRepeat", data_con = "mock")

  expect_equal(written_paths, c(
    "uga/oncho/research/raw/RiverRepeat.parquet",
    "uga/oncho/research/raw/RiverRepeat-larva_sample.parquet"
  ))
  # multi-table sync returns the named list of tables
  expect_named(res, c("RiverRepeat", "RiverRepeat-larva_sample"))
})

# --- download_odk_form table extraction ---------------------------------------

# Mock the download (GET) + unzip so the function reads real fixture CSVs offline.
mock_export <- function(env) {
  parent <- tibble::tibble(KEY = c("a", "b"),        site = c("S1", "S2"))
  child  <- tibble::tibble(PARENT_KEY = c("a", "a", "b"), species = c("x", "y", "z"))
  testthat::local_mocked_bindings(
    GET = function(url, ...) structure(list(status_code = 200L), class = "response"),
    .package = "httr", .env = env
  )
  testthat::local_mocked_bindings(
    .odk_check_response = function(...) invisible(NULL),
    unzip = function(zipfile, exdir, ...) {
      readr::write_csv(parent, file.path(exdir, "myform.csv"))
      readr::write_csv(child,  file.path(exdir, "myform-larva_sample.csv"))
      invisible(character(0))
    },
    .package = "erifunctions", .env = env
  )
}

test_that("download_odk_form(tables = TRUE) returns a named list of all export tables", {
  mock_export(environment())
  out <- download_odk_form(url = "https://x/", auth = "tok",
                           project_id = 1L, form_id = "myform", tables = TRUE)
  expect_type(out, "list")
  expect_named(out, c("myform", "myform-larva_sample"))   # main table first
  expect_equal(nrow(out[["myform"]]), 2L)
  expect_equal(nrow(out[["myform-larva_sample"]]), 3L)
})

test_that("download_odk_form(tables = FALSE) returns only the main table tibble", {
  mock_export(environment())
  out <- download_odk_form(url = "https://x/", auth = "tok",
                           project_id = 1L, form_id = "myform")   # tables = FALSE
  expect_s3_class(out, "tbl_df")
  expect_equal(nrow(out), 2L)   # the repeat table is not returned
})

# --- form IDs containing "/" (issue #388) --------------------------------------

test_that(".odk_enc_form_id encodes '/' once, raw or pre-encoded", {
  expect_equal(.odk_enc_form_id("Edo/EbonyiStopMDA"), "Edo%2FEbonyiStopMDA")
  expect_equal(.odk_enc_form_id("Edo%2FEbonyiStopMDA"), "Edo%2FEbonyiStopMDA")
  expect_equal(.odk_enc_form_id("plain_form-1"), "plain_form-1")
  expect_equal(.odk_enc_form_id("100%"), "100%25")   # bare % is kept, not decoded
  expect_equal(.odk_export_name("100%"), "100%")
})

test_that(".odk_export_name mirrors Central's sanitize-filename", {
  expect_equal(.odk_export_name("Edo/EbonyiStopMDA"), "EdoEbonyiStopMDA")
  expect_equal(.odk_export_name("Edo%2FEbonyiStopMDA"), "EdoEbonyiStopMDA")
  expect_equal(.odk_export_name('a:b*c?d"e<f>g|h\\i.'), "abcdefghi")
  expect_equal(.odk_export_name("myform"), "myform")
})

test_that("download_odk_form handles a form ID containing '/'", {
  seen_url <- NULL
  testthat::local_mocked_bindings(
    GET = function(url, ...) {
      seen_url <<- url
      structure(list(status_code = 200L), class = "response")
    },
    .package = "httr"
  )
  testthat::local_mocked_bindings(
    .odk_check_response = function(...) invisible(NULL),
    unzip = function(zipfile, exdir, ...) {
      # Central strips "/" from the export file name
      readr::write_csv(tibble::tibble(KEY = c("a", "b")),
                       file.path(exdir, "EdoEbonyiForm.csv"))
      invisible(character(0))
    },
    .package = "erifunctions"
  )
  for (id in c("Edo/EbonyiForm", "Edo%2FEbonyiForm")) {
    out <- download_odk_form(url = "https://x/", auth = "tok",
                             project_id = 2L, form_id = id)
    expect_equal(nrow(out), 2L)
    expect_match(seen_url, "/forms/Edo%2FEbonyiForm/submissions.csv.zip", fixed = TRUE)
  }
})

test_that("download_odk_form names the export's files when the main CSV is missing", {
  testthat::local_mocked_bindings(
    GET = function(url, ...) structure(list(status_code = 200L), class = "response"),
    .package = "httr"
  )
  testthat::local_mocked_bindings(
    .odk_check_response = function(...) invisible(NULL),
    unzip = function(zipfile, exdir, ...) {
      readr::write_csv(tibble::tibble(KEY = "a"), file.path(exdir, "other.csv"))
      invisible(character(0))
    },
    .package = "erifunctions"
  )
  expect_error(
    download_odk_form(url = "https://x/", auth = "tok", project_id = 1L, form_id = "myform"),
    "other.csv"
  )
})

test_that("download_form_attachments works without other_vars and with a '/' form ID", {
  seen_urls <- character()
  testthat::local_mocked_bindings(
    GET = function(url, ...) {
      seen_urls <<- c(seen_urls, url)
      structure(list(status_code = 200L, content = as.raw(1:3)), class = "response")
    },
    .package = "httr"
  )
  dl_args <- NULL
  testthat::local_mocked_bindings(
    download_odk_form = function(...) {
      dl_args <<- list(...)
      tibble::tibble(pic = "img1.jpg", `meta-instanceID` = "uuid:1",
                     AttachmentsExpected = 1, AttachmentsPresent = 1)
    },
    .odk_check_response = function(...) list(list(name = "img1.jpg", exists = TRUE)),
    .package = "erifunctions"
  )
  dir <- withr::local_tempdir()
  out <- download_form_attachments(
    url = "https://x/", auth = "tok", project_id = 2L,
    form_id = "Edo/EbonyiForm", folder_loc = dir, image_label = "pic"
  )
  expect_equal(nrow(out), 1L)
  expect_true(all(grepl("/forms/Edo%2FEbonyiForm/submissions/", seen_urls, fixed = TRUE)))
  expect_true(file.exists(file.path(dir, "img1.jpg")))   # no .jpg.jpeg (#391)
  expect_equal(out$file_name, "img1.jpg")
  # Guessed types (#407): a numeric `condition` and the returned counts stay numeric.
  expect_identical(dl_args$col_types, "guess")
})

test_that("download_form_attachments skips never-uploaded files and never saves error bodies (#393)", {
  requested <- character()
  testthat::local_mocked_bindings(
    GET = function(url, ...) {
      requested <<- c(requested, url)
      if (grepl("/attachments/drop.jpg$", url)) stop("connection reset")
      code <- if (grepl("/attachments/bad.jpg$", url)) 404L else 200L
      structure(list(status_code = code, content = as.raw(1:3),
                     headers = list(), url = url), class = "response")
    },
    .package = "httr"
  )
  testthat::local_mocked_bindings(
    download_odk_form = function(...) tibble::tibble(
      pic = c("p1", "p2", "p3", "p4"), `meta-instanceID` = c("u1", "u2", "u3", "u4"),
      AttachmentsExpected = 1, AttachmentsPresent = c(1, 1, 0, 1)
    ),
    .odk_check_response = function(resp, ...) {
      id <- sub(".*/submissions/([^/]+)/attachments$", "\\1", resp$url)
      switch(id,
        u1 = list(list(name = "ok.jpg",      exists = TRUE)),
        u2 = list(list(name = "bad.jpg",     exists = TRUE)),
        u3 = list(list(name = "missing.jpg", exists = FALSE)),
        u4 = list(list(name = "drop.jpg",    exists = TRUE)))
    },
    .package = "erifunctions"
  )
  dir <- withr::local_tempdir()
  expect_warning(
    out <- download_form_attachments(url = "https://x/", auth = "tok", project_id = 2L,
                                     form_id = "f", folder_loc = dir, image_label = "pic"),
    "2 attachments failed"
  )
  expect_equal(out$status, c("downloaded", "failed (HTTP 404)", "not uploaded",
                             "failed (connection error)"))
  expect_equal(sort(list.files(dir)), "p1.jpg")   # only the good one is on disk
  expect_false(any(grepl("/attachments/missing.jpg$", requested)))  # never requested
})

test_that("download_form_attachments returns an empty result when nothing is listed", {
  testthat::local_mocked_bindings(
    GET = function(url, ...) structure(list(status_code = 200L), class = "response"),
    .package = "httr"
  )
  testthat::local_mocked_bindings(
    download_odk_form = function(...) tibble::tibble(
      pic = "p1", `meta-instanceID` = "u1", AttachmentsExpected = 1, AttachmentsPresent = 0
    ),
    .odk_check_response = function(...) list(),
    .package = "erifunctions"
  )
  out <- download_form_attachments(url = "https://x/", auth = "tok", project_id = 2L,
                                   form_id = "f", folder_loc = withr::local_tempdir(),
                                   image_label = "pic")
  expect_equal(nrow(out), 0L)
  expect_true(all(c("pic", "instance_id", "name", "file_name", "status") %in% names(out)))
})

# --- attachment file names (issue #391) ---------------------------------------

test_that(".odk_attachment_file_names keeps the real extension, no double extension", {
  expect_equal(.odk_attachment_file_names("1234.jpg", "1234.jpg"), "1234.jpg")
  expect_equal(.odk_attachment_file_names("site_A", "99.png"), "site_A.png")
  expect_equal(.odk_attachment_file_names("site_A", "99"), "site_A.jpeg")
})

test_that(".odk_attachment_file_names never gives two attachments the same name", {
  # one submission, two attachments, same label value
  out <- .odk_attachment_file_names(c("site_A", "site_A"), c("11.jpg", "22.png"),
                                    instance_id = c("u1", "u1"))
  expect_equal(out, c("site_A_11.jpg", "site_A_22.png"))
  # different extensions alone don't collide, so no suffix is needed
  expect_equal(.odk_attachment_file_names(c("a", "a"), c("1.jpg", "2.png")),
               c("a.jpg", "a.png"))
  # same label and same attachment name across submissions
  out2 <- .odk_attachment_file_names(c("x", "x"), c("1.jpg", "1.jpg"))
  expect_equal(anyDuplicated(out2), 0L)
})

test_that(".odk_attachment_file_names falls back to the attachment name and cleans labels", {
  expect_equal(.odk_attachment_file_names(c(NA, ""), c("5.jpg", "6.jpg")),
               c("5.jpg", "6.jpg"))
  expect_equal(.odk_attachment_file_names("Edo/Ebonyi:1", "7.jpg"), "Edo_Ebonyi_1.jpg")
  expect_equal(.odk_attachment_file_names("CON", "7.jpg"), "_CON.jpg")
  expect_equal(.odk_attachment_file_names("con.5", "7.jpg"), "_con.5.jpg")
})

test_that(".odk_attachment_file_names stays fast when label and attachment both repeat", {
  n <- 3000L
  elapsed <- system.time(
    out <- .odk_attachment_file_names(rep("x", n), rep("1.jpg", n))
  )[["elapsed"]]
  expect_equal(anyDuplicated(tolower(out)), 0L)
  expect_lt(elapsed, 10)
})

test_that(".odk_attachment_file_names treats names differing only in case as the same", {
  out <- .odk_attachment_file_names(c("Site_A", "site_A"), c("1.jpg", "2.jpg"))
  expect_equal(anyDuplicated(tolower(out)), 0L)
  out2 <- .odk_attachment_file_names(c("x", "X"), c("1.jpg", "1.JPG"))
  expect_equal(anyDuplicated(tolower(out2)), 0L)
})

test_that(".odk_attachment_file_names keeps dots that are not media extensions", {
  expect_equal(.odk_attachment_file_names(c("3.5", "3.6"), c("1.jpg", "2.jpg")),
               c("3.5.jpg", "3.6.jpg"))
})

test_that(".odk_attachment_file_names names per submission, not per run", {
  # a submission with two attachments always gets the attachment stem appended,
  # whether or not other submissions are in the run
  both <- .odk_attachment_file_names(c("s1", "s1", "s2"), c("a.jpg", "b.jpg", "c.jpg"),
                                     instance_id = c("u1", "u1", "u2"))
  expect_equal(both, c("s1_a.jpg", "s1_b.jpg", "s2.jpg"))
  alone <- .odk_attachment_file_names("s2", "c.jpg", instance_id = "u2")
  expect_equal(alone, "s2.jpg")
})
