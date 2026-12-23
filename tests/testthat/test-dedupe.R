#### Tests for eri_dedupe and the shared-id split (ADR-0029 (e), #411, #432) ####

.forms <- function() {
  data.frame(id = c("A1", "B2", "A1", "C3", "A1", NA, NA, "B2"),
             recordtype = c("1", "3", "3", "3", "1", "3", "3", "1"),
             sub = as.Date("2026-11-01") + c(0, 1, 2, 3, 4, 5, 6, 7),
             stringsAsFactors = FALSE)
}

test_that("eri_dedupe keeps the first by the ordering and returns the dropped rows with a reason", {
  d <- eri_dedupe(.forms(), "id", dplyr::desc(recordtype == "3"), dplyr::desc(sub))
  expect_s3_class(d, "eri_dedupe")
  # A1: the finalised form (row 3) wins over two later drafts; B2: the finalised one (row 2).
  expect_equal(d$kept$sub, as.Date("2026-11-01") + c(1, 2, 3, 5, 6))
  expect_equal(d$kept$id, c("B2", "A1", "C3", NA, NA))
  expect_equal(d$kept$dup_n, c(2L, 3L, 1L, 1L, 1L))
  expect_equal(nrow(d$dropped), 3L)
  expect_equal(d$dropped$sub, as.Date("2026-11-01") + c(0, 4, 7))
  expect_match(d$dropped$dedupe_reason[1], "duplicate id; kept the first by dplyr::desc(recordtype == \"3\"), dplyr::desc(sub)", fixed = TRUE)
  expect_equal(nrow(d$kept) + nrow(d$dropped), nrow(.forms()))
  expect_equal(d$n_missing_key, 2L)
  expect_message(print(d), "dropped 3")
})

test_that("with no ordering the first row in data order is kept; several keys work", {
  d <- eri_dedupe(.forms(), "id")
  expect_equal(d$kept$sub[d$kept$id %in% "A1"], as.Date("2026-11-01"))
  expect_match(d$dropped$dedupe_reason[1], "kept the first row")
  d2 <- eri_dedupe(.forms(), c("id", "recordtype"))
  expect_equal(nrow(d2$dropped), 1L)   # only A1 + "1" repeats
  expect_equal(d2$dropped$sub, as.Date("2026-11-05"))
  expect_match(d2$dropped$dedupe_reason, "duplicate id \\+ recordtype")
})

test_that("eri_dedupe refuses bad input", {
  expect_error(eri_dedupe(.forms(), "nope"), "not found: nope")
  expect_error(eri_dedupe(1:3, "id"), "data frame")
  f <- .forms()
  f$dup_n <- 1
  expect_error(eri_dedupe(f, "id"), "already has")
})

test_that("shared ids are split by normalised name and resubmissions stay duplicates", {
  ids   <- c("K-01", "K-01", "K-01", "K-02", "K-02", "K-03", "K-03", NA)
  nms   <- c("Opio John-Paul", "JOHN PAUL OPIO", "Akello Grace", "Okot Peter", NA, "Ábalo Ana", "abalo ana", "X")
  split <- suppressMessages(eri_link_split_shared_ids(ids, nms))
  expect_equal(as.vector(split), "K-01")
  key <- eri_link_key(ids, nms, split)
  expect_equal(key, c("K-01|john-opio-paul", "K-01|john-opio-paul", "K-01|akello-grace", "K-02", "K-02",
                      "K-03", "K-03", NA))
  # Non-Latin scripts and apostrophes
  expect_false(is.na(.eri_name_key("\u12a0\u1260\u1260")))
  expect_equal(.eri_name_key(c("O'Brien Sean", "obrien sean")), c("obrien-sean", "obrien-sean"))
  am <- suppressMessages(eri_link_split_shared_ids(c("E-01", "E-01"), c("\u12a0\u1260\u1260", "\u1218\u1235\u1348\u1295")))
  expect_equal(as.vector(am), "E-01")
  # Deduplicating on the key keeps both people of K-01 and drops the resubmission.
  d <- eri_dedupe(data.frame(key = key, name = nms), "key")
  expect_equal(sum(grepl("^K-01", d$kept$key)), 2L)
  expect_equal(as.vector(eri_link_split_shared_ids(character(), character())), character())
  expect_error(eri_link_key("a", c("x", "y")), "same length")
})

test_that("a result links to the enrolled person with the same name on a shared id", {
  enr <- data.frame(id = c("K-01", "K-01"), name = c("Opio John", "Akello Grace"))
  res <- data.frame(id = c("K-01", "K-01"), name = c("grace akello", "JOHN  OPIO"), result = c("0", "1"))
  split <- suppressMessages(eri_link_split_shared_ids(enr$id, enr$name))
  enr$key <- eri_link_key(enr$id, enr$name, split)
  res$key <- eri_link_key(res$id, res$name, split)
  m <- merge(enr, res[, c("key", "result")], by = "key")
  expect_equal(m$result[m$name == "Opio John"], "1")
  expect_equal(m$result[m$name == "Akello Grace"], "0")
})

test_that("a data column named key does not change which row is kept", {
  f <- .forms()
  f$key <- c("z", "a", "a", "a", "a", "a", "a", "a")
  d <- eri_dedupe(f, "id", dplyr::desc(recordtype == "3"), dplyr::desc(sub))
  expect_equal(d$kept$sub[d$kept$id %in% "A1"], as.Date("2026-11-03"))
})

test_that("blank ids are missing, not one shared id", {
  f <- data.frame(id = c("", " ", "", "A"), x = 1:4)
  d <- eri_dedupe(f, "id")
  expect_equal(nrow(d$kept), 4L)
  expect_equal(d$n_missing_key, 3L)
  expect_equal(as.vector(eri_link_split_shared_ids(c("", ""), c("Ana", "Bea"))), character())
})

test_that("accented and plain names match whatever the locale", {
  expect_equal(.eri_name_key(c("Ábalo Ana", "abalo  ana", "ÉMILE-Zoë")), c("abalo-ana", "abalo-ana", "emile-zoe"))
  withr::with_locale(c(LC_CTYPE = "C"), {
    expect_equal(.eri_name_key("Ábalo Ana"), "abalo-ana")
  })
})

test_that("the split reports its names, and stray names on a split id warn", {
  expect_message(split <- eri_link_split_shared_ids(c("K-05", "K-05"), c("Opio John", "Opio John Paul")),
                 "more than one name")
  expect_equal(attr(split, "detail")$names, "john-opio; john-opio-paul")
  enr <- data.frame(id = c("K-01", "K-01"), name = c("Opio John", "Akello Grace"))
  split <- suppressMessages(eri_link_split_shared_ids(enr$id, enr$name))
  expect_warning(k <- eri_link_key(c("K-01", "K-01", "K-02"), c("Akelo Grace", NA, "x"), split),
                 "2 rows on a split id")
  expect_equal(k, c("K-01|akelo-grace", NA, "K-02"))
  expect_no_warning(eri_link_key(enr$id, enr$name, split))
})
