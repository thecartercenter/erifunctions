# DESCRIPTION, NEWS.md and README.md each carry the package version, and the README line has
# drifted from DESCRIPTION before. tools/bump_version.R changes all three together; these tests
# fail when they disagree.

# The package source: the repository under devtools::test(), the unpacked tarball under R CMD check.
source_root <- function() {
  candidates <- c(test_path("..", ".."), test_path("..", "..", "00_pkg_src", "erifunctions"))
  hit <- candidates[file.exists(file.path(candidates, "DESCRIPTION")) &
                      file.exists(file.path(candidates, "NEWS.md")) &
                      file.exists(file.path(candidates, "README.md"))]
  if (length(hit) == 0) return(NULL)
  hit[1]
}

file_versions <- function(root) {
  dcf <- read.dcf(file.path(root, "DESCRIPTION"), fields = c("Package", "Version"))
  pkg <- dcf[1, "Package"]
  news <- readLines(file.path(root, "NEWS.md"), encoding = "UTF-8", warn = FALSE)
  released <- grep(paste0("^# ", pkg, " [0-9]"), news, value = TRUE)
  readme <- grep("^\\*\\*Version:\\*\\* ",
                 readLines(file.path(root, "README.md"), encoding = "UTF-8", warn = FALSE),
                 value = TRUE)
  list(
    description = unname(dcf[1, "Version"]),
    news = if (length(released)) sub(paste0("^# ", pkg, " "), "", released[1]) else NA_character_,
    readme = if (length(readme) == 1) {
      sub("^\\*\\*Version:\\*\\* ([0-9][0-9.]*).*$", "\\1", readme)
    } else {
      NA_character_
    }
  )
}

test_that("DESCRIPTION, NEWS.md and README.md carry the same version", {
  root <- source_root()
  skip_if(is.null(root), "Package source files not found")
  v <- file_versions(root)
  expect_identical(v$readme, v$description,
                   info = "README.md **Version:** line; run tools/bump_version.R to change all three")
  expect_identical(v$news, v$description,
                   info = "first released heading in NEWS.md; run tools/bump_version.R to change all three")
})

# tools/ is left out of the package build, so these run under devtools::test() only.
bump_script <- function() {
  root <- source_root()
  if (is.null(root)) return(NULL)
  path <- file.path(root, "tools", "bump_version.R")
  if (file.exists(path)) path else NULL
}

fake_package <- function(dir, version = "1.2.3", news = NULL, readme = NULL) {
  writeLines(c("Package: fakepkg", "Title: Fake", paste("Version:", version),
               "Description: A fake package.", "License: MIT"),
             file.path(dir, "DESCRIPTION"))
  if (is.null(news)) news <- c("# fakepkg (development version)", "", "## A change", "",
                               paste("# fakepkg", version), "", "Earlier notes.")
  writeLines(news, file.path(dir, "NEWS.md"))
  if (is.null(readme)) readme <- c("# fakepkg", "", paste0("**Version:** ", version, " · **Status:** Active"), "",
                                   "Text that mentions version 1.2.3 stays as it is.")
  writeLines(readme, file.path(dir, "README.md"))
  dir
}

test_that("bump_version() changes DESCRIPTION, NEWS.md and README.md together", {
  script <- bump_script()
  skip_if(is.null(script), "tools/bump_version.R not in this build")
  skip_if_not_installed("desc")
  env <- new.env()
  sys.source(script, envir = env)
  dir <- fake_package(withr::local_tempdir())

  suppressMessages(env$bump_version("1.3.0", root = dir))

  expect_identical(file_versions(dir), list(description = "1.3.0", news = "1.3.0", readme = "1.3.0"))
  news <- readLines(file.path(dir, "NEWS.md"))
  expect_identical(news[1], "# fakepkg 1.3.0")
  expect_false(any(grepl("development version", news)))
  expect_true("# fakepkg 1.2.3" %in% news)
  readme <- readLines(file.path(dir, "README.md"))
  expect_identical(readme[3], "**Version:** 1.3.0 · **Status:** Active")
  expect_identical(readme[5], "Text that mentions version 1.2.3 stays as it is.")
})

test_that("bump_version() adds a NEWS heading when there is no development heading", {
  script <- bump_script()
  skip_if(is.null(script), "tools/bump_version.R not in this build")
  skip_if_not_installed("desc")
  env <- new.env()
  sys.source(script, envir = env)
  dir <- fake_package(withr::local_tempdir(), news = c("# fakepkg 1.2.3", "", "Earlier notes."))

  suppressMessages(env$bump_version("1.2.4", root = dir))

  expect_identical(readLines(file.path(dir, "NEWS.md"))[1:3], c("# fakepkg 1.2.4", "", "# fakepkg 1.2.3"))
})

test_that("bump_version() refuses bad input and leaves every file unchanged", {
  script <- bump_script()
  skip_if(is.null(script), "tools/bump_version.R not in this build")
  skip_if_not_installed("desc")
  env <- new.env()
  sys.source(script, envir = env)
  dir <- fake_package(withr::local_tempdir())
  before <- lapply(file.path(dir, c("DESCRIPTION", "NEWS.md", "README.md")), readLines)

  expect_error(env$bump_version("v1.3", root = dir), "must look like")
  expect_error(env$bump_version("1.2.3", root = dir), "not greater")
  expect_error(env$bump_version("1.1.0", root = dir), "not greater")

  no_line <- fake_package(withr::local_tempdir(), readme = c("# fakepkg", "No version line."))
  expect_error(env$bump_version("1.3.0", root = no_line), "exactly one")
  expect_identical(readLines(file.path(no_line, "DESCRIPTION"))[3], "Version: 1.2.3")

  expect_identical(lapply(file.path(dir, c("DESCRIPTION", "NEWS.md", "README.md")), readLines), before)
})
