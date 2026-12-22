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
