# Bump the package version everywhere it is written, in one step.
#
#   Rscript tools/bump_version.R 0.9.56
#
# Three places carry the version and must agree:
#   - DESCRIPTION `Version:`
#   - NEWS.md: the "(development version)" heading becomes "# erifunctions <version>";
#     with no development heading, a new heading is added at the top
#   - README.md: the `**Version:** x.y.z` line near the top
# tests/testthat/test-version-consistency.R fails when they disagree.
#
# The functions below are also sourced by that test file, so keep the script free of side
# effects outside the `if (!interactive() && sys.nframe() == 0)` block at the bottom.

bump_version <- function(new_version, root = ".") {
  new_version <- as.character(new_version)
  if (!grepl("^[0-9]+\\.[0-9]+\\.[0-9]+(\\.[0-9]+)?$", new_version)) {
    stop("Version must look like 0.9.56 (got '", new_version, "').", call. = FALSE)
  }
  paths <- version_files(root)
  d <- desc::desc(file = paths$description)
  pkg <- d$get_field("Package")
  old <- as.character(d$get_version())
  if (package_version(new_version) <= package_version(old)) {
    stop("New version ", new_version, " is not greater than the current ", old, ".", call. = FALSE)
  }

  news <- bump_news(read_lines(paths$news), pkg, new_version)
  readme <- bump_readme(read_lines(paths$readme), new_version)

  # Write only after every edit has been worked out, so a failure leaves no file half-bumped.
  d$set_version(new_version)
  d$write(file = paths$description)
  write_lines(news, paths$news)
  write_lines(readme, paths$readme)
  message("Version ", old, " -> ", new_version, " in DESCRIPTION, NEWS.md and README.md.")
  invisible(new_version)
}

version_files <- function(root) {
  paths <- list(
    description = file.path(root, "DESCRIPTION"),
    news = file.path(root, "NEWS.md"),
    readme = file.path(root, "README.md")
  )
  missing <- !file.exists(unlist(paths))
  if (any(missing)) {
    stop("Not found under '", root, "': ", paste(basename(unlist(paths)[missing]), collapse = ", "),
         call. = FALSE)
  }
  paths
}

# NEWS.md: rename the development heading, or add a release heading on top.
bump_news <- function(lines, pkg, new_version) {
  heading <- paste("#", pkg, new_version)
  if (heading %in% lines) {
    stop("NEWS.md already has a '", heading, "' heading.", call. = FALSE)
  }
  dev <- which(lines == paste("#", pkg, "(development version)"))
  if (length(dev) > 1) stop("NEWS.md has more than one development heading.", call. = FALSE)
  if (length(dev) == 1) {
    lines[dev] <- heading
    return(lines)
  }
  c(heading, "", lines)
}

# README.md: replace the version in the `**Version:**` line, keeping the rest of the line.
bump_readme <- function(lines, new_version) {
  pattern <- "^(\\*\\*Version:\\*\\* )[0-9][0-9.]*"
  hit <- grep(pattern, lines)
  if (length(hit) != 1) {
    stop("README.md must have exactly one '**Version:** x.y.z' line (found ", length(hit), ").",
         call. = FALSE)
  }
  lines[hit] <- sub(pattern, paste0("\\1", new_version), lines[hit])
  lines
}

# The versions each file carries, for the consistency test and for a pre-release check.
read_versions <- function(root = ".") {
  paths <- version_files(root)
  d <- desc::desc(file = paths$description)
  pkg <- d$get_field("Package")
  news <- read_lines(paths$news)
  released <- grep(paste0("^# ", pkg, " [0-9]"), news, value = TRUE)
  readme <- grep("^\\*\\*Version:\\*\\* ", read_lines(paths$readme), value = TRUE)
  list(
    description = as.character(d$get_version()),
    news = if (length(released)) sub(paste0("^# ", pkg, " "), "", released[1]) else NA_character_,
    readme = if (length(readme) == 1) sub("^\\*\\*Version:\\*\\* ([0-9][0-9.]*).*$", "\\1", readme) else NA_character_
  )
}

read_lines <- function(path) readLines(path, encoding = "UTF-8", warn = FALSE)

write_lines <- function(lines, path) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  writeLines(enc2utf8(lines), con, sep = "\n", useBytes = TRUE)
}

if (!interactive() && sys.nframe() == 0) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 1) {
    stop("Usage: Rscript tools/bump_version.R <new-version>", call. = FALSE)
  }
  bump_version(args[1])
}
