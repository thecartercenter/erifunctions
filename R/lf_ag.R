#### Two-stage antigen test results (ADR-0029 (c), #409) ####

# The four states a single test can be in, and the states of the final result.
.eri_ag_states <- c("positive", "negative", "invalid", "missing")
.eri_ag_finals <- c("positive", "negative", "invalid", "pending", "missing", "inconsistent")

#' Truth tables for a two-stage antigen test
#'
#' Returns the rule [eri_lf_ag_final()] applies: one row for each combination of the first test and the
#' retest (each `positive`, `negative`, `invalid` or `missing`), with the final result.
#'
#' * `"retest_invalid"`: the retest is done only when the first test is invalid, as in the TAS
#'   results forms on ODK (`finalqfat = if(qfat1 = 88, qfat2, qfat1)`). The final result is the
#'   retest's when the first test is invalid, and the first test's otherwise. An invalid first test
#'   with no retest yet is `pending`.
#' * `"confirm_positive"`: a positive first test is confirmed by the retest. It is positive only if
#'   the retest is positive too, negative if the retest is negative, `invalid` if the retest is
#'   invalid and `pending` until the retest is recorded. A negative first test is negative and an
#'   invalid one is invalid; a survey that repeats an invalid screen needs its own table.
#'
#' In both, a retest recorded with no first test is `inconsistent`, and no result at all is
#' `missing`. A retest where the rule expects none (for example after a valid first test in
#' `"retest_invalid"`) is ignored, as the ODK form ignores it.
#'
#' @param rule `chr` `"retest_invalid"` (default) or `"confirm_positive"`.
#' @returns A tibble with columns `first`, `retest` and `final`, 16 rows.
#' @examples
#' eri_lf_ag_rules("retest_invalid")
#' @export
eri_lf_ag_rules <- function(rule = c("retest_invalid", "confirm_positive")) {
  rule <- match.arg(rule)
  s <- .eri_ag_states
  grid <- expand.grid(retest = s, first = s, stringsAsFactors = FALSE)[, c("first", "retest")]
  final <- if (rule == "retest_invalid") {
    ifelse(grid$first %in% c("positive", "negative"), grid$first,
      ifelse(grid$first == "invalid",
        ifelse(grid$retest == "missing", "pending", grid$retest),
        ifelse(grid$retest == "missing", "missing", "inconsistent")))
  } else {
    ifelse(grid$first == "positive",
      ifelse(grid$retest == "missing", "pending", grid$retest),
      ifelse(grid$first %in% c("negative", "invalid"), grid$first,
        ifelse(grid$retest == "missing", "missing", "inconsistent")))
  }
  tibble::tibble(first = grid$first, retest = grid$retest, final = final)
}

#' Final result of a two-stage antigen test
#'
#' Recodes a first antigen test (such as QFAT or FTS) and its retest to one final result, with the
#' same rule for every survey. The raw values are read through `codes`, so text as ODK exports it
#' (`"1"`, `"0"`, `"88"`) and labels (`"Positive"`, `"Negative"`) both work. A value that is not in
#' `codes` stops the recode, so a new answer choice cannot be miscounted silently.
#'
#' @param first The first test's results.
#' @param retest The retest's results, the same length as `first`, or `NULL` when no retest was
#'   recorded for anyone.
#' @param rule `"retest_invalid"` (default), `"confirm_positive"`, or a data frame with columns
#'   `first`, `retest` and `final` covering all 16 combinations, as [eri_lf_ag_rules()] returns.
#'   See [eri_lf_ag_rules()] for what each rule does.
#' @param codes A named list mapping `positive`, `negative` and `invalid` to the raw values that mean
#'   each. Matching ignores case and surrounding spaces. `NA` and empty strings are `missing`.
#' @returns A factor with levels `positive`, `negative`, `invalid`, `pending` (a retest is due and not
#'   recorded), `missing` (no result) and `inconsistent` (a retest with no first test). Valid results
#'   are `positive` and `negative`.
#' @examples
#' eri_lf_ag_final(first = c("0", "1", "88", "88", NA), retest = c(NA, NA, "0", NA, NA))
#' eri_lf_ag_final(c("Positive", "Positive", "Negative"), c("Positive", "Negative", NA),
#'                 rule = "confirm_positive")
#' @export
eri_lf_ag_final <- function(first, retest = NULL, rule = "retest_invalid",
                            codes = list(positive = c("1", "positive", "pos"),
                                         negative = c("0", "negative", "neg"),
                                         invalid  = c("88", "invalid"))) {
  if (is.null(retest)) retest <- rep(NA_character_, length(first))
  if (length(retest) != length(first)) {
    cli::cli_abort("{.arg retest} must be the same length as {.arg first} ({length(first)}), not {length(retest)}.")
  }
  table <- if (is.character(rule) && length(rule) == 1L) eri_lf_ag_rules(rule) else .eri_ag_check_rule(rule)
  a <- .eri_ag_state(first, codes, "first")
  b <- .eri_ag_state(retest, codes, "retest")
  final <- table$final[match(paste(a, b), paste(table$first, table$retest))]
  factor(final, levels = .eri_ag_finals)
}

.eri_ag_check_rule <- function(rule) {
  if (!is.data.frame(rule) || !all(c("first", "retest", "final") %in% names(rule))) {
    cli::cli_abort("{.arg rule} must be {.val retest_invalid}, {.val confirm_positive} or a data frame with columns {.field first}, {.field retest} and {.field final}.")
  }
  states <- .eri_ag_states
  finals <- .eri_ag_finals
  key <- paste(rule$first, rule$retest)
  want <- paste(rep(.eri_ag_states, each = 4L), rep(.eri_ag_states, 4L))
  if (anyDuplicated(key) || !setequal(key, want)) {
    cli::cli_abort("{.arg rule} must have exactly one row for each of the 16 combinations of {.val {states}} in {.field first} and {.field retest}.")
  }
  bad <- setdiff(rule$final, .eri_ag_finals)
  if (length(bad)) {
    cli::cli_abort(c("{.arg rule} has unknown final result{?s} {.val {bad}}.", "i" = "Use {.val {finals}}."))
  }
  rule
}

.eri_ag_state <- function(x, codes, arg) {
  if (!is.list(codes) || !all(c("positive", "negative", "invalid") %in% names(codes))) {
    cli::cli_abort("{.arg codes} must be a list with {.field positive}, {.field negative} and {.field invalid}.")
  }
  v <- tolower(trimws(as.character(x)))
  lookup <- lapply(codes[c("positive", "negative", "invalid")], function(k) tolower(trimws(as.character(k))))
  clash <- Reduce(intersect, list(lookup$positive, lookup$negative)) |>
    union(intersect(lookup$positive, lookup$invalid)) |>
    union(intersect(lookup$negative, lookup$invalid))
  if (length(clash)) cli::cli_abort("{.arg codes} gives {.val {clash}} more than one meaning.")
  out <- rep("missing", length(v))
  for (s in c("positive", "negative", "invalid")) out[v %in% lookup[[s]]] <- s
  unknown <- !is.na(v) & nzchar(v) & out == "missing"
  if (any(unknown)) {
    cli::cli_abort(c(
      "{.arg {arg}} has value{?s} not in {.arg codes}: {.val {unique(x[unknown])}}.",
      "i" = "Add each to {.arg codes} as positive, negative or invalid."
    ))
  }
  out
}
