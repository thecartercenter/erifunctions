#### Tests for eri_link_by_barcode (ADR-0029 (d), #410) ####

.enr <- function() data.frame(bc = c("FTS001", "FTS002", "FTS003", "FTS003", "FTS004", NA, ""),
                              age = c(7, 8, 6, 9, 10, 11, 12), team = c("1", "1", "2", "2", "3", "1", "1"),
                              stringsAsFactors = FALSE)
.res <- function() data.frame(barcode = c("fts 001", " FTS002 ", "FTS003", "FTS009", "FTS005", "FTS005", NA),
                              result = c("0", "1", "0", "0", "1", "0", "0"), team = c("1", "1", "2", "4", "5", "5", "1"),
                              stringsAsFactors = FALSE)

test_that("barcodes link after normalising case and spaces; orphans and conflicts are kept", {
  lk <- eri_link_by_barcode(.res(), .enr(), by = c(barcode = "bc"))
  expect_s3_class(lk, "eri_barcode_link")
  expect_equal(lk$linked$link_barcode, c("FTS001", "FTS002"))
  expect_equal(lk$linked$age, c(7, 8))
  expect_equal(lk$linked$result, c("0", "1"))
  # team is in both tables and not a join column: suffixed
  expect_true(all(c("team.results", "team.enrolment") %in% names(lk$linked)))
  expect_equal(lk$results_orphans$barcode, c("FTS009", NA))
  expect_equal(lk$enrolment_orphans$bc, c("FTS004", NA, ""))
  expect_equal(lk$conflicts$link_barcode, c("FTS003", "FTS005"))
  expect_equal(lk$conflicts$n_results, c(1L, 2L))
  expect_equal(lk$conflicts$n_enrolment, c(2L, 0L))
  expect_equal(nrow(lk$results_conflicts), 3L)
  expect_equal(nrow(lk$enrolment_conflicts), 2L)
  # every row is accounted for exactly once
  expect_equal(nrow(lk$linked) + nrow(lk$results_orphans) + nrow(lk$results_conflicts), nrow(.res()))
  expect_equal(nrow(lk$linked) + nrow(lk$enrolment_orphans) + nrow(lk$enrolment_conflicts), nrow(.enr()))
  expect_message(print(lk), "2 results linked")
})

test_that("a team column narrows the link and separates a barcode reused across teams", {
  enr <- .enr()
  enr$team[4] <- "9"           # FTS003 now on teams 2 and 9: no conflict within a team
  lk <- eri_link_by_barcode(.res(), enr, by = c(barcode = "bc", "team"))
  expect_equal(lk$linked$link_barcode, c("FTS001", "FTS002", "FTS003"))
  expect_equal(lk$linked$age, c(7, 8, 6))
  expect_equal(lk$conflicts$link_barcode, "FTS005")
  expect_equal(lk$conflicts$team, "5")
  expect_false("team.results" %in% names(lk$linked))
})

test_that("same-named columns, an empty result and bad arguments", {
  r <- data.frame(bc = "A1", x = 1)
  e <- data.frame(bc = "a1", x = 2)
  lk <- eri_link_by_barcode(r, e, by = "bc")
  expect_equal(lk$linked$x.results, 1)
  expect_equal(lk$linked$x.enrolment, 2)
  none <- eri_link_by_barcode(r[0, ], e, by = "bc")
  expect_equal(nrow(none$linked), 0L)
  expect_equal(nrow(none$enrolment_orphans), 1L)
  expect_error(eri_link_by_barcode(r, e, by = "nope"), "both tables")
  expect_error(eri_link_by_barcode(r, e, by = "bc", suffix = c("a", "a")), "two different")
  r$link_barcode <- "x"
  expect_error(eri_link_by_barcode(r, e, by = "bc"), "already has")
})
