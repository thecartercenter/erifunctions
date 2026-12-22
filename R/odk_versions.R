#### Form-version audit (ADR-0029 item l, #418) ####

#' Audit the published versions of an ODK form
#'
#' Surveys change forms during fieldwork. This lists every published version of a form, counts the
#' submissions made on each, and shows which questions were added, removed or changed type from one
#' version to the next, so you can see which records used which questions. It reports; it does not
#' judge what matters for the analysis.
#'
#' It reads ODK Central's `/versions` and `/versions/{version}/fields` endpoints and each
#' submission's `formVersion` from the OData feed. Nothing is written.
#'
#' @inheritParams download_odk_form
#' @returns A list of class `eri_odk_form_versions` with three tibbles:
#'   - `versions`: one row per version, oldest first: `version`, `published_at`, `n_fields`,
#'     `n_submissions`, and `current` (`TRUE` for the version now published). A version that has
#'     submissions but is not in the published list (for example one made from a draft) is listed
#'     with `published_at = NA`, and submissions with no recorded version under `"(unknown)"`.
#'   - `changes`: one row per question that changed between consecutive published versions:
#'     `from_version`, `to_version`, `path`, `change` (`"added"`, `"removed"` or `"type changed"`),
#'     `type_from`, `type_to`.
#'   - `fields`: every version's questions: `version`, `path`, `type`, `select_multiple`.
#' @family ODK Central functions
#' @examples
#' \dontrun{
#' audit <- eri_odk_form_versions(project_id = 5, form_id = "tas3_household")
#' audit$versions
#' audit$changes
#' }
#' @export
eri_odk_form_versions <- function(
    con        = NULL,
    url        = Sys.getenv("ODK_URL"),
    auth       = Sys.getenv("ODK_TOKEN"),
    project_id,
    form_id
) {
  creds <- .odk_creds(con, url, auth)
  form_path <- paste0("v1/projects/", project_id, "/forms/", .odk_enc_form_id(form_id))
  get <- function(path, query = NULL, what) {
    resp <- httr::GET(
      url    = httr::modify_url(creds$url, path = path, query = query),
      config = httr::add_headers(Authorization = paste0("Bearer ", creds$auth))
    )
    .odk_check_response(resp, what)
  }

  form <- get(form_path, what = paste0("eri_odk_form_versions(", form_id, ")"))
  published <- get(paste0(form_path, "/versions"), what = "form versions")
  vers <- tibble::tibble(
    version      = vapply(published, function(v) as.character(v$version %||% ""), character(1L)),
    published_at = vapply(published, function(v) as.character(v$publishedAt %||% NA_character_), character(1L))
  )
  vers <- vers[order(vers$published_at, na.last = TRUE), , drop = FALSE]

  fields <- lapply(vers$version, function(v) {
    # Central's URL for a version with no version string is "___".
    v_url <- if (nzchar(v)) utils::URLencode(v, reserved = TRUE) else "___"
    fl <- get(paste0(form_path, "/versions/", v_url, "/fields"),
              what = paste0("fields of version ", v))
    tibble::tibble(
      version         = rep(v, length(fl)),
      path            = vapply(fl, function(f) as.character(f$path %||% NA_character_), character(1L)),
      type            = vapply(fl, function(f) as.character(f$type %||% NA_character_), character(1L)),
      select_multiple = vapply(fl, function(f) isTRUE(f$selectMultiple), logical(1L))
    )
  })
  fields <- if (length(fields)) dplyr::bind_rows(fields) else
    tibble::tibble(version = character(), path = character(), type = character(), select_multiple = logical())

  # Page through the OData feed, reading only each submission's id and system fields. Follow
  # Central's @odata.nextLink: its $skiptoken is a cursor, so submissions arriving mid-audit do not
  # shift pages the way $skip would.
  sub_version <- character()
  next_url <- httr::modify_url(creds$url, path = paste0(form_path, ".svc/Submissions"),
                               query = list(`$select` = "__id,__system", `$top` = 5000L))
  while (!is.null(next_url)) {
    resp <- httr::GET(url = next_url, config = httr::add_headers(Authorization = paste0("Bearer ", creds$auth)))
    subs <- .odk_check_response(resp, "submission versions")
    sub_version <- c(sub_version, vapply(subs$value %||% list(), function(s) {
      as.character(s$`__system`$formVersion %||% NA_character_)
    }, character(1L)))
    next_url <- subs[["@odata.nextLink"]]
  }
  # A submission with no recorded form version is counted under "(unknown)", not dropped.
  sub_version[is.na(sub_version)] <- "(unknown)"
  unlisted <- setdiff(sort(unique(sub_version), method = "radix"), vers$version)
  if (length(unlisted)) {
    vers <- dplyr::bind_rows(vers, tibble::tibble(version = unlisted, published_at = NA_character_))
  }
  vers$n_fields      <- vapply(vers$version, function(v) sum(fields$version == v), integer(1L), USE.NAMES = FALSE)
  vers$n_submissions <- vapply(vers$version, function(v) sum(sub_version == v), integer(1L), USE.NAMES = FALSE)
  vers$current       <- vers$version == as.character(form$version %||% "")

  changes <- .odk_version_changes(fields, vers$version[!is.na(vers$published_at)])
  out <- structure(list(versions = vers, changes = changes, fields = fields), class = "eri_odk_form_versions")

  cli::cli_alert_info(
    "{.val {form_id}}: {sum(!is.na(vers$published_at))} published version{?s}, {length(sub_version)} submission{?s}, {nrow(changes)} question change{?s} between versions."
  )
  if (length(unlisted)) {
    cli::cli_alert_warning("{sum(sub_version %in% unlisted)} submission{?s} used {cli::qty(length(unlisted))}version{?s} {.val {unlisted}}, not in the published list.")
  }
  out
}

# Questions added, removed or retyped between consecutive versions (in `order`).
.odk_version_changes <- function(fields, order) {
  empty <- tibble::tibble(from_version = character(), to_version = character(), path = character(),
                          change = character(), type_from = character(), type_to = character())
  if (length(order) < 2L) return(empty)
  rows <- lapply(seq_len(length(order) - 1L), function(i) {
    a <- fields[fields$version == order[i], , drop = FALSE]
    b <- fields[fields$version == order[i + 1L], , drop = FALSE]
    added   <- setdiff(b$path, a$path)
    removed <- setdiff(a$path, b$path)
    both    <- intersect(a$path, b$path)
    ta <- stats::setNames(paste(a$type, ifelse(a$select_multiple, "(multiple)", "")), a$path)
    tb <- stats::setNames(paste(b$type, ifelse(b$select_multiple, "(multiple)", "")), b$path)
    retyped <- both[ta[both] != tb[both]]
    clean <- function(x) trimws(unname(x))
    tibble::tibble(
      from_version = order[i],
      to_version   = order[i + 1L],
      path         = c(added, removed, retyped),
      change       = c(rep("added", length(added)), rep("removed", length(removed)),
                       rep("type changed", length(retyped))),
      type_from    = c(rep(NA_character_, length(added)), clean(ta[removed]), clean(ta[retyped])),
      type_to      = c(clean(tb[added]), rep(NA_character_, length(removed)), clean(tb[retyped]))
    )
  })
  dplyr::bind_rows(empty, rows)
}

#' @export
print.eri_odk_form_versions <- function(x, ...) {
  cli::cli_h2("Form versions")
  print(x$versions)
  cli::cli_h2("Question changes between versions")
  if (nrow(x$changes)) print(x$changes) else cli::cli_text("None.")
  invisible(x)
}
