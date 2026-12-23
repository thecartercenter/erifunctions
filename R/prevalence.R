#### Prevalence bounds: exact and design-based (ADR-0029 (g), #413) ####

#' Exact (Clopper-Pearson) bounds for a prevalence
#'
#' The exact binomial interval for `x` positives out of `n` tested, as [stats::binom.test()] gives
#' it. `x` and `n` may be fractional, so the same function gives the bound on an effective sample
#' size (for example a Kish or design-effect-adjusted n, with `x = p * n`).
#'
#' @param x `num` Positives. Vectorised with `n`.
#' @param n `num` Number tested, or an effective sample size.
#' @param conf `num` Confidence level. Default 0.95.
#' @param sided `chr` `"one"` (default) for a one-sided upper bound, as the WHO LF surveys report
#'   (the lower bound is then 0), or `"two"` for a two-sided interval.
#' @returns A tibble with `x`, `n`, `p` (= `x / n`), `lower`, `upper`, `conf`, `sided` and `method`.
#'   Proportions, not percentages.
#' @examples
#' eri_prev_ci(2, 933)
#' eri_prev_ci(2, 933, sided = "two")
#' @export
eri_prev_ci <- function(x, n, conf = 0.95, sided = c("one", "two")) {
  sided <- match.arg(sided)
  .eri_prev_check_conf(conf)
  if (!is.numeric(x) || !is.numeric(n) || anyNA(x) || anyNA(n)) {
    cli::cli_abort("{.arg x} and {.arg n} must be numbers with no missing values.")
  }
  if (any(n <= 0) || any(x < 0) || any(x > n)) {
    cli::cli_abort("Each {.arg n} must be above 0, with {.arg x} between 0 and {.arg n}.")
  }
  b <- .eri_prev_cp(x, n, conf, sided)
  tibble::tibble(x = x + 0 * n, n = n + 0 * x, p = x / n, lower = b$lower, upper = b$upper, conf = conf,
                 sided = sided, method = "Clopper-Pearson")
}

#' Design-based bounds for a prevalence from a survey design
#'
#' Bounds for a weighted prevalence from a [survey::svydesign()] object, by up to three methods:
#'
#' * `"korn_graubard"`: Korn-Graubard, the Clopper-Pearson interval on the design-based effective
#'   sample size `p(1 - p) / var(p)`, scaled by `(t[n-1] / t[df])^2` for the design's degrees of
#'   freedom, and **capped at the number tested**. It needs at least two PSUs.
#'   `survey::svyciprop(method = "beta")` does not cap it, so with very few positives the design
#'   variance can come out below the binomial one and the bound tighter than a simple random sample
#'   of the same size. With no positives (or zero variance) the effective n is the number tested.
#' * `"kish"`: Clopper-Pearson on the Kish effective sample size of the weights,
#'   `sum(w)^2 / sum(w^2)`.
#' * `"icc"`: Clopper-Pearson on the Kish effective n deflated by an assumed intra-cluster
#'   correlation, `n_kish / (1 + (m - 1) * icc)`, where `m` is the size-weighted mean PSU size
#'   `sum(m_i^2) / sum(m_i)`. One row for each value of `icc`.
#'
#' Rows with a missing outcome are left out of the design before anything is computed.
#'
#' @param design A `survey.design` object from [survey::svydesign()].
#' @param y `chr` The outcome column in the design's data: 0/1 or `TRUE`/`FALSE`.
#' @param method `chr` One or more of `"korn_graubard"`, `"kish"` and `"icc"`. Default all three
#'   when `icc` is given, otherwise the first two.
#' @param icc `num` Assumed intra-cluster correlations for `method = "icc"`, each between 0 and 1.
#' @inheritParams eri_prev_ci
#' @returns A tibble with one row per method (and per `icc`): `method`, `icc`, `p` (the weighted
#'   prevalence), `n` (tested), `n_eff`, `lower`, `upper`, `conf` and `sided`. Proportions, not
#'   percentages.
#' @examples
#' \dontrun{
#' des <- survey::svydesign(ids = ~cluster, weights = ~w, data = children)
#' eri_prev_bounds(des, "positive", icc = c(0.05, 0.15))
#' }
#' @export
eri_prev_bounds <- function(design, y, method = NULL, icc = NULL, conf = 0.95, sided = c("one", "two")) {
  if (!requireNamespace("survey", quietly = TRUE)) {
    cli::cli_abort("Package {.pkg survey} must be installed to use {.fn eri_prev_bounds}.")
  }
  sided <- match.arg(sided)
  .eri_prev_check_conf(conf)
  if (!inherits(design, "survey.design")) cli::cli_abort("{.arg design} must be a survey design from {.fn survey::svydesign}.")
  if (!is.character(y) || length(y) != 1L || !y %in% names(design$variables)) {
    cli::cli_abort("{.arg y} must name one column of the design's data.")
  }
  all_methods <- c("korn_graubard", "kish", "icc")
  method <- method %||% (if (is.null(icc)) all_methods[1:2] else all_methods)
  bad <- setdiff(method, all_methods)
  if (length(bad)) cli::cli_abort("Unknown {.arg method} {.val {bad}}; use {.val {all_methods}}.")
  if ("icc" %in% method && (is.null(icc) || !is.numeric(icc) || anyNA(icc) || any(icc < 0 | icc > 1))) {
    cli::cli_abort("{.arg method} {.val icc} needs {.arg icc}: one or more values between 0 and 1.")
  }

  v <- design$variables[[y]]
  if (is.logical(v)) v <- as.integer(v)
  if (!is.numeric(v) || any(!v %in% c(0, 1, NA))) cli::cli_abort("{.field {y}} must be 0/1 or TRUE/FALSE.")
  # Drop missing outcomes through the design's own subsetting, which keeps calibrated and
  # post-stratified designs valid (it may keep the rows with zero weight), then count only rows in use.
  design$variables$.eri_y <- as.numeric(v)
  design <- design[!is.na(v), ]
  w_all <- stats::weights(design)
  in_use <- w_all != 0 & !is.na(design$variables$.eri_y)
  n <- sum(in_use)
  if (n == 0L) cli::cli_abort("{.field {y}} has no non-missing values.")

  est <- survey::svymean(~.eri_y, design, na.rm = TRUE)
  p <- unname(stats::coef(est))
  w <- w_all[in_use]
  kish <- sum(w)^2 / sum(w^2)
  a <- if (sided == "two") (1 - conf) / 2 else 1 - conf

  rows <- list()
  if ("korn_graubard" %in% method) {
    var_p <- unname(stats::vcov(est))[1]
    df <- survey::degf(design)
    if (!is.finite(df) || df < 1) {
      cli::cli_abort("Korn-Graubard needs a design with at least two PSUs in a stratum (design degrees of freedom {df}). Use {.code method = \"kish\"} instead.")
    }
    # Korn & Graubard (1998): scale the effective n by (t_{n-1} / t_{df})^2, at most 1 when df < n - 1.
    n_eff <- if (p > 0 && var_p > 0) {
      p * (1 - p) / var_p * (stats::qt(1 - a, n - 1) / stats::qt(1 - a, df))^2
    } else {
      n
    }
    rows[[length(rows) + 1L]] <- list(method = "korn_graubard", icc = NA_real_, n_eff = min(n_eff, n))
  }
  if ("kish" %in% method) rows[[length(rows) + 1L]] <- list(method = "kish", icc = NA_real_, n_eff = kish)
  if ("icc" %in% method) {
    # PSUs are nested in strata, so count rows per stratum x PSU: labels reused across strata are
    # different PSUs.
    psu <- design$cluster[[1]][in_use]
    if (!is.null(design$strata)) psu <- paste(design$strata[[1]][in_use], psu, sep = "\r")
    m <- as.numeric(table(psu))
    m_bar <- sum(m^2) / sum(m)
    for (r in icc) rows[[length(rows) + 1L]] <- list(method = "icc", icc = r, n_eff = kish / (1 + (m_bar - 1) * r))
  }
  out <- dplyr::bind_rows(lapply(rows, tibble::as_tibble))
  b <- .eri_prev_cp(p * out$n_eff, out$n_eff, conf, sided)
  tibble::tibble(method = out$method, icc = out$icc, p = p, n = n, n_eff = out$n_eff, lower = b$lower,
                 upper = b$upper, conf = conf, sided = sided)
}

.eri_prev_check_conf <- function(conf) {
  if (!is.numeric(conf) || length(conf) != 1L || is.na(conf) || conf <= 0 || conf >= 1) {
    cli::cli_abort("{.arg conf} must be one number between 0 and 1, such as 0.95.")
  }
}

# Clopper-Pearson by beta quantiles, which allow a fractional x and n.
.eri_prev_cp <- function(x, n, conf, sided) {
  a <- if (sided == "two") (1 - conf) / 2 else 1 - conf
  lower <- if (sided == "one") 0 * x else ifelse(x > 0, stats::qbeta(a, x, n - x + 1), 0)
  upper <- ifelse(x < n, stats::qbeta(1 - a, x + 1, n - x), 1)
  list(lower = lower, upper = upper)
}
