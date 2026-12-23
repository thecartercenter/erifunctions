#### Tests for the WHO 2025 LF decision rules (ADR-0029 (f), (q); #412, #423) ####

test_that("Table 11 rows are WHO's, with cluster = 2 x systematic from N = 2,400", {
  t <- eri_lf_tas_table11()
  expect_equal(nrow(t), 23L)
  expect_equal(t$N_from[c(1, 9, 23)], c(400, 2400, 50000))
  expect_equal(t$n_systematic, c(284, 365, 438, 506, 520, 530, 594, 606, 614, 678, 684, 688, 690, 696, 762,
                                 766, 770, 774, 776, 778, 778, 842, 846))
  expect_equal(t$d_systematic, c(1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3))
  expect_equal(t$n_cluster, c(NA, NA, NA, 759, 780, 795, 891, 909, 1228, 1356, 1368, 1376, 1380, 1392, 1524,
                              1532, 1540, 1548, 1552, 1556, 1556, 1684, 1692))
  expect_equal(t$d_cluster, c(NA, NA, NA, 1, 1, 3, 3, 3, 4, 4, 4, 4, 4, 4, 6, 6, 6, 6, 6, 6, 6, 6, 6))
  big <- t[t$N_from >= 2400, ]
  expect_equal(big$n_cluster, 2 * big$n_systematic)
  expect_equal(big$d_cluster, 2 * big$d_systematic)
  # every systematic row from N = 50,000 meets both binomial conditions
  last <- t[t$N_from >= 50000, ]
  expect_lte(pbinom(last$d_systematic, last$n_systematic, 0.01), 0.05)
  expect_gte(pbinom(last$d_systematic, last$n_systematic, 0.0025), 0.75)
})

test_that("planning returns the Table 11 row, lower N in between, with the binomial minimum as an extra", {
  p <- eri_lf_tas_plan(c(60000, 45000, 7000, 2400, 1500, 500, 300))
  expect_equal(p$n, c(1692, 1684, 1524, 1228, 795, NA, NA))
  expect_equal(p$d, c(6, 6, 6, 4, 3, NA, NA))
  expect_equal(p$design_effect, c(2, 2, 2, 2, 1.5, 1.5, 1.5))
  expect_equal(p$n_binomial_min[1], 1256)
  expect_equal(p$d_binomial_min[1], 4)
  expect_match(p$note[6], "cluster sampling")
  expect_match(p$note[7], "tests everyone")
  s <- eri_lf_tas_plan(60000, "systematic")
  expect_equal(c(s$n, s$d, s$n_binomial_min, s$d_binomial_min), c(846, 3, 628, 2))
  expect_match(s$reference, "Table 11")
  # 628 / 2 is the smallest binomial n meeting both conditions
  pw <- function(n) { d <- .eri_tas_d(n); if (d < 0) 0 else pbinom(d, n, 0.0025) }
  expect_gte(pw(628), 0.75)
  expect_true(all(vapply(500:627, pw, numeric(1)) < 0.75))
  expect_equal(.eri_tas_d(628), 2)
})

test_that("TAS decision at or above target uses the Table 11 cut-off", {
  r <- eri_lf_tas_decision(tested = c(1700, 1700, 1700), positives = c(6, 7, 0), N = 60000)
  expect_equal(r$decision, c("pass", "fail", "pass"))
  expect_true(all(r$d == 6))
  expect_false(any(r$shortfall))
  expect_match(r$reference[1], "Box 2")
})

test_that("Miragoane PVS v4: section 7.3.5 picks the 909 row (d = 3), flagged against the binomial d = 0", {
  expect_warning(r <- eri_lf_tas_decision(tested = 933, positives = 2, N = 79028), "above the binomial")
  expect_equal(c(r$n_target, r$d_target), c(1692, 6))
  expect_true(r$shortfall)
  expect_equal(c(r$d_row_n, r$d), c(909, 3))
  expect_equal(r$decision, "pass")
  expect_true(r$laxer_than_binomial)
  # binomial extras as published in the final report v4 (R/11 who table)
  expect_equal(r$n_equivalent, 466)
  expect_equal(r$d_binomial, 0)
  expect_equal(100 * r$power_binomial, 31.1467997857, tolerance = 1e-10)
  expect_equal(100 * r$ucb_one_sided, 1.01391649546, tolerance = 1e-10)
  expect_match(r$reference, "7.3.5")
  expect_no_warning(eri_lf_tas_decision(933, 2, 79028, warn = FALSE))
})

test_that("pending results and undecidable units", {
  r <- suppressWarnings(eri_lf_tas_decision(tested = c(1700, 1700, 1700, 0, 500), positives = c(5, 7, 2, 0, 0),
                                            N = 60000, pending = c(3, 0, 2, 0, 0)))
  expect_equal(r$decision, c("pending", "fail", "pass", "undecidable", "undecidable"))
  expect_error(eri_lf_tas_decision(10, 11, 60000), "cannot exceed")
  expect_error(eri_lf_tas_decision(c(1, 2), 0, c(1, 2, 3)), "one per evaluation unit")
  expect_equal(eri_lf_tas_decision(1700, 0, 60000, test = "antibody")$test, "antibody")
})

test_that("eri_lf_site_decision has four states and never passes silently", {
  expect_equal(eri_lf_site_decision(c(2, 2, 5, 0, 1), cutoff = c(4, 4, 4, 4, NA), pending = c(0, 3, 0, 0, 0),
                                    valid = c(100, 100, 100, 0, 100)),
               c("pass", "pending", "fail", "undecidable", "undecidable"))
  expect_equal(eri_lf_site_decision(5, 4, pending = 10, valid = 100), "fail")
  expect_equal(eri_lf_site_decision(1, 4, pending = 3, valid = 100), "pass")
  expect_error(eri_lf_site_decision(-1, 4), "non-negative")
})

.people <- function() {
  data.frame(
    site = rep(c("A", "B", "C"), each = 300), age = c(rep(30, 299), 10, rep(30, 600)),
    ag = c(rep(1, 3), rep(0, 297), rep(1, 9), rep(0, 291), rep(1, 9), rep(0, 291)),
    mf = c(rep(0, 3), rep(NA, 297), 1, 1, 1, 1, 0, 0, 0, 0, 0, rep(NA, 291), rep(0, 8), NA, rep(NA, 291)))
}

test_that("EMS: Ag < 2% or Mf < 1% per site; Ag-positive with no Mf counts as Mf-positive; EU needs every site", {
  r <- eri_lf_ems_decision(.people(), site = "site", ag = "ag", mf = "mf", age = "age")
  s <- r$sites
  expect_equal(s$site, c("A", "B", "C"))
  expect_equal(s$n_ag, c(299, 300, 300))     # one child under 20 left out of A
  expect_equal(s$ag_pos, c(3, 9, 9))
  expect_equal(s$decision, c("pass", "fail", "pass"))   # A by Ag; B: Ag 3%, Mf 4/300; C: Mf 1/300 < 1%
  expect_equal(s$mf_pos, c(0, 4, 1))           # C's Ag-positive with no Mf counts as Mf-positive
  expect_equal(r$eu$decision, "fail")
  expect_equal(r$eu$sites_fail, 1L)
  expect_match(r$eu$reference, "6.3.5")
})

test_that("EMS: Mf still being tested makes a site pending until it cannot change", {
  p <- .people()
  r <- eri_lf_ems_decision(p, "site", "ag", "mf", age = "age", mf_final = FALSE)
  expect_equal(r$sites$decision, c("pass", "fail", "pass"))
  p$mf[p$site == "C"][1:8] <- NA     # C: 9 Ag-positives, Mf pending for all
  r2 <- eri_lf_ems_decision(p, "site", "ag", "mf", age = "age", mf_final = FALSE)
  expect_equal(r2$sites$decision[3], "pending")
  expect_equal(r2$sites$mf_pending[3], 9L)
  expect_equal(r2$eu$decision, "fail")
  r3 <- eri_lf_ems_decision(p[p$site != "B", ], "site", "ag", "mf", age = "age", mf_final = FALSE)
  expect_equal(r3$eu$decision, "pending")
})

test_that("EMS takes the eri_lf_ag_final factor, weights, and refuses bad values", {
  p <- .people()[1:300, ]
  p$ag_f <- eri_lf_ag_final(ifelse(p$ag == 1, "1", "0"))
  p$ag_f[4:10] <- "pending"
  r <- eri_lf_ems_decision(p, "site", "ag_f", "mf", age = "age")
  expect_equal(r$sites$ag_pending, 7L)
  expect_equal(r$sites$decision, "pending")    # 3 + 7 pending of 299 could reach 3.3%, Mf could too
  p$w <- 1
  expect_equal(eri_lf_ems_decision(p, "site", "ag", "mf", weight = "w")$sites$ag_prev, 3 / 300)
  p$mf[1] <- "maybe"
  expect_error(eri_lf_ems_decision(p, "site", "ag", "mf"), "maybe")
  expect_error(eri_lf_ems_decision(p, "site", "nope", "mf"), "not found")
})
