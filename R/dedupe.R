#### De-duplication with the dropped rows kept, and ids shared by different people (ADR-0029 (e), #411, #432) ####

#' De-duplicate records and keep what was dropped
#'
#' Keeps one row for each value of `keys` and returns the rows it dropped with the reason, so a
#' report can say how many records were removed and why. Within a group of rows that share a key,
#' the rows are put in the order given by `...` (as in [dplyr::arrange()]) and the first is kept.
#' With no `...` the first row in the data's own order is kept.
#'
#' Rows with a missing or blank value in any key column are never treated as duplicates of each
#' other: they are all kept and counted in the print-out, because two missing ids are not the same
#' person.
#'
#' @param data A data frame.
#' @param keys `chr` The columns that identify a record, such as a participant id or a barcode. To
#'   keep two people who share an id apart, build the key with [eri_link_key()] first.
#' @param ... Orderings that choose the row to keep, best first, as in [dplyr::arrange()]. For
#'   example, to prefer finalised forms and then the latest submission:
#'   `dplyr::desc(recordtype == "3"), dplyr::desc(SubmissionDate)`.
#' @returns An `eri_dedupe` object, a list with:
#'   * `kept`: one row per key (plus every row with a missing key), in the data's original order,
#'     with `dup_n`, the number of rows that shared its key (1 for a unique row).
#'   * `dropped`: the rows removed, with `dup_n` and `dedupe_reason`, which names the key and the
#'     ordering used.
#'   * `keys`, `order`: the key columns and the ordering, as text.
#' @examples
#' forms <- data.frame(id = c("A1", "A1", "B2", NA, NA), recordtype = c("1", "3", "3", "3", "3"),
#'                     submitted = as.Date("2026-11-01") + 0:4)
#' d <- eri_dedupe(forms, "id", dplyr::desc(recordtype == "3"), dplyr::desc(submitted))
#' d
#' d$dropped
#' @export
eri_dedupe <- function(data, keys, ...) {
  if (!is.data.frame(data)) cli::cli_abort("{.arg data} must be a data frame.")
  if (!is.character(keys) || !length(keys) || !all(keys %in% names(data))) {
    miss <- setdiff(keys, names(data))
    cli::cli_abort("{.arg keys} must name columns of {.arg data}{if (length(miss)) paste0('; not found: ', paste(miss, collapse = ', ')) else ''}.")
  }
  taken <- intersect(c("dup_n", "dedupe_reason", ".eri_row", ".eri_rank"), names(data))
  if (length(taken)) cli::cli_abort("{.arg data} already has column{?s} {.field {taken}}. Rename {?it/them} first.")
  dots <- rlang::enquos(...)
  order_txt <- vapply(dots, rlang::as_label, character(1L))
  was_sf <- inherits(data, "sf")

  d <- data
  d$.eri_row <- seq_len(nrow(d))
  na_key <- Reduce(`|`, lapply(keys, function(k) .eri_blank(d[[k]])), FALSE)
  key <- do.call(paste, c(lapply(keys, function(k) as.character(d[[k]])), sep = "\r"))
  key[na_key] <- paste0("\rNA\r", which(na_key))
  d$dup_n <- as.integer(stats::ave(seq_along(key), key, FUN = length))

  ordered <- dplyr::arrange(d, factor(.env$key, levels = unique(.env$key)), !!!dots, .data$.eri_row)
  ordered_key <- key[ordered$.eri_row]
  first <- !duplicated(ordered_key)
  kept <- ordered[first, , drop = FALSE]
  kept <- kept[order(kept$.eri_row), , drop = FALSE]
  dropped <- ordered[!first, , drop = FALSE]
  dropped <- dropped[order(dropped$.eri_row), , drop = FALSE]
  how <- if (length(order_txt)) paste0("kept the first by ", paste(order_txt, collapse = ", ")) else "kept the first row"
  dropped$dedupe_reason <- rep(paste0("duplicate ", paste(keys, collapse = " + "), "; ", how), nrow(dropped))
  kept$.eri_row <- NULL
  dropped$.eri_row <- NULL
  if (!was_sf) {
    kept <- tibble::as_tibble(kept)
    dropped <- tibble::as_tibble(dropped)
  }
  rownames(kept) <- NULL
  rownames(dropped) <- NULL

  structure(
    list(kept = kept, dropped = dropped, keys = keys, order = unname(order_txt), n_missing_key = sum(na_key)),
    class = "eri_dedupe"
  )
}

#' @export
print.eri_dedupe <- function(x, ...) {
  groups <- sum(x$kept$dup_n > 1L)
  cli::cli_text("De-duplicated on {.field {x$keys}}: kept {nrow(x$kept)} row{?s}, dropped {nrow(x$dropped)}.")
  cli::cli_bullets(c(
    "*" = "Keys with more than one row: {groups}",
    "*" = "Rows with a missing key, all kept: {x$n_missing_key}",
    "*" = "Row kept from each group: {if (length(x$order)) paste(x$order, collapse = ', ') else 'the first'}"
  ))
  invisible(x)
}

#' Find ids carried by more than one person, and build keys that keep them apart
#'
#' A participant id or a barcode is sometimes issued to two different people. De-duplicated on the
#' id alone, one of them is dropped as a duplicate and their results are merged. An id is *shared*
#' when its rows carry more than one distinct name once names are normalised: accents removed,
#' case and punctuation ignored and the words sorted, so `"Opio John-Paul"` and
#' `"JOHN PAUL OPIO"` are the same name. Rows with no name are not counted.
#'
#' [eri_link_split_shared_ids()] returns the shared ids. [eri_link_key()] returns one key per row:
#' the plain id, or for a shared id `"<id>|<name>"`, so each person gets their own key. A
#' resubmitted form (same id, same name) keeps the plain id and is still a duplicate. Build the key
#' the same way on both sides of a link (for example enrolment and results), with the split found on
#' the enrolment side, so a result follows the person whose name it carries.
#'
#' @param ids Participant ids or barcodes.
#' @param names The names recorded with them, the same length as `ids`.
#' @param split The shared ids, from [eri_link_split_shared_ids()].
#' @returns [eri_link_split_shared_ids()]: a character vector of shared ids, with the attribute
#'   `detail`, a tibble of each shared id and its normalised names, to check before relying on the
#'   split: a name typed two ways (one extra word, a typo) also makes an id shared. [eri_link_key()]:
#'   a character vector of keys, the same length as `ids`. A row of a shared id with no name gets an
#'   `NA` key: it cannot be told apart, so [eri_dedupe()] keeps it as a missing key. Join on the key
#'   with `na_matches = "never"` (dplyr) or `incomparables = NA` (`merge()`) so `NA` keys do not
#'   match each other. When `split` carries `detail`, rows of a split id whose name is none of that id's
#'   names, or is missing, are reported in a warning, because they will not link.
#' @examples
#' ids   <- c("K-01", "K-01", "K-02", "K-02")
#' names <- c("Opio John", "Akello Grace", "Okot Peter", "peter okot")
#' split <- eri_link_split_shared_ids(ids, names)
#' split
#' eri_link_key(ids, names, split)
#' @export
eri_link_split_shared_ids <- function(ids, names) {
  .eri_check_same_length(ids, names)
  nk <- .eri_name_key(names)
  ids <- as.character(ids)
  ok <- !.eri_blank(ids) & !is.na(nk)
  per_id <- split(nk[ok], ids[ok])
  per_id <- lapply(per_id, function(x) sort(unique(x)))
  shared <- sort(names(per_id)[lengths(per_id) > 1L])
  detail <- tibble::tibble(
    id = shared,
    n_names = unname(lengths(per_id[shared])),
    names = unname(vapply(per_id[shared], paste, character(1L), collapse = "; "))
  )
  if (length(shared)) {
    cli::cli_inform(c(
      "i" = "{length(shared)} id{?s} carr{?ies/y} more than one name and will be split: {.val {utils::head(shared, 5)}}{if (length(shared) > 5) ', ...' else ''}.",
      " " = "A name typed two ways (an extra word, a typo) also counts. Check {.code attr(x, \"detail\")} before relying on the split."
    ))
  }
  structure(shared, detail = detail)
}

#' @rdname eri_link_split_shared_ids
#' @export
eri_link_key <- function(ids, names, split = eri_link_split_shared_ids(ids, names)) {
  .eri_check_same_length(ids, names)
  nk <- .eri_name_key(names)
  ids <- as.character(ids)
  on_split <- !.eri_blank(ids) & ids %in% split
  # A row of a split id with no name cannot be told apart from the others: its key is NA, so it
  # neither links nor counts as a duplicate of another nameless row.
  key <- ifelse(on_split, ifelse(is.na(nk), NA_character_, paste0(ids, "|", nk)), ids)
  # Rows of a split id whose name is not one of that id's names (or that have no name) match no key
  # built from the split's own rows: say so, rather than let them drop out of a link.
  detail <- attr(split, "detail")
  if (any(on_split) && !is.null(detail)) {
    known <- strsplit(detail$names, "; ", fixed = TRUE)
    names(known) <- detail$id
    stray <- on_split & (is.na(nk) | !mapply(function(i, k) k %in% known[[i]], ids, nk))
    if (any(stray)) {
      cli::cli_warn(c(
        "{sum(stray)} row{?s} on a split id ha{?s/ve} a name that is none of that id's names, or no name: {.val {utils::head(unique(ids[stray]), 5)}}.",
        "i" = "These rows will not link to anyone. Check the names; a typo on one side is the usual cause."
      ))
    }
  }
  key
}

.eri_check_same_length <- function(ids, names) {
  if (length(ids) != length(names)) {
    cli::cli_abort("{.arg ids} and {.arg names} must be the same length ({length(ids)} and {length(names)}).")
  }
}

# Missing or blank (after trimming) values.
.eri_blank <- function(x) is.na(x) | !nzchar(trimws(as.character(x)))

# A name for matching only: ASCII letters, lower case, words sorted and joined by "-". NA when empty.
# stringi's Latin-ASCII transliteration does not depend on the locale or the iconv build.
.eri_name_key <- function(x) {
  x <- as.character(x)
  # Any script to Latin, then ASCII; apostrophes are dropped ("O'Brien" = "OBrien"), other
  # punctuation separates words.
  ascii <- stringi::stri_trans_general(x, "Any-Latin; Latin-ASCII")
  ascii <- gsub("['`\u2019]", "", ascii)
  ascii <- tolower(gsub("[[:punct:]]", " ", ascii))
  words <- strsplit(trimws(gsub("\\s+", " ", ascii)), " ", fixed = TRUE)
  k <- vapply(words, function(w) {
    w <- gsub("[^a-z]", "", w)
    paste(sort(w[nzchar(w)]), collapse = "-")
  }, character(1L))
  k[is.na(x) | !nzchar(k)] <- NA_character_
  k
}
