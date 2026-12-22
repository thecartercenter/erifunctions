#### Recorded sampling draws (ADR-0030, #424) ####
#
# A draw is made through erifunctions so that everything needed to re-derive the sample is saved
# with the research project at the moment it is drawn: the frame snapshot (with each row's
# eligibility and exclusion), the drawn units with their inclusion probabilities, and draw.yaml
# (seed, RNG, method, design, eligibility rule, file hashes, versions). A draw is never
# overwritten: a new draw takes a new label. Each draw's eligible frame is recorded, so a later
# phase that excludes earlier draws (`exclude =`) can be combined with them.
#
# Probabilities come from the `sampling` package (Tille): srswor() for simple random sampling and
# inclusionprobabilities() + UPsystematic() for probability-proportional-to-size cluster draws.

#### Public API ####

#' Draw a simple random sample and record it in the research project
#'
#' Draws `n` units without replacement from the eligible rows of `frame`, separately in each
#' stratum if `strata` is given, and saves the draw to the research project (ADR-0030): the frame
#' snapshot, the drawn units with their inclusion probabilities, and a `draw.yaml` with the seed,
#' RNG, design and eligibility rule. [eri_draw_replay()] re-derives the draw from those files.
#'
#' @param frame `data.frame` or `sf` The sampling frame, one row per unit. Its row order is kept.
#' @param n `int` Units to draw: one number for every stratum, or a named vector with one entry
#'   per stratum.
#' @param id `chr` Column that identifies a unit. Values must be unique.
#' @param label `chr` Name of the draw, used as its folder name (letters, digits, `-` and `_`).
#'   A label can be used once per project.
#' @param seed `int` Random seed. Record it in the protocol too.
#' @param strata `chr` or `NULL` Column holding each unit's stratum.
#' @param eligible An expression evaluated on `frame`, `TRUE` for eligible rows, for example
#'   `building %in% c("house", "yes") & area_m2 >= 20`. It may use the frame's columns and
#'   literal values only, so that it can be re-evaluated from `draw.yaml`. `NULL` makes every row
#'   eligible.
#' @param exclude `chr` or `NULL` Labels of earlier draws in this project. Their drawn units are
#'   not eligible in this draw (a later phase drawing from what is left).
#' @param phase `int` Phase number, recorded for multi-phase designs.
#' @param path `chr` Project root holding `research.yaml`.
#' @param dry_run `lgl` If `TRUE`, draw and return the sample without saving anything. Use it to
#'   check a design; the real draw is the one that is recorded.
#' @param data_con Azure container for the `data/` blob. If `NULL`, connects automatically.
#' @returns The drawn units (a tibble, or `sf` when `frame` is `sf`) with columns `draw_label`,
#'   `draw_order` and `incl_prob`. The draw's record is attached as attribute `"eri_draw"`.
#' @family recorded draws
#' @examples
#' \dontrun{
#' hh <- eri_draw_srs(frame, n = c(urban = 120, rural = 180), id = "building_id",
#'                    strata = "area", eligible = building %in% c("house", "yes"),
#'                    label = "households-phase1", seed = 20270108)
#' }
#' @export
eri_draw_srs <- function(frame, n, id, label, seed, strata = NULL, eligible = NULL,
                         exclude = NULL, phase = 1L, path = getwd(), dry_run = FALSE,
                         data_con = NULL) {
  spec <- list(
    method = "srs",
    id = id, cluster = NULL, strata = strata,
    n = .eri_draw_n_spec(n), n_clusters = NULL, size = NULL, units_per_cluster = NULL
  )
  .eri_draw_run(frame, spec, label, seed, rlang::enquo(eligible), exclude, phase, path, dry_run,
                data_con)
}

#' Draw a cluster sample and record it in the research project
#'
#' Draws `n_clusters` clusters in each stratum, either with equal probability or with probability
#' proportional to a size measure (systematic PPS on the frame's cluster order), and optionally
#' `units_per_cluster` units in each drawn cluster. The draw is saved to the research project as
#' for [eri_draw_srs()].
#'
#' The frame can list clusters (one row per cluster) or units (one row per unit with its cluster).
#' A second stage needs a unit frame. Systematic PPS follows the order in which clusters first
#' appear in `frame`: sort it geographically first if you want implicit stratification. A cluster
#' whose size would give it a probability of 1 or more is taken with certainty.
#'
#' @inheritParams eri_draw_srs
#' @param cluster `chr` Column that identifies a cluster.
#' @param n_clusters `int` Clusters to draw: one number for every stratum, or a named vector with
#'   one entry per stratum.
#' @param size `chr` or `NULL` Size measure for PPS: a numeric column, summed over a cluster's
#'   eligible rows, or `".units"` for the count of its eligible rows. `NULL` draws clusters with
#'   equal probability.
#' @param units_per_cluster `int` or `NULL` Units to draw at random in each drawn cluster. A
#'   cluster with fewer eligible units gives all of them. `NULL` returns the drawn clusters.
#' @param id `chr` or `NULL` Column that identifies a unit. Needed for a second stage.
#' @returns The drawn clusters, or with a second stage the drawn units, with columns
#'   `draw_label`, `draw_order`, `incl_prob` (overall), `incl_prob_cluster` and, with a second
#'   stage, `incl_prob_within`.
#' @family recorded draws
#' @examples
#' \dontrun{
#' # Barrios with probability proportional to 2022 population, then 15 buildings in each
#' sample <- eri_draw_clusters(buildings, cluster = "barrio", n_clusters = 30,
#'                             size = "pop_2022", units_per_cluster = 15, id = "osm_id",
#'                             label = "southwest-main", seed = 20270108)
#' }
#' @export
eri_draw_clusters <- function(frame, cluster, n_clusters, label, seed, size = NULL,
                              units_per_cluster = NULL, id = NULL, strata = NULL,
                              eligible = NULL, exclude = NULL, phase = 1L, path = getwd(),
                              dry_run = FALSE, data_con = NULL) {
  if (!is.null(units_per_cluster) && is.null(id)) {
    cli::cli_abort("A second stage ({.arg units_per_cluster}) needs {.arg id}, the column that identifies a unit.")
  }
  if (!is.null(units_per_cluster) && !(.eri_draw_is_count(units_per_cluster) && length(units_per_cluster) == 1L)) {
    cli::cli_abort("{.arg units_per_cluster} must be one positive whole number.")
  }
  spec <- list(
    method = if (is.null(size)) "clusters" else "clusters_pps",
    id = id, cluster = cluster, strata = strata,
    n = NULL, n_clusters = .eri_draw_n_spec(n_clusters), size = size,
    units_per_cluster = if (is.null(units_per_cluster)) NULL else as.integer(units_per_cluster)
  )
  .eri_draw_run(frame, spec, label, seed, rlang::enquo(eligible), exclude, phase, path, dry_run,
                data_con)
}

#' Re-derive a recorded draw and check it matches
#'
#' Reads a draw's saved files from the project, re-evaluates its eligibility rule on the frame
#' snapshot, draws again with the recorded seed and design, and checks that the same units come
#' out with the same inclusion probabilities. Run it to show a design can be reproduced, or after
#' upgrading R or the `sampling` package.
#'
#' @param label `chr` The draw's label.
#' @param path `chr` Project root. The draw's files must be in `sampling/<label>/`; pull them with
#'   [eri_research_pull()] from the Azure path in `research.yaml` if they are not.
#' @returns `TRUE` invisibly when the draw reproduces; an error saying what differs otherwise.
#' @family recorded draws
#' @export
eri_draw_replay <- function(label, path = getwd()) {
  rec <- eri_draw_read(label, path)
  spec <- rec$spec
  frame <- rec$frame
  if (!is.null(spec$eligibility$rule)) {
    again <- .eri_draw_eval_rule(spec$eligibility$rule, .eri_draw_strip(frame))
    if (!identical(again, frame$.eligible)) {
      cli::cli_abort("The eligibility rule of draw {.val {label}} no longer gives the recorded eligible rows.")
    }
  }
  core <- withr::with_seed(
    spec$seed,
    .eri_draw_core(.eri_draw_strip(frame), spec$design, frame$.eligible & !frame$.excluded),
    .rng_kind = spec$rng$kind, .rng_normal_kind = spec$rng$normal_kind,
    .rng_sample_kind = spec$rng$sample_kind
  )
  key <- spec$design$unit_key
  same_units <- identical(as.character(core$units[[key]]), as.character(rec$units[[key]]))
  same_probs <- isTRUE(all.equal(core$units$incl_prob, rec$units$incl_prob, tolerance = 1e-12))
  if (!same_units || !same_probs) {
    cli::cli_abort(c(
      "Draw {.val {label}} does not reproduce.",
      "x" = if (!same_units) "Different units were drawn." else "The inclusion probabilities differ.",
      "i" = "Recorded with R {spec$versions$R}, sampling {spec$versions$sampling}."
    ))
  }
  cli::cli_alert_success("Draw {.val {label}} reproduces: {nrow(rec$units)} unit{?s}, same inclusion probabilities.")
  invisible(TRUE)
}

#' Read a recorded draw
#'
#' @inheritParams eri_draw_replay
#' @returns A list: `spec` (the contents of `draw.yaml`), `frame` (the frame snapshot, with
#'   columns `.eligible` and `.excluded`) and `units` (the drawn units).
#' @family recorded draws
#' @export
eri_draw_read <- function(label, path = getwd()) {
  dir <- file.path(path, "sampling", label)
  yml <- file.path(dir, "draw.yaml")
  if (!file.exists(yml)) {
    cli::cli_abort(c(
      "No recorded draw {.val {label}} at {.path {dir}}.",
      "i" = "Pull its files from the Azure path listed under {.field draws} in {.file research.yaml}."
    ))
  }
  spec <- yaml::read_yaml(yml)
  list(
    spec  = spec,
    frame = .eri_draw_read_table(file.path(dir, spec$frame$file)),
    units = .eri_draw_read_table(file.path(dir, spec$units$file))
  )
}

#### Internals ####

.eri_draw_run <- function(frame, spec, label, seed, eligible_quo, exclude, phase, path, dry_run,
                          data_con) {
  .eri_draw_check_args(frame, spec, label, seed, phase)
  manifest <- NULL
  if (!isTRUE(dry_run)) {
    manifest <- .eri_research_read_manifest(path)
    taken <- vapply(manifest$draws %||% list(), function(d) identical(d$label, label), logical(1L))
    if (any(taken) || dir.exists(file.path(path, "sampling", label))) {
      cli::cli_abort(c(
        "Draw {.val {label}} already exists in this project.",
        "i" = "A recorded draw is never replaced. Give a new draw a new label."
      ))
    }
  }

  rule <- if (rlang::quo_is_null(eligible_quo)) NULL else rlang::quo_text(eligible_quo)
  eligible <- if (is.null(rule)) rep(TRUE, nrow(frame)) else {
    .eri_draw_check_rule(rlang::quo_get_expr(eligible_quo), names(frame))
    from_quo <- rlang::eval_tidy(eligible_quo, data = .eri_draw_as_df(frame))
    from_text <- tryCatch(.eri_draw_eval_rule(rule, frame), error = function(e) NULL)
    if (!identical(rep_len(as.logical(from_quo) %in% TRUE, nrow(frame)), from_text)) {
      cli::cli_abort(c(
        "The eligibility rule must use only the frame's columns and literal values.",
        "i" = "It is saved as text ({.code {rule}}) and must give the same rows when re-read."
      ))
    }
    from_text
  }
  excluded <- .eri_draw_excluded(frame, exclude, path)

  rng <- list(kind = "Mersenne-Twister", normal_kind = "Inversion", sample_kind = "Rejection")
  core <- withr::with_seed(
    seed,
    .eri_draw_core(frame, spec, eligible & !excluded),
    .rng_kind = rng$kind, .rng_normal_kind = rng$normal_kind, .rng_sample_kind = rng$sample_kind
  )

  units <- core$units
  units$draw_label <- label
  units$draw_order <- seq_len(nrow(units))
  spatial <- inherits(frame, "sf")
  ext <- if (spatial) "gpkg" else "parquet"
  snapshot <- frame
  snapshot$.eligible <- eligible
  snapshot$.excluded <- excluded

  record <- list(
    label  = label,
    phase  = as.integer(phase),
    method = spec$method,
    seed   = as.integer(seed),
    rng    = rng,
    design = c(spec[setdiff(names(spec), "method")], list(unit_key = core$unit_key, method = spec$method)),
    eligibility = list(
      rule       = rule,
      n_frame    = nrow(frame),
      n_eligible = sum(eligible),
      n_excluded = sum(eligible & excluded)
    ),
    exclude    = exclude,
    by_stratum = core$by_stratum,
    short_clusters = core$short_clusters,
    frame  = list(file = paste0("frame.", ext), rows = nrow(frame), source = attr(frame, "eri_source")),
    units  = list(file = paste0("units.", ext), rows = nrow(units)),
    created_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    created_by = NULL,   # set when saved, from the signed-in identity
    versions = list(
      erifunctions = as.character(utils::packageVersion("erifunctions")),
      sampling     = as.character(utils::packageVersion("sampling")),
      R            = paste(R.version$major, R.version$minor, sep = ".")
    )
  )
  attr(units, "eri_draw") <- record
  .eri_draw_report(record)
  if (isTRUE(dry_run)) {
    cli::cli_alert_info("Dry run: nothing saved.")
    return(units)
  }

  attr(units, "eri_draw") <- .eri_draw_save(snapshot, units, record, manifest, path, data_con)
  units
}

# The draw itself. `ok` marks the rows that can be drawn (eligible and not excluded).
.eri_draw_core <- function(frame, spec, ok) {
  df <- .eri_draw_as_df(frame)
  stratum <- if (is.null(spec$strata)) rep("(all)", nrow(df)) else as.character(df[[spec$strata]])
  if (anyNA(stratum[ok])) {
    cli::cli_abort("{sum(is.na(stratum[ok]))} eligible row{?s} {?has/have} no stratum in {.field {spec$strata}}. Give every eligible row a stratum, or make those rows ineligible.")
  }
  if (!any(ok)) {
    cli::cli_abort("No unit can be drawn: every row is ineligible or was drawn in an excluded draw.")
  }
  strata <- sort(unique(stratum[ok]), method = "radix")
  gone <- setdiff(sort(unique(stratum[!is.na(stratum)]), method = "radix"), strata)
  if (!is.null(spec$strata) && length(gone)) {
    cli::cli_abort("Stratum {.val {gone}} {?has/have} no unit left to draw (all ineligible or excluded). Drop {?it/them} from the frame or the design first.")
  }
  n_for <- function(n_spec, h) {
    if (!is.null(n_spec$by)) {
      if (!h %in% names(n_spec$by)) cli::cli_abort("No sample size given for stratum {.val {h}}.")
      return(as.integer(n_spec$by[[h]]))
    }
    as.integer(n_spec$all)
  }
  if (!is.null(spec$n$by) || !is.null(spec$n_clusters$by)) {
    given <- names((spec$n %||% spec$n_clusters)$by)
    unknown <- setdiff(given, strata)
    if (length(unknown)) cli::cli_abort("Sample sizes given for strata with no eligible units: {.val {unknown}}.")
  }

  if (spec$method == "srs") {
    pick <- integer(); prob <- numeric(); by_stratum <- list()
    for (h in strata) {
      rows <- which(ok & stratum == h)
      n_h <- n_for(spec$n, h)
      if (n_h > length(rows)) {
        cli::cli_abort("Stratum {.val {h}} has {length(rows)} eligible unit{?s}, fewer than the {n_h} asked for.")
      }
      s <- sampling::srswor(n_h, length(rows))
      pick <- c(pick, rows[s == 1])
      prob <- c(prob, rep(n_h / length(rows), n_h))
      by_stratum[[h]] <- list(eligible = length(rows), drawn = n_h)
    }
    units <- frame[pick, , drop = FALSE]
    units$incl_prob <- prob
    return(list(units = .eri_draw_tidy(units), unit_key = spec$id, by_stratum = by_stratum,
                short_clusters = NULL))
  }

  # Cluster designs: one row per eligible cluster, in order of first appearance.
  cl <- as.character(df[[spec$cluster]])
  mixed <- tapply(stratum[ok], cl[ok], function(x) length(unique(x)) > 1L)
  if (any(mixed)) {
    cli::cli_abort("Cluster{?s} {.val {names(mixed)[mixed]}} {?is/are} in more than one stratum.")
  }
  pick_cl <- character(); prob_cl <- numeric(); by_stratum <- list()
  for (h in strata) {
    rows <- which(ok & stratum == h)
    ids <- unique(cl[rows])
    n_h <- n_for(spec$n_clusters, h)
    if (n_h > length(ids)) {
      cli::cli_abort("Stratum {.val {h}} has {length(ids)} eligible cluster{?s}, fewer than the {n_h} asked for.")
    }
    if (is.null(spec$size)) {
      s <- sampling::srswor(n_h, length(ids))
      pik <- rep(n_h / length(ids), length(ids))
    } else {
      m <- if (identical(spec$size, ".units")) {
        as.numeric(table(factor(cl[rows], levels = ids)))
      } else {
        x <- df[[spec$size]][rows]
        if (!is.numeric(x) || anyNA(x) || any(x < 0)) {
          cli::cli_abort("Size column {.field {spec$size}} must be numeric, non-negative and complete on eligible rows.")
        }
        as.numeric(tapply(x, factor(cl[rows], levels = ids), sum))
      }
      if (sum(m > 0) < n_h) {
        cli::cli_abort("Stratum {.val {h}} has {sum(m > 0)} cluster{?s} with a size above 0, fewer than the {n_h} asked for.")
      }
      pik <- sampling::inclusionprobabilities(m, n_h)
      # UPsystematic() returns pik itself for units within 1e-6 of 0 or 1: those near 1 are taken.
      s <- as.integer(sampling::UPsystematic(pik) > 1 - 1e-6)
      if (sum(s) != n_h) {
        cli::cli_abort("The PPS draw in stratum {.val {h}} gave {sum(s)} cluster{?s}, not {n_h}. Please report this with the frame.")
      }
    }
    pick_cl <- c(pick_cl, ids[s == 1])
    prob_cl <- c(prob_cl, pik[s == 1])
    by_stratum[[h]] <- list(eligible_clusters = length(ids), drawn_clusters = n_h)
  }
  names(prob_cl) <- pick_cl

  if (is.null(spec$units_per_cluster)) {
    first <- which(ok)[!duplicated(cl[ok])]
    rows <- first[match(pick_cl, cl[first])]
    keep <- c(spec$cluster, spec$strata)
    units <- if (inherits(frame, "sf")) frame[rows, keep] else df[rows, keep, drop = FALSE]
    units$incl_prob_cluster <- unname(prob_cl)
    units$incl_prob <- unname(prob_cl)
    return(list(units = .eri_draw_tidy(units), unit_key = spec$cluster, by_stratum = by_stratum,
                short_clusters = NULL))
  }

  pick <- integer(); prob_w <- numeric(); prob_c <- numeric(); short <- character()
  for (c_id in pick_cl) {
    rows <- which(ok & cl == c_id)
    m <- min(spec$units_per_cluster, length(rows))
    if (m < spec$units_per_cluster) short <- c(short, c_id)
    s <- sampling::srswor(m, length(rows))
    pick <- c(pick, rows[s == 1])
    prob_w <- c(prob_w, rep(m / length(rows), m))
    prob_c <- c(prob_c, rep(prob_cl[[c_id]], m))
  }
  units <- frame[pick, , drop = FALSE]
  units$incl_prob_cluster <- prob_c
  units$incl_prob_within <- prob_w
  units$incl_prob <- prob_c * prob_w
  list(units = .eri_draw_tidy(units), unit_key = spec$id, by_stratum = by_stratum,
       short_clusters = if (length(short)) short else NULL)
}

.eri_draw_check_args <- function(frame, spec, label, seed, phase) {
  if (!is.data.frame(frame) || nrow(frame) == 0L) cli::cli_abort("{.arg frame} must be a data frame with rows.")
  if (!(is.character(label) && length(label) == 1L && grepl("^[A-Za-z0-9][A-Za-z0-9_-]*$", label))) {
    cli::cli_abort("{.arg label} must be one name of letters, digits, {.code -} and {.code _}.")
  }
  if (!(is.numeric(seed) && length(seed) == 1L && !is.na(seed) && seed == round(seed))) {
    cli::cli_abort("{.arg seed} must be one whole number.")
  }
  if (!.eri_draw_is_count(phase)) cli::cli_abort("{.arg phase} must be a positive whole number.")
  cols <- c(spec$id, spec$cluster, spec$strata, if (!identical(spec$size, ".units")) spec$size)
  missing <- setdiff(cols, names(frame))
  if (length(missing)) cli::cli_abort("{.arg frame} has no column{?s} {.field {missing}}.")
  for (col in c(spec$id, spec$cluster)) {
    if (anyNA(.eri_draw_as_df(frame)[[col]])) cli::cli_abort("Column {.field {col}} has missing values; every unit and cluster needs an id.")
  }
  if (!is.null(spec$id) && anyDuplicated(.eri_draw_as_df(frame)[[spec$id]])) {
    cli::cli_abort("Unit ids in {.field {spec$id}} are not unique.")
  }
  if (inherits(frame, "sf")) {
    nm <- setdiff(names(frame), attr(frame, "sf_column"))
    clash <- nm[duplicated(tolower(nm)) | tolower(nm) == "fid"]
    if (length(clash)) {
      cli::cli_abort("An {.cls sf} frame is saved as GeoPackage, which cannot keep column{?s} {.field {clash}} (a column named {.field fid}, or names that differ only in case). Rename {?it/them} first.")
    }
  }
  reserved <- intersect(names(frame), c(".eligible", ".excluded", "incl_prob", "incl_prob_cluster",
                                        "incl_prob_within", "draw_label", "draw_order"))
  if (length(reserved)) cli::cli_abort("{.arg frame} already has column{?s} {.field {reserved}}, which a draw adds.")
}

.eri_draw_is_count <- function(x) is.numeric(x) && all(!is.na(x)) && all(x >= 1) && all(x == round(x))

.eri_draw_n_spec <- function(n) {
  if (!.eri_draw_is_count(n) || length(n) == 0L) cli::cli_abort("Sample sizes must be positive whole numbers.")
  if (length(n) == 1L && is.null(names(n))) return(list(all = as.integer(n), by = NULL))
  if (is.null(names(n)) || any(!nzchar(names(n))) || anyDuplicated(names(n))) {
    cli::cli_abort("Give one sample size, or a vector named by stratum.")
  }
  list(all = NULL, by = as.list(stats::setNames(as.integer(n), names(n))))
}

.eri_draw_as_df <- function(frame) {
  if (inherits(frame, "sf")) sf::st_drop_geometry(frame) else as.data.frame(frame)
}

.eri_draw_strip <- function(frame) {
  frame[, setdiff(names(frame), c(".eligible", ".excluded")), drop = FALSE]
}

.eri_draw_tidy <- function(units) {
  rownames(units) <- NULL
  if (inherits(units, "sf")) units else tibble::as_tibble(units)
}

# The functions an eligibility rule may call. A rule is read back from draw.yaml, which anyone with
# write access to the project on Azure could edit, so only these run (#437 review).
.eri_draw_rule_functions <- c(
  "&", "|", "!", "&&", "||", "(", "==", "!=", "<", "<=", ">", ">=", "%in%", "+", "-", "*", "/",
  "is.na", "c", "nchar", "tolower", "toupper", "trimws", "startsWith", "endsWith", "grepl", "abs",
  "round", "floor", "ceiling", "as.numeric", "as.integer", "as.character", "ifelse"
)

.eri_draw_check_rule <- function(expr, cols) {
  bad <- character()
  walk <- function(e) {
    if (is.call(e)) {
      fn <- e[[1]]
      if (!is.symbol(fn) || !as.character(fn) %in% .eri_draw_rule_functions) bad <<- c(bad, deparse(fn)[1])
      for (a in as.list(e)[-1]) if (!missing(a)) walk(a)
    } else if (is.symbol(e)) {
      nm <- as.character(e)
      if (nzchar(nm) && !nm %in% c(cols, "T", "F")) bad <<- c(bad, nm)
    } else if (!(is.atomic(e) && length(e) <= 1L)) {
      bad <<- c(bad, class(e)[1])
    }
  }
  walk(expr)
  if (length(bad)) {
    allowed <- .eri_draw_rule_functions
    cli::cli_abort(c(
      "The eligibility rule may use only the frame's columns, literal values and simple functions.",
      "x" = "Not allowed: {.code {unique(bad)}}.",
      "i" = "Allowed functions: {.code {allowed}}."
    ))
  }
  invisible(TRUE)
}

# Evaluate a saved rule with only the frame's columns and the allowed functions in scope.
.eri_draw_eval_rule <- function(rule, frame) {
  expr <- rlang::parse_expr(rule)
  .eri_draw_check_rule(expr, names(frame))
  out <- rlang::eval_tidy(expr, data = .eri_draw_as_df(frame), env = baseenv())
  if (!is.logical(out) || !(length(out) %in% c(1L, nrow(frame)))) {
    cli::cli_abort("The eligibility rule must give TRUE or FALSE for each row.")
  }
  rep_len(out %in% TRUE, nrow(frame))
}

# Rows of `frame` drawn in earlier draws `exclude`, matched on each earlier draw's unit key.
.eri_draw_excluded <- function(frame, exclude, path) {
  out <- rep(FALSE, nrow(frame))
  if (is.null(exclude)) return(out)
  df <- .eri_draw_as_df(frame)
  for (lbl in exclude) {
    prior <- eri_draw_read(lbl, path)
    key <- prior$spec$design$unit_key
    if (!key %in% names(df)) {
      cli::cli_abort("Draw {.val {lbl}} drew units by {.field {key}}, which {.arg frame} does not have.")
    }
    out <- out | as.character(df[[key]]) %in% as.character(prior$units[[key]])
  }
  out
}

.eri_draw_report <- function(record) {
  e <- record$eligibility
  cli::cli_alert_info(
    "Draw {.val {record$label}} ({record$method}, seed {record$seed}): {record$units$rows} drawn from {e$n_eligible - e$n_excluded} available of {e$n_frame} in the frame."
  )
  if (length(record$short_clusters)) {
    cli::cli_alert_warning(
      "{length(record$short_clusters)} cluster{?s} had fewer eligible units than asked for and gave all of them: {.val {record$short_clusters}}."
    )
  }
}

.eri_draw_write_table <- function(x, file) {
  if (inherits(x, "sf")) sf::st_write(x, file, quiet = TRUE, delete_dsn = TRUE) else arrow::write_parquet(x, file)
}

.eri_draw_read_table <- function(file) {
  if (grepl("[.]gpkg$", file)) {
    tibble::as_tibble(sf::st_read(file, quiet = TRUE)) |> sf::st_as_sf()
  } else {
    # mmap = FALSE: a memory-mapped file stays locked on Windows while the result is in use.
    tibble::as_tibble(arrow::read_parquet(file, mmap = FALSE))
  }
}

# Write the three files to a staging folder, upload them, then move them into the project and
# register the draw. A failed upload leaves nothing behind, so the same label can be tried again.
.eri_draw_save <- function(snapshot, units, record, manifest, path, data_con) {
  stage <- tempfile("draw-")
  dir.create(stage)
  withr::defer(unlink(stage, recursive = TRUE))
  .eri_draw_write_table(snapshot, file.path(stage, record$frame$file))
  units_out <- units
  attr(units_out, "eri_draw") <- NULL
  .eri_draw_write_table(units_out, file.path(stage, record$units$file))
  con <- .eri_research_con(data_con)
  record$created_by <- .eri_analyst_id(con)
  record$frame$md5 <- unname(tools::md5sum(file.path(stage, record$frame$file)))
  record$units$md5 <- unname(tools::md5sum(file.path(stage, record$units$file)))
  yaml::write_yaml(record, file.path(stage, "draw.yaml"))

  azure_dir <- paste0(manifest$azure_path, "sampling/", record$label, "/")
  # Another clone may have recorded this label already: never write over a draw on Azure.
  if (isTRUE(AzureStor::storage_file_exists(con, paste0(azure_dir, "draw.yaml")))) {
    cli::cli_abort(c(
      "Draw {.val {record$label}} already exists on Azure at {.path {azure_dir}}.",
      "i" = "Someone recorded it from another copy of the project. Pull it, or give this draw a new label."
    ))
  }

  # Upload, copy into the project and register as one step: on any failure, remove what was
  # written so nothing half-recorded is left and the label can be tried again.
  files <- c(record$frame$file, record$units$file, "draw.yaml")
  dest <- file.path(path, "sampling", record$label)
  uploaded <- character()
  tryCatch({
    .eri_create_azure_dir(con, azure_dir)
    for (f in files) {
      # Re-check each file just before writing it, to narrow the window for another clone drawing
      # the same label at the same moment; a file found here is not ours and is never deleted.
      if (isTRUE(AzureStor::storage_file_exists(con, paste0(azure_dir, f)))) {
        stop("another copy of the project is recording this label at the same time")
      }
      .eri_blob_write(con, file.path(stage, f), paste0(azure_dir, f))
      uploaded <- c(uploaded, paste0(azure_dir, f))
    }
    dir.create(dest, recursive = TRUE)
    if (!all(file.copy(file.path(stage, files), dest))) stop("could not copy the files to ", dest)
    .eri_draw_register(manifest, record, azure_dir, path)
  }, error = function(e) {
    for (u in uploaded) try(AzureStor::delete_storage_file(con, u, confirm = FALSE), silent = TRUE)
    unlink(dest, recursive = TRUE)
    cli::cli_abort(c("Draw {.val {record$label}} was not saved: {conditionMessage(e)}",
                     "i" = "Nothing was kept. The same label can be used again."))
  })
  cli::cli_alert_success("Draw {.val {record$label}} saved to {.path {dest}} and {.path {azure_dir}}.")
  invisible(record)
}

.eri_draw_register <- function(manifest, record, azure_dir, path) {
  manifest$draws <- c(manifest$draws %||% list(), list(list(
    label      = record$label,
    phase      = record$phase,
    method     = record$method,
    n_drawn    = record$units$rows,
    local_path = paste0("sampling/", record$label),
    azure_path = azure_dir,
    created_at = record$created_at,
    created_by = record$created_by
  )))
  .eri_research_write_manifest(manifest, path)
}

#### Building frame from OpenStreetMap ####

#' Build a building frame from an OpenStreetMap extract
#'
#' Reads the buildings (closed ways and relations tagged `building`) from an OpenStreetMap extract,
#' for example a country `.osm.pbf` from Geofabrik, and keeps those inside `boundary`. Each
#' building keeps its OSM id, version and edit time, so the frame records exactly which edit of the
#' map it used. Pass the result to [eri_draw_srs()] or [eri_draw_clusters()]: the draw saves the
#' frame and the extract's details with it.
#'
#' Reading uses GDAL's OSM driver through `sf`, with the package's `inst/gdal/osmconf.ini`
#' (GDAL's default with `osm_version` and `osm_timestamp` switched on).
#'
#' @param pbf `chr` Path to an OpenStreetMap extract (`.osm.pbf` or `.osm`).
#' @param boundary `sf` or `NULL` Polygons to keep buildings inside, such as a study area from
#'   [eri_spatial_load()]. A building is kept when a point on its surface falls inside. `NULL`
#'   keeps every building in the extract.
#' @returns An `sf` of building polygons (WGS 84) with columns `osm_id` (`"w123"` for a way,
#'   `"r123"` for a relation), `osm_version`, `osm_timestamp`, `building`, and `lon` / `lat` of a
#'   point on each building's surface. Attribute `"eri_source"` records the extract's file name,
#'   MD5, newest edit time and the GDAL version.
#' @family recorded draws
#' @examples
#' \dontrun{
#' sw <- eri_spatial_load("dr", level = 2) |> dplyr::filter(adm2_name %in% c("Barahona", "Bahoruco"))
#' buildings <- eri_osm_buildings("dominican-republic-latest.osm.pbf", boundary = sw)
#' }
#' @export
eri_osm_buildings <- function(pbf, boundary = NULL) {
  if (!(is.character(pbf) && length(pbf) == 1L && file.exists(pbf))) {
    cli::cli_abort("{.arg pbf} must be the path of an existing OpenStreetMap extract.")
  }
  if (!is.null(boundary) && !inherits(boundary, "sf")) cli::cli_abort("{.arg boundary} must be an {.cls sf} object or {.code NULL}.")
  conf <- system.file("gdal", "osmconf.ini", package = "erifunctions", mustWork = TRUE)

  out_gpkg <- tempfile(fileext = ".gpkg")
  withr::defer(unlink(out_gpkg))
  opts <- c("-f", "GPKG", "-where", "building IS NOT NULL")
  if (!is.null(boundary)) {
    bb <- sf::st_bbox(sf::st_transform(boundary, 4326))
    opts <- c(opts, "-spat", as.character(unname(bb[c("xmin", "ymin", "xmax", "ymax")])))
  }
  sf::gdal_utils("vectortranslate", source = pbf, destination = out_gpkg,
                 options = c(opts, "multipolygons"), config_options = c(OSM_CONFIG_FILE = conf),
                 quiet = TRUE)
  b <- sf::st_read(out_gpkg, quiet = TRUE)
  b <- sf::st_transform(b, 4326)

  # Planar geometry for point-on-surface and the containment test, as GDAL and GEOS do it.
  s2_was <- suppressMessages(sf::sf_use_s2(FALSE))
  withr::defer(suppressMessages(sf::sf_use_s2(s2_was)))
  pts <- suppressWarnings(suppressMessages(sf::st_point_on_surface(sf::st_geometry(b))))
  if (!is.null(boundary) && nrow(b) > 0L) {
    area <- sf::st_union(sf::st_transform(boundary, 4326))
    inside <- lengths(suppressMessages(sf::st_intersects(pts, area))) > 0L
    b <- b[inside, ]
    pts <- pts[inside]
  }

  way <- if ("osm_way_id" %in% names(b)) b$osm_way_id else rep(NA_character_, nrow(b))
  rel <- if ("osm_id" %in% names(b)) b$osm_id else rep(NA_character_, nrow(b))
  xy <- sf::st_coordinates(pts)
  res <- sf::st_sf(
    osm_id        = ifelse(!is.na(way) & nzchar(way), paste0("w", way), paste0("r", rel)),
    osm_version   = suppressWarnings(as.integer(b$osm_version)),
    osm_timestamp = .eri_osm_utc(b$osm_timestamp),
    building      = as.character(b$building),
    lon           = if (nrow(b)) xy[, "X"] else numeric(),
    lat           = if (nrow(b)) xy[, "Y"] else numeric(),
    geometry      = sf::st_geometry(b)
  )
  attr(res, "eri_source") <- list(
    file           = basename(pbf),
    md5            = unname(tools::md5sum(pbf)),
    newest_edit    = if (any(!is.na(res$osm_timestamp))) max(res$osm_timestamp, na.rm = TRUE) else NA_character_,
    gdal           = unname(sf::sf_extSoftVersion()["GDAL"]),
    built_at       = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    boundary_units = if (is.null(boundary)) NULL else nrow(boundary)
  )
  cli::cli_alert_info("{nrow(res)} building{?s} from {.file {basename(pbf)}}{if (!is.null(boundary)) ' inside the boundary' else ''}.")
  res
}

# OSM edit times as UTC ISO 8601 text, whatever type and time zone the driver returned.
.eri_osm_utc <- function(x) {
  if (inherits(x, "POSIXt")) return(ifelse(is.na(x), NA_character_, format(x, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")))
  x <- as.character(x)
  # Each value on its own: one export can mix formats.
  parsed <- as.POSIXct(rep(NA_real_, length(x)), tz = "UTC")
  for (fmt in c("%Y-%m-%dT%H:%M:%OSZ", "%Y/%m/%d %H:%M:%OS", "%Y-%m-%d %H:%M:%OS")) {
    todo <- is.na(parsed) & !is.na(x)
    if (any(todo)) parsed[todo] <- as.POSIXct(x[todo], format = fmt, tz = "UTC")
  }
  ifelse(is.na(parsed), x, format(parsed, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))
}
