#### Tests for eri_prev_ci and eri_prev_bounds (ADR-0029 (g), #413) ####

test_that("eri_prev_ci equals binom.test, one- and two-sided", {
  two <- eri_prev_ci(3, 200, sided = "two")
  expect_equal(c(two$lower, two$upper), binom.test(3, 200)$conf.int[1:2])
  one <- eri_prev_ci(3, 200)
  expect_equal(one$upper, binom.test(3, 200, alternative = "less")$conf.int[2])
  expect_equal(one$lower, 0)
  # zero positives: one-sided bound 1 - alpha^(1/n); all positive: upper 1
  expect_equal(eri_prev_ci(0, 300)$upper, 1 - 0.05^(1 / 300))
  expect_equal(eri_prev_ci(5, 5, sided = "two")$upper, 1)
  # vectorised, fractional n allowed, the bound widens as n shrinks
  v <- eri_prev_ci(c(1, 2), c(380.5, 914))
  expect_equal(nrow(v), 2L)
  expect_gt(v$upper[1], v$upper[2])
  expect_equal(eri_prev_ci(1, 100, conf = 0.9, sided = "two")$upper, binom.test(1, 100, conf.level = 0.9)$conf.int[2])
})

test_that("eri_prev_ci refuses bad input", {
  expect_error(eri_prev_ci(5, 4), "between 0")
  expect_error(eri_prev_ci(1, 0), "above 0")
  expect_error(eri_prev_ci(NA, 10), "no missing")
  expect_error(eri_prev_ci(1, 10, conf = 95), "between 0 and 1")
})

test_that("bounds reproduce the Miragoane PVS v4 published figures", {
  # Primary analysis (final report v4, 2026-12-21): 933 tested, 2 positive, weighted prevalence
  # 0.182086541546318%, Kish n 385.787298064166, size-weighted mean PSU size 15.6345123258307.
  p <- 0.00182086541546318
  kish <- 385.787298064166
  mbar <- 15.6345123258307
  expect_equal(100 * eri_prev_ci(2, 933, sided = "two")$upper, 0.772185128502811, tolerance = 1e-12)
  expect_equal(100 * eri_prev_ci(p * kish, kish, sided = "two")$upper, 1.30052460041669, tolerance = 1e-12)
  icc <- function(r) kish / (1 + (mbar - 1) * r)
  expect_equal(100 * eri_prev_ci(p * icc(0.05), icc(0.05), sided = "two")$upper, 2.00001551431352, tolerance = 1e-12)
  expect_equal(100 * eri_prev_ci(p * icc(0.33), icc(0.33), sided = "two")$upper, 5.78165681875971, tolerance = 1e-12)
  # Korn-Graubard with the effective n capped at the 933 tested
  kg <- eri_prev_ci(p * 933, 933, sided = "two")
  expect_equal(100 * kg$lower, 0.0167124991078496, tolerance = 1e-12)
  expect_equal(100 * kg$upper, 0.720611170557572, tolerance = 1e-12)
})

.des <- function(y, psu = rep(1:100, each = 5), w = 1) {
  survey::svydesign(ids = ~psu, weights = ~w, data = data.frame(y = y, psu = psu, w = w))
}

test_that("eri_prev_bounds caps the Korn-Graubard effective n and matches Kish and ICC formulas", {
  skip_if_not_installed("survey")
  y <- c(rep(1, 2), rep(0, 498))
  b <- eri_prev_bounds(.des(y), "y", icc = c(0, 0.1), sided = "two")
  expect_equal(b$method, c("korn_graubard", "kish", "icc", "icc"))
  expect_equal(unique(b$p), 2 / 500)
  expect_true(all(b$n == 500))
  expect_lte(b$n_eff[1], 500)
  # equal weights: Kish n = n, and the bound is the plain exact one
  expect_equal(b$n_eff[2], 500)
  expect_equal(b$upper[2], binom.test(2, 500)$conf.int[2])
  # icc = 0 is the Kish row; icc = 0.1 with PSUs of 5 deflates by 1.4
  expect_equal(b$n_eff[3], 500)
  expect_equal(b$n_eff[4], 500 / 1.4)
  expect_true(all(b$lower <= b$p & b$p <= b$upper))
  # no positives: effective n = n and lower bound 0
  b0 <- eri_prev_bounds(.des(rep(0, 500)), "y", method = "korn_graubard", sided = "two")
  expect_equal(b0$n_eff, 500)
  expect_equal(b0$lower, 0)
})

test_that("eri_prev_bounds drops missing outcomes, takes logicals, and refuses bad input", {
  skip_if_not_installed("survey")
  y <- c(TRUE, FALSE, NA, rep(FALSE, 97))
  b <- eri_prev_bounds(.des(y, psu = rep(1:20, each = 5)), "y", method = "kish")
  expect_equal(b$n, 99L)
  expect_equal(b$p, 1 / 99)
  expect_equal(b$upper, binom.test(1, 99, alternative = "less")$conf.int[2])
  d <- .des(rep(0:1, 50), psu = rep(1:20, each = 5))
  expect_error(eri_prev_bounds(d, "nope"), "must name one column")
  expect_error(eri_prev_bounds(d, "y", method = "icc"), "needs")
  expect_error(eri_prev_bounds(d, "y", method = "wald"), "Unknown")
  expect_error(eri_prev_bounds(data.frame(y = 1), "y"), "survey design")
  d2 <- .des(rep(c(0, 2), 50), psu = rep(1:20, each = 5))
  expect_error(eri_prev_bounds(d2, "y"), "0/1")
})

test_that("the Korn-Graubard effective n uses (t_{n-1} / t_df)^2 and matches svyciprop below the cap", {
  skip_if_not_installed("survey")
  set.seed(3)
  # 30 PSUs of 20, positives clustered so the design effect is well above 1 and the cap does not bind.
  y <- unlist(lapply(1:30, function(i) rbinom(20, 1, if (i <= 5) 0.3 else 0.02)))
  des <- .des(y, psu = rep(1:30, each = 20))
  b <- eri_prev_bounds(des, "y", method = "korn_graubard", sided = "two")
  m <- survey::svymean(~y, des)
  p <- unname(coef(m)); v <- unname(vcov(m))[1]
  want <- p * (1 - p) / v * (qt(0.975, 599) / qt(0.975, 29))^2
  expect_lt(b$n_eff, 600)
  expect_equal(b$n_eff, want)
  ci <- survey::svyciprop(~y, des, method = "beta")
  expect_equal(c(b$lower, b$upper), unname(attr(ci, "ci")), tolerance = 1e-6)
})

test_that("one PSU is refused for Korn-Graubard, and post-stratified designs drop missing outcomes", {
  skip_if_not_installed("survey")
  one <- survey::svydesign(ids = ~1, weights = ~w, data = data.frame(y = c(1, 0, 0), w = 1)[, c("y", "w")],
                           strata = NULL)
  expect_no_error(eri_prev_bounds(one, "y", method = "kish"))
  d2 <- survey::svydesign(ids = ~psu, weights = ~w, data = data.frame(y = c(1, 0, 0, 0), psu = c(1, 1, 2, 2), w = 1))
  d1 <- subset(d2, psu == 1)
  expect_error(eri_prev_bounds(d1, "y", method = "korn_graubard"), "at least two PSUs")
  dat <- data.frame(y = c(1, NA, 0, 0, 0, 1, 0, NA, 0, 0), psu = rep(1:5, each = 2), w = 1,
                    g = rep(c("a", "b"), 5))
  des <- survey::postStratify(survey::svydesign(ids = ~psu, weights = ~w, data = dat), ~g,
                              data.frame(g = c("a", "b"), Freq = c(50, 50)))
  b <- eri_prev_bounds(des, "y", method = "kish")
  expect_equal(b$n, 8L)
})

test_that("ICC cluster sizes count PSU labels reused in different strata as different PSUs", {
  skip_if_not_installed("survey")
  dat <- data.frame(y = rep(c(1, 0, 0, 0, 0), 8), st = rep(1:2, each = 20), psu = rep(rep(1:4, each = 5), 2), w = 1)
  des <- survey::svydesign(ids = ~psu, strata = ~st, weights = ~w, data = dat, nest = TRUE)
  b <- eri_prev_bounds(des, "y", method = "icc", icc = 0.1)
  expect_equal(b$n_eff, 40 / (1 + 4 * 0.1))   # 8 PSUs of 5, not 4 of 10
})
