#### Tests for eri_lf_ag_final (ADR-0029 (c), #409) ####

test_that("retest_invalid follows the ODK form: the retest replaces an invalid first test", {
  first  <- c("0", "1", "88", "88", "88", "88", NA, NA, "", " 1 ")
  retest <- c(NA, NA, "0", "1", "88", NA, NA, "1", "", NA)
  out <- eri_lf_ag_final(first, retest)
  expect_s3_class(out, "factor")
  expect_equal(levels(out), c("positive", "negative", "invalid", "pending", "missing", "inconsistent"))
  expect_equal(as.character(out), c("negative", "positive", "negative", "positive", "invalid", "pending",
                                    "missing", "inconsistent", "missing", "positive"))
  # A retest after a valid first test is ignored, as finalqfat ignores it.
  expect_equal(as.character(eri_lf_ag_final(c("1", "0"), c("0", "1"))), c("positive", "negative"))
  # No retest column at all.
  expect_equal(as.character(eri_lf_ag_final(c("1", "88"))), c("positive", "pending"))
})

test_that("retest_invalid matches finalqfat = if(qfat1 = 88, qfat2, qfat1) on every complete pair", {
  for (q1 in c("0", "1", "88")) for (q2 in c("0", "1", "88")) {
    odk <- if (q1 == "88") q2 else q1
    want <- c("0" = "negative", "1" = "positive", "88" = "invalid")[[odk]]
    expect_equal(as.character(eri_lf_ag_final(q1, if (q1 == "88") q2 else NA)), want)
  }
})

test_that("confirm_positive needs a positive retest to call a positive", {
  out <- eri_lf_ag_final(c("Positive", "Positive", "Positive", "Positive", "Negative", "Invalid", NA),
                         c("Positive", "Negative", "Invalid", NA, "Positive", "Positive", "Negative"),
                         rule = "confirm_positive")
  expect_equal(as.character(out), c("positive", "negative", "invalid", "pending", "negative", "invalid",
                                    "inconsistent"))
})

test_that("both rule tables cover the 16 combinations once, with known finals", {
  for (r in c("retest_invalid", "confirm_positive")) {
    t <- eri_lf_ag_rules(r)
    expect_equal(nrow(t), 16L)
    expect_equal(anyDuplicated(paste(t$first, t$retest)), 0L)
    expect_true(all(t$final %in% c("positive", "negative", "invalid", "pending", "missing", "inconsistent")))
    # Nothing becomes positive without a positive test.
    expect_true(all(t$first[t$final == "positive"] == "positive" | t$retest[t$final == "positive"] == "positive"))
  }
})

test_that("a custom table and custom codes work, and bad ones are refused", {
  t <- eri_lf_ag_rules("retest_invalid")
  t$final[t$first == "invalid" & t$retest == "missing"] <- "invalid"
  expect_equal(as.character(eri_lf_ag_final("88", NA, rule = t)), "invalid")
  expect_error(eri_lf_ag_final("1", NA, rule = t[-1, ]), "16 combinations")
  t$final[1] <- "maybe"
  expect_error(eri_lf_ag_final("1", NA, rule = t), "maybe")
  expect_error(eri_lf_ag_final("1", NA, rule = "nope"), "should be one of")
  codes <- list(positive = "P", negative = "N", invalid = "X")
  expect_equal(as.character(eri_lf_ag_final(c("p", "n", "x"), c(NA, NA, "N"), codes = codes)),
               c("positive", "negative", "negative"))
  expect_error(eri_lf_ag_final("1", codes = list(positive = "1", negative = "1", invalid = "8")), "more than one")
})

test_that("unknown values and a length mismatch stop the recode", {
  expect_error(eri_lf_ag_final(c("1", "2", "2")), "not in")
  expect_error(eri_lf_ag_final(c("1", "0"), "1"), "same length")
})
