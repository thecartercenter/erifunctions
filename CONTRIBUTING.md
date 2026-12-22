# Contributing to erifunctions

## Workflow

1.  **Open an issue first.** Every change starts with a GitHub issue
    scoped to ~1-2 hours of work.
2.  **Branch from `dev`** as `{issue-number}-{short-slug}`
    (e.g. `54-quarto-template`).
3.  **PR targets `dev`**, not `main`. `main` only receives
    version-bumped phase releases.
4.  **`devtools::check()` must be 0 errors, 0 warnings** before
    requesting review.
5.  Issues are closed manually after the PR merges.

## Adding a new country schema

Schemas live in `inst/schemas/` (surveillance) and `inst/schemas/cmr/`
(CMR).

1.  Run
    [`eri_onboard_country()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_country.md)
    or
    [`eri_onboard_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_cmr.md)
    to generate a template in your working directory.
2.  Fill in the TODO sections.
3.  Run `eri_schema_validate("your_schema.yaml")` — fix any issues it
    reports.
4.  Copy the finished file into `inst/schemas/` (or `inst/schemas/cmr/`)
    and open a PR.

## Code conventions

- All exported functions are named `eri_*()` — verb-first,
  tab-completable.
- Internal helpers are prefixed with `.` and documented with
  `#' @keywords internal`.
- Use
  [`cli::cli_abort()`](https://cli.r-lib.org/reference/cli_abort.html) /
  [`cli::cli_inform()`](https://cli.r-lib.org/reference/cli_abort.html)
  /
  [`cli::cli_alert_success()`](https://cli.r-lib.org/reference/cli_alert.html)
  for all user-facing messages — no
  [`message()`](https://rdrr.io/r/base/message.html),
  [`warning()`](https://rdrr.io/r/base/warning.html), or
  [`stop()`](https://rdrr.io/r/base/stop.html).
- No non-ASCII characters in R source files (no em dashes, smart quotes,
  tab literals). Prose files have their own rule; see Documentation
  prose below.
- No `withr::local_mocked_bindings` — use
  [`testthat::local_mocked_bindings()`](https://testthat.r-lib.org/reference/local_mocked_bindings.html).
- Temp files cleaned up with `withr::defer(unlink(tmp))`.

## Documentation prose

Vignettes (`vignettes/*.Rmd`), `README.md`, and the files under `docs/`
are the public pkgdown site. Keep the prose in a consistent voice:

- **No em dashes as connectors.** Use a comma, semicolon, colon,
  parentheses, or a period instead. This is the one hard rule; em dashes
  are the most common drift.
- **Oxford commas** in lists; specific hedging over vague (“may reflect
  X rather than Y”, not “might possibly”).
- **No end-of-paragraph recaps** of what the reader just read, and no
  triadic lists used as a reflex rather than because three items are
  actually true.
- **Register by file.** The how-to guides address the reader directly
  (“you”, imperatives); keep that. The narrative docs (`README.md`,
  `docs/vision.md`, `docs/roadmap.md`) carry the declarative,
  caveat-forward voice (“This does X”, “We caution that Y”).
- **Bolding** is fine for UI terms, role names, and layer names; it is a
  navigational cue, not emphasis for its own sake.

## Phase releases

When all issues in a phase are closed, follow
`.claude/skills/release/SKILL.md` (it works the same by hand as with
Claude Code). In short:

1.  Branch `release/{version}` from `dev` and merge `main` into it.
2.  Write the `NEWS.md` entries, then run
    `Rscript tools/bump_version.R {version}`. It updates `DESCRIPTION`,
    the `NEWS.md` heading and the `README.md` version line together.
3.  Open a PR to `main` and merge it with a merge commit, not a squash,
    so `dev` can fast-forward to `main` afterwards.
4.  Tag `v{version}`, create the GitHub release, and fast-forward `dev`
    to `main`.
