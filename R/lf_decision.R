#### WHO 2025 LF manual decision rules: TAS, EMS and the site rule (ADR-0029 (f), (q); #412, #423) ####
#
# Every threshold here comes from the manual: World Health Organization. Monitoring and epidemiological
# assessment of mass drug administration in the global programme to eliminate lymphatic filariasis: a
# manual for national elimination programmes, second edition. Geneva: WHO; 2025. ISBN 978-92-4-010595-9.
# None is re-derived. The binomial figures returned next to the TAS decision are labelled extras.

.eri_who_lf_ref <- "WHO 2025 LF manual (ISBN 978-92-4-010595-9)"

# WHO 2025 manual, Table 11 (printed p. 36): TAS sample size n and critical cut-off d by survey population
# N, for systematic and cluster designs. Each row applies from its N up to the next row's N ("for a
# population size between two adjacent Ns in the table, the lower N should be used"). Below 400 WHO tests
# everyone; below 1,000 cluster sampling is not recommended (NA). Cluster rows assume a design effect of
# 1.5 below N = 2,400 and 2.0 from it. The last row is printed "> 50 000" and the one before "49 999"; it
# is keyed here at 50,000, which matters only for N = 50,000 exactly (n differs by 8, d does not).
# Transcribed from the PDF and checked against it 2026-12-07.
.eri_who_table11 <- data.frame(
  N_from = c(400, 600, 800, 1000, 1200, 1400, 1600, 2000, 2400, 2800, 3200, 3600, 4000, 5000, 6000, 8000,
             10000, 14000, 18000, 24000, 30000, 40000, 50000),
  n_systematic = c(284, 365, 438, 506, 520, 530, 594, 606, 614, 678, 684, 688, 690, 696, 762, 766, 770, 774,
                   776, 778, 778, 842, 846),
  d_systematic = c(1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3),
  n_cluster = c(NA, NA, NA, 759, 780, 795, 891, 909, 1228, 1356, 1368, 1376, 1380, 1392, 1524, 1532, 1540,
                1548, 1552, 1556, 1556, 1684, 1692),
  d_cluster = c(NA, NA, NA, 1, 1, 3, 3, 3, 4, 4, 4, 4, 4, 4, 6, 6, 6, 6, 6, 6, 6, 6, 6)
)

#' WHO Table 11: TAS sample sizes and critical cut-offs
#'
#' The TAS decision table of the WHO 2025 LF manual (Table 11, printed p. 36): for each survey
#' population N, the sample size n and critical cut-off d for a systematic and a cluster design. A
#' row applies from its `N_from` up to the next row's. Below N = 400 WHO tests everyone, and below
#' N = 1,000 it does not recommend cluster sampling (`NA`).
#'
#' @returns A tibble with `N_from`, `n_systematic`, `d_systematic`, `n_cluster` and `d_cluster`.
#' @examples
#' eri_lf_tas_table11()
#' @export
eri_lf_tas_table11 <- function() tibble::as_tibble(.eri_who_table11)

#' TAS planning: sample size and critical cut-off for a survey population
#'
#' Returns WHO Table 11's n and d for a survey population N, which is what a TAS protocol quotes. It is
#' not the smallest binomial sample meeting the test's two conditions; that is returned as a labelled
#' extra. For large N they differ: for N > 50,000 Table 11 gives 846 / d = 3 (systematic) and
#' 1,692 / d = 6 (cluster), against a binomial minimum of 628 / 2 and 1,256 / 4.
#'
#' @param N `num` Survey population (children of the target ages in the evaluation unit). Vectorised.
#' @param design `chr` `"cluster"` (default) or `"systematic"`.
#' @returns A tibble with one row per `N`: `N`, `design`, `n` and `d` (Table 11), `table_N_from` (the
#'   row used), `design_effect`, `n_binomial_min` and `d_binomial_min` (the smallest binomial sample
#'   at 1% / 0.25% times the design effect, a labelled extra), `note` and `reference`.
#' @examples
#' eri_lf_tas_plan(c(1500, 7997, 60000))
#' @export
eri_lf_tas_plan <- function(N, design = c("cluster", "systematic")) {
  design <- match.arg(design)
  if (!is.numeric(N) || anyNA(N) || any(N <= 0)) cli::cli_abort("{.arg N} must be positive numbers.")
  t11 <- .eri_who_table11
  rows <- lapply(N, function(Ni) {
    i <- if (Ni >= 400) max(which(t11$N_from <= Ni)) else NA_integer_
    n <- if (is.na(i)) NA_real_ else t11[[paste0("n_", design)]][i]
    d <- if (is.na(i)) NA_real_ else t11[[paste0("d_", design)]][i]
    deff <- .eri_tas_deff(Ni, design)
    note <- if (Ni < 400) {
      "Below 400 WHO tests everyone (no sample)."
    } else if (is.na(n)) {
      "Below 1,000 WHO does not recommend cluster sampling; use a systematic design."
    } else {
      ""
    }
    tibble::tibble(N = Ni, design = design, n = n, d = d, table_N_from = if (is.na(i)) NA_real_ else t11$N_from[i],
                   design_effect = deff, n_binomial_min = 628 * deff, d_binomial_min = floor(2 * deff),
                   note = note, reference = paste0(.eri_who_lf_ref, ", Table 11 (p. 36) and Box 2 (p. 37)"))
  })
  dplyr::bind_rows(rows)
}

#' TAS decision under the WHO 2025 LF manual
#'
#' Applies the TAS rule (WHO 2025 manual, chapter 7, Box 2): an evaluation unit passes when the number
#' of positives is at or below the critical cut-off d. The test is antigen for *W. bancrofti* and
#' antibody for *Brugia*; the threshold is below 1% for both.
#'
#' The cut-off comes from Table 11 for the survey population N. When fewer were tested than the
#' table's n, section 7.3.5 applies: the row whose n is closest to, without exceeding, the number
#' tested. Read literally, for a large-N survey that falls short this can be a small-N row with a
#' laxer cut-off than the binomial test at the number tested gives. The function applies 7.3.5 as WHO
#' writes it, and then warns and sets `laxer_than_binomial` so the report can say why that row does or
#' does not apply. The binomial figures (equivalent n, cut-off, power at 0.25%, one-sided 95% upper
#' bound) are returned as labelled extras, never used for the decision.
#'
#' The decision has four states, shared with [eri_lf_site_decision()]: `"pass"`, `"fail"`,
#' `"pending"` (results still outstanding could change it) and `"undecidable"` (no valid result, or
#' fewer tested than any Table 11 row).
#'
#' @param tested `num` Valid results (people with a positive or negative final result). Vectorised
#'   with `positives`, `N` and `pending`, one value per evaluation unit.
#' @param positives `num` Positive results.
#' @param N `num` Survey population of the evaluation unit.
#' @param design `chr` `"cluster"` (default) or `"systematic"`.
#' @param test `chr` `"antigen"` (*W. bancrofti*, default) or `"antibody"` (*Brugia*).
#' @param pending `num` Results still outstanding (for example a retest not yet read). Default 0.
#' @param warn `lgl` Warn when a shortfall row is laxer than the binomial cut-off. Default `TRUE`.
#' @returns A tibble with one row per evaluation unit: `tested`, `positives`, `pending`, `N`, `design`,
#'   `test`, `n_target` and `d_target` (Table 11 for N), `shortfall`, `d` (the cut-off used),
#'   `d_row_n` (the Table 11 n of the row used), `decision`, `laxer_than_binomial`, the binomial extras
#'   `design_effect`, `n_equivalent`, `d_binomial`, `power_binomial` and `ucb_one_sided`, and
#'   `reference`.
#' @examples
#' eri_lf_tas_decision(tested = c(1700, 1600, 900), positives = c(2, 7, 1), N = c(60000, 60000, 60000))
#' @export
eri_lf_tas_decision <- function(tested, positives, N, design = c("cluster", "systematic"),
                                test = c("antigen", "antibody"), pending = 0, warn = TRUE) {
  design <- match.arg(design)
  test <- match.arg(test)
  len <- max(length(tested), length(positives), length(N), length(pending))
  args <- list(tested = tested, positives = positives, N = N, pending = pending)
  for (a in names(args)) {
    x <- args[[a]]
    if (!is.numeric(x) || anyNA(x) || any(x < 0) || !length(x) %in% c(1L, len)) {
      cli::cli_abort("{.arg {a}} must be non-negative numbers, one per evaluation unit.")
    }
  }
  tested <- rep_len(tested, len)
  positives <- rep_len(positives, len)
  N <- rep_len(N, len)
  pending <- rep_len(pending, len)
  if (any(positives > tested)) cli::cli_abort("{.arg positives} cannot exceed {.arg tested}.")

  t11 <- .eri_who_table11
  n_col <- t11[[paste0("n_", design)]]
  d_col <- t11[[paste0("d_", design)]]
  plan <- eri_lf_tas_plan(N, design)
  out <- lapply(seq_len(len), function(i) {
    n_target <- plan$n[i]
    d_target <- plan$d[i]
    shortfall <- !is.na(n_target) && tested[i] < n_target
    if (is.na(n_target)) {
      d <- NA_real_
      row_n <- NA_real_
    } else if (!shortfall) {
      d <- d_target
      row_n <- n_target
    } else {
      # 7.3.5: the row closest to, without exceeding, the number tested.
      ok <- which(!is.na(n_col) & n_col <= tested[i])
      j <- if (length(ok)) ok[which.max(n_col[ok])] else NA_integer_
      d <- if (is.na(j)) NA_real_ else d_col[j]
      row_n <- if (is.na(j)) NA_real_ else n_col[j]
    }
    deff <- .eri_tas_deff(N[i], design)
    # Equivalent simple-random-sample size: the number tested over the design effect, rounded down.
    n_eq <- floor(tested[i] / deff)
    d_srs <- .eri_tas_d(n_eq)
    d_bin <- if (d_srs < 0) -1 else floor(d_srs * deff)
    power <- if (d_srs < 0) 0 else stats::pbinom(d_srs, n_eq, 0.0025)
    x_eq <- positives[i] / deff
    ucb <- if (n_eq <= 0) NA_real_ else if (x_eq >= n_eq) 1 else stats::qbeta(0.95, x_eq + 1, n_eq - x_eq)
    decision <- if (tested[i] == 0 && pending[i] == 0) "undecidable" else
      eri_lf_site_decision(positives[i], cutoff = d, pending = pending[i], valid = tested[i])
    tibble::tibble(
      tested = tested[i], positives = positives[i], pending = pending[i], N = N[i], design = design, test = test,
      n_target = n_target, d_target = d_target, shortfall = shortfall, d = d, d_row_n = row_n,
      decision = decision, laxer_than_binomial = shortfall && !is.na(d) && d > d_bin,
      design_effect = deff, n_equivalent = n_eq, d_binomial = d_bin, power_binomial = power,
      ucb_one_sided = ucb,
      reference = paste0(.eri_who_lf_ref, ", chapter 7, Box 2 (p. 37), Table 11 (p. 36)",
                         if (shortfall) ", section 7.3.5 (shortfall)" else "")
    )
  })
  out <- dplyr::bind_rows(out)
  lax <- which(out$laxer_than_binomial)
  if (warn && length(lax)) {
    cli::cli_warn(c(
      "{length(lax)} evaluation unit{?s} fell short of Table 11 and section 7.3.5 gave a cut-off above the binomial one.",
      "i" = "Rows {lax}: cut-off {out$d[lax]} (Table 11 row n = {out$d_row_n[lax]}) against {out$d_binomial[lax]} at the number tested. Say in the report why that row does or does not apply."
    ))
  }
  out
}

#' Decide a site or evaluation unit, with pending and undecidable states
#'
#' The decision step shared by the WHO rules: pass when the positives are at or below the cut-off,
#' fail when they are above it. While results are outstanding the decision is `"pending"` unless the
#' outstanding results cannot change it: already above the cut-off is a fail, and still at or below it
#' if every outstanding result came back positive is a pass. With no valid result and nothing
#' outstanding it is `"undecidable"`, never a silent pass.
#'
#' @param positives `num` Positive results. Vectorised with the other arguments.
#' @param cutoff `num` Critical cut-off: the most positives that still pass. `NA` gives
#'   `"undecidable"`.
#' @param pending `num` Results still outstanding. Default 0.
#' @param valid `num` Valid results so far. Default `positives`, which is only right when every
#'   result is positive; give it.
#' @returns A character vector: `"pass"`, `"fail"`, `"pending"` or `"undecidable"`.
#' @examples
#' eri_lf_site_decision(positives = c(2, 2, 5, 0), cutoff = 4, pending = c(0, 3, 0, 0),
#'                      valid = c(1600, 1600, 1600, 0))
#' @export
eri_lf_site_decision <- function(positives, cutoff, pending = 0, valid = positives) {
  n <- max(length(positives), length(cutoff), length(pending), length(valid))
  positives <- rep_len(positives, n)
  cutoff <- rep_len(cutoff, n)
  pending <- rep_len(pending, n)
  valid <- rep_len(valid, n)
  if (anyNA(positives) || anyNA(pending) || anyNA(valid) || any(c(positives, pending, valid) < 0)) {
    cli::cli_abort("{.arg positives}, {.arg pending} and {.arg valid} must be non-negative numbers.")
  }
  out <- ifelse(is.na(cutoff) | (valid == 0 & pending == 0), "undecidable",
    ifelse(positives > cutoff, "fail",
      ifelse(positives + pending <= cutoff, "pass", "pending")))
  as.character(out)
}

#' EMS decision under the WHO 2025 LF manual
#'
#' Applies the EMS rule (WHO 2025 manual, section 6.3.5): a site passes if antigen (Ag) prevalence is
#' below 2% **or** microfilaria (Mf) prevalence is below 1%, among people aged 20 and older, on the
#' point estimates (weighted when `weight` is given, crude otherwise). The evaluation unit passes only
#' if every site passes.
#'
#' The Mf denominator is everyone with a valid Ag result. An Ag-negative person counts as
#' Mf-negative. An Ag-positive person with no Mf result counts as Mf-positive (6.3.5) once Mf testing
#' is finished (`mf_final = TRUE`); while it is not, they are pending, and so is any Ag result still
#' pending. A site is decided while results are outstanding only when no outcome of them could change
#' the decision.
#'
#' @param data One row per person.
#' @param site `chr` The site column.
#' @param ag `chr` The final antigen result column: `TRUE`/`FALSE`, 1/0, or the factor from
#'   [eri_lf_ag_final()] (`pending` counts as outstanding; `invalid`, `missing` and `inconsistent` are
#'   not tested).
#' @param mf `chr` The Mf result column: `TRUE`/`FALSE` or 1/0, `NA` when not done.
#' @param age `chr` or `NULL`. Age column; when given, only people aged `min_age` and older count.
#' @param weight `chr` or `NULL`. Weight column for weighted prevalences.
#' @param mf_final `lgl` `TRUE` (default) when Mf testing is finished, so Ag-positives with no Mf
#'   result count as Mf-positive; `FALSE` while it is still going on.
#' @param min_age `num` Default 20.
#' @returns A list with `sites` (one row per site: `site`, `n_ag`, `ag_pos`, `ag_pending`, `ag_prev`,
#'   `mf_pos`, `mf_pending`, `mf_prev`, `ag_pass`, `mf_pass`, `decision`) and `eu` (one row: `n_sites`,
#'   the count of each decision, `decision` and `reference`). Prevalences are proportions, computed
#'   with pending results left out; `ag_pass` and `mf_pass` are `NA` while pending results could change
#'   them.
#' @examples
#' people <- data.frame(site = rep(c("A", "B"), each = 300), age = 30,
#'                      ag = c(rep(1, 3), rep(0, 297), rep(1, 9), rep(0, 291)),
#'                      mf = c(rep(0, 3), rep(NA, 297), 1, 1, 1, 1, rep(0, 5), rep(NA, 291)))
#' eri_lf_ems_decision(people, site = "site", ag = "ag", mf = "mf", age = "age")
#' @export
eri_lf_ems_decision <- function(data, site, ag, mf, age = NULL, weight = NULL, mf_final = TRUE, min_age = 20) {
  if (!is.data.frame(data)) cli::cli_abort("{.arg data} must be a data frame.")
  cols <- c(site, ag, mf, age, weight)
  miss <- setdiff(cols, names(data))
  if (length(miss)) cli::cli_abort("Column{?s} {.field {miss}} not found in {.arg data}.")
  d <- data
  if (!is.null(age)) {
    a <- suppressWarnings(as.numeric(as.character(d[[age]])))
    d <- d[!is.na(a) & a >= min_age, , drop = FALSE]
  }
  ag_state <- .eri_ems_ag_state(d[[ag]])
  mf_v <- .eri_ems_flag(d[[mf]], "mf")
  w <- if (is.null(weight)) rep(1, nrow(d)) else as.numeric(d[[weight]])
  if (anyNA(w) || any(w < 0)) cli::cli_abort("{.field {weight}} must be non-negative numbers.")

  sites <- dplyr::bind_rows(lapply(split(seq_len(nrow(d)), as.character(d[[site]])), function(ix) {
    s <- ag_state[ix]; m <- mf_v[ix]; wi <- w[ix]
    valid <- s %in% c("positive", "negative")
    agp <- s == "positive"
    ag_pend <- s == "pending"
    # Mf: denominator everyone with a valid Ag result; Ag-negative = Mf-negative.
    mf_pos <- valid & agp & m %in% TRUE
    mf_unknown <- valid & agp & is.na(m)
    if (mf_final) mf_pos <- mf_pos | mf_unknown
    mf_pend <- if (mf_final) rep(FALSE, length(ix)) else mf_unknown
    prev <- function(pos, den) if (sum(wi[den]) > 0) sum(wi[pos & den]) / sum(wi[den]) else NA_real_
    # Best and worst cases over pending results (pending Ag added to the denominator either way).
    den_all <- valid | ag_pend
    ag_lo <- prev(agp & valid, den_all)
    ag_hi <- prev((agp & valid) | ag_pend, den_all)
    mf_lo <- prev(mf_pos, den_all)
    mf_hi <- prev(mf_pos | mf_pend | ag_pend, den_all)
    ag_pass <- .eri_three_way(ag_hi < 0.02, ag_lo < 0.02)
    mf_pass <- .eri_three_way(mf_hi < 0.01, mf_lo < 0.01)
    decision <- if (!any(den_all)) "undecidable" else if (isTRUE(ag_pass) || isTRUE(mf_pass)) "pass" else
      if (isFALSE(ag_pass) && isFALSE(mf_pass)) "fail" else "pending"
    tibble::tibble(
      n_ag = sum(valid), ag_pos = sum(agp & valid), ag_pending = sum(ag_pend), ag_prev = prev(agp & valid, valid),
      mf_pos = sum(mf_pos), mf_pending = sum(mf_pend), mf_prev = prev(mf_pos, valid),
      ag_pass = ag_pass, mf_pass = mf_pass, decision = decision
    )
  }), .id = "site")

  counts <- table(factor(sites$decision, levels = c("pass", "fail", "pending", "undecidable")))
  eu_decision <- if (!nrow(sites)) "undecidable" else if (counts[["fail"]] > 0) "fail" else
    if (counts[["undecidable"]] > 0) "undecidable" else if (counts[["pending"]] > 0) "pending" else "pass"
  eu <- tibble::tibble(n_sites = nrow(sites), sites_pass = counts[["pass"]], sites_fail = counts[["fail"]],
                       sites_pending = counts[["pending"]], sites_undecidable = counts[["undecidable"]],
                       decision = eu_decision,
                       reference = paste0(.eri_who_lf_ref, ", section 6.3.5 (Fig. 5)"))
  list(sites = sites, eu = eu)
}

# TRUE when it holds even in the worst case, FALSE when it fails even in the best case, NA otherwise.
.eri_three_way <- function(worst_ok, best_ok) {
  if (is.na(best_ok)) return(NA)
  if (isTRUE(worst_ok)) TRUE else if (!best_ok) FALSE else NA
}

.eri_ems_ag_state <- function(x) {
  if (is.factor(x) && all(levels(x) %in% .eri_ag_finals)) return(as.character(x))
  v <- .eri_ems_flag(x, "ag")
  ifelse(is.na(v), "missing", ifelse(v, "positive", "negative"))
}

.eri_ems_flag <- function(x, what) {
  if (is.logical(x)) return(x)
  v <- trimws(as.character(x))
  out <- ifelse(v %in% c("1", "TRUE", "true"), TRUE, ifelse(v %in% c("0", "FALSE", "false"), FALSE, NA))
  bad <- !is.na(x) & nzchar(v) & is.na(out)
  if (any(bad)) cli::cli_abort("The {what} column has value{?s} {.val {unique(v[bad])}}; use TRUE/FALSE or 1/0.")
  out
}

# Design effect WHO applies to cluster samples: 2.0, or 1.5 when the survey population is under 2,400.
.eri_tas_deff <- function(N, design) if (design == "systematic") 1 else if (N < 2400) 1.5 else 2

# Largest cut-off d with P(X <= d | 1%) <= 5% at simple-random-sample size n; -1 if none.
.eri_tas_d <- function(n) {
  if (n < 1) return(-1)
  max(c(-1, which(stats::pbinom(0:n, n, 0.01) <= 0.05) - 1))
}
