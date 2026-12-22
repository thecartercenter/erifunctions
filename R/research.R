#### Research project scaffolding ####

.ERI_RESEARCH_AZURE_ROOT <- "research"

#' @keywords internal
.eri_research_con <- function(data_con) {
  if (!is.null(data_con)) return(data_con)
  suppressMessages(
    get_azure_storage_connection(
      storage_name = Sys.getenv("ERIFUNCTIONS_DATA_STORAGE_NAME", unset = "data")
    )
  )
}

#' @keywords internal
.eri_research_yaml_path <- function(path) file.path(path, "research.yaml")

#' @keywords internal
.eri_research_read_manifest <- function(path) {
  yaml_path <- .eri_research_yaml_path(path)
  if (!file.exists(yaml_path)) {
    cli::cli_abort("No {.file research.yaml} found in {.path {path}}. Run {.fn eri_research_init} first.")
  }
  yaml::read_yaml(yaml_path)
}

#' @keywords internal
.eri_research_write_manifest <- function(manifest, path) {
  yaml::write_yaml(manifest, .eri_research_yaml_path(path))
}

#### eri_research_init ####

#' Initialise a new research project
#'
#' Creates the local project scaffold (`data/`, `figs/`, `outputs/` directories plus a
#' `research.yaml` manifest) and the corresponding `research/{project_name}/` directory
#' in the `data/` Azure blob. Run once at the start of a new study.
#'
#' @param project_name `chr` Short identifier for the project (e.g. `"dr_irs_2024"`).
#'   Used as the Azure directory name and the primary key in the manifest.
#' @param country `chr` Country code (e.g. `"dr"`).
#' @param disease `chr` Disease name (e.g. `"malaria"`).
#' @param description `chr` Human-readable description of the research question.
#' @param path `chr` Local directory in which to scaffold the project. Defaults to `getwd()`.
#' @param data_con Azure container object for the `data/` blob. If `NULL`, connects automatically.
#' @param dry_run `lgl` If `TRUE`, print what would be created without writing anything. Default `FALSE`.
#' @returns Path to the `research.yaml` file (invisibly), or `NULL` for `dry_run`.
#' @examples
#' \dontrun{
#' eri_research_init(
#'   project_name = "dr_irs_2024",
#'   country      = "dr",
#'   disease      = "malaria",
#'   description  = "ITS analysis of IRS impact on malaria incidence in Dominican Republic"
#' )
#' }
#' @export
eri_research_init <- function(
    project_name,
    country,
    disease,
    description,
    path     = getwd(),
    data_con = NULL,
    dry_run  = FALSE
) {
  yaml_path <- .eri_research_yaml_path(path)

  if (file.exists(yaml_path)) {
    existing <- yaml::read_yaml(yaml_path)
    if (identical(existing$project_name, project_name)) {
      cli::cli_abort(
        "Project {.val {project_name}} already exists at {.path {path}}. \\
         Use {.fn eri_research_resume} to reconnect."
      )
    }
  }

  azure_path <- paste0(.ERI_RESEARCH_AZURE_ROOT, "/", project_name, "/")
  local_dirs <- file.path(path, c("data", "figs", "outputs"))

  if (dry_run) {
    cli::cli_inform(c(
      "i" = "Dry run -- nothing written.",
      " " = "Would create local dirs: {.path {local_dirs}}",
      " " = "Would write: {.path {yaml_path}}",
      " " = "Would create Azure dir: {.path {azure_path}}"
    ))
    return(invisible(NULL))
  }

  for (d in local_dirs) {
    if (!dir.exists(d)) dir.create(d, recursive = TRUE)
  }

  analyst <- .eri_analyst_id()
  manifest <- list(
    project_name   = project_name,
    country        = country,
    disease        = disease,
    description    = description,
    created_at     = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    created_by     = analyst,
    azure_path     = azure_path,
    pulled_data    = list(),
    artifacts_used = list(),
    log            = list(),
    snapshots      = list(),
    outputs        = list(),
    tags           = list()
  )
  .eri_research_write_manifest(manifest, path)

  data_con <- .eri_research_con(data_con)
  .eri_create_azure_dir(data_con, azure_path)

  cli::cli_alert_success(
    "Research project {.val {project_name}} initialised at {.path {path}}."
  )
  cli::cli_inform(c(
    " " = "Local dirs: {.path data/}, {.path figs/}, {.path outputs/}",
    " " = "Manifest:   {.path research.yaml}",
    " " = "Azure:      {.path {azure_path}}"
  ))
  .eri_task_epilogue("eri_research_init")
  invisible(yaml_path)
}

#### eri_research_resume ####

#' Resume a research project session
#'
#' Reads `research.yaml` from the project root, re-establishes the Azure connection,
#' and prints a session summary (last pull, last log entry, snapshot count). Call this
#' at the top of each work session instead of re-typing project context.
#'
#' @param path `chr` Local project root (must contain `research.yaml`). Defaults to `getwd()`.
#' @param data_con Azure container object for the `data/` blob. If `NULL`, connects automatically.
#' @returns The manifest list (invisibly).
#' @examples
#' \dontrun{
#' eri_research_resume()
#' }
#' @export
eri_research_resume <- function(path = getwd(), data_con = NULL) {
  manifest <- .eri_research_read_manifest(path)
  data_con <- .eri_research_con(data_con)

  last_pull <- if (length(manifest$pulled_data) > 0L) {
    pulls <- manifest$pulled_data
    utils::tail(vapply(pulls, function(p) rlang::`%||%`(p$pulled_at, ""), character(1L)), 1L)
  } else {
    "none"
  }

  last_log <- if (length(manifest$log) > 0L) {
    entries <- manifest$log
    last    <- entries[[length(entries)]]
    paste0("[", last$timestamp, "] ", last$note)
  } else {
    "no entries"
  }

  n_snapshots <- length(manifest$snapshots)

  cli::cli_inform(c(
    "v" = "Project: {.val {manifest$project_name}} ({manifest$country} / {manifest$disease})",
    " " = "Azure:      {.path {manifest$azure_path}}",
    " " = "Last pull:  {last_pull}",
    " " = "Last log:   {last_log}",
    " " = "Snapshots:  {n_snapshots}"
  ))

  invisible(manifest)
}

#### eri_research_log ####

#' Add an entry to the research lab notebook
#'
#' Appends a timestamped free-text note to the `log` section of `research.yaml`.
#' Use this to record decisions, observations, or status updates during analysis.
#'
#' @param note `chr` The text to log.
#' @param path `chr` Local project root (must contain `research.yaml`). Defaults to `getwd()`.
#' @returns `NULL` invisibly.
#' @examples
#' \dontrun{
#' eri_research_log("Ran ITS model -- negative binomial converged. Saving output.")
#' }
#' @export
eri_research_log <- function(note, path = getwd()) {
  manifest <- .eri_research_read_manifest(path)

  entry <- list(
    timestamp = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    note      = note
  )

  manifest$log <- c(manifest$log, list(entry))
  .eri_research_write_manifest(manifest, path)

  cli::cli_alert_success("Log entry added.")
  invisible(NULL)
}

#### eri_research_list ####

#' List all research projects in Azure
#'
#' Returns a tibble of projects under `research/` in the `data/` Azure blob.
#' Each row reflects what was recorded in the project's `research.yaml` at last upload.
#'
#' @param data_con Azure container object for the `data/` blob. If `NULL`, connects automatically.
#' @returns A tibble with columns: `project_name`, `azure_path`.
#' @examples
#' \dontrun{
#' eri_research_list()
#' }
#' @export
eri_research_list <- function(data_con = NULL) {
  data_con <- .eri_research_con(data_con)

  empty_result <- tibble::tibble(
    project_name = character(),
    azure_path   = character()
  )

  all_files <- tryCatch(
    AzureStor::list_storage_files(data_con, .ERI_RESEARCH_AZURE_ROOT, info = "name"),
    error = function(e) character(0L)
  )

  if (length(all_files) == 0L) {
    cli::cli_inform("No research projects found in Azure.")
    return(empty_result)
  }

  # Each project sits one level deep: research/{project_name}/
  project_dirs <- unique(
    sub(paste0("^", .ERI_RESEARCH_AZURE_ROOT, "/([^/]+).*$"), "\\1", all_files)
  )
  project_dirs <- project_dirs[nchar(project_dirs) > 0L]

  if (length(project_dirs) == 0L) {
    cli::cli_inform("No research projects found in Azure.")
    return(empty_result)
  }

  tibble::tibble(
    project_name = project_dirs,
    azure_path   = paste0(.ERI_RESEARCH_AZURE_ROOT, "/", project_dirs, "/")
  )
}

#### eri_research_pull ####

#' Pull data from Azure into a research project
#'
#' Downloads files from Azure into a local destination and records every pull in
#' `research.yaml` for provenance. Two modes:
#'
#' - **Canonical**: supply `country`, `disease`, and `data_source` (optionally a
#'   `data_type` measure) to pull from the standard processed layer
#'   (`{country}/{disease}/{data_source}/{data_type}/processed/`, per ADR-0012).
#' - **Path**: supply `path` to pull any Azure location (e.g. `"data/spatial/dom_admin_boundaries/"`).
#'
#' For non-standard external files not yet in Azure, upload them first with
#' [eri_artifact_upload()], then pull with [eri_artifact_pull()].
#'
#' @param country `chr` or `NULL` Country code (e.g. `"dr"`). Used with `disease` and `data_source`.
#' @param disease `chr` or `NULL` Disease name (e.g. `"malaria"`). Used with `country` and `data_source`.
#' @param data_source `chr` or `NULL` The channel (`"surveillance"`, `"programmatic"`,
#'   `"research"`). Used with `country` and `disease`. The catalog ([eri_catalog_query()])
#'   reports this column, so a pull uses the same coordinates a discovery query returns.
#' @param data_type `chr` or `NULL` The measure (e.g. `"case"`, `"aggregate"`, `"treatment"`,
#'   `"tas"`). Optional — `NULL` pulls the four-axis channel-level processed layer.
#'   **Back-compat:** if only `data_type` is given (the pre-ADR-0012 form where it held the
#'   channel), it is treated as `data_source`.
#' @param path `chr` or `NULL` Explicit Azure blob path to download from. Mutually exclusive with canonical args.
#' @param dest `chr` or `NULL` Local directory to download files into. Defaults to `data/` inside `getwd()`.
#' @param data_con Azure container object for the `data/` blob. If `NULL`, connects automatically.
#' @param progress `lgl` If `TRUE`, show a per-file byte progress bar (use for a few large files,
#'   e.g. a LandScan raster). Default `FALSE` uses one compact progress bar across all files.
#' @param pattern `chr` or `NULL` A regular expression matched against each file's name (not its
#'   folder). Only matching files are pulled and recorded, so a project that needs one form from a
#'   shared raw folder does not also pull its siblings. `NULL` (default) pulls every file. A pull
#'   with a pattern is recorded separately from a pull of the same folder with another pattern.
#' @returns Character vector of local file paths downloaded (invisibly).
#' @examples
#' \dontrun{
#' # Pull canonical processed data using the coordinates the catalog reports
#' eri_research_pull(country = "dr", disease = "malaria",
#'                   data_source = "surveillance", data_type = "case")
#'
#' # Four-axis (channel only, no measure)
#' eri_research_pull(country = "dr", disease = "malaria", data_source = "surveillance")
#'
#' # Pull standard spatial reference files
#' eri_research_pull(path = "spatial/dom_admin_boundaries")
#'
#' # Pull one form's tables (main table and repeats) from a shared raw folder
#' eri_research_pull(path = "ht/lf/research/raw", pattern = "^miragoane_pvs_hh(-.*)?[.]parquet$")
#' }
#' @export
eri_research_pull <- function(
    country     = NULL,
    disease     = NULL,
    data_source = NULL,
    data_type   = NULL,
    path        = NULL,
    dest        = NULL,
    data_con    = NULL,
    progress    = FALSE,
    pattern     = NULL
) {
  if (!is.null(pattern) && !(is.character(pattern) && length(pattern) == 1L && !is.na(pattern) && nzchar(pattern))) {
    cli::cli_abort("{.arg pattern} must be a single regular expression, or {.code NULL}.")
  }
  # Back-compat: before ADR-0012 the canonical channel was passed as `data_type`.
  # If only `data_type` is supplied, treat it as the channel (`data_source`) with
  # no measure, so legacy calls keep resolving to the same processed path.
  if (is.null(data_source) && !is.null(data_type)) {
    data_source <- data_type
    data_type   <- NULL
  }

  has_canonical <- !is.null(country) && !is.null(disease) && !is.null(data_source)
  has_path      <- !is.null(path)

  if (!has_canonical && !has_path) {
    cli::cli_abort(
      "Supply either {.arg country} + {.arg disease} + {.arg data_source} (optionally {.arg data_type}), or {.arg path}."
    )
  }
  if (has_canonical && has_path) {
    cli::cli_abort(
      "Supply either canonical args ({.arg country}/{.arg disease}/{.arg data_source}/{.arg data_type}) or {.arg path}, not both."
    )
  }

  azure_path <- if (has_canonical) {
    # eri_data_path builds the four-axis path when data_type is NULL, five-axis otherwise.
    eri_data_path(country, disease, data_source, data_type, "processed")
  } else {
    path
  }

  data_con   <- .eri_research_con(data_con)
  local_dest <- if (!is.null(dest)) dest else file.path(getwd(), "data")
  if (!dir.exists(local_dest)) dir.create(local_dest, recursive = TRUE)

  # A path may point at a single file (e.g. a spatial boundary) or a directory of
  # files. Handle the single-file case directly; otherwise list the directory.
  is_single_file <- isTRUE(tryCatch(
    AzureStor::storage_file_exists(data_con, azure_path),
    error = function(e) FALSE
  ))

  if (is_single_file) {
    file_names <- azure_path
  } else {
    all_names <- tryCatch(
      AzureStor::list_storage_files(data_con, azure_path, info = "name"),
      error = function(e) {
        cli::cli_abort("Could not list {.path {azure_path}}: {conditionMessage(e)}")
      }
    )

    # Keep only files (no trailing slash / no directory entries)
    file_names <- all_names[!grepl("/$", all_names) & nchar(basename(all_names)) > 0L]

    if (length(file_names) == 0L) {
      cli::cli_warn("No files found at {.path {azure_path}}.")
      return(invisible(character(0L)))
    }
  }

  if (!is.null(pattern)) {
    file_names <- file_names[grepl(pattern, basename(file_names))]
    if (length(file_names) == 0L) {
      cli::cli_warn("No file at {.path {azure_path}} matches {.arg pattern} {.val {pattern}}.")
      return(invisible(character(0L)))
    }
  }

  # Update-with-archival (issue #148): if a target file already exists locally, move the prior
  # version into <dest>/_archive/<timestamp>/ before overwriting, so an update is reversible and
  # snapshots/tags can still capture the superseded input.
  target_paths <- file.path(local_dest, basename(file_names))
  existing     <- target_paths[file.exists(target_paths)]
  archived_to  <- NULL
  if (length(existing) > 0L) {
    archived_to <- file.path(local_dest, "_archive", format(Sys.time(), "%Y%m%dT%H%M%SZ", tz = "UTC"))
    dir.create(archived_to, recursive = TRUE, showWarnings = FALSE)
    file.rename(existing, file.path(archived_to, basename(existing)))
    cli::cli_alert_info("Archived {length(existing)} prior version{?s} to {.path {archived_to}}.")
  }

  local_paths <- file.path(local_dest, basename(file_names))
  if (isTRUE(progress)) {
    # Large transfer(s) (e.g. the ~100 MB LandScan raster): keep AzureStor's byte progress bar so
    # the user can see a long single download is alive.
    for (i in seq_along(file_names)) {
      .eri_blob_read(data_con, file_names[[i]], local_paths[[i]], progress = TRUE)
    }
  } else {
    .eri_blob_transfer_many(data_con, file_names, local_paths, direction = "download")
  }

  research_yaml <- file.path(getwd(), "research.yaml")
  if (file.exists(research_yaml)) {
    .eri_research_record_pull(azure_path, local_paths, local_dest, research_yaml, archived_to = archived_to,
                              pattern = pattern)
  }

  cli::cli_alert_success(
    "Pulled {length(local_paths)} file{?s} from {.path {azure_path}} to {.path {local_dest}}."
  )
  invisible(local_paths)
}

#' @keywords internal
.eri_research_record_pull <- function(azure_path, local_paths, local_dest, yaml_path, archived_to = NULL,
                                      pattern = NULL) {
  tryCatch({
    manifest <- yaml::read_yaml(yaml_path)
    if (is.null(manifest$pulled_data)) manifest$pulled_data <- list()

    now <- format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
    entry <- list(
      azure_path = azure_path,
      files      = as.list(basename(local_paths)),
      local_dest = local_dest,
      pulled_at  = now
    )
    if (!is.null(pattern)) entry$pattern <- pattern
    if (!is.null(archived_to)) entry$archived_prev <- archived_to

    # Dedup (issue #9): a re-pull of the same source REPLACES its record rather than appending a
    # duplicate; carry forward the first-pull time and an update counter for provenance.
    same <- vapply(manifest$pulled_data, function(e) {
      identical(e$azure_path, azure_path) && identical(e$local_dest, local_dest) &&
        identical(e$pattern, pattern)
    }, logical(1L))
    # A pull with another pattern (or none) into the same folder may cover some of the same files
    # (#436 review). Each local file belongs to the pull that last wrote it: move it off the older
    # record, and drop a record left with no files, so no two records claim one file.
    new_files <- basename(local_paths)
    for (i in which(!same)) {
      e <- manifest$pulled_data[[i]]
      if (!identical(e$azure_path, azure_path) || !identical(e$local_dest, local_dest)) next
      kept <- setdiff(unlist(e$files), new_files)
      if (length(kept) < length(unlist(e$files))) {
        manifest$pulled_data[[i]]$files <- if (length(kept)) as.list(kept) else NULL
        cli::cli_alert_info(
          "{length(unlist(e$files)) - length(kept)} file{?s} now come{?s/} from this pull, not the earlier pull of {.path {azure_path}}{if (!is.null(e$pattern)) paste0(' (pattern ', e$pattern, ')') else ''}."
        )
      }
    }
    emptied <- vapply(manifest$pulled_data, function(e) {
      identical(e$azure_path, azure_path) && identical(e$local_dest, local_dest) && length(e$files) == 0L
    }, logical(1L))
    manifest$pulled_data <- manifest$pulled_data[!emptied]
    same <- same[!emptied]

    if (any(same)) {
      prev <- manifest$pulled_data[[which(same)[1L]]]
      entry$first_pulled_at <- rlang::`%||%`(prev$first_pulled_at, prev$pulled_at)
      entry$update_count    <- rlang::`%||%`(prev$update_count, 0L) + 1L
      # Drop ALL existing records for this source (collapses any pre-existing duplicates), then
      # append the single current one.
      manifest$pulled_data <- c(manifest$pulled_data[!same], list(entry))
    } else {
      manifest$pulled_data <- c(manifest$pulled_data, list(entry))
    }
    yaml::write_yaml(manifest, yaml_path)
  }, error = function(e) {
    cli::cli_warn("Could not update research.yaml: {conditionMessage(e)}")
  })
}

#### eri_research_status ####

#' Report the data state of a research project
#'
#' Summarises every input the project depends on -- pulls (with update counts and whether a prior
#' version was archived) and artifacts -- plus the output/snapshot/tag counts and any boundary
#' promotions the project has made to the canonical `/spatial` store, from `research.yaml`.
#' One place to answer "what does this study depend on, and is any of it stale?". With
#' `check_remote = TRUE`, flags inputs whose Azure source is newer than the local copy.
#'
#' @param path `chr` Local project root (must contain `research.yaml`). Defaults to `getwd()`.
#' @param check_remote `lgl` If `TRUE`, compare each pulled input against its Azure source and flag
#'   newer upstream versions (best-effort; needs a connection). Default `FALSE`.
#' @param data_con Azure container for the `data/` blob; used only when `check_remote`. If `NULL`, connects automatically.
#' @returns A tibble of tracked inputs (invisibly).
#' @examples
#' \dontrun{
#' eri_research_status()
#' eri_research_status(check_remote = TRUE)
#' }
#' @export
eri_research_status <- function(path = getwd(), check_remote = FALSE, data_con = NULL) {
  `%||%`   <- rlang::`%||%`
  manifest <- .eri_research_read_manifest(path)
  pulls    <- manifest$pulled_data %||% list()
  arts     <- manifest$artifacts_used %||% list()
  promos   <- manifest$promoted_data %||% list()

  inputs <- tibble::tibble(
    kind      = c(rep("pull", length(pulls)), rep("artifact", length(arts))),
    source    = c(vapply(pulls, function(e) e$azure_path %||% NA_character_, character(1L)),
                  vapply(arts,  function(e) e$azure_path %||% e$name %||% NA_character_, character(1L))),
    pulled_at = c(vapply(pulls, function(e) e$pulled_at %||% NA_character_, character(1L)),
                  vapply(arts,  function(e) e$pulled_at %||% NA_character_, character(1L))),
    updates   = c(vapply(pulls, function(e) as.integer(e$update_count %||% 0L), integer(1L)),
                  rep(NA_integer_, length(arts))),
    archived  = c(vapply(pulls, function(e) !is.null(e$archived_prev), logical(1L)),
                  rep(NA, length(arts)))
  )

  if (isTRUE(check_remote) && length(pulls) > 0L) {
    con <- .eri_research_con(data_con)
    avail <- rep(NA, nrow(inputs))
    for (i in seq_along(pulls)) {
      ap <- pulls[[i]]$azure_path; pat <- pulls[[i]]$pulled_at
      avail[i] <- tryCatch({
        info <- AzureStor::list_storage_files(con, ap, info = "all")
        # A pull with a pattern depends only on the files it matches, not their siblings (#415).
        if (!is.null(pulls[[i]]$pattern)) info <- info[grepl(pulls[[i]]$pattern, basename(info$name)), , drop = FALSE]
        # A pull does not depend on files another pull of the folder (another pattern) now owns.
        # Same-pattern duplicates from before #9 share their files and must not cancel each other.
        others <- unlist(lapply(pulls[-i], function(e) {
          if (identical(e$azure_path, ap) && identical(e$local_dest, pulls[[i]]$local_dest) &&
              !identical(e$pattern, pulls[[i]]$pattern)) unlist(e$files)
        }))
        if (length(others)) info <- info[!basename(info$name) %in% others, , drop = FALSE]
        rm_mtime <- suppressWarnings(max(as.POSIXct(info$lastModified), na.rm = TRUE))
        !is.na(rm_mtime) && rm_mtime > as.POSIXct(pat, tz = "UTC")
      }, error = function(e) NA)
    }
    inputs$update_available <- avail
  }

  cli::cli_h1("Research project: {manifest$project_name} ({manifest$country}/{manifest$disease})")
  # Outputs: the current version of each, plus how many earlier uploads research.yaml lists
  # (#377). Not "versions kept": duplicates from before #377 were overwritten, not archived.
  n_superseded    <- length(manifest$outputs %||% list()) - length(.eri_research_current_outputs(manifest))
  n_archived_note <- if (n_superseded > 0L) paste0(" (+", n_superseded, " earlier upload", if (n_superseded == 1L) "" else "s", ")") else ""
  cli::cli_inform(c(
    "*" = "{nrow(inputs)} tracked input{?s} ({sum(inputs$kind == 'pull')} pull{?s}, {sum(inputs$kind == 'artifact')} artifact{?s})",
    "*" = "{length(.eri_research_current_outputs(manifest))} output{?s}{n_archived_note}, {length(manifest$snapshots %||% list())} snapshot{?s}, {length(manifest$tags %||% list())} tag{?s}, {length(promos)} promotion{?s}"
  ))
  if (nrow(inputs) > 0L) print(inputs)
  # Promotions are outbound (project -> canonical /spatial), so they are summarised here rather
  # than mixed into the inbound `inputs` table.
  if (length(promos) > 0L) {
    cli::cli_inform("Promotions to canonical:")
    for (p in promos) {
      cli::cli_inform(
        "  {.val {p$country}} adm{p$level} -> {.path {p$azure_path}} ({p$promoted_at}{if (isTRUE(p$replaced)) ', replaced' else ''})"
      )
    }
  }
  invisible(inputs)
}

#### Output upload helpers (issue #377) ####

# Where a local figure goes under outputs/figs/: its path relative to the project root, with a
# leading `figs/` (or `outputs/figs/`) dropped (so `figs/deck/es/forest.png` -> `deck/es/forest.png`,
# and a flat `figs/its.png` keeps its old place, `its.png`). Using basename() alone made same-named
# figures in different folders overwrite each other. A file outside the project falls back to its
# name, with a warning.
.eri_research_figure_relpath <- function(local_path, path) {
  norm <- function(p) normalizePath(p, winslash = "/", mustWork = TRUE)
  root <- paste0(sub("/+$", "", norm(path)), "/")
  file <- norm(local_path)
  inside <- if (.Platform$OS.type == "windows") startsWith(tolower(file), tolower(root)) else startsWith(file, root)
  if (!inside) {
    cli::cli_warn(c(
      "{.path {local_path}} is outside the project folder, so it is uploaded by name only ({.file {basename(file)}}).",
      "i" = "A figure with the same name from elsewhere would replace it. Keep figures inside the project, e.g. under {.path figs/}."
    ))
    return(basename(file))
  }
  sub("^(outputs/)?figs/", "", substring(file, nchar(root) + 1L), ignore.case = TRUE)
}

# Uploads `src` to `azure_path` (under the project's outputs/) and records `entry` in
# research.yaml. If a blob is already at `azure_path`, it is first copied to
# outputs/_archive/<timestamp>/<same relative path>, so a re-upload never destroys the version an
# earlier entry (or a tag) refers to -- the ADR-0009 pull rule, applied to outputs. Earlier
# entries for the same path are marked `superseded_at`; the most recent of them gets
# `archived_to`, the copy of its blob. (Entries overwritten before #377 have no archive.)
.eri_research_put_output <- function(con, manifest, src, azure_path, entry, path) {
  outputs_root <- paste0(manifest$azure_path, "outputs/")
  archived_to  <- NULL
  if (AzureStor::storage_file_exists(con, azure_path)) {
    # Two re-uploads within the same second would share a timestamp; never overwrite an archive.
    rel         <- substring(azure_path, nchar(outputs_root) + 1L)
    ts          <- format(Sys.time(), "%Y%m%dT%H%M%SZ", tz = "UTC")
    archived_to <- paste0(outputs_root, "_archive/", ts, "/", rel)
    k <- 1L
    while (AzureStor::storage_file_exists(con, archived_to)) {
      k <- k + 1L
      archived_to <- paste0(outputs_root, "_archive/", ts, "-", k, "/", rel)
    }
    tmp <- tempfile()
    withr::defer(unlink(tmp))
    .eri_blob_read(con, azure_path, tmp)
    .eri_create_azure_dir(con, dirname(archived_to))
    .eri_blob_write(con, tmp, archived_to)
    cli::cli_alert_info("Archived the previous version to {.path {archived_to}}.")
  }

  .eri_create_azure_dir(con, dirname(azure_path))
  .eri_blob_write(con, src, azure_path)

  if (!is.null(archived_to)) entry$archived_prev <- archived_to
  outs    <- manifest$outputs %||% list()
  current <- which(vapply(outs, function(o) identical(o$azure_path, azure_path) && is.null(o$superseded_at),
                          logical(1L)))
  for (i in current) outs[[i]]$superseded_at <- entry$uploaded_at
  if (!is.null(archived_to) && length(current) > 0L) outs[[max(current)]]$archived_to <- archived_to
  manifest$outputs <- c(outs, list(entry))
  .eri_research_write_manifest(manifest, path)
  invisible(archived_to)
}

# The project's current outputs: each output path's latest entry that has not been superseded.
# Manifests written before #377 can list the same path several times (the blob was silently
# overwritten), so only the last of those counts. Entries with no Azure path are kept as they are.
.eri_research_current_outputs <- function(manifest) {
  outs <- Filter(function(o) is.null(o$superseded_at), manifest$outputs %||% list())
  if (length(outs) == 0L) return(list())
  paths <- vapply(outs, function(o) if (is.character(o$azure_path) && length(o$azure_path) == 1L) o$azure_path
                                    else NA_character_, character(1L))
  outs[is.na(paths) | !duplicated(paths, fromLast = TRUE)]
}

# The outputs a tag freezes: the current outputs, copied to <tag_dir>/outputs/<path relative to
# outputs/>. Each returned entry gains `frozen_path`; if the copy failed (e.g. the blob was
# deleted) the entry is left without one, with a warning. (Not NA: yaml writes that as
# ".na.character".)
.eri_research_freeze_outputs <- function(con, manifest, tag_dir) {
  outputs_root <- paste0(manifest$azure_path, "outputs/")
  outs <- .eri_research_current_outputs(manifest)
  if (length(outs) == 0L) return(list())

  lapply(outs, function(o) {
    if (!is.character(o$azure_path) || length(o$azure_path) != 1L) {
      cli::cli_warn("An output in {.file research.yaml} ({.val {o$filename %||% 'unnamed'}}) has no Azure path, so it can't be copied into the tag.")
      return(o)
    }
    rel  <- if (startsWith(o$azure_path, outputs_root)) substring(o$azure_path, nchar(outputs_root) + 1L)
            else basename(o$azure_path)
    dest <- paste0(tag_dir, "outputs/", rel)
    tmp  <- tempfile()
    on.exit(unlink(tmp), add = TRUE)
    ok <- tryCatch({
      .eri_blob_read(con, o$azure_path, tmp)
      .eri_create_azure_dir(con, dirname(dest))
      .eri_blob_write(con, tmp, dest)
      TRUE
    }, error = function(e) {
      cli::cli_warn(c(
        "Could not copy output {.path {o$azure_path}} into the tag: {conditionMessage(e)}",
        "i" = "The tag records its path, but not a frozen copy."
      ))
      FALSE
    })
    if (ok) o$frozen_path <- dest
    o
  })
}

#### eri_research_upload_figure ####

#' Upload a figure to the research project outputs in Azure
#'
#' Uploads a local figure file to `research/{project_name}/outputs/figs/` in the
#' `data/` Azure blob and records the upload in `research.yaml`.
#'
#' The figure keeps its folder: its path relative to the project root, minus a
#' leading `figs/` (or `outputs/figs/`), so `figs/deck/es/forest.png` goes to
#' `outputs/figs/deck/es/forest.png` and two figures with the same name in
#' different folders don't replace each other. A figure outside the project is
#' uploaded by name only, with a warning.
#'
#' Uploading to a path that already holds a file first copies the existing file
#' to `outputs/_archive/<timestamp>/` (same relative path), so the earlier
#' version is kept. The earlier `research.yaml` entry for that path is marked
#' `superseded_at` and gets `archived_to`; the new entry gets `archived_prev`.
#'
#' @param local_path `chr` Path to the local figure file (e.g. `"figs/its_model.png"`).
#' @param caption `chr` or `NULL` Optional caption describing the figure.
#' @param path `chr` Local project root (must contain `research.yaml`). Defaults to `getwd()`.
#' @param data_con Azure container object for the `data/` blob. If `NULL`, connects automatically.
#' @returns Azure path the figure was uploaded to (invisibly).
#' @examples
#' \dontrun{
#' eri_research_upload_figure("figs/its_model.png", caption = "ITS model -- DR malaria 2024")
#' }
#' @export
eri_research_upload_figure <- function(
    local_path,
    caption  = NULL,
    path     = getwd(),
    data_con = NULL
) {
  if (!file.exists(local_path)) {
    cli::cli_abort("File not found: {.path {local_path}}")
  }
  manifest  <- .eri_research_read_manifest(path)
  data_con  <- .eri_research_con(data_con)
  analyst   <- .eri_analyst_id()

  filename   <- basename(local_path)
  rel_path   <- .eri_research_figure_relpath(local_path, path)
  azure_path <- paste0(manifest$azure_path, "outputs/figs/", rel_path)

  entry <- list(
    type        = "figure",
    filename    = filename,
    azure_path  = azure_path,
    caption     = if (is.null(caption)) NA_character_ else caption,
    uploaded_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    uploaded_by = analyst
  )
  .eri_research_put_output(data_con, manifest, local_path, azure_path, entry, path)

  cli::cli_alert_success("Figure {.file {filename}} uploaded to {.path {azure_path}}.")

  # Before #377 every figure went to outputs/figs/<name>. A figure in a subfolder now goes
  # elsewhere, so an earlier upload of it at the flat path is not replaced. It isn't marked
  # superseded automatically: that flat entry may be a different figure with the same name.
  flat <- paste0(manifest$azure_path, "outputs/figs/", filename)
  if (!identical(flat, azure_path) &&
      any(vapply(.eri_research_current_outputs(manifest), function(o) identical(o$azure_path, flat), logical(1L)))) {
    cli::cli_alert_info(paste0(
      "An earlier upload named {.file {filename}} is at {.path {flat}} (from before figures kept their folders). ",
      "It is still listed in {.file research.yaml}; if it was this figure, it is now out of date."
    ))
  }
  invisible(azure_path)
}

#### eri_research_upload_output ####

#' Upload an R object to the research project outputs in Azure
#'
#' Serializes an R object to a `.qs2` file and uploads it to
#' `research/{project_name}/outputs/` in the `data/` Azure blob. Records the upload
#' in `research.yaml`.
#'
#' As with [eri_research_upload_figure()], an existing file at the same path is
#' copied to `outputs/_archive/<timestamp>/` before it is replaced, and the
#' earlier `research.yaml` entry is marked `superseded_at` with `archived_to`.
#'
#' @param obj R object to serialize and upload.
#' @param filename `chr` Name for the output file (include `.qs2` extension, e.g. `"its_model.qs2"`).
#' @param path `chr` Local project root (must contain `research.yaml`). Defaults to `getwd()`.
#' @param data_con Azure container object for the `data/` blob. If `NULL`, connects automatically.
#' @returns Azure path the object was uploaded to (invisibly).
#' @examples
#' \dontrun{
#' eri_research_upload_output(model_fit, "its_model.qs2")
#' }
#' @export
eri_research_upload_output <- function(
    obj,
    filename,
    path     = getwd(),
    data_con = NULL
) {
  manifest  <- .eri_research_read_manifest(path)
  data_con  <- .eri_research_con(data_con)
  analyst   <- .eri_analyst_id()

  tmp <- tempfile(fileext = ".qs2")
  withr::defer(unlink(tmp))
  qs2::qs_save(obj, tmp)

  azure_path <- paste0(manifest$azure_path, "outputs/", filename)

  entry <- list(
    type        = "object",
    filename    = filename,
    azure_path  = azure_path,
    uploaded_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    uploaded_by = analyst
  )
  .eri_research_put_output(data_con, manifest, tmp, azure_path, entry, path)

  cli::cli_alert_success("Output {.file {filename}} uploaded to {.path {azure_path}}.")
  invisible(azure_path)
}

#### eri_research_snapshot ####

#' Snapshot the full research project data directory to Azure
#'
#' Uploads every file in the local `data/` directory to
#' `research/{project_name}/snapshots/{timestamp}/` in the `data/` Azure blob,
#' writes a `_manifest.yaml` alongside listing what was included, and records
#' the snapshot in `research.yaml`.
#'
#' Use this to freeze a reproducible checkpoint of all input data before a major
#' analysis run or before sharing results.
#'
#' @param label `chr` or `NULL` Optional short label for this snapshot (e.g. `"pre-ITS-run"`).
#' @param path `chr` Local project root (must contain `research.yaml` and `data/`). Defaults to `getwd()`.
#' @param data_con Azure container object for the `data/` blob. If `NULL`, connects automatically.
#' @returns Azure snapshot path (invisibly).
#' @examples
#' \dontrun{
#' eri_research_snapshot(label = "pre-ITS-run")
#' }
#' @export
eri_research_snapshot <- function(label = NULL, path = getwd(), data_con = NULL) {
  manifest <- .eri_research_read_manifest(path)
  analyst  <- .eri_analyst_id()

  data_dir <- file.path(path, "data")
  if (!dir.exists(data_dir)) {
    cli::cli_abort("No {.path data/} directory found in {.path {path}}. Nothing to snapshot.")
  }

  local_files <- list.files(data_dir, recursive = TRUE, full.names = TRUE)
  if (length(local_files) == 0L) {
    cli::cli_warn("The {.path data/} directory is empty -- snapshot skipped.")
    return(invisible(NULL))
  }

  data_con <- .eri_research_con(data_con)

  timestamp    <- format(Sys.time(), "%Y%m%dT%H%M%SZ", tz = "UTC")
  snap_path    <- paste0(manifest$azure_path, "snapshots/", timestamp, "/")

  # Upload each file preserving its path relative to data/, via one clean progress bar.
  rel_paths <- sub(paste0("^", normalizePath(data_dir, winslash = "/"), "/?"), "",
                   normalizePath(local_files, winslash = "/"))
  az_dests  <- paste0(snap_path, rel_paths)
  .eri_say_info(
    "Snapshotting {.val {manifest$project_name}} data ({length(local_files)} file{?s})..."
  )
  .eri_blob_transfer_many(data_con, local_files, az_dests, direction = "upload")

  # Write snapshot manifest to Azure
  snap_manifest <- list(
    project_name  = manifest$project_name,
    snapshot_at   = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    created_by    = analyst,
    label         = if (is.null(label)) NA_character_ else label,
    files         = as.list(rel_paths)
  )
  tmp <- tempfile(fileext = ".yaml")
  withr::defer(unlink(tmp))
  yaml::write_yaml(snap_manifest, tmp)
  .eri_blob_write(data_con, tmp, paste0(snap_path, "_manifest.yaml"))

  # Record in research.yaml
  snap_entry <- list(
    timestamp  = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    label      = if (is.null(label)) NA_character_ else label,
    azure_path = snap_path,
    file_count = length(local_files)
  )
  if (is.null(manifest$snapshots)) manifest$snapshots <- list()
  manifest$snapshots <- c(manifest$snapshots, list(snap_entry))
  .eri_research_write_manifest(manifest, path)

  cli::cli_alert_success(
    "Snapshot of {length(local_files)} file{?s} saved to {.path {snap_path}}."
  )
  invisible(snap_path)
}

#### eri_research_tag ####

#' Capture git provenance for a local analysis directory
#'
#' Returns the HEAD commit, branch, origin remote, and a dirty-working-tree flag
#' for the git repository at `path`. All fields are `NA` when `git` is unavailable
#' or `path` is not inside a work tree.
#'
#' @param path `chr` Directory to inspect.
#' @returns A list with `sha`, `branch`, `remote`, `dirty`.
#' @keywords internal
.eri_git_info <- function(path) {
  na_info <- list(sha = NA_character_, branch = NA_character_,
                  remote = NA_character_, dirty = NA)
  if (!nzchar(Sys.which("git"))) return(na_info)

  git_out <- function(args) {
    out <- tryCatch(
      suppressWarnings(system2("git", c("-C", path, args), stdout = TRUE, stderr = FALSE)),
      error = function(e) character(0)
    )
    if (length(out) == 0L) NA_character_ else out[[1L]]
  }

  if (!identical(git_out(c("rev-parse", "--is-inside-work-tree")), "true")) {
    return(na_info)
  }

  status <- tryCatch(
    suppressWarnings(system2("git", c("-C", path, "status", "--porcelain"),
                             stdout = TRUE, stderr = FALSE)),
    error = function(e) character(0)
  )
  list(
    sha    = git_out(c("rev-parse", "HEAD")),
    branch = git_out(c("rev-parse", "--abbrev-ref", "HEAD")),
    remote = git_out(c("config", "--get", "remote.origin.url")),
    dirty  = length(status) > 0L
  )
}

#' Tag a reproducible, citable version of a research project
#'
#' Binds a frozen data snapshot, the analysis code commit (the research project's
#' git SHA), the recorded input provenance, and the output manifest into a single
#' immutable **tag** at `research/{project_name}/tags/{label}/_tag.yaml` in the
#' `data/` Azure blob, and records it in `research.yaml`.
#'
#' A tag answers "what produced this published result?" -- which data
#' ([eri_research_snapshot()]), which code (git commit), which inputs
#' ([eri_research_pull()] / [eri_artifact_pull()] provenance), and which outputs.
#' Because data is bound by a snapshot and code by a commit SHA, a tagged analysis
#' can be reproduced from a citation -- including across data updates, by tagging
#' again after re-pulling refreshed data.
#'
#' Outputs are frozen too: each current output (the latest upload of each path)
#' is copied to `tags/{label}/outputs/`, and the tag records its `frozen_path`,
#' so a later upload of the same name can't change what the tag points at. An
#' output that can't be copied (e.g. its file was deleted) is recorded without
#' a `frozen_path`, with a warning.
#'
#' If no snapshot exists yet, one is created automatically. Tags are immutable:
#' tagging an already-used label is an error.
#'
#' @param label `chr` Short, unique tag name (e.g. `"lancet-2026-submission"`).
#' @param description `chr` or `NULL` Optional note describing this version.
#' @param snapshot `chr` or `NULL` Which snapshot to bind: a snapshot label or
#'   timestamp already in `research.yaml`. If `NULL`, the most recent snapshot is
#'   used, or a fresh one is created if none exist.
#' @param path `chr` Local project root (must contain `research.yaml`). Defaults to `getwd()`.
#' @param data_con Azure container object for the `data/` blob. If `NULL`, connects automatically.
#' @returns The Azure path of the tag file (invisibly).
#' @examples
#' \dontrun{
#' eri_research_snapshot(label = "final-data")
#' eri_research_tag("lancet-2026-submission", description = "Figures 1-3, Table 2")
#' }
#' @export
eri_research_tag <- function(label, description = NULL, snapshot = NULL,
                             path = getwd(), data_con = NULL) {
  `%||%` <- rlang::`%||%`
  if (missing(label) || !is.character(label) || length(label) != 1L || !nzchar(label)) {
    cli::cli_abort("{.arg label} must be a single non-empty string.")
  }
  manifest <- .eri_research_read_manifest(path)
  analyst  <- .eri_analyst_id()
  data_con <- .eri_research_con(data_con)

  tag_dir  <- paste0(manifest$azure_path, "tags/", label, "/")
  tag_file <- paste0(tag_dir, "_tag.yaml")
  # NOTE: this check-then-write is a TOCTOU race -- two sessions tagging the same
  # label concurrently could both pass here. Acceptable for the single-analyst
  # pilot; Phase 2 (ADR-0002) replaces it with a conditional/If-Match upload, which
  # is also what hardens the read-modify-write of the manifest `tags` list below.
  if (AzureStor::storage_file_exists(data_con, tag_file)) {
    cli::cli_abort(c(
      "Tag {.val {label}} already exists for project {.val {manifest$project_name}}.",
      "i" = "Tags are immutable -- choose a new label for a new version."
    ))
  }

  # Capture analysis code provenance BEFORE resolving the snapshot: an auto-created
  # snapshot writes research.yaml into the tree, which would otherwise make a clean
  # checkout look "dirty" and fire a spurious warning.
  git <- .eri_git_info(path)
  if (is.na(git$sha)) {
    cli::cli_warn(c(
      "No git commit found for the analysis at {.path {path}}.",
      "i" = "Research projects should be git repositories (ADR-0006) so the code is pinned."
    ))
  } else if (isTRUE(git$dirty)) {
    cli::cli_warn(c(
      "The analysis repo has uncommitted changes.",
      "i" = "The tag records commit {.val {substr(git$sha, 1L, 8L)}}, but the working tree differs -- commit first for a faithful tag."
    ))
  }

  # Resolve the snapshot to bind (create one if none exist).
  snaps <- if (is.null(manifest$snapshots)) list() else manifest$snapshots
  if (length(snaps) == 0L) {
    .eri_say_info("No snapshot yet -- creating one to bind to this tag.")
    eri_research_snapshot(label = paste0("tag-", label), path = path, data_con = data_con)
    manifest <- .eri_research_read_manifest(path)
    snaps    <- manifest$snapshots
    snap     <- snaps[[length(snaps)]]
  } else if (is.null(snapshot)) {
    snap <- snaps[[length(snaps)]]
  } else {
    hit <- Filter(
      function(s) identical(s$label, snapshot) || identical(s$timestamp, snapshot),
      snaps
    )
    if (length(hit) == 0L) {
      cli::cli_abort("No snapshot matching {.val {snapshot}} in {.file research.yaml}.")
    }
    snap <- hit[[length(hit)]]
  }

  in_prov  <- c(
    if (is.null(manifest$pulled_data))    list() else manifest$pulled_data,
    if (is.null(manifest$artifacts_used)) list() else manifest$artifacts_used
  )
  tag_record <- list(
    label        = label,
    project_name = manifest$project_name,
    tagged_at    = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    tagged_by    = analyst,
    description  = if (is.null(description)) NA_character_ else description,
    snapshot     = list(
      label      = snap$label,
      timestamp  = snap$timestamp,
      azure_path = snap$azure_path,
      file_count = snap$file_count
    ),
    code         = list(sha = git$sha, branch = git$branch,
                        remote = git$remote, dirty = git$dirty),
    inputs       = in_prov,
    outputs      = NULL   # filled below, once the outputs are frozen
  )

  .eri_create_azure_dir(data_con, tag_dir)
  # Freeze the current outputs into the tag (issue #377). A later upload of the same name
  # replaces the live blob, so recording only its path left the tag pointing at whatever was
  # uploaded last. Copied before _tag.yaml is written, so a tag file never names copies that
  # don't exist.
  frozen <- .eri_research_freeze_outputs(data_con, manifest, tag_dir)
  tag_record$outputs <- frozen
  tmp <- tempfile(fileext = ".yaml")
  withr::defer(unlink(tmp))
  yaml::write_yaml(tag_record, tmp)
  .eri_blob_write(data_con, tmp, tag_file)
  .eri_say_done("Wrote tag manifest to {.path {tag_file}}.")

  tag_entry <- list(
    label       = label,
    tagged_at   = tag_record$tagged_at,
    azure_path  = tag_dir,
    snapshot_at = snap$timestamp,
    code_sha    = git$sha
  )
  if (is.null(manifest$tags)) manifest$tags <- list()
  manifest$tags <- c(manifest$tags, list(tag_entry))
  .eri_research_write_manifest(manifest, path)
  .eri_say_done("Recorded tag in {.file research.yaml}.")

  n_pull <- length(manifest$pulled_data %||% list())
  n_art  <- length(manifest$artifacts_used %||% list())
  n_out    <- length(frozen)
  n_frozen <- sum(!vapply(frozen, function(o) is.null(o$frozen_path), logical(1L)))
  .eri_summary("Tagged {.val {label}}", c(
    Snapshot = sprintf("%s (%d file%s)", snap$timestamp, snap$file_count %||% 0L,
                       if (isTRUE(snap$file_count == 1L)) "" else "s"),
    Code     = if (is.na(git$sha)) "none (not a git repo)"
               else paste0(substr(git$sha, 1L, 8L), if (isTRUE(git$dirty)) " (uncommitted changes)" else ""),
    Inputs   = sprintf("%d pull%s, %d artifact%s", n_pull, if (n_pull == 1L) "" else "s",
                       n_art, if (n_art == 1L) "" else "s"),
    Outputs  = if (n_out == 0L) "0"
               else if (n_frozen == n_out) sprintf("%d (copied into the tag)", n_out)
               else sprintf("%d, of which %d could not be copied (see warnings)", n_out, n_out - n_frozen),
    Azure    = tag_dir
  ))
  invisible(tag_file)
}

#### eri_research_scaffold ####

#' Scaffold a new research-project repository
#'
#' Creates a standalone analysis-project skeleton (ADR-0006) at `dest/name/`: a README,
#' an `analysis/` directory seeded with the research-workflow template, a data-safe
#' `.gitignore`, a minimal reproducibility CI workflow, and the standard research scaffold
#' (`data/`, `figs/`, `outputs/`, `research.yaml`) via [eri_research_init()].
#'
#' Each research project is its own git repository that depends on `erifunctions` -- analysis
#' code does not live in the package. After scaffolding, the analyst initialises version
#' control and `renv` (see the generated README), sources data with provenance
#' ([eri_research_pull()] / [eri_spatial_load()]), and freezes citable versions with
#' [eri_research_tag()].
#'
#' @param name `chr` Project name; also the new directory name (e.g. `"dr_irs_2024"`).
#' @param country `chr` Country code (e.g. `"dr"`).
#' @param disease `chr` Disease name (e.g. `"malaria"`).
#' @param description `chr` One-line description of the research question.
#' @param dest `chr` Parent directory in which to create `name/`. Defaults to `getwd()`.
#' @param data_con Azure container object for the `data/` blob. If `NULL`, connects automatically.
#' @returns Path to the created project directory (invisibly).
#' @examples
#' \dontrun{
#' eri_research_scaffold(
#'   "dr_irs_2024", country = "dr", disease = "malaria",
#'   description = "ITS analysis of IRS impact on malaria incidence in the DR",
#'   dest = "~/studies"
#' )
#' }
#' @export
eri_research_scaffold <- function(name, country, disease, description,
                                  dest = getwd(), data_con = NULL) {
  if (missing(name) || !is.character(name) || length(name) != 1L || !nzchar(name)) {
    cli::cli_abort("{.arg name} must be a single non-empty string.")
  }
  if (missing(country) || !is.character(country) || length(country) != 1L || !nzchar(country)) {
    cli::cli_abort("{.arg country} must be a single non-empty string.")
  }
  if (missing(disease) || !is.character(disease) || length(disease) != 1L || !nzchar(disease)) {
    cli::cli_abort("{.arg disease} must be a single non-empty string.")
  }
  if (missing(description) || !is.character(description) || length(description) != 1L || !nzchar(description)) {
    cli::cli_abort("{.arg description} must be a single non-empty string.")
  }
  dest <- sub("[/\\\\]+$", "", dest)   # tolerate a trailing slash so we don't build `dest//name`
  repo_dir <- file.path(dest, name)
  if (dir.exists(repo_dir) && length(list.files(repo_dir, all.files = TRUE, no.. = TRUE)) > 0L) {
    cli::cli_abort("{.path {repo_dir}} already exists and is not empty.")
  }
  dir.create(file.path(repo_dir, "analysis"), recursive = TRUE, showWarnings = FALSE)
  dir.create(file.path(repo_dir, ".github", "workflows"), recursive = TRUE, showWarnings = FALSE)

  # Seed analysis/ with the bundled research-workflow template.
  tmpl <- system.file("templates/eri_research_workflow.qmd", package = "erifunctions")
  if (nzchar(tmpl)) {
    file.copy(tmpl, file.path(repo_dir, "analysis", "workflow.qmd"), overwrite = TRUE)
  }

  writeLines(c(
    paste0("# ", name),
    "",
    paste0(description, " (", country, " / ", disease, ")."),
    "",
    "Research project built on [erifunctions](https://github.com/thecartercenter/erifunctions).",
    "Each study is its own repository depending on the package (ADR-0006).",
    "",
    "## Setup",
    "",
    "This study is its own version-controlled repository (ADR-0006):",
    "",
    "```sh",
    "git init",
    "```",
    "",
    "```r",
    "install.packages(\"renv\")",
    "renv::init()",
    "renv::install(\"thecartercenter/erifunctions\")",
    "renv::snapshot()   # commit renv.lock -- this also activates the CI reproducibility check",
    "```",
    "",
    "Then configure Azure credentials in `.Renviron` (see the erifunctions README).",
    "",
    "## Structure",
    "",
    "- `analysis/` -- analysis code; start from `analysis/workflow.qmd`.",
    "- `data/` -- inputs sourced via erifunctions (`eri_research_pull()`,",
    "  `eri_spatial_load(cache = TRUE)`). **Gitignored** -- never commit data.",
    "- `figs/`, `outputs/` -- results; upload with `eri_research_upload_*()`. Gitignored.",
    "- `research.yaml` -- provenance manifest / lab notebook.",
    "",
    "## Reproducibility",
    "",
    "Source data through erifunctions so provenance lands in `research.yaml`, then freeze a",
    "citable version with `eri_research_tag()`. Commit `renv.lock` so the package versions are",
    "pinned. Do **not** commit `data/`."
  ), file.path(repo_dir, "README.md"))

  writeLines(c(
    "# Data must never be committed (Carter Center data policy)",
    "data/",
    "outputs/",
    "figs/",
    "",
    "# R session / credentials",
    ".Rproj.user/",
    ".Rhistory",
    ".RData",
    ".Renviron",
    "",
    "# renv: keep renv.lock + renv/activate.R, ignore the local library",
    "renv/library/",
    "renv/local/",
    "renv/cellar/",
    "renv/staging/"
  ), file.path(repo_dir, ".gitignore"))

  writeLines(c(
    "# Reproducibility check: once renv.lock is committed, restore it and confirm erifunctions",
    "# loads. Inert (passes) until a lockfile exists. Does NOT run the analysis (that needs",
    "# Azure credentials + data).",
    "on: [push, pull_request]",
    "name: reproducibility-check",
    "jobs:",
    "  renv:",
    "    runs-on: ubuntu-latest",
    "    steps:",
    "      - uses: actions/checkout@v5",
    "      - id: lock",
    "        run: |",
    "          if [ -f renv.lock ]; then echo \"present=true\" >> \"$GITHUB_OUTPUT\"; else echo \"present=false\" >> \"$GITHUB_OUTPUT\"; fi",
    "      - if: steps.lock.outputs.present == 'true'",
    "        # Keep this list in sync with erifunctions' DESCRIPTION Imports system requirements.",
    "        name: System libraries (sf -> gdal/proj/geos/udunits; AzureStor -> curl/openssl)",
    "        run: |",
    "          sudo apt-get update",
    "          sudo apt-get install -y libcurl4-openssl-dev libssl-dev libgdal-dev libproj-dev libgeos-dev libudunits2-dev",
    "      - if: steps.lock.outputs.present == 'true'",
    "        uses: r-lib/actions/setup-r@v2",
    "        with:",
    "          # the R version recorded in renv.lock, not the current release (#430)",
    "          r-version: renv",
    "          # CRAN packages as Linux binaries (no source build)",
    "          use-public-rspm: true",
    "      - if: steps.lock.outputs.present == 'true'",
    "        uses: r-lib/actions/setup-renv@v2",
    "      - if: steps.lock.outputs.present == 'true'",
    "        name: erifunctions loads from the pinned environment",
    "        run: Rscript -e 'library(erifunctions); cat(\"environment OK\\n\")'",
    "      - if: steps.lock.outputs.present != 'true'",
    "        run: echo 'No renv.lock yet -- run renv::init()/renv::snapshot() and commit it to enable this check.'"
  ), file.path(repo_dir, ".github", "workflows", "ci.yaml"))

  # Standard research scaffold (data/figs/outputs + research.yaml + Azure dir). If init fails
  # (e.g. Azure creds), make the partial-scaffold state and recovery path explicit.
  tryCatch(
    eri_research_init(name, country, disease, description, path = repo_dir, data_con = data_con),
    error = function(e) {
      cli::cli_abort(c(
        "Repo skeleton created at {.path {repo_dir}}, but research-project init failed: {conditionMessage(e)}",
        "i" = "Fix the cause (often Azure auth/RBAC), then either finish in place by running {.fn eri_research_init} from the project dir, or start clean: {.code unlink('{repo_dir}', recursive = TRUE)} then re-run {.fn eri_research_scaffold}."
      ))
    }
  )

  cli::cli_alert_success("Scaffolded research project {.val {name}} at {.path {repo_dir}}.")
  cli::cli_inform(c(
    " " = "Next: {.code cd {name}}, then {.code git init} and {.code renv::init()} (see README)."
  ))
  invisible(repo_dir)
}

