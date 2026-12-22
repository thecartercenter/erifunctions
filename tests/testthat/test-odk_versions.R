#### Tests for eri_odk_form_versions (#418) ####

.mock_versions_server <- function(env = parent.frame()) {
  fld <- function(path, type, multi = FALSE) list(path = path, name = basename(path), type = type,
                                                  binary = NULL, selectMultiple = if (multi) TRUE else NULL)
  replies <- list(
    "forms/hh$" = list(xmlFormId = "hh", version = "3"),
    "forms/hh/versions$" = list(list(version = "2", publishedAt = "2026-10-18T09:00:00Z"),
                                list(version = "1", publishedAt = "2026-10-10T09:00:00Z"),
                                list(version = "3", publishedAt = "2026-10-21T09:00:00Z")),
    "versions/1/fields$" = list(fld("/age", "int"), fld("/sex", "string"), fld("/village", "string")),
    "versions/2/fields$" = list(fld("/age", "int"), fld("/sex", "string"), fld("/village", "int"),
                                fld("/barcode", "string")),
    "versions/3/fields$" = list(fld("/age", "int"), fld("/village", "int"), fld("/barcode", "string"),
                                fld("/symptoms", "string", multi = TRUE)),
    "hh.svc/Submissions" = list(value = c(
      rep(list(list(`__id` = "x", `__system` = list(formVersion = "1"))), 4),
      rep(list(list(`__id` = "x", `__system` = list(formVersion = "3"))), 2),
      list(list(`__id` = "x", `__system` = list(formVersion = "2b-draft"))),
      list(list(`__id` = "x", `__system` = list(submitterId = 1)))
    ))
  )
  local_mocked_bindings(GET = function(url, ...) list(url = url), .package = "httr", .env = env)
  local_mocked_bindings(
    .odk_check_response = function(resp, what) {
      u <- sub("[?].*$", "", resp$url)
      hit <- names(replies)[vapply(names(replies), function(p) grepl(p, u), logical(1))]
      if (!length(hit)) stop("unexpected request ", resp$url)
      replies[[hit[length(hit)]]]
    },
    .package = "erifunctions", .env = env
  )
}

test_that("eri_odk_form_versions lists versions oldest first with fields and submissions", {
  .mock_versions_server()
  expect_message(a <- eri_odk_form_versions(url = "https://x/", auth = "tok", project_id = 5, form_id = "hh"),
                 "not in the published list")
  expect_s3_class(a, "eri_odk_form_versions")
  v <- a$versions
  expect_identical(v$version, c("1", "2", "3", "(unknown)", "2b-draft"))
  expect_identical(v$n_fields, c(3L, 4L, 4L, 0L, 0L))
  expect_identical(v$n_submissions, c(4L, 0L, 2L, 1L, 1L))
  expect_identical(sum(v$n_submissions), 8L)
  expect_identical(v$current, c(FALSE, FALSE, TRUE, FALSE, FALSE))
  expect_true(all(is.na(v$published_at[4:5])))
})

test_that("eri_odk_form_versions shows questions added, removed and retyped", {
  .mock_versions_server()
  a <- suppressMessages(eri_odk_form_versions(url = "https://x/", auth = "tok", project_id = 5, form_id = "hh"))
  ch <- a$changes
  one_two <- ch[ch$from_version == "1", ]
  expect_setequal(paste(one_two$path, one_two$change), c("/barcode added", "/village type changed"))
  expect_identical(one_two$type_from[one_two$path == "/village"], "string")
  expect_identical(one_two$type_to[one_two$path == "/village"], "int")
  two_three <- ch[ch$from_version == "2", ]
  expect_setequal(paste(two_three$path, two_three$change), c("/symptoms added", "/sex removed"))
  expect_identical(two_three$type_to[two_three$path == "/symptoms"], "string (multiple)")
  # The unpublished version is not diffed.
  expect_false(any(ch$to_version == "2b-draft"))
  expect_message(utils::capture.output(print(a)), "Question changes")
})

test_that(".odk_version_changes returns an empty table for a single version", {
  f <- tibble::tibble(version = "1", path = "/a", type = "int", select_multiple = FALSE)
  out <- .odk_version_changes(f, "1")
  expect_equal(nrow(out), 0L)
  expect_named(out, c("from_version", "to_version", "path", "change", "type_from", "type_to"))
})

test_that("a blank version string uses Central's ___ and is counted; the feed is paged", {
  urls <- character()
  local_mocked_bindings(GET = function(url, ...) {
    urls <<- c(urls, url)
    list(url = url)
  }, .package = "httr")
  local_mocked_bindings(
    .odk_check_response = function(resp, what) {
      u <- resp$url
      if (grepl("[.]svc/Submissions", u)) {
        page2 <- grepl("skiptoken", u)
        out <- list(value = rep(list(list(`__id` = "x", `__system` = list(formVersion = ""))), if (page2) 3L else 5000L))
        if (!page2) out[["@odata.nextLink"]] <- "https://x/v1/projects/5/forms/f.svc/Submissions?%24skiptoken=abc"
        return(out)
      }
      if (grepl("/versions/___/fields$", u)) return(list(list(path = "/a", type = "int")))
      if (grepl("/versions$", u)) return(list(list(version = "", publishedAt = "2026-10-10T09:00:00Z")))
      if (grepl("/forms/f$", u)) return(list(version = ""))
      stop("unexpected request ", u)
    },
    .package = "erifunctions"
  )
  a <- suppressMessages(eri_odk_form_versions(url = "https://x/", auth = "tok", project_id = 5, form_id = "f"))
  expect_identical(a$versions$version, "")
  expect_identical(a$versions$n_submissions, 5003L)
  expect_identical(a$versions$n_fields, 1L)
  expect_true(a$versions$current)
  expect_equal(sum(grepl("Submissions", urls)), 2L)
})
