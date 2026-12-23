#### Linking survey records to sampled units (ADR-0029) ####

#' Link survey forms to sampled units by GPS
#'
#' Finds, for each form, the nearest sampled unit and links the two when they are within `max_dist`
#' metres. Distances are great-circle metres on WGS84 (computed by \pkg{sf} with \pkg{s2}). The
#' function does not choose between competing forms: units with more than one linked form are
#' listed for review, as are forms with no unit close enough or no GPS.
#'
#' @param forms Survey forms: an `sf` point object, or a data frame with longitude and latitude
#'   columns named in `form_coords`.
#' @param units Sampled units, such as the units of a recorded draw ([eri_draw_read()]): an `sf`
#'   point object, or a data frame with the columns named in `unit_coords`. Every unit needs a
#'   location and a unique id.
#' @param unit_id `chr` Column of `units` that identifies a unit.
#' @param max_dist `num` Largest distance, in metres, at which a form is linked. Default 50.
#' @param form_id `chr` or `NULL`. Column of `forms` that identifies a form, used in the list of
#'   units with more than one form. `NULL` (default) uses the row number.
#' @param form_coords,unit_coords `chr` Longitude and latitude columns, in that order, for a data
#'   frame input (WGS84 decimal degrees). Ignored for `sf` input.
#' @returns An `eri_gps_link` object, a list with:
#'   * `links`: every form, as a tibble, with `gps_unit` (the nearest unit), `gps_dist_m` (metres to
#'     it) and `gps_status`: `"linked"`, `"too_far"` (nearest unit beyond `max_dist`) or `"no_gps"`.
#'     `gps_unit` and `gps_dist_m` are kept for `"too_far"` forms, to help review.
#'   * `unmatched`: the rows of `links` that are not `"linked"`.
#'   * `multiple`: units with more than one linked form: `gps_unit`, `n_forms` and `forms` (the
#'     form ids, comma-separated).
#'   * `max_dist`: the distance used.
#' @examples
#' units <- data.frame(unit = c("u1", "u2"), lon = c(-72.70, -72.71), lat = c(18.45, 18.46))
#' forms <- data.frame(key = c("f1", "f2", "f3"), lon = c(-72.7001, -72.7002, -72.80),
#'                     lat = c(18.4501, 18.4500, 18.50))
#' lk <- eri_link_by_gps(forms, units, unit_id = "unit", form_id = "key")
#' lk
#' lk$links
#' @export
eri_link_by_gps <- function(forms, units, unit_id, max_dist = 50, form_id = NULL,
                            form_coords = c("lon", "lat"), unit_coords = c("lon", "lat")) {
  if (!is.numeric(max_dist) || length(max_dist) != 1L || is.na(max_dist) || max_dist < 0) {
    cli::cli_abort("{.arg max_dist} must be one distance in metres, zero or more.")
  }
  if (!is.character(unit_id) || length(unit_id) != 1L || !unit_id %in% names(units)) {
    cli::cli_abort("{.arg unit_id} must name one column of {.arg units}.")
  }
  if (!is.null(form_id) && (!is.character(form_id) || length(form_id) != 1L || !form_id %in% names(forms))) {
    cli::cli_abort("{.arg form_id} must name one column of {.arg forms}.")
  }
  taken <- intersect(c("gps_unit", "gps_dist_m", "gps_status"), names(forms))
  if (length(taken)) {
    cli::cli_abort("{.arg forms} already has column{?s} {.field {taken}}. Rename {?it/them} first.")
  }

  ids <- units[[unit_id]]
  if (anyNA(ids) || anyDuplicated(ids)) {
    bad <- unique(c(if (anyNA(ids)) "NA", as.character(ids[duplicated(ids) & !is.na(ids)])))
    cli::cli_abort("Each unit needs one unique {.field {unit_id}}. Missing or repeated: {.val {bad}}.")
  }
  u_pts <- .eri_link_points(units, unit_coords, "units")
  if (any(u_pts$missing)) {
    cli::cli_abort("Unit{?s} {.val {as.character(ids[u_pts$missing])}} {?has/have} no location.")
  }
  if (!length(ids)) cli::cli_abort("{.arg units} has no rows.")
  f_pts <- .eri_link_points(forms, form_coords, "forms")

  n <- length(f_pts$missing)
  gps_unit <- rep(ids[NA_integer_], n)
  gps_dist <- rep(NA_real_, n)
  has <- which(!f_pts$missing)
  if (length(has)) {
    # Nearest and distance must both be great-circle (s2); a session may have turned s2 off.
    s2_was <- sf::sf_use_s2()
    on.exit(suppressMessages(sf::sf_use_s2(s2_was)), add = TRUE)
    suppressMessages(sf::sf_use_s2(TRUE))
    near <- sf::st_nearest_feature(f_pts$geom[has], u_pts$geom)
    gps_unit[has] <- ids[near]
    gps_dist[has] <- as.numeric(sf::st_distance(f_pts$geom[has], u_pts$geom[near], by_element = TRUE))
  }
  status <- rep("no_gps", n)
  status[has] <- ifelse(gps_dist[has] <= max_dist, "linked", "too_far")
  if (length(has) && !any(status == "linked") && stats::median(gps_dist[has]) > 1e5) {
    cli::cli_warn(c(
      "No form is within {max_dist} m of a unit; the median distance is {round(stats::median(gps_dist[has]) / 1000)} km.",
      "i" = "Check that {.arg form_coords} and {.arg unit_coords} give longitude first, then latitude."
    ))
  }

  links <- forms
  if (inherits(links, "sf")) links <- sf::st_drop_geometry(links)
  links <- tibble::as_tibble(links)
  links$gps_unit   <- gps_unit
  links$gps_dist_m <- gps_dist
  links$gps_status <- status

  fid <- if (is.null(form_id)) as.character(seq_len(n)) else as.character(forms[[form_id]])
  ok <- status == "linked"
  key <- as.character(gps_unit)
  counts <- table(key[ok])
  dup <- unique(key[ok][key[ok] %in% names(counts)[counts > 1L]])
  dup_forms <- vapply(dup, function(u) paste(fid[ok & key == u], collapse = ", "), character(1L),
                      USE.NAMES = FALSE)
  multiple <- tibble::tibble(
    gps_unit = ids[match(dup, as.character(ids))],
    n_forms  = as.integer(counts[dup]),
    forms    = dup_forms
  )

  structure(
    list(links = links, unmatched = links[!ok, , drop = FALSE], multiple = multiple, max_dist = max_dist),
    class = "eri_gps_link"
  )
}

#' @export
print.eri_gps_link <- function(x, ...) {
  s <- x$links$gps_status
  cli::cli_text("GPS link within {x$max_dist} m: {length(s)} form{?s}.")
  cli::cli_bullets(c(
    "*" = "Linked: {sum(s == 'linked')}",
    "*" = "Nearest unit too far: {sum(s == 'too_far')}",
    "*" = "No GPS: {sum(s == 'no_gps')}",
    "*" = "Units with more than one form: {nrow(x$multiple)}"
  ))
  invisible(x)
}

# Points in WGS84 and which rows have none. A data frame gives lon/lat columns; an sf object its
# geometry, which must be points.
.eri_link_points <- function(x, coords, arg) {
  if (inherits(x, "sf")) {
    g <- sf::st_geometry(x)
    if (is.na(sf::st_crs(g))) cli::cli_abort("{.arg {arg}} has no coordinate reference system.")
    if (!all(sf::st_geometry_type(g) %in% "POINT")) {
      cli::cli_abort("{.arg {arg}} must hold points (one per row).")
    }
    g <- sf::st_transform(g, 4326)
    return(list(geom = g, missing = sf::st_is_empty(g)))
  }
  if (!is.character(coords) || length(coords) != 2L || !all(coords %in% names(x))) {
    cli::cli_abort("{.arg {arg}} needs longitude and latitude columns {.field {coords}}.")
  }
  # as.character first: a factor's as.numeric() gives its level codes, not the coordinates.
  raw_lon <- trimws(as.character(x[[coords[1]]]))
  raw_lat <- trimws(as.character(x[[coords[2]]]))
  lon <- suppressWarnings(as.numeric(raw_lon))
  lat <- suppressWarnings(as.numeric(raw_lat))
  unread <- (is.na(lon) & !is.na(raw_lon) & nzchar(raw_lon)) | (is.na(lat) & !is.na(raw_lat) & nzchar(raw_lat))
  if (any(unread)) {
    cli::cli_abort(c(
      "{.arg {arg}} has {sum(unread)} coordinate{?s} that {?is/are} not a number, in row{?s} {head(which(unread), 10)}.",
      "i" = "Coordinates must be decimal degrees with a point, such as {.val -72.7012}."
    ))
  }
  missing <- is.na(lon) | is.na(lat)
  if (any(abs(lon[!missing]) > 180 | abs(lat[!missing]) > 90)) {
    cli::cli_abort("{.arg {arg}} has coordinates outside longitude -180..180 or latitude -90..90. Check {.field {coords}} are longitude, then latitude.")
  }
  lon[missing] <- 0
  lat[missing] <- 0
  if (!length(lon)) return(list(geom = sf::st_sfc(crs = 4326), missing = logical()))
  g <- sf::st_as_sf(data.frame(lon = lon, lat = lat), coords = c("lon", "lat"), crs = 4326)
  list(geom = sf::st_geometry(g), missing = missing)
}

#' Link lab results to people by barcode
#'
#' Joins result records to enrolment records on a barcode, normalised so that case and spaces do not
#' matter (`" fts 0012"` and `"FTS0012"` are the same barcode), optionally together with other columns
#' such as a team number. Nothing is dropped silently: results and enrolments that find no partner are
#' returned as orphans, and a barcode that appears on more than one result or more than one enrolment
#' is a conflict. Conflicted rows are not linked at all, because the function cannot know which pairing
#' is right; resolve them (for example with [eri_dedupe()] or [eri_link_key()]) and link again.
#'
#' @param results Result records, a data frame.
#' @param enrolment Enrolment records, a data frame.
#' @param by `chr` The columns to join on: the barcode first, then any others. Name an element to join
#'   columns with different names, `c("<results column>" = "<enrolment column>")`, as in
#'   [dplyr::inner_join()]. Only the first (the barcode) is normalised; the others must match exactly.
#' @param suffix `chr` Two suffixes for columns other than `by` that both tables have.
#' @returns An `eri_barcode_link` object, a list with:
#'   * `linked`: one row per linked pair, the results' columns then the enrolment's, with
#'     `link_barcode`, the normalised barcode.
#'   * `results_orphans`, `enrolment_orphans`: rows with no partner, including rows with no barcode.
#'   * `conflicts`: one row per barcode (and other `by` values) found on more than one result or
#'     enrolment: `link_barcode`, the other `by` columns, `n_results` and `n_enrolment`. The rows
#'     themselves are in `results_conflicts` and `enrolment_conflicts`.
#'
#'   Every input row is in exactly one of `linked`, the orphans or the conflicts.
#' @examples
#' enr <- data.frame(bc = c("FTS001", "FTS002", "FTS003", "FTS003"), age = c(7, 8, 6, 9))
#' res <- data.frame(barcode = c("fts 001", "FTS002", "FTS003", "FTS009"), result = c("0", "1", "0", "0"))
#' lk <- eri_link_by_barcode(res, enr, by = c(barcode = "bc"))
#' lk
#' lk$linked
#' lk$conflicts
#' @export
eri_link_by_barcode <- function(results, enrolment, by, suffix = c(".results", ".enrolment")) {
  if (!is.data.frame(results) || !is.data.frame(enrolment)) {
    cli::cli_abort("{.arg results} and {.arg enrolment} must be data frames.")
  }
  if (!is.character(by) || !length(by) || anyNA(by)) cli::cli_abort("{.arg by} must name the barcode column, then any others.")
  by_r <- if (is.null(names(by))) by else ifelse(nzchar(names(by)), names(by), by)
  by_e <- unname(by)
  miss_r <- setdiff(by_r, names(results))
  miss_e <- setdiff(by_e, names(enrolment))
  if (length(miss_r) || length(miss_e)) {
    cli::cli_abort(c(
      "The {.arg by} columns must exist in both tables.",
      "x" = if (length(miss_r)) "Not in {.arg results}: {.field {miss_r}}.",
      "x" = if (length(miss_e)) "Not in {.arg enrolment}: {.field {miss_e}}."
    ))
  }
  if (!is.character(suffix) || length(suffix) != 2L || suffix[1] == suffix[2]) {
    cli::cli_abort("{.arg suffix} must be two different strings.")
  }
  if ("link_barcode" %in% c(names(results), names(enrolment))) {
    cli::cli_abort("A table already has a column {.field link_barcode}. Rename it first.")
  }

  r <- tibble::as_tibble(results)
  e <- tibble::as_tibble(enrolment)
  r$link_barcode <- .eri_norm_barcode(r[[by_r[1]]])
  e$link_barcode <- .eri_norm_barcode(e[[by_e[1]]])
  key_r <- .eri_link_rowkey(r, c("link_barcode", by_r[-1]))
  key_e <- .eri_link_rowkey(e, c("link_barcode", by_e[-1]))

  n_r <- table(key_r[!is.na(key_r)])
  n_e <- table(key_e[!is.na(key_e)])
  bad <- sort(union(names(n_r)[n_r > 1L], names(n_e)[n_e > 1L]))
  conf_r <- !is.na(key_r) & key_r %in% bad
  conf_e <- !is.na(key_e) & key_e %in% bad
  linkable_r <- !is.na(key_r) & !conf_r
  linkable_e <- !is.na(key_e) & !conf_e
  hit_r <- linkable_r & key_r %in% key_e[linkable_e]
  hit_e <- linkable_e & key_e %in% key_r[linkable_r]

  rr <- r[hit_r, , drop = FALSE]
  ee <- e[hit_e, , drop = FALSE]
  ee <- ee[match(key_r[hit_r], key_e[hit_e]), , drop = FALSE]
  drop_e <- c(by_e, "link_barcode")
  common <- setdiff(intersect(names(rr), setdiff(names(ee), drop_e)), c(by_r, "link_barcode"))
  names(rr)[names(rr) %in% common] <- paste0(names(rr)[names(rr) %in% common], suffix[1])
  ee_out <- ee[, setdiff(names(ee), drop_e), drop = FALSE]
  names(ee_out)[names(ee_out) %in% common] <- paste0(names(ee_out)[names(ee_out) %in% common], suffix[2])
  linked <- dplyr::bind_cols(rr, ee_out)

  conflicts <- if (length(bad)) {
    # Label each conflicted key with its barcode and other join values, from whichever side has it.
    lab_cols <- c("link_barcode", by_r[-1])
    from_r <- match(bad, key_r)
    from_e <- match(bad, key_e)
    lab <- stats::setNames(as.data.frame(lapply(seq_along(lab_cols), function(i) {
      vr <- as.character(r[[c("link_barcode", by_r[-1])[i]]])[from_r]
      ve <- as.character(e[[c("link_barcode", by_e[-1])[i]]])[from_e]
      ifelse(is.na(from_r), ve, vr)
    }), stringsAsFactors = FALSE), lab_cols)
    lab <- tibble::as_tibble(lab)
    lab$n_results <- as.integer(ifelse(bad %in% names(n_r), n_r[bad], 0L))
    lab$n_enrolment <- as.integer(ifelse(bad %in% names(n_e), n_e[bad], 0L))
    lab
  } else {
    tibble::tibble(link_barcode = character(), n_results = integer(), n_enrolment = integer())
  }

  structure(
    list(
      linked = linked,
      results_orphans = r[!hit_r & !conf_r, , drop = FALSE],
      enrolment_orphans = e[!hit_e & !conf_e, , drop = FALSE],
      conflicts = conflicts,
      results_conflicts = r[conf_r, , drop = FALSE],
      enrolment_conflicts = e[conf_e, , drop = FALSE]
    ),
    class = "eri_barcode_link"
  )
}

#' @export
print.eri_barcode_link <- function(x, ...) {
  cli::cli_text("Barcode link: {nrow(x$linked)} result{?s} linked.")
  cli::cli_bullets(c(
    "*" = "Results with no enrolment: {nrow(x$results_orphans)}",
    "*" = "Enrolments with no result: {nrow(x$enrolment_orphans)}",
    "*" = "Barcodes on more than one result or enrolment (not linked): {nrow(x$conflicts)}, covering {nrow(x$results_conflicts)} result{?s} and {nrow(x$enrolment_conflicts)} enrolment{?s}"
  ))
  invisible(x)
}

# Upper case with every space removed; blank is NA.
.eri_norm_barcode <- function(x) {
  k <- toupper(gsub("\\s+", "", as.character(x)))
  k[is.na(x) | !nzchar(k)] <- NA_character_
  k
}

# One text key per row from the join columns; NA when any of them is missing or blank.
.eri_link_rowkey <- function(d, cols) {
  parts <- lapply(cols, function(k) trimws(as.character(d[[k]])))
  miss <- Reduce(`|`, lapply(parts, function(p) is.na(p) | !nzchar(p)), FALSE)
  key <- do.call(paste, c(parts, sep = "\r"))
  key[miss] <- NA_character_
  key
}
