# Changelog

## erifunctions 0.10.0

### Action needed: ODK downloads keep every value as text ([\#407](https://github.com/thecartercenter/erifunctions/issues/407))

[`download_odk_form()`](https://thecartercenter.github.io/erifunctions/reference/download_odk_form.md)
let readr guess each column’s type from its first rows. Coded answers
and barcodes lost their leading zeros (`"007"` became `7`), and a column
whose first rows were blank could come back as all `NA`. It now reads
every column as text, exactly as ODK Central exported it, and an empty
cell is the only missing value. Cast the columns you need after
downloading, for example
[`as.integer()`](https://rdrr.io/r/base/integer.html) on a count.
`col_types = "guess"` brings back guessed types, now guessed from every
row.

This changes what
[`eri_odk_sync()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_sync.md)
writes: the raw Parquet tables of a form are all text from its next
sync. Code that does arithmetic on a raw column, or compares one with a
number, needs to cast it first.
[`download_form_attachments()`](https://thecartercenter.github.io/erifunctions/reference/download_form_attachments.md)
is unchanged: it still reads guessed types, so its `condition` and the
attachment counts it returns stay numeric.

### Link survey forms to sampled units by GPS ([\#425](https://github.com/thecartercenter/erifunctions/issues/425))

[`eri_link_by_gps()`](https://thecartercenter.github.io/erifunctions/reference/eri_link_by_gps.md)
links each survey form to the nearest sampled unit when it is within
`max_dist` metres (default 50), and gives the distance. It lists forms
with no unit close enough or no GPS, and units with more than one form,
for review; it does not choose between them. Part of the LF survey
pipeline (ADR-0029).

### See which form version each submission used ([\#418](https://github.com/thecartercenter/erifunctions/issues/418))

[`eri_odk_form_versions()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_form_versions.md)
lists every published version of an ODK form, oldest first. For each one
it gives the publish date, the number of questions and the number of
submissions made on it, and it says which questions were added, removed
or changed type from one version to the next. Use it when a form changed
during fieldwork, to see which records were collected with which
questions. Submissions on a version missing from the published list (for
example a draft) are counted and flagged.

### Pull only the files you need from a shared folder ([\#415](https://github.com/thecartercenter/erifunctions/issues/415))

[`eri_research_pull()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_pull.md)
has a `pattern` argument, a regular expression matched against each
file’s name. Only the matching files are pulled and recorded in
`research.yaml`, so a project that needs one form’s tables from a shared
raw folder no longer pulls every other form in it. The record keeps the
pattern, and pulls of the same folder with different patterns are
recorded separately. A file belongs to the pull that last wrote it, so
pulling it again with another pattern moves it to the newer record, and
`eri_research_status(check_remote = TRUE)` checks each record against
its own files only.

### Recorded sampling draws and OpenStreetMap building frames ([\#424](https://github.com/thecartercenter/erifunctions/issues/424), ADR-0030)

Draw a survey sample through erifunctions and it is saved with the
research project when it is made, so the design can always be
re-derived:

- [`eri_draw_srs()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_srs.md)
  draws a simple random sample, by stratum if you ask.
  [`eri_draw_clusters()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_clusters.md)
  draws clusters with equal probability or in proportion to a size such
  as population, then optionally a fixed number of units in each drawn
  cluster.
- Each draw saves the frame as it was, the drawn units with their
  inclusion probabilities, and a `draw.yaml` (seed, design, eligibility
  rule, file hashes, versions) to `sampling/<label>/` in the project and
  on Azure, and lists it in `research.yaml`. A draw is never
  overwritten. Use `dry_run = TRUE` to try a design first.
- [`eri_draw_replay()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_replay.md)
  re-draws from the saved files and confirms the same sample comes out.
  [`eri_draw_read()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_read.md)
  reads a draw back.
- A later phase passes `exclude =` the earlier draws’ labels, so a
  redraw takes only units not drawn before, and each phase’s eligible
  frame is kept.
- The `eligible =` rule may use the frame’s columns, literal values and
  simple functions (`==`, `%in%`,
  [`is.na()`](https://rdrr.io/r/base/NA.html),
  [`grepl()`](https://rdrr.io/r/base/grep.html), …). Anything else is
  refused, at draw time and at replay.
- [`eri_osm_buildings()`](https://thecartercenter.github.io/erifunctions/reference/eri_osm_buildings.md)
  turns an OpenStreetMap extract into a building frame inside a study
  area, keeping each building’s OSM version and edit time.

erifunctions now imports the `sampling` package.

## erifunctions 0.9.56

### Study CI uses the lockfile’s R version ([\#430](https://github.com/thecartercenter/erifunctions/issues/430))

The CI workflow written by
[`eri_research_scaffold()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_scaffold.md)
installed whatever R was newest. When R 4.6.2 came out, lockfiles pinned
to R 4.5.2 stopped restoring (`Matrix` no longer compiles), so study
repo checks went red with no change in the study. The workflow now asks
for the R version in `renv.lock`. Repos scaffolded earlier need the same
line (`r-version: renv` under `setup-r`).

The spatial workflow vignette called `eri_spatial_load_landscan()`,
which does not exist; it now shows
[`eri_spatial_pop()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_pop.md).

### Cross-sheet DQ rules are read by their exact name ([\#397](https://github.com/thecartercenter/erifunctions/issues/397))

The CMR approval gate and the cross-sheet check read a country’s
`cross_consistency:` block with R’s `$`. `$` also accepts a longer name
that starts with `cross_consistency`, so a block renamed to switch it
off (say `cross_consistency_off:`) would still have run and still have
blocked approval. Both now look for the exact name.

## erifunctions 0.9.55

### Failed attachment downloads are no longer saved as images ([\#393](https://github.com/thecartercenter/erifunctions/issues/393))

[`download_form_attachments()`](https://thecartercenter.github.io/erifunctions/reference/download_form_attachments.md)
saved whatever the server sent back, so a photo the phone never
uploaded, or a request that failed, ended up on disk as a `.jpg` that
wouldn’t open.

- Attachments that are expected but were never uploaded are now skipped,
  and the run ends with a message saying how many.
- A failed download, from a server error or a dropped connection, is not
  saved and doesn’t stop the run. The run ends with an R warning saying
  how many failed, and re-running retries them. HTTP 403 usually means
  your ODK account can’t access the form.
- The returned tibble has a new `status` column: `"downloaded"`,
  `"not uploaded"`, `"failed (HTTP nnn)"` or
  `"failed (connection error)"`. Only `"downloaded"` rows have a file on
  disk.
- If no attachments are listed for the submissions, the function now
  returns an empty table instead of an error.

## erifunctions 0.9.54

### Downloaded ODK attachments keep their real extension and never overwrite each other ([\#391](https://github.com/thecartercenter/erifunctions/issues/391))

[`download_form_attachments()`](https://thecartercenter.github.io/erifunctions/reference/download_form_attachments.md)
used to save every file as `<image_label value>.jpeg`:

- A label that was already a file name (`1234.jpg`) came out as
  `1234.jpg.jpeg`, and PNGs or signatures were labelled `.jpeg` too.
  Files now keep the attachment’s own extension.
- All the attachments in one submission got the same name, so each one
  silently overwrote the last. When a submission has more than one
  attachment, or two labels match (ignoring case, as Windows does), the
  attachment’s ODK file name is now added (`site_A_1712345.jpg`).
- Rows with an empty label use the attachment’s ODK file name, and
  characters Windows doesn’t allow in file names are replaced with `_`.
- The returned tibble has a new `file_name` column giving each saved
  file’s name.

**If a script of yours looks for `<label>.jpeg`, switch it to the
`file_name` column.** Files saved by earlier versions are not renamed,
so re-running into an old folder leaves the old `.jpeg` copies next to
the new files.

## erifunctions 0.9.53

### ODK form IDs containing `/` now work ([\#388](https://github.com/thecartercenter/erifunctions/issues/388))

[`download_odk_form()`](https://thecartercenter.github.io/erifunctions/reference/download_odk_form.md)
and
[`download_form_attachments()`](https://thecartercenter.github.io/erifunctions/reference/download_form_attachments.md)
failed for forms whose ID contains a `/` (e.g. `Edo/Ebonyi...`). Pass
the ID exactly as
[`list_odk_forms()`](https://thecartercenter.github.io/erifunctions/reference/list_odk_forms.md)
shows it. Encoding it yourself as `%2F` also works.

- Every ODK call now encodes the form ID the same way, so `/` becomes
  `%2F` and is never encoded twice.
- [`download_odk_form()`](https://thecartercenter.github.io/erifunctions/reference/download_odk_form.md)
  now finds the main CSV in the export. ODK Central drops `/` and other
  characters that can’t appear in file names from that CSV’s name, and
  the function was looking for the unmodified ID.
- [`download_form_attachments()`](https://thecartercenter.github.io/erifunctions/reference/download_form_attachments.md)
  no longer errors when `other_vars` is left out. It now defaults to no
  extra columns.

### Research figures keep their folders, re-uploads keep the old version, and tags keep their outputs ([\#377](https://github.com/thecartercenter/erifunctions/issues/377))

Two problems with research project outputs, both seen in `dr_irs_2026`,
and a related change to tags:

- **Figures with the same name overwrote each other.**
  [`eri_research_upload_figure()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_upload_figure.md)
  uploaded by file name only, so `figs/deck/forest.png` and
  `figs/deck/es/forest.png` both went to `outputs/figs/forest.png` and
  the second replaced the first. Figures now keep their folder:
  `figs/deck/es/forest.png` goes to `outputs/figs/deck/es/forest.png`. A
  figure directly in `figs/` goes where it always did. A figure outside
  the project folder is still uploaded by name, with a warning.
- **Uploading again destroyed the earlier version, including the one a
  tag pointed at.** Re-uploading a figure or output with
  [`eri_research_upload_figure()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_upload_figure.md)
  /
  [`eri_research_upload_output()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_upload_output.md)
  now first keeps a copy of the existing file in
  `outputs/_archive/<timestamp>/`, the same way re-pulling data already
  archives the old copy. In `research.yaml` the earlier entry is marked
  superseded and says where its file went.
- **Tags now keep their own copy of the outputs.**
  [`eri_research_tag()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_tag.md)
  copies each current output into `tags/<label>/outputs/` and records
  where, so a later upload can’t change what a tag points at. A tag used
  to record only the output paths.
- [`eri_research_status()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_status.md)
  counts each output once, plus how many earlier uploads are listed.
- **Upgrading an existing project:** figures in subfolders now go to new
  paths, so an upload from before this change at `outputs/figs/<name>`
  stays listed in `research.yaml` (and is included in new tags). The
  upload prints a note when that happens. A tag’s `outputs` list now has
  one entry per output (its latest version), with `frozen_path` saying
  where the tag’s copy is.
- **Not recoverable:** outputs overwritten before this change (for
  example the v2-era decks behind the `dr-irs-its-v2` tag) are gone
  unless the storage account keeps blob versions.
- If you worked around the collisions by renaming files (e.g. an `es_`
  prefix), that still works; you can now use folders instead.

### Cross-sheet checks now run for Nigeria, Sudan, South Sudan, Haiti and Madagascar, not just Ethiopia ([\#373](https://github.com/thecartercenter/erifunctions/issues/373))

The two cross-sheet checks Emalee asked for (email of 2026-07-30), first
added for Ethiopia, now run for every country where they apply:

- **“RB and LF Treatment report the same population for a district”**:
  Nigeria, Sudan and South Sudan (the countries with both an RB and an
  LF Treatment tab).
- **“A district with treatment also has CDD/CS/health-worker training,
  and the other way round”**: Nigeria, Sudan and South Sudan (RB + LF
  treated against CDD, CS and Health Workers Training); Haiti (LF
  treated against CDD and CS Training; Haiti has no RB or health-worker
  tab); and Madagascar (LF treated against its French-named CDD, CS and
  health-worker tabs: Formation Distributeurs, Formation SC and
  Formation Travailleurs de Sante; no RB tab).
- **Expect new cross-sheet flags** on the next DQ report for Nigeria,
  Sudan and South Sudan. On each country’s latest CMR:
  - Nigeria (202609): 17 districts with CDD/CS/health-worker training
    but 0 treated.
  - Sudan (202610): 1 district where RB and LF population differ.
  - South Sudan (202610): 1 district where RB and LF population differ
    (by 2), and 10 districts with treatment but no CDD/CS/health-worker
    training.
  - Haiti (202610) and Madagascar (202609): none.

  These come from the data, not from mismatched district names: every
  flagged district is on both tabs being compared. As before, an
  unresolved cross-sheet flag blocks
  [`eri_approve_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve_cmr.md)
  for that period until it is resolved or approval is forced.
- **Population now counts as matching when it differs only by rounding**
  (by at most half a person), for every country including Ethiopia.
  Nigeria’s RB tab has decimal projected populations (e.g. 1,000.4)
  where LF has the same figure rounded (1,000); without this, all 103
  Nigerian districts on both tabs were flagged. No change to Ethiopia’s
  results.
- **Not added:** Uganda, Brazil and Venezuela have no CDD, CS or
  health-worker training tabs (Uganda’s are VHT, Parish Supervisors and
  similar). Chad and the Dominican Republic have no CMR data yet to
  check the rules against.
- The “male + female trained = new + refresher” training check from the
  follow-up request (email of 2026-08-25) already runs for Haiti,
  Nigeria, Sudan, South Sudan and Uganda
  ([\#374](https://github.com/thecartercenter/erifunctions/issues/374)).
  Chad and Madagascar are still left out; Madagascar now has a CMR
  (202609), so its training tabs could be checked for it next.

### Fewer overcoverage flags, and consistency flags now show the numbers ([\#372](https://github.com/thecartercenter/erifunctions/issues/372))

Since 0.9.46 the treatment check `implausible_overcoverage` flagged
every row where treated was more than target population, i.e. raw
coverage over 100%. In South Sudan, Ethiopia and elsewhere the
population estimates are often too low, so most of those flags were
noise, and the flag didn’t show the target population, so you couldn’t
tell 101% from 600% without opening the workbook.

- **The check now flags only treated more than 2x target population
  (over 200%)**, in all 20 treatment schemas that have it. On all 4,172
  rows of current staged and processed treatment data this cuts the
  flags from 578 to 30: 28 rows where target population is 0 but people
  were treated, Ethiopia LF August 2026 at 356%, and South Sudan oncho
  August 2026 at 216%. 150% would have flagged exactly the same rows.
  This is a **behaviour change: expect far fewer overcoverage flags.**
- **A consistency flag that compares two columns now shows both numbers
  in its value** (checks against a fixed number still show just the one
  value). For example `350,000 vs target_pop 150,000 (233%)` instead of
  `350000`. The percentage is the raw ratio from the file, shown for
  checks that compare sizes (at most, at least, less than, more than),
  except when the target is 0: most remaining overcoverage flags have a
  target of 0, so they show no percentage. It is rounded to a whole
  number unless that would make it look like it is exactly on the limit.
  The issue text is still the same for every row of a check, so flags
  from one check still group together in summaries.
- For schema maintainers: a `consistency:` rule can set `rhs_scale` (one
  positive number) to multiply its `rhs`/`rhs_sum` column before
  comparing.
  [`eri_schema_validate()`](https://thecartercenter.github.io/erifunctions/reference/eri_schema_validate.md)
  checks it. New schemas made with the onboarding template start with
  `rhs_scale: 2`.
- The notes in the Uganda, Sudan and South Sudan treatment schemas that
  said consistency rules are “NOT run automatically” were out of date
  since 0.9.46 and are corrected.
- If you made a local schema override (ADR-0018) as a stopgap for this,
  it expires when this version’s schema arrives.

### A summed DQ check with some of its columns missing now says so ([\#376](https://github.com/thecartercenter/erifunctions/issues/376))

Checks such as the training “male + female = new + refresher” rule add
up many monthly columns. If only *some* of those columns were in the
file (for example, a template typo renamed one month), the check ran and
counted the missing months as 0 without telling you. A flag could then
come from the missing month rather than the data, and a pass had not
checked that month.

- **The check still runs**, so real mismatches are still flagged, but
  now:
  - [`eri_cmr_dq_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_dq_report.md)
    shows a warning listing the check, sheet and missing columns, e.g.
    `lhs_sum incomplete, ran without 1 of 24 column(s): trained_male_nov`.
    This is a warning even for a check marked `skip_ok: true`.
  - each flag from that check ends
    `(checked without trained_male_nov: not found in the data)`, so when
    you review it you know it may come from the missing column.
  - the report no longer says “all clean” when such a check found
    nothing.
- **What to do if you see it:** the file’s field codes probably have a
  typo or a renamed column. The column name shown is the schema’s name
  for it (e.g. `trained_male_nov`), not the field code in the file
  (`#cddtrn_male_mov`), so you may not find it by searching the file.
  Pass the sheet, check and column names to the DQ schema maintainer.
- **Seen on real data.** Of 215 processed and staged training files
  checked, one has this: Ethiopia’s June 2026 CDD Training sheet has the
  field code `#cddtrn_male_mov` where `#cddtrn_male_nov` belongs.
  November was empty in that file, so its 2 existing flags are real
  mismatches in other months; they now carry the note. Every other file
  has all of its columns, and its results are unchanged.
- A check whose columns are **all** missing (written for a different
  sheet layout) is reported as before.

## erifunctions 0.9.52

### An expired Azure sign-in now opens the browser again instead of stopping ([\#379](https://github.com/thecartercenter/erifunctions/issues/379))

Every 30 days the Carter Center tenant asks you to sign in again. Until
now, the first erifunctions call after that stopped with
`AADSTS70043: The refresh token has expired ...` and
`Unable to refresh token`, and you had to clear the token cache by hand
and run the call again.

- **The call now signs you in again by itself.** It prints “Your Azure
  sign-in has expired; opening the browser to sign in again” (with
  `auth = "device_code"`, you are shown a code instead), removes the
  expired token, signs you in once, and carries on. The line shows even
  inside functions that hide connection messages. If the second sign-in
  also fails, you get that error, and nothing retries again.
- **Unattended runs get a clear message.** Under `Rscript` or a
  scheduled job there is no automatic sign-in (nobody would see the
  browser); an expired sign-in stops with a message saying to sign in
  once in interactive R, or to use a service principal.
- **A missing `httpuv` is offered for install.** Browser sign-in needs
  it, and AzureAuth only suggests it, so a project with its own renv
  library could lack it. In interactive R you are now asked whether to
  install it before the browser sign-in; elsewhere the error gives the
  install command (`renv::install("httpuv")` inside a renv project).
- `get_azure_storage_connection(...)` now passes extra arguments on to
  [`AzureAuth::get_azure_token()`](https://rdrr.io/pkg/AzureAuth/man/get_azure_token.html)
  for user sign-ins, as its documentation always said.
- The connections guide no longer says the sign-in lasts only for the R
  session (it is kept on your computer until the 30-day limit), and its
  troubleshooting table covers these three messages.
- Service-principal (unattended) connections are unchanged.

## erifunctions 0.9.51

### Training “male + female = new + refresher” is now checked for every country, and skipped DQ checks are reported ([\#374](https://github.com/thecartercenter/erifunctions/issues/374))

Reported on Ethiopia’s August 2026 CMR: “the training discrepancies were
not flagged.” The check for male + female trained vs new + refresher
trained (`gender_sum_matches_type_sum`) was not out of date and not
failing — it **never ran** on CDD, CS or HW Training. Those three sheets
are laid out differently (monthly male/female columns and monthly
new/refresher columns, with no annual male/female totals), so the check
couldn’t find its columns, printed one console line, and the report came
back with no flags — indistinguishable from “checked and clean”.

- **Those three sheets are now checked.** A new rule,
  `monthly_gender_sum_matches_type_sum`, covers them. On the real 202608
  data it flags the three mismatches that were missed: CDD Training
  Excel row 16 and CS Training Excel rows 112 and 114. The original rule
  is unchanged and still covers the other five sheets. **Ethiopia
  CDD/CS/HW sheets may show new flags** on the next report.
- **Ethiopia’s CDD/CS/HW tabs differ from every other tab and country.**
  Checked against each country’s latest real training files (structure
  only): Haiti, Nigeria, Sudan, South Sudan and Uganda use the standard
  layout (annual male/female totals, monthly new/refresher by gender) on
  *all* their training tabs, CDD/CS/HW included; only Ethiopia’s CDD, CS
  and HW tabs use the different monthly layout, so that is a template
  inconsistency in Ethiopia’s file worth raising with whoever maintains
  the master template. Our schema handles both.
- **The check now exists for Haiti, Nigeria, Sudan, South Sudan and
  Uganda too** (they had no male + female vs new + refresher check at
  all). It ran cleanly on their latest periods: no mismatches found,
  none skipped. Madagascar and Chad have training schemas but no
  processed training files to check against yet, so they do not get the
  check until real data exists.
- **A check that couldn’t run is now reported.**
  [`eri_cmr_dq_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_dq_report.md)
  lists, after the flags, any data check that was skipped because its
  columns weren’t found, per check and sheet. A skip that is expected (a
  check written for a different sheet layout, e.g. ToT sheets) appears
  as a quiet note; any other skip is a warning. If there are no flags
  but a check could not run, the report no longer says “all clean”. If a
  sheet had *no* check run on it at all, that is always a warning (the
  ToT sheets, which have none by design, are exempted).
- **This applies to every country, not just Ethiopia.** Only Ethiopia’s
  CDD/CS/HW check is new, but the “could not run” reporting covers every
  country’s `consistency:` rules. If a check for another country can’t
  find its columns you will now see a warning where there was silence
  before — that is a real finding (that check has not been running
  there), so pass the sheet name and check name to the DQ schema
  maintainer. See the new section in the DQ review guide.
- A schema whose `consistency:` is written as an unnamed list now stops
  with a clear message instead of silently running no checks.
- For scripts: skips are in `attr(flags, "skipped_rules")`
  ([`eri_cmr_dq_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_dq_report.md)),
  `$skipped_rules`
  ([`add_anomaly_consistency()`](https://thecartercenter.github.io/erifunctions/reference/add_anomaly_consistency.md)
  on a `dq_result`), or `attr(, "skipped_rules")` (on a plain tibble). A
  consistency rule can set `skip_ok: true` in its schema to mark such a
  skip as by design. Decision recorded as an addendum to ADR-0026.

## erifunctions 0.9.50

### Removed the redundant OEPA oncho rollup schemas ([\#327](https://github.com/thecartercenter/erifunctions/issues/327))

`oepa_oncho_programmatic_treatment.yaml` and
`oepa_oncho_research_prevalence.yaml` modeled OEPA oncho as one shared
Americas-wide schema with `country` as a row value. Superseded by real
per-country CMR schemas (bra/ven shipped in
[\#325](https://github.com/thecartercenter/erifunctions/issues/325)),
and “oepa” was never a registered country in the data model, so there
was no real staged/processed data under the old shape to migrate.

- Removed both bundled schema files and their legacy-stem aliases
  (`oepa_oncho_mda`, `oepa_oncho_prevalence`) from the schema-alias map.
- `load_dq_schema("oepa", "oncho_mda")` /
  `load_dq_schema("oepa", "oncho_prevalence")` (and the legacy stems)
  now fail with a clear “no schema found” rather than resolving to a
  deleted file.

## erifunctions 0.9.49

### The general-purpose DAL verbs now warn when they land somewhere other than `data` ([\#331](https://github.com/thecartercenter/erifunctions/issues/331))

[`eri_read()`](https://thecartercenter.github.io/erifunctions/reference/eri_read.md),
[`eri_write()`](https://thecartercenter.github.io/erifunctions/reference/eri_write.md),
[`eri_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_list.md),
[`eri_file_exists()`](https://thecartercenter.github.io/erifunctions/reference/eri_file_exists.md),
[`eri_dir_exists()`](https://thecartercenter.github.io/erifunctions/reference/eri_dir_exists.md),
[`eri_dir_create()`](https://thecartercenter.github.io/erifunctions/reference/eri_dir_create.md),
[`eri_delete()`](https://thecartercenter.github.io/erifunctions/reference/eri_delete.md),
[`eri_dir_delete()`](https://thecartercenter.github.io/erifunctions/reference/eri_dir_delete.md),
and
[`eri_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_upload.md)
connect ambiently when you don’t pass `azcontainer` — but unlike almost
every other subsystem in the package, they resolved the *legacy*
`ERIFUNCTIONS_STORAGE_NAME` default rather than the `data` container
most production data actually lives in. That produced a real false
negative:
[`eri_file_exists()`](https://thecartercenter.github.io/erifunctions/reference/eri_file_exists.md)
answered `FALSE` immediately after a genuine upload, because it was
asking the wrong container.

**Not fixed yet, made loud instead.** Whether the ambient default itself
should change to `data` is still an open decision (issue
[\#331](https://github.com/thecartercenter/erifunctions/issues/331)) —
this only makes the mismatch visible: a `cli_warn` fires whenever one of
these functions connects ambiently to something other than `data`,
naming the container it actually landed on and how to target `data`
explicitly.

- **Not a breaking change.** Behavior is identical; only a new warning
  was added, and only when `azcontainer` is left `NULL`.

## erifunctions 0.9.48

### `eri_trigger()` is deprecated ([\#342](https://github.com/thecartercenter/erifunctions/issues/342))

[`eri_trigger()`](https://thecartercenter.github.io/erifunctions/reference/eri_trigger.md)
dispatched a GitHub Actions workflow (`data_ingestion.yml`) that does
not exist in `health-hsp-malaria`; every call has always failed. It is
retired rather than repaired: erifunctions is taking over the Power BI
output contract directly (ADR-0027), and once that lands there is no
pipeline left to trigger. Calling it now warns before failing the same
way it always did.

## erifunctions 0.9.47

### Bug fix: you can now authenticate as yourself when SP credentials are set (ADR-0028)

[`get_azure_storage_connection()`](https://thecartercenter.github.io/erifunctions/reference/get_azure_storage_connection.md)
accepts an `auth` argument, but the service-principal branch ran first
and never looked at it. So if `ERIFUNCTIONS_SP_CLIENT_ID` /
`ERIFUNCTIONS_SP_CLIENT_SECRET` were set in your session, passing
`auth = "authorization_code"` **did nothing** — you silently got a
service principal token, and the only way to act as yourself was to
delete the environment variables.

This matters beyond convenience.
[`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
is the human gate and writes an approval log, attributing it to the
identity **verified** from your Azure AD token (ADR-0003). A service
principal token carries no user claim, so that verification silently
lapses and the log falls back to whatever `ERI_ANALYST_ID` says — a
value anyone can set. Your approval then names you while Azure’s own
access record names the service principal, and nothing tells you the two
disagree.

- **A supplied `auth` is now binding** and outranks ambient SP
  environment credentials.
  `get_azure_storage_connection(auth = "authorization_code")` gets you
  interactive browser sign-in as yourself, whatever is in the
  environment. `creds_yaml_path` is binding the same way — it also used
  to lose to the environment variables.
- **The connection now announces which identity it used** — service
  principal (naming the client id) or the signed-in user. The silence
  was the actual harm: you could only discover you were the SP by
  printing the container object and reading `Authentication method:`.
  Use `eri_verbosity("quiet")` if you connect in a loop and don’t want
  the line.
- **Governed actions now warn when your identity could not be
  verified.** Announcing at connection time is not enough on its own,
  because
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
  and friends build their connection behind
  [`suppressMessages()`](https://rdrr.io/r/base/message.html). So the
  approval path itself now says, once per session, when the identity it
  is about to stamp is self-declared rather than verified. It warns, it
  does not block — unattended runs that approve as a service principal
  keep working.

**Not a breaking change.** CI and unattended pipelines that set the two
environment variables and pass no `auth` behave exactly as before, as do
internal callers like `.eri_spatial_con()`; they just emit one warning
per session now. `auth` defaults to `NULL` (meaning “unspecified”)
rather than the literal `"authorization_code"`, so a wrapper that
forwards its own `NULL` default still gets ambient pickup. See ADR-0028.

### Roadmap: Phase 3 redefined around the Power BI output contract (ADR-0027)

Phase 3 was written around retiring the contractor pipeline on a streak
of equivalent outputs. The consultancy has ended, so that streak has no
operator. **ADR-0027 supersedes ADR-0015:** `erifunctions` owns the
Power BI output contract and produces those inputs directly, with the
contractor pipeline consolidating in stages and the adapters retiring at
cutover rather than on a streak. No user-facing function changed; see
`docs/roadmap.md` Phase 3 and ADR-0027 for the plan.

## erifunctions 0.9.46

### Behavior change: `consistency:` DQ rules now actually run (ADR-0026)

**Every schema’s `consistency:` block – not a new one, every existing
one – now actually gets checked during real CMR DQ review.**
[`eri_cmr_dq_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_dq_report.md)
(the function
[`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)’s
DQ-review step and every direct check of staged CMR data runs) never
called the engine that evaluates `consistency:` rules; it’s been
silently inert since the feature shipped. This is now fixed.

If your country’s treatment schema has an `implausible_overcoverage` or
`treated_nonneg` rule (most do), the *next* CMR upload for that country
may surface flags that are newly checked, not newly wrong – the
underlying data issue, if any, was always there, just never actually
looked at. This is the intended fix, not a bug: review any new flags the
way you would any other DQ flag.

### Training tabs: sum of male+female trained must equal sum of new+refresher trained

Emalee reported mismatches on Ethiopia’s training tabs: the sum of
male+female trained should equal the sum of new+refresher trained, and
hasn’t always.
[`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)‘s
DQ review now checks this for Ethiopia’s 8 training types that report a
monthly new/refresher breakdown (CDD, CS, MMDP surgery/patient, Field
Ento, Hope Group Leader, HW, Lab – not the ToT sheets, which don’t have
one). Other countries’ combined training schemas can add the same rule
later; the underlying DQ engine capability (`lhs_sum`/`rhs_sum` on a
`consistency:` rule – summing several columns, for a measure with no
single roll-up column to compare against another) is now available to
any schema.

### Treatment frequency and treatment goal must agree

Two related DQ rules on every RB(oncho)/LF Treatment sheet, and (the
second one) every SCH/STH Treatment sheet too:

- If a treatment goal is reported (`target_pop` \> 0), the treatment
  frequency (`treatment_round`) must be 1, 2, or 4 – a real
  annual/biannual/quarterly MDA schedule, not an arbitrary count.
  Reported by Emalee.
- If the treatment frequency is 0 (no round happened this period), the
  treatment goal must be 0 too – a real target for a round that didn’t
  happen is a contradiction. Reported by Hannah, “this should be updated
  for all countries.”

### Legacy pipeline mirror filename fixed for Zack’s pipeline

The raw CMR file
[`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)
mirrors to the legacy contractor pipeline is now named
`{period}_{upload date}_{3-letter country code}`
(e.g. `202607_20260827_HTI.xlsx`), matching what that pipeline’s owner
(Zack) actually needs to pick up the most recent file – the previous
`{period}_{country}_{timestamp}` order and precision was preventing
that. Reported by Emalee.

## erifunctions 0.9.45

### Haiti LF CMR onboarding

[`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)’s
CMR flow can now bring in Haiti’s monthly LF (lymphatic filariasis)
programme reports, the same way as any RB-expansion country.

- CMR routing schema (`inst/schemas/cmr/ht.yaml`, an LF-only 9-sheet
  subset of the full RBLF template – no RB Treatment/oncho sheets,
  expected for Haiti’s LF-elimination-only program) and DQ schemas
  (`inst/schemas/ht_lf_programmatic_{treatment,mmdp,tas,mental_health}.yaml`,
  `inst/schemas/ht_rblf_programmatic_training.yaml`) authored and
  validated against the real HTI 2026 July submission – structure,
  admin-unit names (140 communes across 10 departments), and dropdown
  enumerations only, no treatment/patient counts read or persisted. Both
  `eri_split_cmr(dry_run = TRUE)` routing and an in-memory
  [`run_dq_checks()`](https://thecartercenter.github.io/erifunctions/reference/run_dq_checks.md)
  pass (no Azure write) came back clean on all 9 measures.
- `ht` registered in the `rb-expansion` pipeline’s `country_map`
  (`R/dal.R`) – the piece that actually gates
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)
  – mapping the wizard-facing `"ht"` code to the raw-drop’s `"hti"`
  subfolder (same split as the `hsp-mal` registry’s existing `dr`/`ht`
  -\> `dom`/`hti` convention; unlike bra/ven, Haiti’s wizard code and
  raw-drop folder aren’t identical).
- New `mental_health` `data_type` registered in
  `inst/registry/data_model.yaml` for Haiti’s “Mental Health” sheet –
  psychosocial/morbidity support for LF hydrocele/lymphoedema patients
  (home visits, support group meetings), not seen in any other onboarded
  country’s CMR and distinct from `mmdp`’s surgical/patient-training
  focus.
- Two files arrived for the 202607 period; the original had a template
  defect (the “Mental Health” sheet’s row-5 field codes wrongly
  copy-pasted from “LF Treatment”) that a same-day corrected file fixed.
  Confirmed
  [`run_dq_checks()`](https://thecartercenter.github.io/erifunctions/reference/run_dq_checks.md)
  catches the defect cleanly (two required-column flags) rather than
  silently misrouting – see `inst/schemas/cmr/ht.yaml`’s header note.
- Mirroring to the legacy contractor pipeline is on by default, same as
  every other non-cutover-tracked country.

Closes
[\#329](https://github.com/thecartercenter/erifunctions/issues/329).

## erifunctions 0.9.44

### Brazil/Venezuela (OEPA oncho) CMR onboarding

[`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)’s
CMR flow can now bring in Brazil and Venezuela’s monthly reports (OEPA
oncho program, Amazonas/Yanomami and South/Orinoco foci) the same way as
any RB-expansion country.

- CMR routing schemas (`inst/schemas/cmr/bra.yaml`/`ven.yaml`,
  oncho-only subset of sheets) and DQ schemas
  (`inst/schemas/{bra,ven}_oncho_programmatic_{treatment,prevalence,entomology}.yaml`,
  real ADM2 district `allowed_values`) authored and validated against
  real June 2026 submissions – routes and stages clean, DQ passes with
  no unexpected flags.
- `bra`/`ven` registered in `inst/registry/data_model.yaml` and, the
  piece that actually gates
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md),
  added to the `rb-expansion` pipeline’s `country_map` (`R/dal.R`) –
  without this a DA could not select either country in the wizard at
  all. They share the same `health-rb-country-expansion-dev` raw-drop
  convention as the African rb-expansion countries; this isn’t a
  separate legacy pipeline.
- Mirroring to the legacy contractor pipeline is on by default for both,
  same as every other non-cutover-tracked country
  (`.eri_wizard_should_mirror_cmr()`’s existing behavior – no code
  change needed).

Closes
[\#325](https://github.com/thecartercenter/erifunctions/issues/325).

## erifunctions 0.9.43

### Cross-sheet DQ checks (`cross_consistency:`)

Emalee reported (email, cc Hannah, no rush) three DQ checks needed while
reviewing Ethiopia’s most recent CMR, none of which the DQ engine could
express until now – each needs to compare data *across* sheets, not just
within one:

- Population reported for a district (IU) on the RB Treatment tab must
  equal population reported for that same district on the LF Treatment
  tab.
- For a country with CDD/CS/HW training tabs: if RB+LF treated for a
  district is \> 0, CDD+CS+HW training for that district must also be \>
  0 (and conversely, both must be 0 together).

New declarative `cross_consistency:` block on the CMR routing schema
(`inst/schemas/cmr/{country}.yaml`), evaluated by
[`eri_cmr_dq_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_dq_report.md)
(new `cross = TRUE` arg) – see
[ADR-0024](https://github.com/thecartercenter/erifunctions/blob/main/docs/adr/0024-cross-sheet-dq-at-staged-layer.md)
for the full design. Findings are workbook-level (not attributable to
one measure), logged to `{country}/rblf/programmatic/consistency/logs/`,
and surface through the same
[`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)/[`eri_dq_export()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_export.md)/[`eri_approve_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve_cmr.md)
chain as any other DQ flag, with a new `cross` logical column marking
them (`sheet = "(cross-sheet)"`, `excel_row`/`row` blank).
[`eri_approve_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve_cmr.md)
now also blocks on an unresolved cross-consistency finding – but only
when one was actually logged, so a period from before this shipped, or a
country with no `cross_consistency:` rules declared, is never
retroactively blocked.

Rules shipped for `eth` only; every other RBLF country’s routing schema
can opt in later by adding its own rules, since the sheet names and
district-roster overlaps between diseases differ per country. New
`R/dq_cross.R` (the engine), new registered `data_type: consistency` in
`inst/registry/data_model.yaml`.

## erifunctions 0.9.42

### `.odk_creds()` aborts on unresolved auth instead of a bare 401

A DA hit an opaque `HTTP 401` from `.odk_form_fields()` while running
[`eri_odk_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_upload.md).
Root cause: she had a valid session from
[`init_odk_connection()`](https://thecartercenter.github.io/erifunctions/reference/init_odk_connection.md),
but the upload call explicitly passed `con = NULL` plus
`auth = Sys.getenv("ODK_TOKEN")` (a separate CI/automation-only
credential she’d never set) – silently discarding her real session and
sending an empty `Authorization` header several calls before the failure
surfaced.

[`.odk_creds()`](https://thecartercenter.github.io/erifunctions/reference/dot-odk_creds.md)
now aborts immediately when the resolved `auth` is empty/NA, pointing at
[`init_odk_connection()`](https://thecartercenter.github.io/erifunctions/reference/init_odk_connection.md)/`con`
or the `ODK_URL`/`ODK_TOKEN` env vars, instead of letting a blank bearer
token reach the network and come back as a generic 401. Every ODK entry
point (`eri_odk_upload`, `eri_odk_sync`, `list_odk_projects`,
`download_odk_form`, `eri_odk_bulk_users`, `eri_survey_status`, etc.)
routes through this one helper, so the fix is general. Closes
[\#318](https://github.com/thecartercenter/erifunctions/issues/318).

### Conditional DQ ranges keyed on another column’s value (`range_overrides`)

Fixes two Ethiopia DQ over-flagging issues Emalee reported while
uploading the June 2026 CMR (202606), cc Hannah:

- **RB/LF Treatment’s `target_pop` no longer flags a legitimate 0.**
  Both schemas now capture the real `#rbtrt_programstatus` /
  `#lftrt_programstatus` field as a new `program_status` column, and
  `target_pop`’s range is conditioned on it: RB expects `[1, 1302823]`
  while transmission is still active (`Transmission ongoing`,
  `Transmission suppressed`, `Transmission suspected interrupted`,
  `PTS Failed`) and exactly `0` once it’s
  `Transmission interrupted`/`Transmission eliminated`; LF expects
  `[1, 500000]` before TAS (`MDA Not Started`, `MDA Started`,
  `Passed EMS`) and `0` once `Passed TAS1`/`TAS2`/`TAS3`. (LF keeps its
  existing, data-grounded 500000 ceiling rather than the 1302823 in
  Emalee’s email, which real LF data doesn’t support – see the schema
  comment.) Both keep their pre-existing bound as a fallback `range` for
  any row where `program_status` is missing or unrecognized, so that
  case still gets today’s coverage rather than going unchecked.
- **CDD/CS Training’s `goal`/`tot` caps widened to `[0, 10000]`**, up
  from `[0, 5000]` / `[0, 1000]` – real 202606 CDD training reached a
  goal of 8902 and a total of 7360, both already past the old caps. The
  other 8 training types sharing `eth_rblf_programmatic_training.yaml`
  (HW, Lab, MMDP, Field Ento, Hope Group, ToT) keep their original,
  tighter caps – real values for those stay under ~200, so a blanket
  widen would have meaningfully loosened DQ protection for them.

Both are built on the same new schema mechanism: `range_overrides`, an
ordered list of `{when: {column, op, value}, range: [lo, hi]}` blocks on
any numeric column. The first override whose condition is confirmed true
claims a row’s range; rows no override claims fall back to the column’s
base `range` (if any), else go unchecked – never flagged on an
unconfirmed guess. This generalizes the existing `range_when` gate
(which only turns a single range on/off) to cases where *which* range
applies varies by category, and adds `op: in`/`not_in` (list membership)
alongside the existing `<=`/`>=`/`==`/`<`/`>`/`!=`. A `when` block
missing `value` now warns and disables cleanly (falls back to the base
range / ignores the gate), rather than silently leaving the row
completely unchecked – caught in review before this shipped.

- Tracked as issue
  [\#320](https://github.com/thecartercenter/erifunctions/issues/320),
  feedback tickets
  [\#9](https://github.com/thecartercenter/erifunctions/issues/9)/#10.

## erifunctions 0.9.41

### Add a training_type discriminator to every combined training schema

[`eri_ingest_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest_cmr.md)
now stamps a `sheet` column (the real sheet name, resolved even when
`sheet` was passed as an index or slug) onto every row it returns. All 7
`{country}_rblf_programmatic_training.yaml` schemas (`sdn`, `ssd`,
`uga`, `eth`, `nga`, `mad`, `tcd`) alias it into a new required
`training_type` column, with `allowed_values` listing that country’s
real training sheet names.

This closes the gap flagged in 0.9.40’s review: rolling up `tot` across
a combined training measure (e.g. via
[`eri_query()`](https://thecartercenter.github.io/erifunctions/reference/eri_query.md))
previously had no way to distinguish which of several training audiences
(CDD vs. Field Ento vs. ToT, etc.) a row came from – `training_type` is
that discriminator. `eth`‘s schema in particular now lets someone
separate ToT’s “people trained as trainers” from the other 9 sheets’
“front-line workers trained.” See
[ADR-0023](https://github.com/thecartercenter/erifunctions/blob/main/docs/adr/0023-cmr-ingest-stamps-sheet-name.md).

**Migration note:** any `rblf/training` parquet already staged (not yet
approved) before this change was split without a `sheet` column, so it
will now be missing `training_type` (`required: true`) on its next DQ
check. Re-run `eri_split_cmr(..., supersede_staged = TRUE)` against the
same source workbook to refresh it (same mechanism as any other
staged-data fix, per ADR-0017) – nothing migrates automatically. As of
2026-07-15, this affects real staged data: `ssd` (6 files) and `uga` (8
files) both have staged `rblf/training` parquet that will need a
re-split; these counts will change as DAs work through their own
backlogs, so treat them as a pointer to check
[`eri_logs()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs.md),
not a permanent count.

- [`eri_ingest_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest_cmr.md)
  also now aborts with a clear message when `sheet` is passed as an
  out-of-range 1-based index, instead of R’s raw “subscript out of
  bounds”.

## erifunctions 0.9.40

### Fold ToT into eth’s training schema; real district lists for the entomology schemas

Two follow-ups to 0.9.39’s new DQ schemas:

- **`eth_rblf_programmatic_training.yaml` now includes Ethiopia’s “ToT
  Regional”/“ToT Zonal” (Training of Trainers) sheets**, instead of
  leaving them unsupported.
  [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)
  already routes them to `rblf/training` like every other training
  sheet, so they belong in the same schema, not a separate `data_type` –
  they just needed alias coverage for their distinct field-naming
  convention (`donor`/`goal`, and totals named `tot_reg_`/`tot_zone_`
  instead of the other 8 types’ plain `tot`). `district` is now
  `required: false` on this schema specifically: “ToT Regional”
  genuinely has no district-level field at all, and since each ingest
  only ever carries one sheet’s columns, relaxing this doesn’t weaken
  district validation for the other 9 sheet types today (an accepted,
  narrow trade-off if a future template revision ever drops a sheet’s
  own adm2 – see the schema’s header comment). **Caveat for anyone
  rolling up `tot` across this measure:** ToT counts “people trained as
  trainers,” a different metric from the other 8 sheets’ “front-line
  workers trained” – no discriminator column exists yet to separate
  them.
- **`uga_oncho_programmatic_entomology.yaml`/`eth_oncho_programmatic_entomology.yaml`
  now have real district `allowed_values`** (54 and 39 districts
  respectively), read directly from the raw “RB Ento Surveys” sheet –
  bypassing
  [`eri_ingest_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest_cmr.md)’s
  duplicate-field-code abort (ADR-0022) rather than waiting on it, since
  only the district column was needed, not a full clean ingest.
  Previously left unconstrained pending “once a corrected template lets
  the sheet ingest.”

## erifunctions 0.9.39

### Close the CMR DQ schema coverage gap for eth/nga/mad/tcd, and uga’s remaining gap

- **32 new DQ schemas**, built 2026-07-16 via read-only recon
  (structure/aggregate counts only, no records persisted or shared)
  against each country’s real most-recent CMR submission. Before this,
  [`load_dq_schema()`](https://thecartercenter.github.io/erifunctions/reference/load_dq_schema.md)
  hard-aborted with “schema not found” for any disease/measure without a
  bundled schema – meaning DQ review (and therefore approval) was
  completely broken past the initial split step for eth, nga, mad, and
  tcd, and partially broken for uga:
  - **uga** (5 of 7 measures were missing): `lf/mmdp`, `lf/tas`,
    `oncho/prevalence`, `oncho/entomology`, `rblf/training`.
  - **eth** (7 of 7, all): `oncho/treatment`, `lf/treatment`, `lf/mmdp`,
    `lf/tas`, `oncho/prevalence`, `oncho/entomology`, `rblf/training`.
  - **nga** (9 of 9, all): `oncho/treatment`, `lf/treatment`,
    `sch/treatment`, `sth/treatment`, `lf/mmdp`, `lf/tas`,
    `oncho/prevalence`, `oncho/entomology`, `rblf/training`.
  - **mad** (4 of 4, all – no oncho/sch/sth sheets in this country’s
    template): `lf/treatment`, `lf/mmdp`, `lf/tas`, `rblf/training`.
  - **tcd** (7 of 7, all): `oncho/treatment`, `lf/treatment`, `lf/mmdp`,
    `lf/tas`, `oncho/prevalence`, `oncho/entomology`, `rblf/training`.
- **uga’s and eth’s `oncho/entomology` schemas are structural-only** (no
  real district `allowed_values`): both countries’ real “RB Ento
  Surveys” sheet has the known duplicate field-code template defect
  (ADR-0022), which now blocks the whole workbook, so no real ingested
  data was available to source a district list from this pass. Fill in
  once a corrected template lets the sheet actually ingest.
- Each `rblf/training` schema combines every training-sheet prefix that
  country’s CMR template routes to `rblf/training` into one canonical
  column set, aliasing all of them – same precedent as
  `sdn_rblf_programmatic_training.yaml`/`ssd_rblf_programmatic_training.yaml`.
  **`eth_rblf_programmatic_training.yaml` includes `#cddtrn_`/`#cstrn_`
  (CDD/CS Training) structurally**, not from a successfully-ingested
  sheet – both sheets hit the same duplicate-field-code defect as “RB
  Ento Surveys” (ADR-0022) in Ethiopia’s real submission. **Known gap,
  not yet resolved:** Ethiopia’s “ToT Regional”/“ToT Zonal” sheets are
  still routed to `rblf/training` by `inst/schemas/cmr/eth.yaml`, but
  excluded from this schema. “ToT Regional” has no `adm2`/district field
  at all (distinct donor/goal/tot_reg\_\_male-fem shape) and can never
  satisfy this schema’s required `district` column under any alias
  mapping. “ToT Zonal” does have an `adm2` field, but a different shape
  otherwise (no adm3/disease, distinct tot_zone\_\_male/fem naming) –
  not aliased pending a decision on whether it fits this schema or needs
  its own `data_type`. Unlike CDD/CS, both ToT sheets ingest fine today,
  so ingesting either will produce a permanent, unresolvable DQ flag
  under this schema until this gap is resolved – a design decision for a
  maintainer, not made here.

## erifunctions 0.9.38

### CMR pipeline fixes from the uga/ssd/nga pilot session

- **[`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)
  now guarantees the staged filename leads with `{period}_`**, even when
  the source workbook’s own filename doesn’t (real CMR submissions are
  commonly human-titled,
  e.g. `"...Data Report Submitted_09-June-2026.xlsx"`). Previously the
  staged filename was built from `basename(path)` verbatim, so
  [`eri_approve_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve_cmr.md)’s
  period-substring match could fail to find files that DQ review had
  just flagged for that exact period (“No staged files found matching
  ‘202606’”).
- **Duplicate field codes in a CMR sheet’s row 5 (e.g. the known “RB
  Ento Surveys” master- template defect) now block the whole workbook**
  with a clear error, instead of silently suffixing the duplicate column
  and continuing. A DA works with a CMR submission as one unit; the
  failure is logged (`status = "error"`) before aborting so it’s still
  visible via
  [`eri_logs()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs.md).
- **UGA’s `target_pop` DQ range floor is now conditional on
  `treatment_round > 1`**
  (`inst/schemas/uga_oncho_programmatic_treatment.yaml`,
  `uga_sch_programmatic_treatment.yaml`). A present-but-zero target is
  only implausible once a round is actually underway — round 1
  legitimately reports 0 in many districts before scale-up.
  `.dq_check_ranges()` gained a general `range_when` gate
  (column/op/value) any schema can use for this pattern.
- **The interactive DQ review’s “Fix in source” prompt can now be
  cancelled** (blank answer) instead of looping forever on “This can’t
  be blank” when a DA picks it without the file path handy.
- **New
  [`eri_dq_review_note()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review_note.md)**
  logs a free-text note against a CMR period that isn’t tied to any
  specific DQ flag (e.g. confirming the workbook’s narrative section
  against the data). Wired into
  [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)’s
  interactive loop as “Add a note (not tied to a flag)”.
- **The legacy `projects`-blob mirror filename now leads with the
  period** (`{period}_ {country}_{timestamp}.ext`, was
  `{country}_{period}_{timestamp}.ext`), matching the real `YYYYMM_...`
  convention the legacy pipeline expects.
- **`eri_do("cmr")` now asks replace-vs-update when a DA brings in a new
  file for a period that’s already been split**, instead of silently
  defaulting to “add alongside” (leaving both the old and new staged
  files for
  [`eri_approve_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve_cmr.md)’s
  period match to promote). A correction supersedes the earlier staged
  data (`eri_split_cmr(supersede_staged = TRUE)`); a genuine update is
  added alongside it, same as before.

## erifunctions 0.9.37

### Enforce canonical, lowercase country/disease codes (ADR-0020)

- **`country`/`disease` are now normalized (lowercase + trim) and
  validated against a registry, closing the gap that let
  `uga/LF`/`eth/RB` (legacy-cased paths) get created in the first place
  ([\#303](https://github.com/thecartercenter/erifunctions/issues/303)).**
  `inst/registry/data_model.yaml` gains `countries:`/`diseases:`
  sections, matching the existing extensible `data_sources:`/
  `data_types:` pattern (an unregistered value warns, never blocks).
- **[`eri_data_path()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_path.md)**
  — the shared chokepoint nearly every write in the package routes
  through — now normalizes `country`/`disease` before building the path,
  so `"UGA"`/`"uga"`/`" Uga "` all produce the same canonical path.
- **[`eri_odk_register()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_register.md)**
  normalizes both before validating: `country` keeps its hard-abort on a
  genuinely unknown code (now case-insensitive, so `"UGA"` is silently
  corrected instead of erroring on case alone); `disease` gets a soft
  warning, not a hard error, since new disease programs can legitimately
  appear over time.
- Removed two independent, hardcoded country/disease lists
  (`R/odk_registry.R`’s `.KNOWN_COUNTRY_CODES`, `R/wizard.R`’s
  `.KNOWN_DISEASES`) that could already drift from each other;
  [`eri_data_model()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_model.md)
  now shows `country`/`disease` alongside the other three axes.
- **[`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md),
  [`eri_stage()`](https://thecartercenter.github.io/erifunctions/reference/eri_stage.md),
  [`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md),
  [`eri_dq_log()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_log.md),
  [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md),
  [`eri_stage_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_stage_cmr.md),
  and
  [`eri_approve_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve_cmr.md)
  also normalize `country`/`disease` at their own entry point**, not
  just via
  [`eri_data_path()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_path.md).
  Each of these hand-builds a log directory alongside the
  [`eri_data_path()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_path.md)-derived
  staged/processed/raw dir in the same call; without normalizing both
  from the same value, the log could still land at a differently-cased
  sibling path (e.g. `UGA/LF/.../logs/` next to `uga/lf/.../processed/`)
  — the same failure class as
  [\#303](https://github.com/thecartercenter/erifunctions/issues/303),
  one hop away.
- The `atlantis` training sandbox (needed for
  [`eri_data_path()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_path.md)’s
  general validation, used by CMR/DQ sandbox testing) is excluded from
  [`eri_odk_register()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_register.md)’s
  hard-validated country set and the ODK wizard’s country picker — ODK
  registration is production-only and already has its own sandbox
  convention (`uga`/`demo`).
- See
  [ADR-0020](https://github.com/thecartercenter/erifunctions/blob/main/docs/adr/0020-canonical-country-disease-codes.md)
  (amends
  [ADR-0012](https://github.com/thecartercenter/erifunctions/blob/main/docs/adr/0012-source-measure-data-model.md)
  point 5).

## erifunctions 0.9.36

### Fix: eri_odk_sync() no longer leaves stale test data in Azure after a real ODK deletion

- **[`eri_odk_sync()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_sync.md)
  now overwrites the raw blob on a zero-submission pull by default
  (`overwrite = TRUE`).** Previously, a 0-row ODK pull was always
  treated as “nothing to do” and skipped writing to Azure entirely — the
  raw Parquet from the last non-empty sync stayed in place. That meant a
  DA deleting test/bad submissions in ODK Central and re-syncing would
  see “Downloaded 0 records” but the dashboard/raw blob would keep
  showing the deleted data, because nothing ever cleared it. Reported by
  a DA working Uganda TAS-3, where a deleted-test-data re-sync silently
  left the stale data in place
  ([\#303](https://github.com/thecartercenter/erifunctions/issues/303)).
- Set `overwrite = FALSE` to restore the old skip-and-warn behavior,
  e.g. if a 0-row pull might be a transient ODK API failure rather than
  a genuine deletion at the source.
- **For forms with repeat groups, a zero-submission pull also deletes
  any repeat table already in `raw/` that the pull didn’t return** (ODK
  Central can omit a repeat group’s export CSV entirely once its parent
  has no submissions). Without this, a repeat table’s rows would keep
  pointing at parent submissions that no longer exist. See
  [ADR-0019](https://github.com/thecartercenter/erifunctions/blob/main/docs/adr/0019-odk-zero-row-parent-clears-raw-set.md),
  which amends ADR-0010 point 4.

## erifunctions 0.9.35

### Fixes from a live fresh-user trial of eri_do()

- After Phase D shipped, ran the `da-fresh-user` subagent (“Dana”) live
  against the real `atlantis` sandbox to actually exercise
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)
  and `vignettes/da-do-guide.Rmd`, not just re-read them – the same “run
  it, don’t just review it” discipline used for `da-dq-review-guide.Rmd`
  earlier this session. Found real gaps a source-read alone hadn’t
  surfaced:
  - **The top-level menu reappears after every flow** (finished or
    cancelled) – never stated plainly in the guide, only implied by
    contrast in the deep-link section. A first-timer seeing the menu
    again could reasonably wonder if something broke. Added a direct
    sentence.
  - **Ingest’s “Approve anyway?” gate checks the whole outstanding
    backlog for that country/disease/channel/measure, not just the file
    you just brought in** – live-confirmed a perfectly clean ingest can
    still trigger it, because of an unrelated flag left over from an
    earlier ingest into the same dataset. Clarified in both the wizard’s
    own warning message and the guide.
  - **A real grammar bug**, faithfully reproduced in the guide because
    it came straight from live output: `"1 log entry need review"`
    (should be “needs”). `cli`’s `{?y/ies}` pluralizes the noun but not
    the verb – fixed with `need{?s/}`.
  - **The “Cancelling out” section over-promised**: it claimed every
    stopped flow “tells you so,” but cancelling an early prompt (before
    anything’s been staged/written) is silent by design – nothing to
    report yet. Reworded to distinguish early (silent) cancels from
    later ones (which do narrate what was left in place).
  - Two comma-spliced opening sentences (in `getting-started.Rmd` and
    `da-do-guide.Rmd` itself) copy-edited for a faster first read.
  - `_pkgdown.yml`’s “Start here” reference group description now
    explicitly notes
    [`eri_guide()`](https://thecartercenter.github.io/erifunctions/reference/eri_guide.md)
    is deprecated in favor of
    [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md),
    rather than relying solely on the lifecycle badge on its own page
    rendering visibly in the group listing (unverified locally – this
    machine’s local `pkgdown`/`knitr` article rendering segfaults
    regardless of content).
- What Dana confirmed held up well, worth noting since it’s the actual
  point of writing a guide from source rather than live capture: every
  menu/prompt/confirmation transcript she checked live (top menu, CMR
  country list, disease/channel/measure pick-lists, onboarding menus,
  `flow=` deep-links, the invalid-flow error, the onboarding
  overwrite-protection prompt) matched `da-do-guide.Rmd` almost
  verbatim.

## erifunctions 0.9.34

### `eri_do(flow=)` deep links, and a real overwrite protection found along the way (Phase D of the interactive-wizard course correction)

- **`eri_do(flow = NULL)`**: pass `"cmr"`, `"ingest"`, `"odk"`,
  `"onboard"`, or `"review"` to jump straight into that flow, skipping
  the top-level menu – runs it once and returns, rather than looping
  back into the menu. An unrecognized name errors immediately rather
  than silently falling through. One shared dispatch table
  (`.ERI_DO_FLOWS`/`.eri_do_run_flow()`) backs both the menu and the
  deep-link, so they can’t quietly diverge.
- **Re-audited the design consult’s one-line Phase D scope**
  (“progress-detection polish, `eri_do('cmr')` deep-links,
  feedback-on-confusing-flag”) against what actually exists, the same
  discipline Phase C.3 applied to the doc-cutting plan.
  “Feedback-on-confusing-flag” is already served for the CMR flow and
  the `"review"` shortcut, both of which hand off into
  [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)’s
  loop where
  [`eri_dq_schema_submit()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_schema_submit.md)
  is already wired in – ingest/ODK have no DQ-flag-schema step inside
  the wizard at all by their own earlier-phase design, so for those two
  it means “reachable by calling the function directly,” not “exposed
  inside the wizard.” No new wizard-specific hook added either way.
  Extending CMR’s resume-detection pattern to ingest/ODK turned out not
  to be real polish either: ingest’s period is free text with no fixed
  key until
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
  is actually called (a resume check would need new, fragile core logic
  just to guess at what would be approved), and ODK’s
  [`eri_odk_sync()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_sync.md)
  has no partial-sync state to resume from at all (it re-downloads and
  overwrites every submission on every call) – its “already registered”
  check is the only persistent state there is, and it already does the
  right thing.
- **A genuine, previously-undiscovered gap surfaced investigating
  “progress-detection” instead**:
  [`eri_onboard_country()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_country.md)/[`eri_onboard_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_cmr.md)/[`eri_onboard_disease()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_disease.md)
  all unconditionally overwrite an existing local schema file with a
  fresh blank template – real data loss for a DA who re-runs onboarding
  after already filling in the TODO sections. Added
  `.eri_wizard_confirm_onboard_write()` (a
  [`file.exists()`](https://rdrr.io/r/base/files.html) check before the
  real write, no new core function needed) to all three onboarding
  sub-flows: it warns and asks a different, explicit confirm (“Overwrite
  with a fresh template? Any edits already made will be lost.”) when a
  target file already exists, instead of the normal “write this?”
  prompt.
- **A real bug caught by the test suite, not review**: the initial
  `flow=` validation error used `{.val {.ERI_DO_FLOWS}}` in a
  [`cli::cli_abort()`](https://cli.r-lib.org/reference/cli_abort.html)
  call, which errors in current `cli` versions because an interpolated
  expression starting with `.` is reserved for cli styles – fixed by
  assigning to a plain local variable first. Caught immediately by the
  new “unrecognized flow name” test, not by manual inspection.
- `vignettes/da-do-guide.Rmd` updated with the `flow=` deep-link
  examples and the overwrite-protection transcript.
- **`tests/testthat/test-wizard.R`** (134 tests, +21): every `flow=`
  value routes correctly and skips the top menu,
  case/whitespace-insensitivity, the unrecognized-name error, and the
  overwrite check for each of the three onboarding sub-flows
  (no-existing-file, existing-file-confirm, existing-file-decline).

## erifunctions 0.9.33

### New guide: a tour of `eri_do()` itself

- **`vignettes/da-do-guide.Rmd`**: the interactive-wizard course
  correction (Phases A-C.3) built four flows into
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)
  incrementally, each getting a “prefer to just do it?” callout in its
  own pipeline guide, but nothing ever documented the wizard’s own menu
  as a whole. This new guide is that missing piece: the top-level menu,
  then each of the five paths (CMR, surveillance ingest, ODK,
  onboarding, and the DQ-review shortcut) with its actual prompts and
  decision points, verified directly against `R/wizard.R`’s source
  (every menu title, confirmation prompt, and message string checked
  against the real code, the same accuracy discipline the
  guide-authoring recipe calls for). It deliberately stays a *tour*, not
  a redo of the domain-knowledge walkthroughs, each section points at
  its pipeline’s own guide (CMR, ingest, ODK, onboarding, DQ review) for
  the real captured output and field-level detail this one skips.
- [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)
  is interactive-only and refuses to run from a script, so none of this
  guide’s transcripts could be executed inside the document the way an
  ordinary function call could; every one is illustrated rather than
  live-captured, the same honest convention `da-cmr-guide.Rmd` and
  `da-odk-guide.Rmd` already use for their own non-sandbox-safe steps,
  and stated as such up front.
- Cross-linked from `_pkgdown.yml` (new “Quick reference & onboarding”
  entry), `docs/guides.md`, `getting-started.Rmd`, and every existing
  pipeline guide’s own
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)
  callout (`da-cmr-guide`, `da-ingest-guide`, `da-odk-guide`,
  `da-onboard-guide`, `da-dq-review-guide`, `da-logs-guide`,
  `da-cheatsheet`, `orientation`).

## erifunctions 0.9.32

### `eri_guide()` retired to a static lookup; doc cut turned out much smaller than planned (Phase C.3 of the interactive-wizard course correction)

- **[`eri_guide()`](https://thecartercenter.github.io/erifunctions/reference/eri_guide.md)
  is deprecated** (`r lifecycle::badge("deprecated")`,
  [`.Deprecated()`](https://rdrr.io/r/base/Deprecated.html) warning on
  every call). Its menu-driven console wizard could only ever *run* 4 of
  ~32 tasks; everything else it could only describe, which the vignettes
  and
  [`eri_task_map()`](https://thecartercenter.github.io/erifunctions/reference/eri_task_map.md)
  already do. Rather than delete the exported name outright
  mid-transition, it’s narrowed: `eri_guide(task_id)` still shows that
  task’s call, guide, and reference functions (no menu); called with no
  argument, it now just prints
  [`eri_task_map()`](https://thecartercenter.github.io/erifunctions/reference/eri_task_map.md)’s
  full listing. Deleted with the menu: `.eri_guide_zero_arg()`,
  `.eri_guide_show_task()`,
  `.eri_guide_last_branch_id()`/`.eri_guide_set_last_branch_id()`
  (session memory), `.eri_guide_resolve_branch_choice()` – none had a
  purpose once there’s no menu to drive.
- **The documentation-cutting plan turned out to be much smaller than
  the design consult estimated**, and this is worth explaining rather
  than force-fitting a number a stale plan guessed at. The consult
  (written before Phases A/B/C.1/C.2 shipped) assumed 7 DA pipeline
  guides (`da-cmr-guide`, `da-ingest-guide`, `da-odk-guide`,
  `da-onboard-guide`, `da-dq-review-guide`, `da-logs-guide`,
  `da-qc-feedback-guide`) were redundant “walkthroughs
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)
  replaces” and proposed folding all 7 into one ~10-vignette reference
  set. In practice: (1) each pipeline guide already got a “prefer to
  just do it? run
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)”
  callout as its own phase shipped, so the redirect the consult wanted
  was already delivered incrementally, not deferred to this phase; (2)
  `da-odk-guide` and `da-onboard-guide` cover substantial ground
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)
  does NOT automate (monitoring a survey, managing ODK app users,
  filling in/validating/submitting a schema) – cutting them would have
  destroyed real, non-redundant domain knowledge; (3)
  `da-dq-review-guide` documents the *exact* interactive loop
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)’s
  CMR flow hands off into, and `da-logs-guide` documents the *exact*
  tools
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)
  points a DA at for manual backlog triage – both are reference material
  for what the wizard is already doing, not competing walkthroughs; (4)
  `da-qc-feedback-guide` has no wizard overlap at all (offline QC +
  Teams notification, a different task entirely). The actual redundancy
  was much narrower: two “quick reference” pages (`da-cheatsheet`,
  `orientation`) whose “which pipeline do I use?” decision trees purely
  duplicated
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)’s
  own menu, with no other unique content – both trimmed to a one-line
  pointer at
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md),
  keeping everything else. Also added the missing wizard-context
  callouts to `da-dq-review-guide`/`da-logs-guide` (point 3 above).
  **Net: 0 vignettes deleted** (still 25) – this re-audit found 8 real
  vignettes the consult’s own plan never mentions at all
  (`da-adhoc-guide`, `da-cheatsheet`, `da-reporting-guide`,
  `da-survey-report-guide`, `dq-pipeline`, `epi-dq-guide`,
  `orientation`, `sharepoint-workflow`), meaning its “~26 -\> ~11” count
  was already built on an incomplete picture – forcing a cut to hit that
  stale number would have been solving to a guessed target instead of to
  genuine redundancy.
- **`onboarding.Rmd`** (the paced new-DA path): the “ingestion spine”
  days now point at
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)
  as the primary way to do each task, with the existing guides reframed
  as “what’s happening underneath.” Also removed the “Competency
  checklist (DA + mentor sign off)” heading’s mentor-sign-off framing (a
  DA rules complaint raised earlier this session, superseded at the time
  by the larger course correction – finally addressed here since this
  file was already being revised). `pkgdown/index.md`/`README.md`’s
  [`eri_guide()`](https://thecartercenter.github.io/erifunctions/reference/eri_guide.md)
  mentions reworded to
  [`eri_task_map()`](https://thecartercenter.github.io/erifunctions/reference/eri_task_map.md).

## erifunctions 0.9.31

### `eri_do()` now covers onboarding too (Phase C.2 of the interactive-wizard course correction)

- **[`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)’s
  top menu gained “Onboard a new country, disease, or data type”**,
  powered by a new `.eri_flow_onboard()` (`R/wizard.R`) covering all
  three real onboarding shapes: a surveillance country/disease
  ([`eri_onboard_country()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_country.md)),
  a CMR country (`eri_onboard_cmr(create_dirs = TRUE)`), and an NTD
  disease’s MDA/prevalence schemas
  ([`eri_onboard_disease()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_disease.md),
  local-only, no Azure folders). Each sub-flow dry-runs first (reusing
  the real function’s own `dry_run = TRUE` preview text), confirms, then
  writes for real.
- **Deliberately stops at “the schema template is written and the
  folders exist.”** `da-onboard-guide.Rmd`’s own golden rule is
  “onboarding scaffolds; it doesn’t finish for you” – filling in a
  schema’s disease-specific columns, validating it, and submitting it
  via pull request are real domain judgment calls no wizard should
  fabricate. The three `eri_onboard_*()` functions already print their
  own “Next steps” via `cli_inform()`, so the flow doesn’t re-print or
  paraphrase that text – one copy, not two that can quietly drift apart.
- **Real bug found and fixed while building this**:
  `.eri_wizard_prompt_country_code()` (shared with Phase B’s ingest
  flow) validated typed country codes against `^[a-z]{2,4}$` – but the
  package’s own sandbox demo country, `atlantis` (8 letters), is exactly
  the example its own warning message names as valid, and would have
  been silently rejected. Onboarding is precisely the flow where a DA
  types a brand-new code, so this surfaced immediately; widened to
  `^[a-z]{2,15}$` and added a regression test locking in the `atlantis`
  case.
- **review-agent caught a real scope drift before merge**: the
  surveillance and CMR sub-flows called
  [`eri_onboard_country()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_country.md)/[`eri_onboard_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_cmr.md)
  without ever surfacing `language` (“en”/“fr”), silently defaulting to
  English – a real gap for ERI’s own Francophone countries (Haiti), and
  exactly what the design consult called for (“language from a
  pick-list”). Added a shared `.eri_wizard_prompt_language()` prompt to
  both sub-flows.
- Cross-linked from `pkgdown/index.md`, `README.md`, and a callout at
  the top of `vignettes/da-onboard-guide.Rmd` pointing at
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md).
- **`tests/testthat/test-wizard.R`** (113 tests, +27 over Phase C.1):
  routing across the three sub-flows, each sub-flow’s dry-run -\>
  confirm -\> real-write order, decline-to-confirm and
  cancel-on-blank-input/language-prompt paths, and the NTD flow’s
  menu-choice -\> `data_types` vector mapping.

## erifunctions 0.9.30

### `eri_do()` now covers ODK sync too (Phase C.1 of the interactive-wizard course correction)

- **[`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)’s
  top menu gained “Pull in ODK survey submissions”**, powered by a new
  `.eri_flow_odk()` (`R/wizard.R`): connect, pick a project and form
  from what’s actually visible on the account (no memorizing
  project/form IDs), register the form if it isn’t already (asking only
  for country and disease — the server URL comes from the live
  connection, never asked), then sync. Built on the real
  [`init_odk_connection()`](https://thecartercenter.github.io/erifunctions/reference/init_odk_connection.md)
  /
  [`list_odk_projects()`](https://thecartercenter.github.io/erifunctions/reference/list_odk_projects.md)
  /
  [`list_odk_forms()`](https://thecartercenter.github.io/erifunctions/reference/list_odk_forms.md)
  /
  [`eri_odk_register()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_register.md)
  /
  [`eri_odk_sync()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_sync.md)
  /
  [`eri_odk_list_registered()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_list_registered.md)
  functions — nothing reimplemented.
- **Deliberately stops at `research/raw/`.** Read `da-odk-guide.Rmd` in
  full before designing this: unlike CMR and surveillance ingest, there
  is no automated stage-then-approve path for ODK data — the real guide
  shows a manual
  [`eri_write()`](https://thecartercenter.github.io/erifunctions/reference/eri_write.md)
  step after ad hoc quality-checking. Rather than fabricate an approve
  step the underlying tooling doesn’t support, the flow is honest about
  handing off there, with a pointer at the surveillance ingest guide and
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
  for the next step.
- **Confirms the header-comment thesis from Phase B**: with CMR, ingest,
  and now ODK all built, the three flows genuinely do not share enough
  top-level shape to justify the design consult’s proposed declarative
  `flow_map.yaml`/`kind:`-dispatch schema — only the low-level helper
  vocabulary (`.eri_prompt_pick_country()`, `.eri_wizard_confirm()`,
  `.eri_wizard_step()`, etc.) is actually shared. `R/wizard.R`’s header
  comment now records this as a settled, evidence-based conclusion
  rather than a deferred question.
- Cross-linked from `pkgdown/index.md`, `README.md`, and a callout at
  the top of `vignettes/da-odk-guide.Rmd` pointing at
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md).
- **`tests/testthat/test-wizard.R`** (83 tests, +16 over Phase B): the
  full connect → discover → register → sync path, the already-registered
  short-circuit (no redundant registration call), and two clean-failure
  paths (connection fails, no visible projects) — every
  live-ODK-touching function reachable on each path mocked directly, per
  this session’s test-mock-safety discipline.

## erifunctions 0.9.29

### `eri_do()` now covers surveillance ingest too (Phase B of the interactive-wizard course correction)

- **[`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)’s
  top menu gained “Bring in a surveillance dataset”**, powered by a new
  `.eri_flow_ingest()` (`R/wizard.R`) on the same shared helpers as the
  CMR flow: pick the file with a native dialog, confirm the reporting
  period, and one
  [`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md)
  call does raw-archive + DQ-check + stage (unlike CMR’s multi-step
  upload/stage/split,
  [`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md)
  is a single call by design). `mirror_pipeline` is auto-detected the
  same way as CMR’s flow — via
  [`eri_cutover_status()`](https://thecartercenter.github.io/erifunctions/reference/eri_cutover_status.md),
  and only even considered for a country actually registered for the
  `hsp-mal` legacy mirror (most aren’t, and the wizard checks that first
  rather than ever constructing a call it knows
  [`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md)
  would reject).
- **Two new reusable helpers**, needed because ingest’s country/disease
  have no backing registry the way CMR’s `rb-expansion` pipeline does:
  `.eri_prompt_pick_or_type()` (a pick-list with a typed “Other” escape
  hatch — used for disease, which ADR-0012’s data model deliberately
  leaves unregistered) and `.eri_wizard_prompt_country_code()` (a
  validated free-typed country code, since
  [`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md)
  is deliberately not country-locked — that’s what lets the DA guides
  demo safely on the made-up `atlantis` country).
- **Deliberately did NOT ship ODK in the same PR.** Two things turned
  out to be genuinely different from CMR, not just superficially:
  ingest’s approval period is free text matched against the staged
  filename
  ([`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)’s
  own documented behavior — no fixed `YYYYMM` convention to detect), and
  its DQ flags land in the generic
  [`eri_logs()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs.md)
  backlog, not
  [`eri_cmr_dq_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_dq_report.md)’s
  per-sheet shape
  [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)’s
  loop is built for. So this flow’s DQ step is a summary of any open log
  entries plus a pointer at the existing scriptable triage tools
  ([`eri_logs()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs.md)/[`eri_dq_flag_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_flag_resolve.md)/[`eri_logs_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs_resolve.md)),
  not a full interactive per-flag walker — smaller than CMR’s DQ stage,
  and stated that way here rather than overstating parity. Building that
  properly, and ODK’s own registration workflow, are real follow-on
  work, not rushed in alongside this.
- Cross-linked from `pkgdown/index.md`, `README.md`, and a callout at
  the top of `vignettes/da-ingest-guide.Rmd` pointing at
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md).
- **`tests/testthat/test-wizard.R`** (67 tests, +21 over Phase A): every
  new helper unit-tested directly (including the “never even check
  cutover status for a country that was never registered for the mirror
  at all” case), a full flow integration test, and a real failure-mode
  test (DA declines to approve with open DQ log entries outstanding).

## erifunctions 0.9.28

### `eri_do()`: a guided console wizard that runs the CMR pipeline for you (Phase A of the interactive-wizard course correction)

- **Added
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)**
  (`R/wizard.R`), a menu-driven wizard that carries a Data Analyst
  through bringing a monthly country report (CMR) into the system end to
  end: pick a country from a pick-list (never typed), pick the local
  file with a native file dialog
  ([`rstudioapi::selectFile()`](https://rstudio.github.io/rstudioapi/reference/file-dialogs.html)/[`file.choose()`](https://rdrr.io/r/base/file.choose.html),
  never a hand-constructed Azure path), confirm the filename-detected
  reporting month, then watch upload → stage → split happen
  automatically, handing off directly into the same review-and-approve
  loop
  [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)
  already uses. No function names to memorize.
- **This is a direct course correction**, not an extension of the
  docs-site redesign above. That work optimized *discoverability* (can a
  DA find the right guide); the actual ask, stated explicitly, was
  *execution simplicity* (can a DA do the job without learning the
  tool). A design consult (commissioned this session, full document at
  `docs/design/interactive-wizard-consult.md`) verified the real fix is
  smaller than it first looked: the “9-function ordeal” DAs faced was
  inflated — 2 steps are read-only inspection and the last 4 are already
  one function
  ([`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md))
  — so the genuinely new work is just the front half (upload → stage →
  split), then handing off to what already works.
- **`mirror_pipeline` is now auto-detected, never asked about.**
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)
  checks `eri_cutover_status()$eligible` for every disease/measure this
  workbook feeds and mirrors to the legacy pipeline only for streams
  that haven’t yet proven 3-period parity (ADR-0015) — a DA never sees
  or decides this flag. An unrecorded/errored stream defaults to
  mirroring, the safe direction.
- **[`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)’s
  main loop is now `.eri_dq_review_loop()`**, extracted so
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)
  can hand off directly into it (with the plan it just built, no extra
  lookup) instead of duplicating the check → fix → re-check → approve
  control flow.
  [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)
  itself is unchanged — same signature, same console behavior — and now
  also returns (invisibly) whether the session ended `"approved"`,
  `"force_approved"`, or `"exited"`, which
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)
  uses to decide whether to print its own closing message.
- **Deliberately concrete R, not a declarative flow schema.** The
  consult’s own design proposed a `flow_map.yaml`/`kind:`-dispatch
  engine generalizing across pipelines from the start — building that
  for a single consumer (Phase A has exactly one flow) would be exactly
  the premature abstraction this whole redesign effort has repeatedly
  avoided. Deferred until Phase B gives it two more real flows
  (surveillance ingest, ODK) to generalize from.
- **`tests/testthat/test-wizard.R`** (46 tests): every helper
  unit-tested directly (country picker, file picker fallback chain,
  period detection matching
  [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)’s
  own regex exactly, path derivation against the real pipeline registry,
  mirror auto-detection including the error-defaults-to-mirror case),
  plus a full flow integration test asserting the real core functions
  are called in the right order with the derived path/period/mirror flag
  — and cancel/ decline/resume-in-progress paths, so a DA backing out or
  an interrupted session doesn’t silently do the wrong thing.
- Cross-linked from `pkgdown/index.md`, `README.md`, and a callout at
  the top of `vignettes/da-cmr-guide.Rmd` pointing at
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)
  as the easier path — the full guide-cutting pass (~26 articles → ~11)
  is Phase C, not done here.
- **A review pass caught and fixed several real gaps before merge**:
  [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)’s
  own `@returns` doc still said “invisibly, `NULL`” after the loop
  extraction, when it now returns the exit status (a real doc/behavior
  mismatch, fixed). `.eri_flow_cmr()` opened `projects_con` for the
  upload step but didn’t thread it (or `data_con`) through to
  [`eri_stage_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_stage_cmr.md)/the
  dry-run
  [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)
  call, so each opened its own extra live-Azure connection — now
  threaded throughout. `.eri_prompt_pick_file()` called
  [`file.choose()`](https://rdrr.io/r/base/file.choose.html)/[`rstudioapi::selectFile()`](https://rstudio.github.io/rstudioapi/reference/file-dialogs.html)
  inline, which can’t be safely mocked (base-package locking) — any test
  of its re-ask/fallback logic would have risked a real, blocking GUI
  dialog in headless CI; extracted into `.eri_wizard_raw_file_dialog()`
  so tests can mock just that piece, and added the tests. The top menu’s
  “review something already staged” shortcut had no test at all; added
  one. The CMR guide’s new callout used `.eri-path-nav`, a CSS class
  documented for strictly-ordered-path footers (this guide isn’t part of
  one) — switched to a plain blockquote matching the guide’s own
  existing callout convention instead.

## erifunctions 0.9.27

### Fix: the site homepage logo rendered doubled and at full column width

- `pkgdown/index.md`’s logo `<img>` (added in the docs-site redesign’s
  Phase 4) was on its own line above the `# erifunctions` heading, not
  inline with it like `README.md`’s identical-looking tag. That meant
  two real bugs, not one: (1) pkgdown’s
  `main img { max-width: 100%; height: auto }` rule overrode the HTML
  `height="120"` attribute, rendering the logo at up to the full width
  of the main content column — a first-pass fix tried overriding this
  with an inline `style=`, which worked but papered over the real
  problem; (2) a review pass building the actual page locally
  (`pkgdown:::build_home()`) found the manual `<img>` was being rendered
  **alongside**, not instead of, pkgdown’s own auto-injected logo —
  pkgdown only de-duplicates a manual logo when it sits *inside* the
  `<h1>` (the `# pkg <img .../>` idiom `README.md` already used
  correctly), and this tag was a sibling paragraph before it, so both
  logos survived and both floated right. Fixed properly by matching
  `README.md`’s exact working idiom
  (`# erifunctions <img ... height="120" />` on one line) instead of a
  separate inline-style workaround — pkgdown’s own de-dupe and its
  already-correct `.template-home img.logo { width: 120px }` rule now
  handle sizing entirely, the same mechanism that was already working
  correctly for every other pkgdown-templated package.

## erifunctions 0.9.26

### `eri_guide()` remembers where you were, jumps straight to a task, and a documentation audit (docs site redesign, phase 7)

- **[`eri_guide()`](https://thecartercenter.github.io/erifunctions/reference/eri_guide.md)
  gained a `task_id` argument**: `eri_guide("check_cmr")` jumps straight
  to that task’s detail screen, skipping the category/task menus — a
  deep link for anyone who already knows what they’re looking for (from
  a script, a colleague’s note, or a future epilogue hint). Unknown ids
  abort with a clear message pointing at
  [`eri_task_map()`](https://thecartercenter.github.io/erifunctions/reference/eri_task_map.md).
- **[`eri_guide()`](https://thecartercenter.github.io/erifunctions/reference/eri_guide.md)
  now remembers the last category you visited this session** and offers
  to “Continue in …” it at the top of the menu next time, instead of
  always starting from the top. Uses the same
  [`getOption()`](https://rdrr.io/r/base/options.html)/[`options()`](https://rdrr.io/r/base/options.html)
  session-state convention as
  [`eri_verbosity()`](https://thecartercenter.github.io/erifunctions/reference/eri_verbosity.md)
  (`R/console.R`), not a new package-environment pattern — resets with a
  fresh R session.
- **A registry accuracy sweep found two real bugs the existing tests
  couldn’t catch**: `call:` templates that *parse* as R can still
  silently omit a *required* argument. `start_project`’s
  `eri_research_init(project_name)` dropped 3 required arguments
  (`country`, `disease`, `description`); `population_totals`’s
  `eri_spatial_pop(boundaries)` used a parameter name (`boundaries`)
  that doesn’t exist on the real function (`shapefile`). Both fixed, and
  `test-task-map.R` gained a permanent check: every `call:` template
  must represent every required argument of its own referenced function,
  not just parse as valid R.
- **A roxygen title/`@family` audit** (via `roxygen2::parse_package()`,
  not eyeballing): checked all 157 exported functions’ titles for
  sentence case and no trailing period — found exactly one real issue
  ([`erifunctions_io()`](https://thecartercenter.github.io/erifunctions/reference/erifunctions_io.md)’s
  all-lowercase, fragment-style title; the 4 flagged S3 print/summary
  methods are conventionally undocumented and not a real gap). Added
  `@family` tags to 25 functions across 3 tight, already-vetted clusters
  (CMR pipeline, DQ schema override, ODK Central) — a first pass, not an
  exhaustive 150-function sweep; `_pkgdown.yml`’s reference index
  already covers cross-function discovery at the browse level, so
  `@family`’s marginal value here is the “See Also” block on an
  individual function’s own help page, not a replacement for it.
- **“Preflight checks” scoped conservatively**: real per-function
  argument collection (so more tasks could run from the wizard) stays
  out of scope — most leaves mix simple strings with real R objects (a
  data frame, an sf shapefile) a console prompt can’t safely fabricate,
  and a smart per-arg-type schema to distinguish them would be new
  complexity for uncertain benefit. “Run it now”’s existing
  `tryCatch`-and-report (Phase 5) is treated as the guardrail against a
  live call failing.
- **A serious near-miss, caught and fixed before merge**: a bug in a
  *test* (a `scripted()` mock closure re-created fresh inside its own
  wrapper function, so it always returned the same first response
  instead of advancing) sent
  [`eri_guide()`](https://thecartercenter.github.io/erifunctions/reference/eri_guide.md)’s
  menu loop into an infinite “Run it now” loop on a zero-argument task
  whose call is
  [`get_azure_storage_connection()`](https://thecartercenter.github.io/erifunctions/reference/get_azure_storage_connection.md)
  — which is real, and hit the live `eridev` Azure tenant repeatedly
  until the runaway process was killed. No data was written (the call is
  a read-only auth/connection handshake), but it burned real API calls
  against live infrastructure from what was meant to be an offline unit
  test. Fixed the test bug (build the `scripted()` closure once, outside
  the mock wrapper) and a second, related infinite-loop bug it exposed
  in a different new test (a mock that never returned an “Exit” choice
  for the top-level menu). Lesson: any test that drives an interactive
  loop via a mocked prompt has to be traced for every route the mock can
  take, not just the intended one — offline test code that accidentally
  reaches an un-mocked live-integration function will actually run it.

## erifunctions 0.9.25

### Pipeline functions now hint at the next step, sourced from the task registry (docs site redesign, phase 6)

- **Five pipeline functions now print a one-line “Next:” hint on
  success**, naming the natural next task and its representative call:
  [`eri_spatial_reconcile()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_reconcile.md)
  (→ join points to admin units and map them),
  [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)
  (→ review and approve the CMR interactively),
  [`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md)
  (→ triage the log backlog),
  [`eri_approve_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve_cmr.md)
  (→ triage the log backlog), and
  [`eri_research_init()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_init.md)
  (→ log progress and manage artifacts as you go). Gated at “full”
  verbosity like every other narration
  ([`.eri_say_info()`](https://thecartercenter.github.io/erifunctions/reference/dot-eri_say_info.md),
  `eri_verbosity("quiet")` silences it same as anything else).
- **The hook is a new optional `epilogue_after:` field in
  `inst/registry/task_map.yaml`**, not new logic scattered across five
  files: each hooked leaf names one of its own `reference:` functions as
  the unambiguous completion point, and `.eri_task_epilogue()`
  (`R/task_registry.R`) does the actual lookup + printing generically
  from the leaf’s own `next:` field. Only 5 of the ~32 tasks got a hook
  — most multi-reference leaves (e.g. “log progress and manage
  artifacts,” which covers six functions called routinely throughout a
  study) have no single call that means “done with this task,” and
  guessing one would fire the hint at the wrong moment; those are
  deliberately left unhooked rather than forced.
- **`tests/testthat/test-task-map.R` gained 3 new integrity checks**:
  every `epilogue_after:` value is in that leaf’s own `reference:` list
  (so the hook can’t name a function the task doesn’t even claim to
  touch), every leaf with `epilogue_after:` also has a `next:` to point
  to, and no two leaves hook the same function — plus 3 runtime tests
  exercising `.eri_task_epilogue()` directly (a real hook fires the
  right message, an unregistered function name is silent, and quiet
  verbosity suppresses it).
- A review pass caught that nothing exercised the real call sites in
  situ — every existing test covering the 5 hooked functions’ success
  paths, plus the new `.eri_task_epilogue()` unit tests, but nothing
  that would fail if the `.eri_task_epilogue(...)` call at a real call
  site were ever deleted or broken (it’s wrapped in `tryCatch`, so a
  broken lookup fails silently, not loudly). Added one
  `expect_message(..., "Next:")` per hooked function to `test-cmr.R`
  (×2), `test-dal.R`, `test-research.R`, and `test-spatial.R`. Also
  tidied
  [`eri_spatial_reconcile()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_reconcile.md)’s
  hook placement to match the other four (assign, then epilogue, then
  return a bare variable — nothing after the hook can fail) and added a
  one-line comment at `.eri_task_epilogue()`’s `[[1]]` explaining the
  single-match assumption it relies on.

## erifunctions 0.9.24

### `eri_guide()`: an interactive console wizard over the task registry (docs site redesign, phase 5)

- **Added
  [`eri_guide()`](https://thecartercenter.github.io/erifunctions/reference/eri_guide.md)**,
  an
  [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)-style
  interactive menu wizard over the task registry
  (`inst/registry/task_map.yaml`): pick a category, pick a task, see its
  call, its guide, and the reference functions it touches. Reuses
  `R/dq_review.R`’s exact
  `.eri_prompt_menu()`/[`utils::menu()`](https://rdrr.io/r/utils/menu.html)
  primitives — nothing new to learn, nothing persisted, safe to exit and
  rerun anytime.
- **The “run guardrail” is mechanical, not a schema field**: a task’s
  call is only offered as “Run it now” when it parses to a genuinely
  zero-argument call (`.eri_guide_zero_arg()`, checked against the exact
  same call string `test-task-map.R` already verifies parses as R) — 4
  of the ~32 registry tasks qualify
  ([`get_azure_storage_connection()`](https://thecartercenter.github.io/erifunctions/reference/get_azure_storage_connection.md),
  [`eri_data_model()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_model.md)
  ×2,
  [`eri_template_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_template_list.md)).
  Everything else needs real argument values this wizard has no safe way
  to fabricate, so it can only be shown, with its guide opened
  ([`utils::vignette()`](https://rdrr.io/r/utils/vignette.html)) for the
  full walkthrough. Deeper argument collection (preflight checks,
  session memory) stays scoped to Phase 7 (“wizard depth”) rather than
  building it prematurely here.
- **Added `tests/testthat/test-guide.R`**: the interactive-only guard,
  the zero-arg classifier (both synthetically and cross-checked against
  every call actually in the bundled registry), and the menu loop itself
  via the same scripted-`.eri_prompt_menu()` mocking pattern
  `test-dq_review.R` already established.
- Cross-linked from `pkgdown/index.md` and `README.md`’s task-index
  callout, and added to `_pkgdown.yml`’s “Start here” reference group
  alongside
  [`eri_task_map()`](https://thecartercenter.github.io/erifunctions/reference/eri_task_map.md)/[`eri_data_model()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_model.md).
- A review pass caught that “Run it now” had no `tryCatch`, unlike the
  “Open the guide” branch right next to it — a live call that fails
  (auth cancelled, no network) would have dumped a raw error at a Data
  Analyst mid-wizard instead of returning to the menu; fixed. Also fixed
  a silent case: [`eval()`](https://rdrr.io/r/base/eval.html)’s return
  value isn’t auto-printed the way typing the same call at the console
  would be, so a genuinely visible result
  (e.g. [`get_azure_storage_connection()`](https://thecartercenter.github.io/erifunctions/reference/get_azure_storage_connection.md)’s
  connection object) was being discarded with no confirmation the
  connect succeeded — now printed via
  [`withVisible()`](https://rdrr.io/r/base/withVisible.html), matching
  console behavior exactly. New tests cover both the failure path and
  the visible-result path.

## erifunctions 0.9.23

### A real front door: role cards + a pipeline diagram on the site homepage (docs site redesign, phase 4)

- **Added `pkgdown/index.md`**, a pkgdown-only homepage (pkgdown checks
  `pkgdown/index.md` before `index.md` before `README.md`; placed inside
  `pkgdown/`, already `.Rbuildignore`d for
  `pkgdown/extra.css`/`pkgdown/favicon/` in earlier phases, rather than
  at the package root — a root-level `index.md` triggers `R CMD check`’s
  “Non-standard file/directory found at top level” NOTE, caught by a
  review pass reading the actual CI log rather than trusting the green
  check mark) built for a site visitor rather than a GitHub browser: two
  role cards (Data Analyst / Epidemiologist), each with its ordered path
  and a link into the paced/analytics follow-on; a callout up top to the
  new [task-index
  article](https://thecartercenter.github.io/erifunctions/articles/task-index.html)
  for “what are you trying to do?”; and a Mermaid diagram of the raw →
  staged → processed pipeline with the
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
  gate. `README.md`’s own content is unchanged aside from the routine
  version-line bump — it’s still the GitHub landing page and the fuller
  reference (install steps, environment variables, contributing) the
  homepage links out to.
- Verified locally via `pkgdown:::build_home()` (not a full
  `build_site()` — the home page alone doesn’t need the
  reference/article build): confirmed the role cards and Mermaid diagram
  render, and caught that `man/figures/logo.png` needs `copy_figures()`
  to run before `build_home()` or pkgdown can’t resolve the path it
  rewrites to (`reference/figures/logo.png`) — a build-order detail of
  my local verification harness, not a site bug (the real `build_site()`
  call always runs both steps).
- A review pass also reconciled the install snippet with README’s
  (`devtools::install_github()`, not `remotes::install_github()`) — both
  work, but the site and the README are meant to converge, not quietly
  diverge on the first thing a new user copies.

## erifunctions 0.9.22

### A task registry answers “what are you trying to do?” (docs site redesign, phase 3)

- **Added `inst/registry/task_map.yaml`**, a tree of ~31 common DA/Epi
  tasks grouped into 8 categories (get set up, bring data in, check
  quality & approve, work the backlog, use approved data, run a research
  study, places & maps, add a new program). Each leaf names a
  representative call, the guide that walks it end to end (if any), and
  the reference functions it touches — the single shared source the rest
  of the guidance system (the task-index article now, the planned
  [`eri_guide()`](https://thecartercenter.github.io/erifunctions/reference/eri_guide.md)
  console wizard and pipeline-function “next step” epilogues later)
  reads from, instead of three copies that can drift apart.
- **Added
  [`eri_task_map()`](https://thecartercenter.github.io/erifunctions/reference/eri_task_map.md)**,
  an exported console printer (in “Start here”, alongside
  [`eri_data_model()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_model.md))
  that prints the tree grouped by category with each task’s call and
  guide, and returns the flattened registry invisibly as a data frame.
- **Added the generated [task-index
  article](https://thecartercenter.github.io/erifunctions/articles/task-index.html)**
  (“What are you trying to do?”), a real executed chunk that reads the
  bundled registry and renders a
  [`knitr::kable()`](https://rdrr.io/pkg/knitr/man/kable.html) table —
  it can’t go stale relative to the YAML the way hand-written prose can.
- **Added `tests/testthat/test-task-map.R`**, an integrity suite: every
  `reference:` name is a real exported function, every `guide:` slug
  matches a real `vignettes/*.Rmd` file, every `call:` template parses
  as valid R, every `next:` id resolves to a real task id, and every
  leaf id is unique. An unverifiable claim in the registry is now a test
  failure, not a stale doc.
- A review pass caught 7 `call:` templates using invented parameter
  names/order instead of the real function signature (worst case:
  [`eri_sharepoint_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_sharepoint_upload.md)’s
  first two positional arguments swapped) — the integrity suite only
  checks that a call *parses*, not that it matches the real signature,
  so these slipped past it; all 7 fixed and the field’s own comment
  tightened to say parameter names/order must be real. Also moved
  `compare_cutover` from “use approved data” to “bring data in” (it’s a
  pipeline-validation step, not a reporting output).

## erifunctions 0.9.21

### Every guide now says what it costs before you start (docs site redesign, phase 2)

- **Added a metadata strip to all 25 vignettes**: type (Walkthrough /
  Desk reference / Deep-dive), a time estimate, what it needs (nothing /
  Azure / Azure + ODK), and whether it’s sandbox-safe (runs on the
  built-in `atlantis` training country, or fully offline,
  vs. touches/illustrates a real country’s namespace) — answers “can I
  run this without breaking a real country” before reading a word.
  Implemented as a pandoc fenced div (`::: {.eri-guide-meta}`), styled
  from a new `pkgdown/extra.css` (pkgdown auto-copies and links any
  `pkgdown/extra.css`/`extra.js`).
- **Added prev/next path footers to the 7 articles that are actually
  part of a strictly ordered role path** — not the ~14 originally
  estimated. Reading the package’s own “in order” text
  (`getting-started.Rmd`, `docs/guides.md`) before implementing found
  the real strict sequence is `connections-guide` (shared first step),
  then either the 3-step DA core (onboard → ingest → logs) or the 3-step
  Epi core (research → reconcile → DQ). CMR, ODK, ad-hoc SQL, reporting,
  QC-feedback, and survey-report guides are explicitly “feeds/tasks you
  reach for as needed,” not forced continuations — they get a metadata
  strip, not an invented “step N of 10.”
- **README’s guide table gained Time / Needs / Sandbox columns**,
  matching the vignette strips.
- Verified with a **full local
  [`pkgdown::build_site()`](https://pkgdown.r-lib.org/reference/build_site.html)**
  — not just `check_pkgdown()` — unlocked by pointing `RSTUDIO_PANDOC`
  at RStudio’s bundled Quarto Pandoc (a real capability gap from Phase
  1, where the equivalent invalid-config bug could only be caught by
  CI). Every reference page and all 25 articles built clean; confirmed
  `extra.css` is copied and linked and both fenced-div classes render
  correctly in the actual rendered HTML, not just that the source
  parses.
- Found but out of scope here: `epi-analytics.Rmd`’s code chunks
  reference undefined objects and aren’t actually runnable as shipped —
  logged as a nice-to-have, not fixed in this PR.
- A review pass caught one strip that misapplied the sandbox-safe rule
  (`da-qc-feedback-guide.Rmd`’s “Notify the team” aside illustrates a
  real country’s Teams channel, so it’s `no`, not `yes`, even though the
  rest of the guide is offline) and wired up the
  `.eri-sandbox-yes`/`.eri-sandbox-no` CSS classes that had been defined
  but never actually used in any strip — both fixed.

## erifunctions 0.9.20

### Reference index reorganized around the user’s lifecycle, not the source layout (docs site redesign, phase 1)

- **Consolidated `_pkgdown.yml`’s reference index from 17 module-shaped
  groups to 15 lifecycle-shaped ones.** Resolves the real overlap
  between “Data pipeline” (the user-facing DQ surface), “Data quality”
  (the check engine), and “Logs & triage” (the persistence layer) —
  three names for one lifecycle a user experiences as a single loop
  (bring data in → check it → work the flags → approve) — by making the
  lifecycle the group (“The pipeline: raw → staged → processed”) with
  the engine explicitly subordinate to it (“The data-quality engine —
  the scriptable core under
  [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)”).
  Within each group, functions are ordered by what to reach for first
  (called out in the group’s `desc:`) rather than alphabetically —
  pkgdown’s `subtitle:` field turned out to be a whole-*section*
  heading, not a way to sub-group entries within one group’s
  `contents:`, so visual sub-grouping (attempted, then reverted after a
  real CI failure caught it) isn’t part of this pass; a caption-only
  ordering is.
- New **“Start here”** group surfaces
  [`eri_data_model()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_model.md),
  [`eri_data_path()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_path.md),
  [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md),
  and
  [`eri_verbosity()`](https://thecartercenter.github.io/erifunctions/reference/eri_verbosity.md)
  regardless of which lifecycle group they’d otherwise sit in (absorbing
  the 1-function “Console output” group).
  [`eri_data_path()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_path.md)
  and
  [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)
  are also cross-listed in their original lifecycle groups (“Files in
  Azure”, “The pipeline”) so a reader browsing there doesn’t come up
  empty.
- Merged two pairs of overlapping/degenerate groups: “Data catalog” +
  “Querying” → “Catalog & querying”; “SharePoint & Teams” + “Feedback” →
  “Collaboration: SharePoint, Teams & feedback”. Renamed
  “Reconciliation” → “Dataset comparison & cutover” to stop colliding
  with
  [`eri_spatial_reconcile()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_reconcile.md)
  (a different task, in the Spatial group, whose description now
  explicitly mentions it).
- Docs-only, single-file change (`_pkgdown.yml`); verified lossless
  against the prior structure — 152 unique reference topics before and
  after, only the two intentional cross-listings (`eri_data_path`,
  `eri_dq_review`) added.
- First of an 8-phase docs-site redesign plan from a second Fable design
  consult (following the DQ workflow redesign’s), which also scoped a
  longer-term
  [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)-style
  interactive console wizard
  ([`eri_guide()`](https://thecartercenter.github.io/erifunctions/reference/eri_guide.md))
  for the whole package — see `docs/roadmap.md`.

## erifunctions 0.9.19

### Fixes found by a fresh-user test of the new DQ-review guide

- **Fixed a real bug in
  [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)’s
  “Print report” menu item**: it printed an
  [`eri_table()`](https://thecartercenter.github.io/erifunctions/reference/eri_table.md)
  flextable to the console, which – outside RStudio’s Viewer (a plain
  console, VS Code terminal, SSH session) – has nowhere to render and
  dumps `print.flextable()`’s raw diagnostic summary instead
  (`a flextable object. col_keys: ... original dataset sample: ...`)
  rather than the flags. Now prints a plain table, matching the
  console-native convention `.eri_dq_review_report()` (the main loop’s
  own display) already followed for exactly this reason.
- **Fixed a formatting bug**: `.eri_dq_review_fix_in_source()`’s “fix
  this value” instructions used `cli_alert_info()` with a two-element
  bullet vector; `cli_alert_info()` only ever renders a single bullet,
  so the two lines were glued together with no space
  (`"...sheet.Issue: ..."`). Switched to `cli_bullets()`, which renders
  each element as its own line. The same anti-pattern
  (`cli_alert_info()`/ `cli_alert_danger()`/`cli_alert_warning()` called
  with a multi-element vector) was found and fixed in ten more places
  across `R/dq.R` (the schema-override lifecycle messages) and `R/cmr.R`
  (the force-approve, outstanding-measures, and audit-trail-missing
  messages) – all now use `cli_bullets()`.
- **Tightened `da-dq-review-guide.Rmd`’s transcript accuracy**: added a
  disclosure that real console output is noisier than the trimmed
  transcripts shown (schema-fallback warnings, rename messages), an
  explanation for the expected `atlantis`-only “Could not load schema
  from Azure” warning, the previously-missing “Open this file to
  review/edit” line, a missing per-sheet subheader in the re-run
  listing, and a corrected “holds no state of its own” claim (it
  re-derives from a real, logged DQ check on every open, it doesn’t read
  stale cached state). The cleanup section now also removes the `_fixed`
  workbook copy and the exported HTML report, which
  [`eri_dq_export()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_export.md)
  writes to the working directory by default and previously went
  uncleaned.
- Found via a fresh-user (`da-fresh-user` agent) run of the whole guide
  live against the real `atlantis` sandbox – caught two real bugs and
  several accuracy gaps that a hand-review alone had missed; nothing
  else in the guide needed correction (every menu prompt, choice order,
  and the full Approve transcript matched exactly).

## erifunctions 0.9.18

### New guide: interactively triaging and handing back DQ flags (`da-dq-review-guide`)

- **New vignette `da-dq-review-guide.Rmd`**, a worked, run-it-live
  walkthrough of
  [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)
  end to end – build a practice CMR workbook with two deliberate
  problems, split it, run the review, work through both flags (one via
  “fix in source” + re-run, one via “mark noted” with an explanation),
  print the handback file
  ([`eri_dq_export()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_export.md)),
  and approve. Practiced entirely against the built-in `atlantis`
  training sandbox, so nothing touches a real country’s data.
- Framed around
  **[`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)
  as the single entry point**: the CMR and QC/feedback guides both
  present the DQ pipeline as a sequence of functions a DA calls
  themselves (the scriptable core, which still has to exist for
  automation); this guide leads with the interactive wrapper instead, so
  a DA never has to remember that sequence or which function does which
  part of it.
- Added to `_pkgdown.yml`’s “For data analysts” articles,
  `docs/guides.md`’s guide matrix, and `README.md`’s guide table;
  cross-linked from both `da-cmr-guide.Rmd` and
  `da-qc-feedback-guide.Rmd`.

## erifunctions 0.9.17

### `eri_dq_export()`: a self-contained DQ handback file, and the QC/CMR guides converge on it (Phase 8, final phase of the DQ workflow redesign)

- **New `eri_dq_export(flags, file, format, country, period)`**: renders
  a DQ flags tibble to a self-contained HTML (with a print stylesheet,
  so browser print-to-PDF works cleanly – no pagedown/weasyprint
  dependency) or GitHub-flavoured Markdown file. Deliberately
  generalised beyond the CMR case: it renders the richer per-measure
  tibble from
  [`eri_cmr_dq_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_dq_report.md)
  (`sheet`, `excel_row`, `status`, `note`), organised into one section
  per sheet, or a plain
  [`run_dq_checks()`](https://thecartercenter.github.io/erifunctions/reference/run_dq_checks.md)
  flags tibble (`column`/`value`/`issue` only), rendered as one flat
  table – whichever shape you hand it. `file = NULL` (the default)
  writes `dq-report-<country>-<period>-<date>.<ext>` in the working
  directory, mirroring
  [`eri_feedback_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_feedback_report.md)’s
  convention.
- **[`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)’s
  “Print report” menu item now calls this automatically**, handing it
  the in-session flags tibble – including whatever `status`/`note`
  triage happened during that session – instead of only printing to the
  console. Closes the loop the whole redesign started from: a DA’s DQ
  triage now produces a structured, attributable handback artifact
  instead of an ad hoc
  [`eri_table()`](https://thecartercenter.github.io/erifunctions/reference/eri_table.md)
  call.
- **New `R/reports_lite.R`** factors the shared hand-rolled HTML page
  shell, Carter Center org-palette CSS foundation, and table-cell
  helpers out of
  [`eri_feedback_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_feedback_report.md)’s
  renderer so the new export doesn’t duplicate
  escaping/table/page-wrapper logic (no behavior change to
  [`eri_feedback_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_feedback_report.md)).
- **[`eri_cmr_dq_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_dq_report.md)’s
  returned tibble gains a `note` column** (`NA` on a fresh run,
  populated once a flag has been triaged via
  [`eri_dq_flag_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_flag_resolve.md)
  and the report re-run), and
  [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)’s
  internal in-session triage tracking now carries the note text a DA
  types through to the flags tibble handed to
  [`eri_dq_export()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_export.md).
- **Guide convergence**: the [QC/feedback
  guide](https://thecartercenter.github.io/erifunctions/news/da-qc-feedback-guide.md)
  now ends with
  [`eri_dq_export()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_export.md)
  as the handback artifact instead of an ad hoc
  [`eri_table()`](https://thecartercenter.github.io/erifunctions/reference/eri_table.md);
  the [CMR
  guide](https://thecartercenter.github.io/erifunctions/news/da-cmr-guide.md)
  cross-links to it and its illustrative
  [`eri_cmr_dq_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_dq_report.md)
  tibble example is updated for the new `note` column.

## erifunctions 0.9.16

### `eri_dq_review()`: the interactive front door over the scriptable DQ core (Phase 7 of the DQ workflow redesign)

- **New `eri_dq_review(country, period, plan, data_con)`**: a
  menu-driven, interactive session that walks the whole check → fix →
  re-check → approve loop for a CMR workbook. Clean -\> offers to
  approve; flagged -\> work through each flag one at a time (fix the
  value in the source workbook, adjust the schema, or mark
  not-important/noted), re-run the DQ check, force-approve (with a typed
  period-confirmation gate on top of the scriptable core’s mandatory
  justification), print a report, or exit – all from one prompt.
- **Pure orchestration, no new mutations of its own**: every effect goes
  through a function already shipped in Phases 2-6
  ([`eri_cmr_dq_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_dq_report.md),
  [`eri_dq_flag_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_flag_resolve.md),
  [`eri_logs_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs_resolve.md),
  [`eri_dq_schema_edit()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_schema_edit.md)/[`eri_dq_schema_submit()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_schema_submit.md),
  [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md),
  [`eri_approve_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve_cmr.md)).
  The wrapper holds no state of its own beyond one in-memory, per-call
  path cache (which local workbook you’re fixing this session) – close
  it mid-review and run it again later, and it picks up exactly where
  the log YAMLs say things are.
- **Interactive only**: refuses to run non-interactively (checked via
  [`rlang::is_interactive()`](https://rlang.r-lib.org/reference/is_interactive.html),
  the seam `options(rlang_interactive = TRUE)` gives tests), with a
  clear pointer to the scriptable core for scripts/CI.
- **`rstudioapi` added to `Suggests` only** (never `Imports`), guarded
  behind an internal `.eri_open_file()` – opens a file in the RStudio
  editor when available, otherwise prints a path most terminals already
  render as a clickable link.
- **A live (semi-scripted) validation run against the `atlantis` sandbox
  caught a real design bug before this shipped**: the loop originally
  re-ran the DQ check at the top of every iteration, so marking a flag
  not-important – which doesn’t touch the underlying staged data – would
  get re-flagged as a brand-new “open” issue on the very next iteration,
  forever. Fixed by tracking the flags tibble in-memory between
  iterations, applying triage decisions locally, and only re-fetching
  from Azure on an explicit “Re-run the DQ check” action.
- Also fixes a related gap found in the same pass:
  [`eri_dq_flag_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_flag_resolve.md)
  only updates a flag’s own per-flag status, never the DQ log entry’s
  own `status`/`handled` fields that
  [`eri_approve_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve_cmr.md)
  actually checks – so marking every flag not-important/noted wouldn’t
  by itself unblock approval. The wrapper now closes out each such entry
  via
  [`eri_logs_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs_resolve.md)
  (auto-summarizing from the per-flag decisions) before offering to
  approve.
- Also fixes a real bug found in review: “Re-run the DQ check”
  originally re-checked the **whole** workbook, and
  [`eri_cmr_dq_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_dq_report.md)
  always writes a brand-new “open” entry for every measure it’s given –
  so re-checking after fixing just one measure silently discarded every
  *other* measure’s in-session not-important/noted decisions. Fixed by
  scoping the re-check to only the measure that was actually resplit,
  merging just its fresh flags into the in-memory tibble.

## erifunctions 0.9.15

### `eri_approve_cmr()` force-approve path (Phase 6 of the DQ workflow redesign)

- **New `eri_approve_cmr(..., force = FALSE, justification = NULL)`**:
  for the rare case an outstanding measure must be promoted anyway
  (e.g. a known template quirk confirmed with the country, under a
  deadline). `force = TRUE` requires a non-empty `justification` – no
  interactive confirmation prompt here, since this scriptable core has
  to keep working unattended in scripts/CI; that extra human friction
  belongs in the planned interactive
  [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)
  wrapper (Phase 7), not this function.
- **Bypassed measures are annotated, never silently resolved.** Each
  bypassed `dq_flags` entry (when one exists – a “never DQ-checked”
  bypass has nothing to annotate) is marked `handled` via
  `eri_logs_resolve(..., forced = TRUE)`, which now records `forced` in
  the triage block alongside a note pointing back at the approval’s own
  log. The open backlog stays clean without ever pretending the flag was
  genuinely reviewed.
- **The approval’s own log records `forced`, `justification`, and
  exactly what it bypassed.**
- **[`eri_audit()`](https://thecartercenter.github.io/erifunctions/reference/eri_audit.md)
  renders a forced approval and its bypass annotations in red with a
  `[FORCED]` prefix**, rather than folding them in as ordinary events –
  the one part of a trail that was *not* a genuine review. New `forced`
  column on every event row.
- Sequenced deliberately after Phase 5
  ([`eri_audit()`](https://thecartercenter.github.io/erifunctions/reference/eri_audit.md)):
  the override is born fully auditable, never before. Live-validated
  against a real `atlantis` forced approval end-to-end.
- Also fixes a real bug found during this phase’s validation:
  [`eri_audit()`](https://thecartercenter.github.io/erifunctions/reference/eri_audit.md)’s
  chronological sort used a malformed date format string (missing `%M`)
  that silently failed to parse *every* timestamp, degrading the sort to
  a no-op (original file-read order, not chronological order) with no
  error or warning – caught by re-running the live validation, not by
  the unit test written for it (which happened to insert events in
  already-correct order, masking the bug). Fixed the format string and
  rewrote the test to insert events out of order, so it can actually
  tell a working sort from one that silently does nothing.
- Also fixes a print crash found in review:
  [`print.eri_audit_trail()`](https://thecartercenter.github.io/erifunctions/reference/print.eri_audit_trail.md)’s
  red `[FORCED]` row built its message as a plain string, then passed
  that finished string to `cli` as the glue *template* itself rather
  than interpolating it as a variable – a literal `{` in a DA-typed
  `justification` (exactly the kind of free text this phase’s design
  relies on) crashed the entire print, not just that row.

## erifunctions 0.9.14

### `eri_audit()`: a chronological, event-level audit trail (Phase 5 of the DQ workflow redesign)

- **New `eri_audit(country, disease, data_source, data_type, period)`**:
  reconstructs a single chronological timeline for a dataset, one row
  per **event** rather than one row per log file (the shape
  [`eri_logs()`](https://thecartercenter.github.io/erifunctions/news/R/logs.R)
  is right for – “what needs my attention,” newest first). Events
  include a file staged, a CMR workbook split (with its routing plan), a
  DQ check run, each individual flag resolved
  ([`eri_dq_flag_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_flag_resolve.md)),
  a whole log entry closed out
  ([`eri_logs_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs_resolve.md)),
  and an approval – returned **oldest first** (a timeline reads
  forward), as a tibble with its own `cli`-rendered print method.
  `log_path` stays on every row so a power user can still drill into the
  raw YAML, but nobody has to follow paths by hand to answer “what
  happened to this dataset, and who signed off on it.”
- **Cashes in
  [`eri_approve_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve_cmr.md)’s
  `dq_reviewed` cross-reference**: an approval event’s detail shows
  exactly which DQ log(s) backed it, joining the two halves of the story
  that were previously only linked by a field a human had to go read.
- **Every row also carries `source_hash`** (the MD5 identity hash
  recorded since Phase 1’s raw retention), when the entry has one – so
  [`eri_audit()`](https://thecartercenter.github.io/erifunctions/reference/eri_audit.md)
  answers not just “what operation ran” but “which exact bytes were
  behind it,” without opening the raw YAML.
- **No CMR-specific entry point needed.** Leaving
  `disease`/`data_source`/`data_type` unscoped already enumerates every
  disease/channel/measure under `country` – for a CMR workbook that
  naturally includes the `rblf/cmr` split/approve logs *and* every
  fanned-out measure’s own logs in one call. Validated live against a
  real `atlantis` split → DQ-check → approve trail.
- New internal `.eri_log_axes()` factors the
  (country/disease/data_source/data_type/period) path-parsing logic that
  [`eri_logs()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs.md)’s
  row-flattener already had, so both readers of the same log files
  resolve the axes identically rather than risking independent drift.

## erifunctions 0.9.13

### Feedback tickets gain context/attachments; `eri_dq_schema_submit()` packages a schema fix for a maintainer (Phase 4 of the DQ workflow redesign)

- **[`eri_feedback()`](https://thecartercenter.github.io/erifunctions/reference/eri_feedback.md)
  gains optional `context` and `attachment` parameters**, both
  backward-compatible (default `NULL`; a ticket filed without them is
  byte-for-byte the same shape a pre-this-feature ticket would be).
  `context` is a named list (e.g. dataset axes) stored as a sub-block,
  not five new formal arguments – keeps every existing caller’s call
  untouched and lets other areas scope tickets differently later without
  another signature change. `attachment` is a local file path, uploaded
  to `_feedback/attachments/{token}/{basename}` **before** the ticket is
  logged, so a failed upload never leaves a ticket referencing a blob
  that isn’t actually there.
  [`eri_feedback_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_feedback_list.md)
  gains matching `context` (list-column) and `attachment` columns.
- **New
  `eri_dq_schema_submit(country, disease, data_source, data_type, note)`**:
  packages a live local schema override (from
  [`eri_dq_schema_edit()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_schema_edit.md))
  into a `dq`-area ticket. The message is an auto-drafted,
  human-readable diff against the schema it was forked from
  (added/removed `aliases`/`allowed_values` shown as a set diff,
  everything else – ranges, flags, scalars – as a before → after
  change), the full override file is attached, and the four ADR-0012
  axes plus the schema’s own stem are recorded as `context`. Refuses to
  submit a stale or unverifiable override (submitting a diff against a
  base that’s already moved on isn’t a reliable diff) and reports
  “nothing to submit” rather than filing an empty ticket when the
  override is untouched.
- **Submitting only files the ticket – it doesn’t apply anything.** A
  maintainer folds the change in by updating the Azure `schemas/*.yaml`
  blob directly
  ([`load_dq_schema()`](https://thecartercenter.github.io/erifunctions/reference/load_dq_schema.md)
  already prefers it over the bundled copy), which takes effect for
  every DA within minutes, not at the next package release.

## erifunctions 0.9.12

### DQ schema local overrides: three-tier resolution, hash-based expiry (Phase 3 of the DQ workflow redesign)

Also confirms Phase 2 (CMR re-run hygiene) was already shipped and
validates it end-to-end. See
[ADR-0018](https://thecartercenter.github.io/erifunctions/news/docs/adr/0018-dq-schema-local-overrides.md)
for the full design rationale.

- **[`load_dq_schema()`](https://thecartercenter.github.io/erifunctions/reference/load_dq_schema.md)
  now resolves in three tiers: local override → Azure blob → bundled.**
  A DA can fork the active schema locally, fix a bad
  alias/range/allowed-values entry, and keep using the fix across
  sessions – surviving R restarts, different RStudio projects, machine
  reboots – without waiting on a package release or an Azure blob
  update.
- **New lifecycle functions**, all offline-testable:
  [`eri_dq_schema_edit()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_schema_edit.md)
  forks the resolved upstream schema into a per-user override directory
  (`tools::R_user_dir("erifunctions", "data")`, never the working
  directory) and writes a sidecar recording what it forked from;
  [`eri_dq_schema_path()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_schema_path.md)
  resolves the active schema’s local file path;
  [`eri_dq_schema_status()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_schema_status.md)
  lists overrides with age and active/stale state (read-only – checking
  status never itself retires anything);
  [`eri_dq_schema_reset()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_schema_reset.md)
  deletes a live override.
- **An override is retired automatically the moment its upstream
  changes** – never kept forever, never silently discarded. On every
  load, the override’s recorded `base_hash` is compared against the
  current Azure/bundled schema; a mismatch renames the override aside
  (`{stem}.retired-<timestamp>.yaml`) and tells the DA why, so a
  maintainer’s real fix isn’t shadowed by a DA’s stale local copy, and
  the DA isn’t left silently reverted with no explanation.
- **Never silent which schema actually ran.**
  [`load_dq_schema()`](https://thecartercenter.github.io/erifunctions/reference/load_dq_schema.md)
  tags its return with `schema_source`
  (`"local_override"`/`"azure"`/`"bundled"`) and a `schema_hash`;
  [`run_dq_checks()`](https://thecartercenter.github.io/erifunctions/reference/run_dq_checks.md)
  carries both into the `dq_result`; `.eri_dq_log_write()` records both
  in every `dq_flags` log entry. A DQ result produced under a modified
  schema is now always distinguishable, in the permanent log, from one
  produced under the canonical schema – load-bearing groundwork for the
  planned
  [`eri_audit()`](https://thecartercenter.github.io/erifunctions/reference/eri_audit.md)
  timeline (phase 5).
- **Phase 2 (CMR re-run hygiene) confirmed shipped and now validated
  end-to-end**: those three landmine fixes (`supersede_staged` /
  ADR-0017, `eri_cmr_dq_report(supersede = TRUE)`, `excel_row`
  provenance) actually landed in v0.9.10, before the design consult was
  even commissioned. A live run against the `atlantis` training sandbox
  (split → flag an invalid district → fix → re-split with
  `supersede_staged` → re-report →
  [`eri_approve_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve_cmr.md))
  confirmed exactly one file set gets promoted, with no leftover
  duplicate and no blocking log pileup; all test artifacts were cleaned
  up afterward. See `docs/roadmap.md`’s “DQ workflow redesign” entry.

## erifunctions 0.9.11

### Raw retention and source hashing generalized to `eri_ingest()` (Phase 1 of the DQ workflow redesign)

The first phase of the pilot-feedback-driven DQ workflow redesign
(design consult with Fable; see the “DQ workflow redesign” entry under
Phase 3 of `docs/roadmap.md` for the full 8-phase plan): every ingest
now keeps the exact bytes it was given, and every downstream copy can be
traced back to them.

- **[`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md)
  now archives the source file to `raw/` before doing anything else**,
  under a timestamp-suffixed filename so repeat ingests never collide,
  then runs DQ and stages as before. This was previously a manual step
  DAs did themselves (as in the `da-ingest-guide.Rmd` sandbox
  walkthrough); it is now automatic on the fast path.
- **Every op-log along the ingest/CMR path now carries a `source_hash`**
  (MD5 of the source file, used for identity, not security):
  [`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md),
  [`eri_stage_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_stage_cmr.md),
  [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md),
  and the `dq_flags` entries written by
  [`eri_dq_log()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_log.md)/[`eri_cmr_dq_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_dq_report.md).
  [`eri_cmr_last_plan()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_last_plan.md)
  surfaces it (falling back to `NA` for log entries written before this
  change).
- This is the traceability groundwork for the planned
  [`eri_audit()`](https://thecartercenter.github.io/erifunctions/reference/eri_audit.md)
  timeline function (phase 5 of the DQ workflow redesign, not to be
  confused with the V2 roadmap’s own “Phase 3”): being able to walk from
  a figure in a final table back through `processed` -\> `staged` -\>
  the exact `raw/` bytes and DQ review that approved them.
- `da-ingest-guide.Rmd` updated to describe the new automatic
  raw-archival step.

## erifunctions 0.9.10

### Per-flag DQ triage for CMR: one combined report, issue-by-issue resolution, traceable to approval

- **New `eri_cmr_dq_report(country, period)`**: runs and logs DQ checks
  for every measure a CMR workbook routed to, in one call, returning
  **one tibble** spanning every flag from every measure (`sheet`,
  `disease`, `data_type`, `log_path`, `flag_id`, `row`, `column`,
  `value`, `issue`, `status`) instead of twelve separate
  [`dq_report()`](https://thecartercenter.github.io/erifunctions/reference/dq_report.md)
  printouts.
- **New `eri_dq_flag_resolve(flag_id, status, note)`**: triages **one
  flag at a time** – `"not_important"`, `"fixed"`, or `"noted"` –
  distinct from
  [`eri_logs_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs_resolve.md),
  which closes out an entire measure’s DQ log entry.
  [`eri_dq_log()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_log.md)
  now gives every flag a stable index and starts it `"open"`.
- **[`eri_logs_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs_resolve.md)
  auto-summarizes from per-flag decisions**: if you don’t pass an
  explicit `note`, and the entry’s flags have already been triaged via
  [`eri_dq_flag_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_flag_resolve.md),
  the closing note is generated from those decisions
  (e.g. `"2 fixed, 1 not important"`) instead of being left blank.
- **[`eri_approve_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve_cmr.md)
  now records which DQ reviews backed the approval**: its own op-log
  gets a `dq_reviewed` field listing every `dq_flags` log entry it
  verified clean, so the traceable chain from “this data is now
  processed” back to “here’s every flag raised and what was decided”
  doesn’t stop at a bare approval stamp.
- `da-cmr-guide.Rmd` updated for this workflow.

### Three real bugs found and fixed during design review of the workflow above

A design consult on the next phase of this DQ workflow surfaced three
real defects in the shipped-this-week CMR pipeline (not hypothetical
future issues) – fixed here rather than shipping known-broken and
patching later:

- **Fix: re-splitting a corrected file duplicated staged data.**
  [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)
  names each staged parquet from the workbook’s filename, so
  re-splitting a “`_fixed.xlsx`” copy for a period already split left
  the broken original’s staged file sitting alongside the corrected one
  –
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)’s
  period match then promoted **both** to `processed/`.
  [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)
  now detects prior staged files for the same period in each destination
  folder (matched by the real filename convention – name *starts with*
  the period, not merely mentions it, so it can’t collide with an
  unrelated file that happens to share those six digits) and reports
  them. New `supersede_staged` parameter (default `FALSE`, this
  package’s first destructive Azure operation is opt-in, not automatic)
  actually removes them when set `TRUE`, logged as `supersede_staged`
  steps.
- **Fix: re-running the DQ report piled up blocking log entries.** The
  normal loop is run → fix → re-run, and
  [`eri_approve_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve_cmr.md)
  correctly blocks on *every* unresolved historical entry for a period,
  not just the newest – so N re-runs meant N entries to close by hand.
  [`eri_cmr_dq_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_dq_report.md)
  gains `supersede = TRUE` (default): a fresh run auto-resolves prior
  open entries for the same measure/period with a “superseded by a newer
  run” note. Set `FALSE` to keep the strict one-entry-per-run behavior.
- **Fix: flagged row numbers didn’t match the Excel sheet.** A flag’s
  `row` is an index into the post-processing data (after
  spacer-row/missing-year drops), not the original workbook – “row 2” in
  a flag could be row 8 in the actual Excel file.
  [`eri_ingest_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest_cmr.md)
  now records each row’s real `excel_row` (data starts at row 6;
  survives all row-dropping since it’s a column, not a position), and
  [`eri_cmr_dq_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_dq_report.md)’s
  combined tibble surfaces it alongside `row` – use `excel_row` when
  telling a DA what to go fix.

## erifunctions 0.9.9

### CMR pilot follow-up: fixed a mirror-upload bug, one-call approval, and DQ-flag triage wired in

Feedback from the first live `sdn`/`ssd` CMR pilot session, turned into
fixes and two new functions.

- **Fix: the mirror upload’s “HTTP 400 Bad Request” error.**
  `eri_split_cmr(..., mirror_pipeline =)` was reusing the raw local
  filename verbatim as the Azure destination path — real CMR filenames
  are human-titled (“…Data Report_Submitted_09-June-2026.xlsx”) and can
  carry characters that break the storage REST call, which is what broke
  the projects-blob upload (the data-blob upload, which goes through a
  slugified name, was unaffected). The destination filename is now
  generated (`{country}_{period}_{timestamp}.{ext}`, colon-free and
  Windows/Azure-safe) instead of reused — this also means the DA no
  longer needs to rename the local file to embed the period.
- **`eri_split_cmr(dry_run = TRUE)` now says so when it’s clean**: a
  plain “Dry run clean – ready to run for real” instead of leaving you
  to infer it from an absence of warnings. When it’s *not* clean (a
  skipped sheet, a real template defect), the run is now also logged, so
  there’s a stable `log_path` to attach a note to via
  [`eri_logs_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs_resolve.md)
  once you’ve looked into and fixed whatever needed it.
- **New `eri_cmr_last_plan(country, period)`**: reconstructs a real
  [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)
  run’s routing plan from the persisted op-log (which now records the
  full structured table, not just a flat file list) — recovers a plan
  you didn’t save or lost between sessions, without rerunning anything.
- **New `eri_approve_cmr(country, period)`**: one call approves every
  disease/measure one CMR workbook routed to
  ([`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
  is one measure at a time). It gates on DQ status first — if any
  measure was never DQ-checked for that period, or still has unresolved
  flags, **nothing is approved**; you get a task list of exactly what
  needs attention instead. Review each, close it out with
  `eri_logs_resolve(log_path, note = ...)`, and re-run — it re-checks
  from scratch every time. Wires the manual CMR DQ step into the
  existing
  [`eri_dq_log()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_log.md)/[`eri_logs()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs.md)/[`eri_logs_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs_resolve.md)
  triage system rather than inventing a parallel one.
- **`da-cmr-guide.Rmd` rewritten** for this workflow: a new “check data
  quality before approving” section wiring
  [`eri_dq_log()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_log.md)
  into the per-measure loop, and the approve section now leads with
  [`eri_approve_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve_cmr.md).

## erifunctions 0.9.8

### Sudan / South Sudan CMR pilot: LF + survey + training DQ schemas, a real ingest bug fix, and a one-step legacy mirror

Prep for today’s Sudan (`sdn`) / South Sudan (`ssd`) CMR pilot, built
and verified via read-only recon (structure/aggregate counts only, no
records persisted or shared) against each country’s real May 2026
(202605) submission in the `projects` blob.

- **12 new DQ schemas**, closing the gap where only oncho treatment had
  one: `{ssd,sdn}_lf_programmatic_{treatment,mmdp,tas}.yaml`,
  `{ssd,sdn}_oncho_programmatic_{prevalence,entomology}.yaml`, and one
  combined `{ssd,sdn}_rblf_programmatic_training.yaml` per country
  covering all 6 real training sheet types (CDD, CS, MMDP
  surgery/patient, Field Ento, Health Workers — one schema because they
  all route to the same `rblf/training` combo; each ingested sheet only
  ever has one of the six field-code prefixes present, so
  [`run_dq_checks()`](https://thecartercenter.github.io/erifunctions/reference/run_dq_checks.md)’s
  first-match alias resolution handles it). All 12 verified end-to-end
  against the real submissions: zero missing-required-column flags, real
  target=0 anomalies still caught. The treatment/mmdp/training schemas
  validate the annual roll-up columns (same scoping precedent as the
  oncho schemas); the survey-type sheets (LF Surveys, RB Epi/Ento
  Surveys) have no annual roll-up in the real template at all — monthly
  only — so those three are deliberately scoped to the identifier spine
  (year/district) rather than guessing at a validation shape for sparse,
  month-specific survey results.
- **Fix:
  [`eri_ingest_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest_cmr.md)
  no longer crashes on a real template defect.** The RB-expansion CMR
  template’s “RB Ento Surveys” sheet has two copy-paste duplicate field
  codes in row 5 (`#rb_ento_surv_otz` twice; a February `notes` column
  mislabeled `_notes_jan`), confirmed present in both Sudan’s and South
  Sudan’s real files — this previously hard-errored
  [`tibble::as_tibble()`](https://tibble.tidyverse.org/reference/as_tibble.html)
  and aborted the *entire*
  [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)
  run for that country/period, including the 10+ other, otherwise-valid
  sheets. Columns are now selected by position (not name) and duplicate
  names are uniquified (`__1`, `__2`, …) with a warning, so the sheet
  parses and nothing is silently dropped. Not a data problem to
  auto-correct — the underlying template defect still needs a human to
  fix at the source.
- **[`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)
  gains `mirror_pipeline`/`period`**: uploads the raw workbook to the
  legacy contractor pipeline’s raw-drop location
  (`{project_folder}/raw/filled_templates/{country}/{period}/`) in the
  same call, so a DA doing the new-pilot split doesn’t also need a
  separate manual upload for the still-running legacy process. `period`
  auto-parses from a leading `YYYYMM_` in the filename (the real
  observed convention) or can be passed explicitly. Registry gains a
  `raw_dir` field (set for `rb-expansion`, unset for `hsp-mal`) so this
  only activates for pipelines that define the convention.
- **Known real anomaly, not yet auto-corrected**: Sudan’s LF Treatment
  sheet has a present-but-zero `target_pop` for many districts this
  period, the same anomaly class already caught for RB Treatment (PR
  [\#267](https://github.com/thecartercenter/erifunctions/issues/267)) —
  the schema’s `range: [1, ...]` floor catches it the same way.

## erifunctions 0.9.7

### Fix / add: `eri_split_cmr()` scaffolds a starter schema on a missing-country failure

- **[`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)
  no longer leaves a Data Analyst piloting a new country at a dead
  end.** If
  [`load_cmr_schema()`](https://thecartercenter.github.io/erifunctions/reference/load_cmr_schema.md)
  can’t find a schema for the country, it now also writes a starter CMR
  schema template (the same one \[eri_onboard_cmr()\] produces) to the
  working directory before aborting, and points the error message at it.
  A pre-existing scaffold (e.g. one an analyst is already mid-edit on)
  is never overwritten.
- **[`eri_stage()`](https://thecartercenter.github.io/erifunctions/reference/eri_stage.md)’s
  roxygen doc table was stale**: it only listed the `hsp-mal` pipeline,
  but `.eri_pipeline_registry` has carried a second pipeline,
  `rb-expansion` (`eth`, `nga`, `sdn`, `ssd`, `uga`, `mad`, `tcd`),
  since the CMR routing/DQ schema work landed. Doc-only fix; no behavior
  change
  ([`eri_stage()`](https://thecartercenter.github.io/erifunctions/reference/eri_stage.md)
  already worked for `rb-expansion` — it only needs `project_folder` and
  `country_map`, both of which that entry has).

## erifunctions 0.9.6

### Docs: explain why Uganda’s CMR routing has no CDD/CS/STH sheets

- **`inst/schemas/cmr/uga.yaml` gets a comment explaining a real-world
  routing question a Data Analyst raised** (a DA expected to see “CDD
  Training”, “CS Training”, and “STH Treatment” sheets for Uganda). The
  routing was already correct; the confusion was structural, not a bug.
  Per the real pipeline’s 2026 template notes: Uganda’s CDD count is now
  a downstream aggregate (VHT Training + Local Leaders Training), CS
  Training was dropped for 2026, and STH treatment is not part of
  Uganda’s program (only Nigeria reports it). Sudan and South Sudan’s
  templates still carry CDD/CS as their own sheets, so it is an easy
  assumption to carry across countries. No routing logic changed;
  comment-only.

## erifunctions 0.9.5

### Fix / add: data-quality schemas rebuilt against the real CMR field codes

- **`uga_oncho_programmatic_treatment.yaml` rewritten.** It previously
  targeted a community-level format (`round`, `sub_county`, `community`
  all required) that the real monthly CMR does not have. Against a real
  Uganda submission it returned 7 “required column missing” flags and
  nothing else, because none of its aliases resolved. It now maps the
  real `#rbtrt_*` field codes
  ([`eri_ingest_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest_cmr.md)
  output) to canonical columns, with `district`, `year`, and `treated`
  required and the rest range-checked.
- **New: `uga_sch_programmatic_treatment.yaml`,
  `ssd_oncho_programmatic_treatment.yaml`,
  `sdn_oncho_programmatic_treatment.yaml`.** Same real-field-code
  structure. District `allowed_values` are the real historical district
  lists for each country (public administrative units).
- **Verified against real submitted CMR** (read-only recon, aggregate
  counts only): all four schemas resolve every column with 0 “missing
  required column” errors. Confirmed two real anomalies the schemas now
  catch automatically via the `target_pop` range floor: Sudan’s most
  recent submission had a target of 0 for all 10 districts, and Uganda’s
  had a target of 0 for 45 of 52 districts.
- **Known but not auto-corrected:** the historical district lists carry
  near-duplicate entries (“Moyo” / “MOYO” in Uganda; “Aweil West” /
  “Awiel West” in South Sudan) and non-geographic values (“Passive”,
  “Refugees” in Uganda; “Maban Refugees” in South Sudan). All are left
  in `allowed_values` rather than merged, since it has not been
  confirmed which are real duplicates versus distinct reporting
  categories.
- **Note:** a schema’s `consistency:` block is not run automatically by
  [`run_dq_checks()`](https://thecartercenter.github.io/erifunctions/reference/run_dq_checks.md);
  it requires an explicit
  `run_dq_checks(data, schema) |> add_anomaly_consistency(schema)`
  chain. The schemas here rely on automatic `range` checks instead,
  which cover the cases that matter for a first pass (a
  present-but-invalid target, an out-of-range treated count, coverage
  outside 0-150%).

## erifunctions 0.9.4

### Add: `atlantis` data-quality schema for the training sandbox

- **New DQ schema
  `inst/schemas/atlantis_oncho_programmatic_treatment.yaml`.** Lets
  `load_dq_schema("atlantis", "oncho", "programmatic", "treatment")` and
  [`run_dq_checks()`](https://thecartercenter.github.io/erifunctions/reference/run_dq_checks.md)
  run on the synthetic CMR training data. The schema maps the CMR field
  codes (`#rbtrt_*`) to canonical columns via aliases, corrects district
  casing, flags an unknown district (allowed-values) and an out-of-range
  treated count, so training can demonstrate the correct-and-flag
  behaviour without a real country schema. Not a real reporting country.

## erifunctions 0.9.3

### Improve: richer bundled CMR example data

- **`inst/extdata/cmr-example.xlsx` now carries a realistic spread of
  treatment coverage** (per-district `treated` values give ~62–99%
  coverage instead of a flat ~95%). The structure, sheets, field codes,
  and row counts are unchanged — only the `#rbtrt_treated` /
  `#schtrt_treated` values differ — so the bundled example now tells a
  real “which district is behind target” story for figures in the CMR
  guide and training materials. Purely demonstration data; no real
  records.

## erifunctions 0.9.2

### Add: `atlantis` synthetic training sandbox for the CMR pipeline

- **New demo CMR schema `inst/schemas/cmr/atlantis.yaml`.** `atlantis`
  is a fictional country whose CMR schema mirrors `uga.yaml`’s sheet
  routing, so the bundled synthetic `inst/extdata/cmr-example.xlsx`
  drives the full
  [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)
  →
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
  →
  [`eri_read()`](https://thecartercenter.github.io/erifunctions/reference/eri_read.md)/[`eri_catalog_query()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_query.md)
  flow **without writing into any real country’s namespace**. This
  closes the gap that the CMR path — unlike the general pipeline, whose
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
  is not country-locked — could only be exercised end-to-end against a
  real reporting country, because
  [`load_cmr_schema()`](https://thecartercenter.github.io/erifunctions/reference/load_cmr_schema.md)
  requires a per-country schema file. Use it for training and for
  testing the CMR pipeline; it is not a real reporting country.

## erifunctions 0.9.1

### Fix: metadata writes on ADLS Gen2, and ODK auto-connect

- **Concurrency-safe metadata writes now work on the ADLS Gen2 (`dfs`)
  endpoint.** The conditional write behind `.eri_yaml_update()`
  (ADR-0002) issued a blob-API PUT (`x-ms-blob-type: BlockBlob` with
  `If-Match`/`If-None-Match`) that the `dfs` endpoint — the package
  default — rejects with
  `HTTP 400 ("An HTTP header that's mandatory for this request is not specified")`,
  writing nothing. Every metadata store was affected: the ODK registry,
  the data catalog, the artifact registry, and
  [`eri_feedback()`](https://thecartercenter.github.io/erifunctions/reference/eri_feedback.md).
  The versioned read and conditional write now route through the same
  account’s **blob** endpoint, which supports these operations natively
  — including the `412` stale-ETag conflict that guards the
  optimistic-concurrency retry loop. Parquet/file writes (which already
  used the correct `storage_upload` path) are unchanged. This had
  surfaced as
  [`eri_odk_sync()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_sync.md)
  erroring on its final `last_synced` update even though every Parquet
  had already landed in `raw/`. See ADR-0016.
- **The ODK functions auto-connect again.** With no `data_con` passed,
  `.odk_data_con()` built its token from bare
  [`Sys.getenv()`](https://rdrr.io/r/base/Sys.getenv.html) reads and
  sent an empty `client_id` when those vars were unset, failing with
  `AADSTS900144`. It now delegates to
  [`get_azure_storage_connection()`](https://thecartercenter.github.io/erifunctions/reference/get_azure_storage_connection.md)
  — the same zero-config connector the rest of the package uses — so
  auto-connect inherits the interactive-auth defaults (mirrors
  `.eri_research_con()` / `.eri_logs_con()`).

### Feature: `eri_simulate_check()` — confirm the cutover gate catches divergence

- **New `eri_simulate_check(reference, by, types, n, seed)`** ties the
  Phase-3 simulation harness together: it injects known anomalies into a
  clean dataset (in the value columns, off the join keys) and confirms
  \[[`eri_compare()`](https://thecartercenter.github.io/erifunctions/reference/eri_compare.md)\]
  — run with the cutover standard — flags the result as **not
  equivalent**. Returns `detected`, the injected-anomaly log, and the
  comparison so you can see which deltas were caught — a one-call way to
  build confidence that the cutover gate would catch a real divergence
  before relying on it.

### Fixes: CMR ingest/stage hardening (Phase 3)

- **`eri_stage_cmr(period = NULL)`** now auto-selects the most recent
  period with a robust lexical
  [`max()`](https://rdrr.io/r/base/Extremes.html) over the `YYYYMM`
  directory labels, instead of
  [`which.max()`](https://rdrr.io/r/base/which.min.html) on those
  character labels — which coerced them to numeric (a warning, and
  `integer(0)` for any non-numeric label, so a future ISO/underscore
  period format would have silently selected nothing).
- **[`eri_ingest_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest_cmr.md)**
  fails with a helpful, named error listing the available sheets when
  the (alias-resolved) `sheet` isn’t in the workbook, instead of an
  opaque `readxl` error.

### Feature: cutover ledger — `eri_cutover_check()` / `eri_cutover_status()` (ADR-0015)

- **New
  `eri_cutover_check(new, old, country, disease, data_source, period, by, …)`**
  runs the cutover-standard comparison
  (`eri_compare(…, strict_schema = FALSE)`) for one stream’s period and
  records the outcome — stream, period, `equivalent`, delta counts, the
  `by`/`tolerance` used, and the verified actor — to
  `_cutover/cutover_log.yaml` in the `data/` blob. **New
  `eri_cutover_status(country, disease, data_source, …, n = 3)`** reads
  the ledger and reports the **streak** of consecutive most-recent
  equivalent periods and whether the stream is *eligible* for cutover
  (streak ≥ `n`). Together they make the Phase-3 cutover gate (ADR-0015)
  runnable period-over-period; the equivalence standard is encoded so it
  can’t drift from the policy.

### Feature: `eri_inject_anomalies()` — dirty clean data for the Phase 3 simulation

- **New `eri_inject_anomalies(data, types, n, cols, seed)`** perturbs a
  clean data frame with controllable, reproducible anomalies —
  `missing`, `outlier`, `negative`, `typo`, `duplicate`, `drop` — so the
  parallel-run simulation actually exercises the DQ pipeline and
  [`eri_compare()`](https://thecartercenter.github.io/erifunctions/reference/eri_compare.md)
  (existing staged data is largely already clean). The result carries an
  `"eri_anomalies"` attribute logging every injection (type, row,
  column, original, new) as ground truth for checking detection. The
  injection counterpart to the `add_anomaly_*` detectors.

### Feature: `eri_compare()` — reconcile two datasets (Phase 3 cutover validation)

- **New `eri_compare(new, old, by, ...)`** diffs a candidate dataset
  against a reference and reports the differences — the linchpin of the
  Phase 3 parallel run: prove
  [`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md)’s
  `data/staged` output matches the legacy `projects/intermediate`
  (hsp-mal) output before any cutover. `new`/`old` are data frames or
  Azure blob paths (read via
  [`eri_read()`](https://thecartercenter.github.io/erifunctions/reference/eri_read.md)).
  With key columns (`by`) it reconciles row-for-row — which keys were
  **added**/**dropped** and exactly which **cells** differ (numeric
  `tolerance`- and NA-aware); without keys it reports the **schema**
  diff and set-based row membership. Returns an `eri_comparison` object
  (`equivalent`, `summary`, `schema`, `rows`, `values`) with a
  [`print()`](https://rdrr.io/r/base/print.html) method.

### Feature: `eri_feedback_report()` — weekly feedback digest

- **New `eri_feedback_report(file, format, since_days = 7)`** renders
  the feedback backlog to a self-contained **HTML** (default) or
  **markdown** file: a status board, then **new this week**, **closed
  this week** (with each ticket’s closing note), and the **open
  backlog** in lifecycle order. Built as a quick standing review so the
  team stays current on the tickets (ADR-0014).

### Feature: `eri_feedback_status()` — triage the feedback backlog

- **New `eri_feedback_status(id, status, note = NULL)`** moves a ticket
  through the lifecycle (`submitted` → `planned` → `in_progress` →
  `fixed`, or `declined`) and records an audit-trail entry of the
  transition (from, to, who, when, optional note) on the ticket’s
  `history`. The actor is the **verified** signed-in identity (ADR-0003)
  and the update is concurrency-safe (ADR-0002); an unknown id aborts
  without writing and `status` is validated against the lifecycle. **New
  [`eri_feedback_board()`](https://thecartercenter.github.io/erifunctions/reference/eri_feedback_board.md)**
  prints a one-line-per-status count of the backlog (the triage-meeting
  view) and returns the rows. This is the triage half of the feedback
  log (ADR-0014); capture is
  \[[`eri_feedback()`](https://thecartercenter.github.io/erifunctions/reference/eri_feedback.md)\].

### Feature: `eri_feedback()` — in-package feedback / ticket log

- **New `eri_feedback(message, area = "general")`** lets any DA or Epi
  file feedback straight from R — a bug, a rough edge, a wish, or a
  general comment — into a durable backlog at
  `_feedback/feedback_log.yaml` in the `data/` blob. Each ticket records
  the **verified** signed-in author (ADR-0003), a UTC timestamp, an
  auto-incrementing id, the `area` (`"general"` or a section like
  `"odk"`/`"ingest"`/`"reporting"`), and `status = "submitted"`. Writes
  are concurrency-safe (ADR-0002), so the id is unique even when two
  people file at once. **New `eri_feedback_list(area, status)`** reads
  the backlog into a tibble. Updating a ticket’s status through triage
  is a separate workflow built on this log.

### Feature: concurrency-safe + rebuildable metadata stores (ADR-0002, Phase 2)

- **The shared YAML metadata stores are now race-safe.** The data
  catalog (`_catalog/data_catalog.yaml`), the ODK registry
  (`odk/registry.yaml`), and the artifact registry
  (`artifacts/_registry.yaml`) were each updated by a full
  read-modify-write, so two analysts editing at once would both read the
  old version and the slower writer would silently clobber the other’s
  entry. Writes now go through a new internal `.eri_yaml_update()` that
  reads the blob **with its ETag** and writes back **conditionally**
  (`If-Match` for an update, `If-None-Match: *` for a first create); on
  a `412` conflict it re-reads, re-applies the change to the fresh
  version, and retries — so no entry is lost. Routed:
  [`eri_catalog_register()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_register.md)
  /
  [`eri_catalog_remove()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_remove.md),
  [`eri_odk_register()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_register.md)
  /
  [`eri_odk_deregister()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_deregister.md)
  /
  [`eri_odk_purge()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_purge.md)
  / the sync `last_synced` update, and
  [`eri_artifact_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_artifact_upload.md)
  /
  [`eri_artifact_archive()`](https://thecartercenter.github.io/erifunctions/reference/eri_artifact_archive.md).
- **New
  [`eri_catalog_rebuild()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_rebuild.md)**
  reconstructs the catalog by scanning the `*/processed/*.parquet` files
  in the `data/` blob, making the catalog a **derivable cache** rather
  than an irreplaceable record: recover from a lost or corrupted
  catalog, or pick up files written outside
  [`eri_catalog_register()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_register.md).
  Entries are derived from the five-axis (or legacy four-axis) path;
  `registered_by` is `"rebuilt"` and `row_count` is left `NA`.

### Feature: token-derived approver identity (ADR-0003, Phase 2)

- **Governed actions now record the *verified* signed-in identity.**
  When an analyst connects interactively with their own Azure AD
  account,
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)’s
  `approved_by`, the catalog’s `registered_by`, and the operation logs
  (ingest, stage, CMR, ODK register/sync/upload, DQ logs, artifacts) are
  stamped with the identity from the **auth token** — a new internal
  [`.eri_token_identity()`](https://thecartercenter.github.io/erifunctions/reference/dot-eri_token_identity.md)
  extracts the verified `upn` / `preferred_username` — rather than the
  self-declared `ERI_ANALYST_ID`. This closes the spoofable-approver gap
  so the approval gate is a real control, not a convention.
  `ERI_ANALYST_ID` is retained as the fallback for service-principal /
  non-interactive runs (which carry no user claim). Backward compatible
  — nothing changes for callers without a connection.

### Docs: `da-survey-report-guide` — final summaries and reports from an ODK survey ([\#231](https://github.com/thecartercenter/erifunctions/issues/231))

- **New `da-survey-report-guide` article** (DA task: create/assist final
  summaries/tables/reports after ODK surveys) takes an approved LF TAS
  extract to a summary with
  [`eri_lf_tas_summary()`](https://thecartercenter.github.io/erifunctions/reference/eri_lf_tas_summary.md)
  and packages it with the reporting toolkit
  ([`eri_table()`](https://thecartercenter.github.io/erifunctions/reference/eri_table.md),
  `eri_pptx_*`), pointing to the disease helpers and the spatial map
  wrapper. Offline; real summary output captured. **Completes the
  Data-Analyst guide set.**

### Docs: `da-qc-feedback-guide` — quality-check an extract and give a country feedback ([\#229](https://github.com/thecartercenter/erifunctions/issues/229))

- **New `da-qc-feedback-guide` article** (DA tasks: QC data + provide
  feedback to countries) walks a real
  [`run_dq_checks()`](https://thecartercenter.github.io/erifunctions/reference/run_dq_checks.md)
  →
  [`dq_report()`](https://thecartercenter.github.io/erifunctions/reference/dq_report.md)
  run on a seeded DR malaria extract: the auto-corrections (`res$log`)
  vs the review flags (`res$flags`), turning the flags into a
  country-feedback table with
  [`eri_table()`](https://thecartercenter.github.io/erifunctions/reference/eri_table.md)
  and posting a summary with
  [`eri_notify_dq()`](https://thecartercenter.github.io/erifunctions/reference/eri_notify_dq.md).
  Runs offline on a plain data frame.

### Docs: `da-reporting-guide` — branded tables, figures, and decks ([\#227](https://github.com/thecartercenter/erifunctions/issues/227))

- **New `da-reporting-guide` article** walks the reporting toolkit on
  safe data:
  [`eri_table()`](https://thecartercenter.github.io/erifunctions/reference/eri_table.md)
  (branded flextable),
  [`eri_brand_ggplot_theme()`](https://thecartercenter.github.io/erifunctions/reference/eri_brand_ggplot_theme.md),
  [`eri_report_excel()`](https://thecartercenter.github.io/erifunctions/reference/eri_report_excel.md)
  (styled workbook), and the `eri_pptx_*` deck builder, with pointers to
  the spatial/epi-analytics guides for maps and curves. Every chunk runs
  on a plain data frame (verified end-to-end).

### Feature: `eri_query()` — serverless SQL across processed data (ADR-0004, roadmap Phase 2)

- **New `eri_query(sql, …)`** runs SQL across **processed** parquet
  without a database server, by attaching the files into an in-process
  **DuckDB** session (the Azure blob stays the system of record). Two
  composable ways to put data in scope: **catalog-driven** — pass
  `country`/`disease`/`data_type`/… and it looks up the matching
  processed files, stamps each row with its provenance, and unions them
  into one table
  (`SELECT country, SUM(total_cases) FROM data GROUP BY country`); and
  **explicit** — `tables = list(name = df_or_path)` to register
  data.frames / parquet paths for joins (e.g. cases ⨝ population).
  Returns a tibble. `duckdb` + `DBI` are **Suggests** (install once;
  `install.packages(c("duckdb", "DBI"))`) — analysts who never query
  don’t pay for them. Closes the ad-hoc-data-request gap (DA task 10).
- **New `da-adhoc-guide` article** — a run-it-live walkthrough of
  [`eri_query()`](https://thecartercenter.github.io/erifunctions/reference/eri_query.md)
  (catalog roll-ups, joins, window functions) for answering ad-hoc
  requests; the in-memory examples run with no Azure.

### Docs: Data Analyst training bundle now lives on the documentation site ([\#219](https://github.com/thecartercenter/erifunctions/issues/219), [\#225](https://github.com/thecartercenter/erifunctions/issues/225))

The reference/training materials for a “still learning R” analyst are
now **pkgdown articles** (one source of truth on the site, in a new
**Quick reference & onboarding** navbar group), rather than loose files
under `docs/`:

- **Orientation** — the big picture (data system, pipeline, where each
  task lives).
- **Onboarding** — a paced Week-0 → Week-2 path with checkpoints and a
  competency checklist, built on the existing sandbox namespaces
  (`atlantis`, `uga/demo`, the `eri_test_*` ODK forms).
- **DA cheat sheet** — the ~15 functions a DA uses, the 5-axis path, and
  a “which pipeline?” decision tree.
- **Data-model card** (channel vs. measure) and a **Troubleshooting
  card** (errors → fixes + the `eri_logs` triage loop).

Linked from the README, the guide index, and the getting-started
article. (The standalone connections *card* was folded into the existing
connections *guide* to avoid duplication.)

### Feature: `eri_odk_upload()` — bulk-create ODK submissions from a table (ADR-0013, [\#211](https://github.com/thecartercenter/erifunctions/issues/211))

- **New `eri_odk_upload(data, project_id, form_id, …)`** — the inverse
  of
  [`download_odk_form()`](https://thecartercenter.github.io/erifunctions/reference/download_odk_form.md)
  /
  [`eri_odk_sync()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_sync.md):
  take a CSV/Excel table of already-collected records (a paper backfill,
  a legacy export, or a `download_odk_form(tables = TRUE)` result) and
  **create them as submissions** on an existing **published** ODK
  Central form, one POST per row. Columns map to form fields **by name**
  using the same flattening
  [`download_odk_form()`](https://thecartercenter.github.io/erifunctions/reference/download_odk_form.md)
  emits (groups as `group-field`; repeat groups as separate
  `"{form_id}-{repeat}"` child tables linked by `PARENT_KEY` → parent
  `KEY`, per ADR-0010), so a download round-trips back to an upload.
- **Idempotent by construction.** Each submission’s `meta/instanceID` is
  derived **deterministically** from `key_col` (or the whole row), so
  re-running the same extract re-derives the same ids and ODK Central
  rejects duplicates with HTTP 409 — reported as `skipped`, never
  double-loaded.
- **Validate first, report per row.** A `dry_run = TRUE` pass checks
  column reconciliation, required fields, type/format (dates, geopoints,
  numbers), and — best-effort — select-value choice lists (parsed from
  the form XML; skipped for external/dataset choices), and POSTs
  nothing. A real run returns a per-row outcome tibble (`created` /
  `skipped` / `failed`) and continues past a bad row rather than
  aborting the batch. Attachments at creation are out of scope (an ODK
  API limitation). Adds a dependency on `xml2`. See
  [ADR-0013](https://github.com/thecartercenter/erifunctions/blob/main/docs/adr/0013-odk-submission-backfill.md).
- **`mapping` argument**
  ([\#213](https://github.com/thecartercenter/erifunctions/issues/213))
  — for extracts whose headers don’t already match the form, pass
  `mapping = c(input_header = "field-column", …)` to rename columns to
  field names before validation (e.g. a paper CSV with `village` →
  `site_name`); columns you don’t list are left as-is. The
  `da-odk-guide` “Backfilling records into a form” section is now
  **captured live** against the `eri_test_river_prospection` sandbox
  form (real `created` / 409-`skipped` round-trip), and the field↔︎column
  mapping now normalizes ODK Central’s root-relative `/fields` paths
  (e.g. `/site_name`) so submissions carry their data on servers that
  omit the instance-root name from field paths.
- **Repeat-group upload verified end-to-end**
  ([\#215](https://github.com/thecartercenter/erifunctions/issues/215))
  against a live form: a parent + its repeat children, supplied as the
  `download_odk_form(tables = TRUE)` named-list shape, round-trips with
  each child nested under the right parent. The `da-odk-guide` backfill
  section gains a live-captured repeat example, and `.odk_colmap()` now
  excludes the repeat *container* (`type: "repeat"`, not `"structure"`)
  from the leaf map (latent edge; no behaviour change for current
  forms).

### Feature: harden analyst attribution + `eri_odk_purge()` for sandbox cleanup ([\#175](https://github.com/thecartercenter/erifunctions/issues/175) polish)

- **Analyst identity is now honest in the audit trail.** When
  `ERI_ANALYST_ID` is unset, governed actions are attributed to
  `"<os-user> (unverified)"` (was a bare OS username that looked like a
  real analyst id), so approval logs, the catalog `registered_by`, and
  `eri_logs`’ `analyst` column show the attribution is provisional. A
  team or CI run can **require** a configured identity by setting
  `ERI_REQUIRE_ANALYST_ID=true`, which makes governed actions *refuse*
  rather than fall back. The once-per-session warning now points at both
  options. Surfaced by both red-team runs.
- **New `eri_odk_purge(project_id, form_id, …)`** hard-deletes an ODK
  registry entry (active **or** already soft-deleted), unlike
  [`eri_odk_deregister()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_deregister.md)
  which soft-deletes to preserve sync history. Use it to tear down
  **practice/sandbox** registrations so they don’t linger in the shared
  `odk/registry.yaml`; the `da-odk-guide` cleanup now uses it. Flagged
  by the fresh-DA red-team run.

### Fix: `eri_dir_delete()` prunes the catalog; `eri_split_cmr()` summarizes skipped sheets ([\#175](https://github.com/thecartercenter/erifunctions/issues/175) polish)

- [`eri_dir_delete()`](https://thecartercenter.github.io/erifunctions/reference/eri_dir_delete.md)
  now **removes data-catalog entries under the deleted path** (new
  `prune_catalog` argument, default `TRUE` for Azure deletes), so
  deleting a namespace no longer leaves dangling rows that
  [`eri_catalog_verify()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_verify.md)
  would flag. Fail-silent — a catalog hiccup never blocks the delete.
  Surfaced by a fresh-Epi red-team run whose sandbox teardown left a
  phantom catalog row.
- [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)
  reports sheets the schema routes but the workbook lacks as a **single
  informational summary** (“Skipped N sheets …”) instead of a deferred
  pile of individual warnings (a fresh-DA nit).

### Data: bundled CMR schemas reconciled to the real country templates (ADR-0012, [\#175](https://github.com/thecartercenter/erifunctions/issues/175))

- The seven bundled CMR schemas
  (`inst/schemas/cmr/{eth,nga,sdn,ssd,uga,tcd,mad}.yaml`) are
  regenerated from the **real** monthly templates’ structure (sheet
  names + machine-readable field codes only — no data values), replacing
  the earlier simplified stand-ins. Each country now carries its actual
  sheet set with `disease` / `data_type` routing keys, so
  [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)
  routes a real CMR completely: e.g. uga’s 14 sheets (RB/SCH Treatment,
  LF MMDP, VHT/Parish/Local-Leaders/Subcounty/MMDP-surgery/MMDP-patient/
  Field-Ento/Lab Training, LF Surveys, RB Epi Surveys, RB Ento Surveys);
  nga adds SCH/STH Treatment + Teacher/Health-Worker/Hope-Group
  trainings; mad is LF-only; the French `tcd`/`mad` keep their slug
  aliases. RB Epi Surveys → `oncho`/`prevalence`, RB Ento Surveys →
  `oncho`/`entomology`, LF Surveys → `lf`/`tas`, all Training sheets
  (incl. ToT) → combined `rblf`/`training`. `required_fields` now lists
  the real stable (non-monthly) identifier columns.

### Feature: `eri_odk_sync()` writes to the `research` channel (ADR-0012, [\#175](https://github.com/thecartercenter/erifunctions/issues/175) phase 4)

- [`eri_odk_sync()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_sync.md)
  now lands submissions in `data/{country}/{disease}/research/raw/` (was
  `.../odk/raw/`), recording `data_source = "research"` +
  `format = "odk"` in its operation log. ODK is the **research**
  channel’s collection *format*, not a `data_source` of its own — so
  this retires the transitional `odk` source token for new writes (the
  measure is assigned later, when the analyst cleans the form into a
  final dataset, so the path carries no measure level yet). The
  `odk`/`cmr` tokens remain registered for **reading legacy data** and
  are removed at the Phase-3 cutover. The `da-odk-guide` and
  `connections-guide` are updated to the `research` paths and a
  channel-level
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md).

### Feature: `eri_split_cmr()` routes a CMR per disease and measure (ADR-0012, [\#175](https://github.com/thecartercenter/erifunctions/issues/175) phase 4)

- New `eri_split_cmr(path, country, …)` reads every routable sheet of a
  CMR monthly report and writes each to
  `data/{country}/{disease}/programmatic/{data_type}/staged/`, so a
  single Excel fans out to its per-disease, per-measure canonical
  coordinates. The **disease comes from the sheet** (RB Treatment →
  `oncho`, SCH Treatment → `sch`, LF MMDP → `lf`; cross-programme
  Training sheets route together under the combined `rblf`), and the
  per-row `#…_disease` field — which holds programme-coverage codes
  (`RB`/`RBLF`/`RBLFSCH`) — is **kept as a column, not split on**, so
  treatment counts are never duplicated across diseases. Data is staged
  **parsed as-is** (machine-readable `#field-code` columns; no reshape,
  no automated DQ — CMR review is manual);
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
  then promotes each disease/measure. `dry_run = TRUE` returns the
  routing plan without writing.
- The CMR schema gains two per-sheet keys, `disease` and `data_type`,
  driving the routing. **All seven registered countries**
  (eth/nga/sdn/ssd/uga English, tcd/mad French) now carry routing keys,
  so
  [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)
  works for each: Treatment sheets → the disease’s `treatment`, LF MMDP
  → `lf`/`mmdp`, Training sheets → combined `rblf`/`training`, Surveys →
  `rblf`/`survey`, River Prospection / Fly Collection →
  `oncho`/`entomology` (Drug Inventory and SBCC are logistics/comms, not
  split). The deeper reconciliation of each bundled schema’s sheet set
  to its real template (monthly `_jan…_dec` columns, the larger real
  sheet set) remains tracked as follow-up.
- The `da-cmr-guide` now teaches `upload → stage → split → approve`,
  approving each disease/measure on its own coordinates instead of one
  combined `rblf`/`cmr` bucket.

### Feature: `eri_ingest()` stages to the five-axis measure path (ADR-0012, [\#175](https://github.com/thecartercenter/erifunctions/issues/175) phase 4)

- [`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md)
  now writes the cleaned parquet to
  `data/{country}/{disease}/{data_source}/{data_type}/staged/` (the
  **measure** is in the path, not just used to pick the schema), and its
  operation/DQ logs land alongside. So
  [`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md)
  → `eri_approve(country, disease, data_source, period, data_type = …)`
  is now a consistent five-axis round-trip. **Behaviour change:** with
  the default `data_type = "aggregate"`, a plain
  `eri_ingest(path, country, disease)` now stages to
  `.../{data_source}/aggregate/staged/` (was
  `.../{data_source}/staged/`); pass the matching `data_type` to
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md).
  This finishes the measure-into-path work for the ingest entry point
  and is the foundation the CMR per-disease split builds on.

### Feature: `eri_approve()` signposts the no-measure (four-axis) form (ADR-0012, [\#175](https://github.com/thecartercenter/erifunctions/issues/175) phase 4)

- When
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
  runs without a `data_type`, the dataset is filed and catalogued at the
  channel level with the measure recorded as `NA`. That is legitimate
  for channel-only data (e.g. ODK), but it used to be silent —
  indistinguishable from forgetting the measure.
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
  now emits a quiet, **once-per-session** `cli_inform` the first time
  the four-axis form is used, pointing to `data_type` and ADR-0012.
  Supplying a measure is silent. Surfaced by a fresh-DA red-team run.

### Feature: `eri_research_pull()` speaks the five-axis model (ADR-0012, [\#175](https://github.com/thecartercenter/erifunctions/issues/175) phase 4b)

- [`eri_research_pull()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_pull.md)
  — the Epi sourcing entry point — now takes `data_source` (the channel)
  plus an optional `data_type` (the measure), matching the coordinates
  \[eri_catalog_query()\] reports, so a study pulls canonical processed
  data with the same tokens a discovery query returns:
  `eri_research_pull("dr", "malaria", "surveillance", "case")`. Path
  construction delegates to
  [`eri_data_path()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_path.md),
  so the four-axis (channel-only) form works too. **Back-compat:** the
  pre-ADR-0012 form where the channel was passed as `data_type`
  (`data_type = "surveillance"`) still resolves to the same processed
  path. Surfaced by a fresh-Epi red-team run as the one un-migrated step
  on the sourcing path. Note: because `data_source` is inserted before
  `data_type`, the `path` argument moves from the fourth to the fifth
  position — pass it by name
  (`eri_research_pull(path = "spatial/...")`), as the docs already do.

### Feature: the measure (`data_type`) reaches the human gate and the catalog (ADR-0012, [\#175](https://github.com/thecartercenter/erifunctions/issues/175) phase 4b)

- [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
  gains an optional `data_type` (the measure) argument:
  `eri_approve(country, disease, data_source, period, data_type = NULL, …)`.
  When supplied it promotes the full five-axis path
  `{country}/{disease}/{data_source}/{data_type}/staged → processed/`
  and records the measure in the approval log, the operation log, and
  the catalog. The third positional argument is now named `data_source`
  (it always carried the channel); `data_type` defaults to `NULL`, so
  existing four-axis calls —
  `eri_approve("dr", "malaria", "surveillance", "2024-W01")` — are
  unchanged.
- The data catalog carries a `data_source` column alongside `data_type`,
  and
  [`eri_catalog_register()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_register.md)
  /
  [`eri_catalog_query()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_query.md)
  gain a `data_source` argument
  (`eri_catalog_register(... , data_source, ... , data_type = NULL)`;
  `eri_catalog_query(... , data_source = NULL, data_type = NULL, ...)`).
  Four-axis entries leave `data_type` as `NA`. Legacy positional
  [`eri_catalog_register()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_register.md)
  calls that passed the channel as `data_type` now pass it as
  `data_source`.
- The log triage reader follows the writer:
  [`eri_logs()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs.md)
  scans both the four-axis channel-level `…/{data_source}/logs/` and the
  five-axis measure-level `…/{data_source}/{data_type}/logs/` layouts,
  and its backlog tibble gains a `data_source` column with `data_type`
  now meaning the measure.
  `eri_logs(country, disease, data_source, data_type = NULL, …)` and
  `eri_dq_log(result, country, disease, data_source, data_type = NULL, …)`
  rename the old third/fourth argument to `data_source` (it always held
  the channel) and add the optional measure. Positional callers passing
  the channel third are unchanged.

### Feature: onboarding scaffolders emit the 4-part schema identity (ADR-0012, [\#175](https://github.com/thecartercenter/erifunctions/issues/175) phase 4a)

- [`eri_onboard_disease()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_disease.md)
  and
  [`eri_onboard_country()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_country.md)
  now write schema skeletons named to the ADR-0012 identity
  `{country}_{disease}_{data_source}_{data_type}.yaml` with
  `data_source` / `data_type` header fields: `mda` → `programmatic` /
  `treatment`, `prevalence` → `research` / `prevalence`, and
  surveillance → `surveillance` / `{data_type}` (new
  `eri_onboard_country(data_type = "aggregate")` argument). So a freshly
  onboarded program is consistent with the migrated bundled schemas and
  loads via the 4-arg
  [`load_dq_schema()`](https://thecartercenter.github.io/erifunctions/reference/load_dq_schema.md).
  The DA onboarding guide is updated to match.

### Feature: `eri_ingest()` is a general, sandbox-runnable ingest core (ADR-0012, [\#175](https://github.com/thecartercenter/erifunctions/issues/175) phase 3a)

- [`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md)
  no longer requires the `hsp-mal` pipeline registry or a registered
  country, and no longer *forces* a write to the legacy `projects` blob.
  It reads, DQ-checks, and stages to
  `data/{country}/{disease}/{data_source}/staged/` on **any** data — so
  the guides can finally teach it on a throwaway sandbox. Signature:
  `eri_ingest(path, country, disease, data_source = "surveillance", data_type = "aggregate", …)`.
- The legacy `projects`-blob dual-write is now the **opt-in
  `mirror_pipeline`** argument (default `NULL`); legacy callers pass
  `mirror_pipeline = "hsp-mal"`. The `.eri_schema_country_map` hack is
  retired (schemas are code-prefixed now). These mirror bits are
  transitional and removed at the Phase-3 hsp-mal cutover.

### Feature: DQ schemas keyed by `(country, disease, data_source, data_type)` (ADR-0012, [\#175](https://github.com/thecartercenter/erifunctions/issues/175) phase 2)

- Bundled schemas are renamed to
  `{country}_{disease}_{data_source}_{data_type}.yaml` and carry
  `data_source` / `format` fields. `data_source` is `surveillance` /
  `programmatic` / `research`; **ODK is a research `format`** and **CMR
  a programmatic `format`** (the channel, not the lane). Country codes
  are normalised (`ug` → `uga`) and disease names too (`rb` → `oncho`).
- [`load_dq_schema()`](https://thecartercenter.github.io/erifunctions/reference/load_dq_schema.md)
  gains the four-argument identity form
  `load_dq_schema(country, disease, data_source, data_type)` (the
  measure is optional for `research`). The legacy two-argument form —
  where the second argument held a combined key like `"malaria_case"` or
  `"lf_tas"` — **still resolves** via an alias to the new name, so
  existing callers keep working.
- DR and HT malaria each keep **both** a `case` and an `aggregate`
  surveillance schema (they are distinct, not duplicates). Part of the
  [\#175](https://github.com/thecartercenter/erifunctions/issues/175)
  migration (ADR-0012).
- *Deferred to phase 4:* the `eri_onboard_*` scaffolders and the
  `adding-a-program` / `epi-analytics` / `da-ingest` guides still
  emit/teach the old `{country}_{disease}_{type}` names; they keep
  working via the alias shim and are swept to the four-part identity
  with the rest of the docs/onboarding pass.

### Feature: five-axis data addressing — `data_source` vs `data_type` (ADR-0012, [\#175](https://github.com/thecartercenter/erifunctions/issues/175) phase 1)

- The canonical path gains a measure axis:
  `data/{country}/{disease}/{data_source}/{data_type}/{layer}/`.
  `data_source` is the **channel** (`surveillance`, `programmatic`,
  `odk`); `data_type` is the **measure** (`case`, `aggregate`,
  `treatment`, `tas`, …). See
  [ADR-0012](https://thecartercenter.github.io/erifunctions/news/docs/adr/0012-source-measure-data-model.md).
- [`eri_data_path()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_path.md)
  now takes
  `(country, disease, data_source, data_type, layer, filename)`. The
  legacy four-axis form
  `eri_data_path(country, disease, data_source, layer)` still resolves
  during the migration (detected because its fourth argument is a
  `layer` keyword), so existing callers keep working.
- New
  [`eri_data_model()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_model.md)
  shows the registry of known `data_source` / `data_type` / `format`
  values. The axes are **extensible**: an unregistered value *warns*
  rather than errors, so onboarding a new source/measure never blocks
  data — first step of the ADR-0012 migration that will close
  [\#175](https://github.com/thecartercenter/erifunctions/issues/175).

### Docs: one vocabulary for addressing data and schemas

- A new README section (“How data is addressed”) names the four path
  axes — `country` / `disease` / `data_type` / `layer` — and clarifies
  that a DQ **schema key** (e.g. `malaria_case`, passed to
  [`load_dq_schema()`](https://thecartercenter.github.io/erifunctions/reference/load_dq_schema.md))
  is *not* a `data_type`.
  [`eri_data_path()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_path.md)’s
  error now says so explicitly when a schema key is passed where a
  `data_type` belongs. This is Phase 1 of
  [ADR-0011](https://thecartercenter.github.io/erifunctions/news/docs/adr/0011-unified-schema-naming.md);
  the bundled schema names will be unified to one convention in a
  follow-up
  ([\#175](https://github.com/thecartercenter/erifunctions/issues/175)).
  Fixes the user-facing half of a fresh-user red-team finding.

### Improvement: `eri_spatial_reconcile()` surfaces the geocoded admin unit for review

- The function now returns one `geocoded_<admin_col>` column per admin
  level, holding the admin units the geocoded point fell into
  (point-in-polygon). They are filled for every geocoded row that landed
  inside a polygon — **including `geocoded_review` rows** — so a flagged
  row shows *exactly* what its geocoded location disagreed with, and you
  can resolve it without re-running a spatial join by hand. (`NA` for
  `matched`, `unresolved`, and outside-polygon rows.) Fixes a fresh-user
  red-team finding
  ([\#174](https://github.com/thecartercenter/erifunctions/issues/174)).

### Improvement: a one-time warning when `ERI_ANALYST_ID` is unset

- Governed actions (approve, ingest, ODK sync, catalog/registry writes,
  research operations, log resolution) stamp the **shared audit trail**
  with the analyst’s identity. When `ERI_ANALYST_ID` is unset **or
  empty**, erifunctions still falls back to the OS username — but now
  **warns once per session** so you know approvals and logs will be
  attributed to that fallback rather than your analyst id. (Previously
  an explicitly-empty `ERI_ANALYST_ID` would have stamped an empty
  actor; it now falls back too.) Identity resolution is centralised in a
  single internal helper. Fixes a fresh-user red-team finding
  ([\#171](https://github.com/thecartercenter/erifunctions/issues/171)).

### Docs: flag the steps you can’t rehearse on a sandbox

- The ODK guide now says up front that creating the project, uploading
  the form, and submitting practice entries happen in the ODK Central
  **web interface**, not in R.
- The CMR guide spells out that there is **no throwaway-sandbox path**
  for
  [`eri_stage_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_stage_cmr.md)
  / approve (they require a registered RB-expansion country); only the
  parsing step is hands-on.
- The connections guide notes that
  [`eri_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_list.md)’s
  `name` column holds the **full path** and that `full_names = FALSE`
  returns just the leaf filenames. Fresh-user findings
  ([\#177](https://github.com/thecartercenter/erifunctions/issues/177)).

### Fix: friendlier schema discovery and an accurate research-function reference

- [`load_dq_schema()`](https://thecartercenter.github.io/erifunctions/reference/load_dq_schema.md)
  now **lists the available bundled schema keys** when it cannot find
  the one you asked for — so `load_dq_schema("dr", "malaria")` points
  you to `dr_malaria_case` instead of a bare “No schema found.” error.
- The README’s research-projects reference now includes
  [`eri_research_scaffold()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_scaffold.md),
  [`eri_research_status()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_status.md),
  and
  [`eri_research_tag()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_tag.md)
  (previously omitted) and clarifies
  [`eri_research_scaffold()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_scaffold.md)
  (a new standalone project *repository*, ADR-0006) vs
  [`eri_research_init()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_init.md)
  (initialise a project in the current directory).
- The DQ guide names the `disease` argument in
  [`load_dq_schema()`](https://thecartercenter.github.io/erifunctions/reference/load_dq_schema.md)
  examples and notes that the schema key (e.g. `malaria_case`) is
  distinct from the layer-path `data_type`. Fresh-user findings
  ([\#176](https://github.com/thecartercenter/erifunctions/issues/176)).
  (The deeper `data_type`-vs-schema-key vocabulary unification is
  tracked in
  [\#175](https://github.com/thecartercenter/erifunctions/issues/175).)

### Improvement: `dq_report()` shows the offending values, not just counts

- The “Flags Requiring Review” section now prints up to three example
  offending values with their row numbers for each issue —
  e.g. `not in allowed_values: 2 rows [species] (e.g. P.vivax (row 4); P.ovale (row 2))`
  — with a `+N more` suffix when there are more, and a closing pointer
  to `result$flags` for the full row-level detail. Previously it printed
  only a count and column, so an analyst had to open `result$flags` to
  see *what* to fix. Fixes a fresh-user red-team finding
  ([\#178](https://github.com/thecartercenter/erifunctions/issues/178)).

### Fix: `eri_catalog_query()` no longer says “Catalog is empty” for a no-match filter

- A filtered
  [`eri_catalog_query()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_query.md)
  that matches nothing now reports *“No catalog entries match the
  specified filters”* — even when the catalog itself happens to have no
  entries — instead of the old *“Catalog is empty.”*, which could make a
  filtered lookup look like it had wiped the shared catalog. An
  unfiltered query on a truly empty catalog now reads *“The data catalog
  has no entries yet.”* Fixes a fresh-user red-team finding
  ([\#173](https://github.com/thecartercenter/erifunctions/issues/173)).

### Fix: cleaner console output from `eri_read()` and the file-writing helpers

- [`eri_read()`](https://thecartercenter.github.io/erifunctions/reference/eri_read.md)
  no longer prints `readr`’s column-specification block when reading a
  CSV (it now reads with `show_col_types = FALSE` / suppresses the
  message on both the local and Azure paths), so a read no longer erupts
  with engine noise in the middle of a pipeline.
- The side-effecting helpers
  ([`eri_write()`](https://thecartercenter.github.io/erifunctions/reference/eri_write.md),
  [`eri_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_upload.md),
  [`eri_dir_create()`](https://thecartercenter.github.io/erifunctions/reference/eri_dir_create.md),
  [`eri_delete()`](https://thecartercenter.github.io/erifunctions/reference/eri_delete.md),
  [`eri_dir_delete()`](https://thecartercenter.github.io/erifunctions/reference/eri_dir_delete.md))
  now return **invisibly**, so scripted / `Rscript` runs no longer print
  stray `NULL` lines between steps. Both fixes come from the fresh-user
  red-team
  ([\#172](https://github.com/thecartercenter/erifunctions/issues/172)).

### Docs: guides clean up with `eri_dir_delete()`/`eri_delete()`, not raw AzureStor

- Every guide’s “Clean up” section now tears down its sandbox with the
  exported
  [`eri_dir_delete()`](https://thecartercenter.github.io/erifunctions/reference/eri_dir_delete.md)
  /
  [`eri_delete()`](https://thecartercenter.github.io/erifunctions/reference/eri_delete.md)
  instead of
  [`AzureStor::delete_storage_dir()`](https://rdrr.io/pkg/AzureStor/man/generics.html)
  / `delete_storage_file()`. This keeps an analyst inside `erifunctions`
  for the one operation most likely to send them to Azure Storage
  Explorer, rather than dropping to raw blob calls. Fixes the fresh-user
  red-team’s top finding
  ([\#170](https://github.com/thecartercenter/erifunctions/issues/170)).

### Feature: ODK forms with repeat groups are now captured in full

- ODK Central exports a form with **repeat groups** as multiple tables —
  a parent table (one row per submission) plus one child table per
  repeat group, linked by `PARENT_KEY` → the parent’s `KEY`. Previously
  [`download_odk_form()`](https://thecartercenter.github.io/erifunctions/reference/download_odk_form.md)
  read only the parent CSV and
  [`eri_odk_sync()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_sync.md)
  wrote a single Parquet, so **repeat data was silently dropped**.
- [`download_odk_form()`](https://thecartercenter.github.io/erifunctions/reference/download_odk_form.md)
  gains a `tables` argument. The default (`tables = FALSE`) is unchanged
  — it returns the parent table as a single tibble. With `tables = TRUE`
  it returns a **named list of every table** in the export (parent
  first, named by each table’s CSV).
- [`eri_odk_sync()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_sync.md)
  now writes **one Parquet per table** to `{country}/{disease}/odk/raw/`
  — single- table forms are unchanged (still exactly one Parquet);
  repeat forms produce `{form_id}.parquet` plus
  `{form_id}-{repeat}.parquet` for each repeat group.
- **New bundled XLSForm** `inst/extdata/odk-test-form-repeat.xlsx` (a
  river-prospection form with a repeated `larva_sample` group) and a new
  **“Forms with repeat groups”** section in the ODK guide
  (`vignettes/da-odk-guide.Rmd`) showing the parent/child tables, the
  `PARENT_KEY` join, and the one-Parquet-per-table sync.

### Fix: `eri_onboard_cmr()` creates the canonical `rblf/cmr/` directories

- [`eri_onboard_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_cmr.md)
  now creates CMR Azure directories at
  `{country}/rblf/cmr/{raw,staged,processed}/` — the location
  [`eri_stage_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_stage_cmr.md)
  and
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
  actually use — instead of per-disease folders like
  `{country}/{disease}/cmr/`, which never matched the pipeline. The
  `diseases` argument is replaced by `create_dirs` (logical): CMR for
  the RB-expansion programmes is filed under the combined `rblf` code
  (RB + LF), not split by disease.

### Documentation: a monthly CMR upload guide for data analysts

- **New article — “Uploading and processing a monthly country report
  (CMR)”** (`vignettes/da-cmr-guide.Rmd`). The Data Analyst monthly job:
  upload a filed CMR Excel to the `projects` blob,
  [`eri_stage_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_stage_cmr.md)
  it into `staged/`, parse each sheet with
  [`eri_ingest_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest_cmr.md)
  (by its machine-readable `#field-code` row — language-neutral, so it
  parses English and French templates alike), and
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
  it into `processed/`. The parsing step is run live on a new bundled
  synthetic example report (`inst/extdata/cmr-example.xlsx`); the Azure
  steps are shown as representative output. **Completes the
  `docs/guides.md` role × task matrix.**

### Documentation: an Epidemiologist anomaly-detection guide

- **New article — “Catching anomalies in a new surveillance extract”**
  (`vignettes/epi-dq-guide.Rmd`). A run-it-live, offline walkthrough of
  the anomaly detectors for epidemiologists: after
  [`run_dq_checks()`](https://thecartercenter.github.io/erifunctions/reference/run_dq_checks.md),
  chain
  [`add_anomaly_pct_change()`](https://thecartercenter.github.io/erifunctions/reference/add_anomaly_pct_change.md)
  (case spikes),
  [`add_anomaly_gaps()`](https://thecartercenter.github.io/erifunctions/reference/add_anomaly_gaps.md)
  (missing reporting weeks),
  [`add_anomaly_consistency()`](https://thecartercenter.github.io/erifunctions/reference/add_anomaly_consistency.md)
  (cross-field rules), and
  [`add_anomaly_spatial()`](https://thecartercenter.github.io/erifunctions/reference/add_anomaly_spatial.md)
  (unrecognized admin names) on a synthetic multi-period extract, and
  interpret each flag. Complements the `dq-pipeline.Rmd` reference
  (which documents the schema + detector mechanics).

### Documentation: an Epidemiologist locality-reconciliation guide

- **New article — “Reconciling free-text localities to admin units”**
  (`vignettes/epi-reconcile-guide.Rmd`). A run-it-live walkthrough of
  [`eri_spatial_reconcile()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_reconcile.md)
  for epidemiologists: match messy place names to canonical admin units
  offline, geocode the residual (keyless OpenStreetMap), and interpret
  the trust-guarded `reconcile_status` (`matched` / `geocoded` /
  `geocoded_review` / `unresolved`). Fills the gap that
  `spatial-workflow.Rmd` left — that vignette never covered
  reconciliation.

### Error & data-quality log triage (Phase 5)

- **[`eri_logs()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs.md)
  – new.** Reads the structured operation logs (written by
  [`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md),
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md),
  [`eri_stage()`](https://thecartercenter.github.io/erifunctions/reference/eri_stage.md),
  [`eri_odk_sync()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_sync.md),
  …) and the new data-quality logs across
  `{country}/{disease}/{data_type}/logs/` in the `data/` blob, and
  returns them as a triage backlog tibble. Filter by `status`
  (`"error"`, `"needs_review"`, …), `operation`, `analyst`, or `since`;
  scope to one dataset or scan the whole system. Because the logs live
  in Azure, the backlog is shared — a teammate can see exactly what
  failed and pick up where you left off.
- **[`eri_dq_log()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_log.md)
  – new.** Persists
  [`run_dq_checks()`](https://thecartercenter.github.io/erifunctions/reference/run_dq_checks.md)’s
  `$flags` to the log backlog so data-quality issues are durable and
  discoverable, not just in-session.
  [`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md)
  now calls it automatically after its DQ checks.
- **[`eri_logs_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs_resolve.md)
  – new.** Marks a log entry handled (records who/when/note in a
  `triage` block) so it drops off the open backlog without deleting the
  record.
- **New article — “Triaging the error & data-quality log backlog”**
  (`vignettes/da-logs-guide.Rmd`) walks the workflow on the `atlantis`
  sandbox. Closes the last open Data Analyst row in `docs/guides.md`
  (previously blocked on the
  [`eri_logs()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs.md)
  function gap).

### Documentation: an onboarding guide for data analysts

- **New article — “Onboarding a new country, disease, or data type”**
  (`vignettes/da-onboard-guide.Rmd`). The prequel to the ingest and ODK
  guides: how a Data Analyst stands up the DQ schema +
  `raw/staged/processed` folders for a new program before any data
  flows. Covers all three scaffolding paths —
  [`eri_onboard_country()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_country.md)
  (surveillance),
  [`eri_onboard_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_cmr.md)
  (CMR), and
  [`eri_onboard_disease()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_disease.md)
  (NTD MDA + prevalence) — plus the `dry_run` preview and
  [`eri_schema_validate()`](https://thecartercenter.github.io/erifunctions/reference/eri_schema_validate.md)
  (valid + a broken→fixed example), on the `atlantis` sandbox.
  Complements the existing “Adding a new program” vignette (which covers
  contributing a finished schema to the package).

### Documentation: a connections & authentication guide

- **New article — “Connecting to Azure, ODK Central, SharePoint, and
  Teams”** (`vignettes/connections-guide.Rmd`). The single reference for
  every external connection `erifunctions` makes: how to authenticate to
  each service, a “confirm it works” check per service, one consolidated
  `.Renviron` template, brief automation/CI (service-principal / token /
  webhook) callouts, and a troubleshooting table. The role guides now
  point here instead of each re-explaining auth.

### Documentation: a worked ODK Central guide for data analysts

- **New article — “Working with ODK Central”**
  (`vignettes/da-odk-guide.Rmd`). A hands-on, run-it-live walkthrough of
  the full ODK loop for a Data Analyst: connect with
  [`init_odk_connection()`](https://thecartercenter.github.io/erifunctions/reference/init_odk_connection.md),
  stand up a practice form, monitor it with
  [`eri_survey_status()`](https://thecartercenter.github.io/erifunctions/reference/eri_survey_status.md),
  manage collectors with
  [`update_odk_app_user_role()`](https://thecartercenter.github.io/erifunctions/reference/update_odk_app_user_role.md)
  /
  [`eri_odk_bulk_users()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_bulk_users.md),
  register it, and
  [`eri_odk_sync()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_sync.md)
  its submissions into the governed `raw → staged → approved` pipeline —
  then clean up. The package now ships a small practice XLSForm
  (`inst/extdata/odk-test-form.xlsx`) the reader uploads to a sandbox
  `test` project.
- **[`eri_survey_status()`](https://thecartercenter.github.io/erifunctions/reference/eri_survey_status.md)
  fix.** The form-metadata request now sends the
  `X-Extended-Metadata: true` header, so `total_submissions` and
  `last_submission_at` are populated. Previously these fields were
  omitted by ODK Central and `total_submissions` was always `0`.

### Documentation: a worked ingest guide for data analysts

- **New article — “Ingesting a surveillance dataset: raw to approved”**
  (`vignettes/da-ingest-guide.Rmd`). A copy-paste, hands-on walkthrough
  of the core Data Analyst job: take a dataset through the `raw/` →
  `staged/` → `processed/` pipeline, with
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
  as the human gate. The reader stands up a make-believe country
  (*Atlantis*) as a private sandbox, invents a small malaria line-list,
  **authors its DQ schema**, runs
  [`run_dq_checks()`](https://thecartercenter.github.io/erifunctions/reference/run_dq_checks.md),
  stages and approves it — then handles a **second extract seeded with
  errors** (an impossible age and an unknown district) to learn the
  difference between auto-corrections and review flags, before deleting
  the whole sandbox. Runs live on any laptop and leaves no trace. Flips
  the matching row in `docs/guides.md` to shipped.
- **[`eri_catalog_remove()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_remove.md)
  – new.** Deletes a file’s entry from the data catalog
  (`_catalog/data_catalog.yaml`) by path — the inverse of
  [`eri_catalog_register()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_register.md),
  for when a processed file has been deleted or superseded. (Used by the
  new guide’s clean-up step.)

### Documentation: a worked research guide for epidemiologists

- **New article — “A complete research workflow for epidemiologists”**
  (`vignettes/epi-research-guide.Rmd`). A copy-paste, start-to-finish
  walkthrough of the whole research lifecycle — scaffold a project, put
  it under version control with the reproducibility check, add data with
  metadata, source it, analyse, save outputs and figures, tag a citable
  version, pause and resume weeks later, take in an updated dataset, and
  tidy up. It uses the public `mtcars` dataset (initial `am == 0` subset
  → expanded to the full dataset to simulate new data arriving), so any
  epidemiologist can run it live on their laptop and delete every
  resource at the end. Supersedes the older, partly-stale
  `research-workflow` vignette.
- **New `docs/guides.md`** — an index of task guides (one per user role
  × task) tracking what exists and what is still missing, seeding the
  framework the epi guide is the first of.

### Console output: clearer, calmer, and tunable

For non-developer users a stack of anonymous progress bars looks like
the package has hung. The console output is overhauled package-wide:

- **One informative progress bar instead of many.** Multi-file transfers
  (e.g. [`eri_research_snapshot()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_snapshot.md)
  uploading 17 files,
  [`eri_research_pull()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_pull.md))
  now show a single bar that names the current file and its position
  (`3/17`), rather than a stack of AzureStor’s anonymous `|====| 100%`
  bars. The native per-transfer bar is suppressed everywhere and
  replaced with `cli` output; it is kept only for a genuinely large
  single file (e.g. the ~100 MB LandScan raster) so a long download
  still shows life.
- **Summary end-caps.** Multi-step operations
  ([`eri_research_tag()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_tag.md),
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md),
  [`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md))
  finish with a tidy `✔`-titled key/value summary of what happened.
- **[`eri_verbosity()`](https://thecartercenter.github.io/erifunctions/reference/eri_verbosity.md)
  – new.** Controls how chatty the console is: `"full"` (default –
  step-by-step confirmations and summaries) or `"quiet"` (headline
  results, warnings, and errors only). Set it for a whole project via
  `options(erifunctions.verbosity = "quiet")` in `.Rprofile`, per
  session with `eri_verbosity("quiet")`, or via the
  `ERIFUNCTIONS_VERBOSITY` environment variable.

### Fixes

- [`eri_research_scaffold()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_scaffold.md):
  the generated reproducibility-check workflow now installs the
  geospatial/Azure system libraries (`gdal`/`proj`/`geos`/`udunits`,
  `curl`/`openssl`) and uses Posit Public Package Manager binaries
  (`use-public-rspm: true`). Previously
  [`renv::restore()`](https://rstudio.github.io/renv/reference/restore.html)
  on the Ubuntu runner tried to build `curl` (and the `sf` geospatial
  stack) from source with no `-dev` libraries present and failed, so the
  check was red for any real research project. Validated on the
  `dr_irs_2026` reference repo.

### Research data lifecycle (issue [\#148](https://github.com/thecartercenter/erifunctions/issues/148), ADR-0009)

- [`eri_spatial_promote()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_promote.md)
  – **new**: the explicit gate for pushing a boundary cleaned in a
  research project up to the shared canonical `spatial/` store,
  recording the promotion (who, what, when, whether it replaced an
  existing boundary, and where the prior version was archived) in
  `research.yaml`. Replacing an existing canonical boundary requires
  `overwrite = TRUE`.
- [`eri_spatial_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_upload.md)
  is now **overwrite-safe**: it refuses to clobber an existing canonical
  boundary (shared cleaned data many users pull for figures) unless
  `overwrite = TRUE`, and points to
  [`eri_spatial_promote()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_promote.md)
  for deliberate replacement. Reads of the canonical/cached `.rds`
  format are now supported alongside shapefiles.
- **Canonical overwrites are archived.** A deliberate `overwrite = TRUE`
  (via either
  [`eri_spatial_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_upload.md)
  or
  [`eri_spatial_promote()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_promote.md))
  first copies the prior canonical boundary to
  `spatial/_archive/<timestamp>/`, so replacing shared reference data is
  reversible (ADR-0009).
- [`eri_research_status()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_status.md)
  now also reports boundary **promotions** the project has made to
  canonical (summarised separately from the inbound input table).
- [`eri_research_status()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_status.md)
  – **new**: a manifest of every input a project depends on (source,
  `pulled_at`, update count, whether a prior version was archived) plus
  output/snapshot/tag counts. `check_remote = TRUE` flags inputs whose
  Azure source is newer than the local copy.
- [`eri_research_pull()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_pull.md)
  now does **update-with-archival**: a re-pull moves the prior local
  version into `data/_archive/<timestamp>/` and records it, and
  **dedups** `pulled_data` (a re-pull of the same source replaces its
  record instead of appending a duplicate, and collapses any
  pre-existing duplicates). `eri_spatial_load(cache = TRUE)` inherits
  this.
- [`eri_spatial_pop()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_pop.md)
  now **caches the LandScan raster in the project and reuses it** rather
  than re-downloading ~100 MB on every call; records provenance when run
  inside a research project.
- [`eri_landscan_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_landscan_list.md)
  no longer warns when the LandScan directory simply does not exist yet
  (returns an empty tibble quietly).
- **ADLS-safe directory creation is now centralized.** The
  trailing-slash trim + missing-parent creation previously local to
  `R/research.R` (`.eri_ensure_azure_dir()`) is promoted into the DAL as
  [`.eri_create_azure_dir()`](https://thecartercenter.github.io/erifunctions/reference/dot-eri_create_azure_dir.md);
  `azure_io("create")` and every nested-path write site (`artifacts.R`,
  `catalog.R`, `odk_registry.R`, `onboarding.R`, `cmr.R`, `templates.R`,
  `research.R`) now route through it instead of calling
  [`AzureStor::create_storage_dir()`](https://rdrr.io/pkg/AzureStor/man/generics.html)
  directly. Robustness/ consistency fix from the PR
  [\#147](https://github.com/thecartercenter/erifunctions/issues/147)
  review.

### Azure access: zero-config interactive auth + ADLS Gen2 fixes

- [`get_azure_storage_connection()`](https://thecartercenter.github.io/erifunctions/reference/get_azure_storage_connection.md)
  ships working defaults for interactive (browser) auth, so analysts and
  epidemiologists configure nothing: `app_id` defaults to Microsoft’s
  first-party Azure CLI public client and `tenant_id` /
  `resource_endpoint` to the team’s Entra tenant and the `eridev` ADLS
  endpoint. All remain overridable via the existing `ERIFUNCTIONS_*` env
  vars; the service-principal secret stays env-only. One Microsoft
  sign-in covers Azure Storage (and, later, Microsoft Graph).
- Fixed research-project directory creation on **ADLS Gen2**: paths with
  a trailing slash returned `HTTP 400 (request URI is invalid)` and
  intermediate parents were not created. New internal
  `.eri_ensure_azure_dir()` trims trailing slashes and creates each
  missing parent level; all `R/research.R` directory sites use it.
- [`eri_research_scaffold()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_scaffold.md)
  normalizes a trailing slash in `dest`, and its partial-failure message
  now explains how to recover (finish
  [`eri_research_init()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_init.md)
  in place, or [`unlink()`](https://rdrr.io/r/base/unlink.html) +
  re-scaffold).

### V2 Phase 1 – dr_irs vertical slice (in progress)

- [`eri_research_tag()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_tag.md)
  – bind a frozen data snapshot, the analysis git commit, the input
  provenance, and the output manifest into an immutable, citable tag in
  Azure, recorded in `research.yaml`. Makes a tagged analysis
  reproducible from a citation, including across data updates. Tags are
  immutable and auto-create a snapshot if none exists.
  ([\#135](https://github.com/thecartercenter/erifunctions/issues/135))
- `eri_spatial_load(cache = TRUE)` – cache an admin boundary into the
  research project and record its provenance (delegating to
  [`eri_research_pull()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_pull.md)),
  then read the local copy, so a study’s spatial inputs are reproducible
  and frozen by
  [`eri_research_tag()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_tag.md).
  See ADR-0007.
  ([\#133](https://github.com/thecartercenter/erifunctions/issues/133))
- [`eri_research_scaffold()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_scaffold.md)
  – create a standalone research-project repo skeleton (README,
  `analysis/` seeded from the workflow template, data-safe `.gitignore`,
  minimal reproducibility
  101. plus the standard research scaffold via
       [`eri_research_init()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_init.md).
       Implements ADR-0006.
       ([\#136](https://github.com/thecartercenter/erifunctions/issues/136))
- [`eri_spatial_reconcile()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_reconcile.md)
  – thin, opt-in data-sourcing helper that maps free-text locality names
  to canonical admin units: normalized exact/fuzzy match against the
  boundary `sf` first, then geocodes only the unmatched (via
  `tidygeocoder`, `method = NULL` to disable) and assigns admin units by
  point-in-polygon through
  [`eri_spatial_join()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_join.md).
  Returns the data with names reconciled in place plus coordinates and a
  `reconcile_status` column. Only place-name strings are sent to the
  geocoder.
  ([\#134](https://github.com/thecartercenter/erifunctions/issues/134))
  - When a keyed method (e.g. `method = "google"`) is selected without
    its API key set,
    [`eri_spatial_reconcile()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_reconcile.md)
    now aborts up front with guidance to store the key once in the user
    `.Renviron` (e.g. `GOOGLEGEOCODE_API_KEY`), rather than surfacing a
    lower-level geocoder error.
    ([\#143](https://github.com/thecartercenter/erifunctions/issues/143))
  - Geocodes are now trusted (status `"geocoded"`, names assigned) only
    when the service did not flag a partial/low-confidence match *and*
    the assigned coarser admin units agree with the parent levels
    supplied. Otherwise the row is flagged `"geocoded_review"`:
    coordinates are kept for inspection but the analyst’s names are left
    untouched. Guards against geocoders that best-guess a fabricated or
    unmatched locality into a plausible point.
    ([\#145](https://github.com/thecartercenter/erifunctions/issues/145))

## erifunctions 0.9.0

### V2 Phase 0 – Governance & shared-memory scaffolding

Documentation and project-infrastructure only; no changes to package
functions. Marks the start of the V2 effort.

- `docs/roadmap.md` – version-controlled V2 development roadmap (Phases
  0-5)
- `docs/adr/` – architecture decision records (single-package vs split,
  concurrency-safe metadata, token-derived identity, DuckDB query layer,
  pull-then-process, research-as-repos)
- `docs/vision.md` – the founding vision brief, moved out of the
  gitignored `sandbox/`
- `CLAUDE.md` – working memory and conventions for contributors (human
  and AI)
- `_pkgdown.yml` + `.github/workflows/pkgdown.yaml` – grouped-reference
  documentation site, published to
  <https://thecartercenter.github.io/erifunctions/>
- README version banner and CI status badges (R-CMD-check, pkgdown)
- Cleared the pre-existing `R CMD check` warning and notes (non-ASCII
  source, [`utils::tail`](https://rdrr.io/r/utils/head.html) import,
  `CONTRIBUTING.md` in `.Rbuildignore`); bumped CI actions to
  `checkout@v5`
- `main` branch protection requiring the R-CMD-check and pkgdown gates

## erifunctions 0.8.0

### Phase 7 – SharePoint integration and multi-program expansion

#### New functions

**SharePoint** (`R/sharepoint.R`) -
[`eri_sharepoint_connect()`](https://thecartercenter.github.io/erifunctions/reference/eri_sharepoint_connect.md)
– interactive browser auth via `Microsoft365R`; token cached by
`AzureAuth` -
[`eri_sharepoint_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_sharepoint_list.md)
– tibble of files/folders at a document library path (`name`, `size`,
`modified`, `is_folder`, `path`) -
[`eri_sharepoint_read()`](https://thecartercenter.github.io/erifunctions/reference/eri_sharepoint_read.md)
– download and read a SharePoint file by extension (xlsx/xls, csv,
parquet, rds; returns temp path for unknown types) -
[`eri_sharepoint_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_sharepoint_upload.md)
– upload a local file to SharePoint; auto-creates destination folder;
`overwrite = FALSE` guard; returns item URL invisibly

**Onboarding** (`R/onboarding.R`) -
[`eri_onboard_disease()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_disease.md)
– generate MDA and/or prevalence skeleton YAML schemas for a new disease
program

#### New bundled schemas (`inst/schemas/`)

- `ug_rb_mda.yaml` / `ug_rb_prevalence.yaml` – Uganda river blindness
  (APOC community-directed treatment; nodule palpation / skin snip)
- `schisto_mda.yaml` / `schisto_prevalence.yaml` – Schistosomiasis
  (praziquantel MDA; Kato-Katz egg count by species)
- `sth_mda.yaml` / `sth_prevalence.yaml` – STH (albendazole/mebendazole
  MDA; Kato-Katz species breakdown)

#### New vignettes

- `vignettes/sharepoint-workflow.Rmd` – full connect/list/read/upload
  cycle with combined pull-DQ-report-push workflow
- `vignettes/adding-a-program.Rmd` – step-by-step guide: scaffold, edit,
  validate, test, PR checklist, epi functions pattern

------------------------------------------------------------------------

## erifunctions 0.7.0

### Phase 6 – Reporting and documentation

#### New functions

**Reporting core** (`R/reports.R`) -
[`eri_brand_colors()`](https://thecartercenter.github.io/erifunctions/reference/eri_brand_colors.md)
– named vector of Carter Center brand colours (navy, blue, orange, gold,
green, light_blue, gray) -
[`eri_brand_ggplot_theme()`](https://thecartercenter.github.io/erifunctions/reference/eri_brand_ggplot_theme.md)
– Carter Center ggplot2 theme built on
[`theme_bw()`](https://ggplot2.tidyverse.org/reference/ggtheme.html);
applies brand fonts, colours, and strip formatting -
[`eri_table()`](https://thecartercenter.github.io/erifunctions/reference/eri_table.md)
– branded `flextable` with navy header, alternating row shading, Calibri
font, optional title and footnote; renders in Excel, HTML, and
PowerPoint

**Excel reports** (`R/reports_excel.R`) -
[`eri_wb_create()`](https://thecartercenter.github.io/erifunctions/reference/eri_wb_create.md)
– create a blank `openxlsx2` workbook with Carter Center metadata -
[`eri_wb_add_sheet()`](https://thecartercenter.github.io/erifunctions/reference/eri_wb_add_sheet.md)
– add a styled data sheet (navy header, alternating shading, frozen
first row, optional title) -
[`eri_wb_save()`](https://thecartercenter.github.io/erifunctions/reference/eri_wb_save.md)
– save a workbook to disk, auto-creating parent directories -
[`eri_report_excel()`](https://thecartercenter.github.io/erifunctions/reference/eri_report_excel.md)
– convenience wrapper: create → add multiple sheets → save in one call

**HTML reports** (`R/reports_html.R`) -
[`eri_report_html()`](https://thecartercenter.github.io/erifunctions/reference/eri_report_html.md)
– render a self-contained HTML report from a structured section list via
Quarto -
[`eri_report_qmd_template()`](https://thecartercenter.github.io/erifunctions/reference/eri_report_qmd_template.md)
– copy the bundled Quarto template to a local path for customisation -
Internal: `.eri_serialise_sections()` – converts section tables to HTML
fragments and figures to base64 PNGs

**PowerPoint reports** (`R/reports_pptx.R`) -
[`eri_pptx_create()`](https://thecartercenter.github.io/erifunctions/reference/eri_pptx_create.md)
– load the bundled Carter Center `.pptx` template (or a custom template)
as an `officer` object -
[`eri_pptx_add_title()`](https://thecartercenter.github.io/erifunctions/reference/eri_pptx_add_title.md)
– add a title slide with optional subtitle -
[`eri_pptx_add_section()`](https://thecartercenter.github.io/erifunctions/reference/eri_pptx_add_section.md)
– add a section divider slide -
[`eri_pptx_add_table()`](https://thecartercenter.github.io/erifunctions/reference/eri_pptx_add_table.md)
– add a
[`eri_table()`](https://thecartercenter.github.io/erifunctions/reference/eri_table.md)
flextable on a new slide -
[`eri_pptx_add_plot()`](https://thecartercenter.github.io/erifunctions/reference/eri_pptx_add_plot.md)
– add a ggplot figure (saved as PNG) on a new slide -
[`eri_pptx_save()`](https://thecartercenter.github.io/erifunctions/reference/eri_pptx_save.md)
– write the presentation to disk, auto-creating parent directories

#### New templates

- `inst/templates/eri_template.pptx` – default Carter Center PowerPoint
  template
- `inst/templates/eri_report.qmd` – Quarto self-contained HTML report
  template
- `inst/templates/eri_report.css` – Carter Center HTML report stylesheet

#### New vignettes

- `vignettes/dq-pipeline.Rmd` – DQ pipeline walkthrough: schema anatomy,
  [`run_dq_checks()`](https://thecartercenter.github.io/erifunctions/reference/run_dq_checks.md),
  anomaly detection, custom checks, and export
- `vignettes/spatial-workflow.Rmd` – loading and uploading admin
  boundaries, spatial joins, bbox expansion, choropleth maps
- `vignettes/epi-analytics.Rmd` – incidence rates, epiweek utilities, LF
  pooled prevalence, oncho status maps, branded tables
- `vignettes/research-workflow.Rmd` – project init, session management,
  lab notebook, snapshots, and full session walkthrough

## erifunctions 0.6.0

### Phase 5 — Spatial, epi analytics, and disease-specific functions

#### New functions

**Spatial data management** (`R/spatial.R`) -
[`eri_spatial_load()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_load.md)
— read an admin boundary RDS from Azure
(`data/spatial/{country}/adm{level}.rds`) -
[`eri_spatial_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_upload.md)
— validate (CRS, required name column, no empty geometries) and push a
local shapefile to Azure -
[`eri_bbox_expand()`](https://thecartercenter.github.io/erifunctions/reference/eri_bbox_expand.md)
— expand a bounding box by metres in each direction (port of
`sirfunctions::f.expand.bbox()`) -
[`eri_spatial_join()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_join.md)
— point-in-polygon join; drops rows with NA coordinates with a warning -
[`eri_landscan_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_landscan_upload.md)
— upload a LandScan raster to Azure; validates year and exact filename
convention -
[`eri_landscan_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_landscan_list.md)
— list available LandScan years from Azure; returns a tibble sorted
descending -
[`eri_spatial_pop()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_pop.md)
— extract population totals for a shapefile from LandScan via
`exactextractr`; auto-selects latest year if none given

**Visual style system** (`R/style.R`) -
[`eri_color_scheme()`](https://thecartercenter.github.io/erifunctions/reference/eri_color_scheme.md)
— return a named colour vector for `malaria.incidence`, `lf.status`,
`oncho.status`, `activities`, or `dq.flag` -
[`eri_plot_theme()`](https://thecartercenter.github.io/erifunctions/reference/eri_plot_theme.md)
— return a ggplot2 theme preset for `map`, `epicurve`, or `map.inset`

**Standard maps** (`R/maps.R`) -
[`eri_map_choropleth()`](https://thecartercenter.github.io/erifunctions/reference/eri_map_choropleth.md)
— fill choropleth with optional scale bar and north arrow -
[`eri_map_incidence()`](https://thecartercenter.github.io/erifunctions/reference/eri_map_incidence.md)
— malaria incidence rate map with automatic `0 / <1 / 1-10 / >=10`
binning -
[`eri_map_points()`](https://thecartercenter.github.io/erifunctions/reference/eri_map_points.md)
— overlay point data on a shapefile base map -
[`eri_map_inset()`](https://thecartercenter.github.io/erifunctions/reference/eri_map_inset.md)
— compose a main map with a country-context inset via `cowplot`

**Epi core analytics** (`R/epi.R`) -
[`eri_incidence_rate()`](https://thecartercenter.github.io/erifunctions/reference/eri_incidence_rate.md)
— vectorised cases / population × multiplier; returns `NA` for
zero/missing populations -
[`eri_epiweek_date()`](https://thecartercenter.github.io/erifunctions/reference/eri_epiweek_date.md)
— convert year + epiweek to a `Date`; supports CDC Sunday-start and ISO
Monday-start -
[`eri_study_week()`](https://thecartercenter.github.io/erifunctions/reference/eri_study_week.md)
— integer study week relative to an index date -
[`eri_epidemic_curve()`](https://thecartercenter.github.io/erifunctions/reference/eri_epidemic_curve.md)
— ggplot2 epidemic curve by day/week/month/year with optional grouping
and faceting -
[`eri_case_summary()`](https://thecartercenter.github.io/erifunctions/reference/eri_case_summary.md)
— grouped case counts from line-list or aggregate data with optional
date filtering

**LF programme functions** (`R/epi_lf.R`) -
[`eri_lf_pooled_prev()`](https://thecartercenter.github.io/erifunctions/reference/eri_lf_pooled_prev.md)
— pooled prevalence from pool-screening data:
`1 - ((1 - npos/npool)^(1/pool_size))` -
[`eri_lf_program_levels()`](https://thecartercenter.github.io/erifunctions/reference/eri_lf_program_levels.md)
— ordered 5-level WHO/GPELF programme status vector -
[`eri_lf_tas_summary()`](https://thecartercenter.github.io/erifunctions/reference/eri_lf_tas_summary.md)
— group-level TAS positivity table (n and %) from individual result
data -
[`eri_lf_status_map()`](https://thecartercenter.github.io/erifunctions/reference/eri_lf_status_map.md)
— choropleth coloured by LF programme status

**OEPA oncho functions** (`R/epi_oncho.R`) -
[`eri_oncho_program_levels()`](https://thecartercenter.github.io/erifunctions/reference/eri_oncho_program_levels.md)
— ordered 5-level OEPA programme status vector -
[`eri_oncho_status_map()`](https://thecartercenter.github.io/erifunctions/reference/eri_oncho_status_map.md)
— choropleth coloured by OEPA oncho programme status

#### New DQ schemas (`inst/schemas/`)

**LF (Hispaniola)** - `dr_lf_tas.yaml`, `ht_lf_tas.yaml` — individual
antigen test results; `discordant_fts_rdt` derived flag; consistency
check for FTS-Neg/RDT-Pos discordance requiring clinical review -
`dr_lf_mda.yaml`, `ht_lf_mda.yaml` — MDA coverage per EU per round;
`implied_coverage` derived; overcoverage consistency check

**Malaria case (Hispaniola)** - `dr_malaria_case.yaml` — DR individual
case record; `imported_flag` derived from non-DR province values
(Extranjero, Africa, Haiti, Venezuela, Otros) - `ht_malaria_case.yaml` —
Haiti aggregated commune-level; `admin_match` block validates department
(adm1) and commune (adm2) names against spatial boundaries

**OEPA oncho** - `oepa_oncho_mda.yaml` — MDA coverage per focus per
round; `overcoverage_flag` derived (treated \> 1.3× target); consistency
check for implausible overcoverage - `oepa_oncho_prevalence.yaml` —
prevalence survey (one row per person); lat/lon range checks for OEPA
region

#### Other changes

- [`add_anomaly_spatial()`](https://thecartercenter.github.io/erifunctions/reference/add_anomaly_spatial.md)
  extended to support `admin_match` schema blocks — validates column
  values against canonical admin names loaded from Azure via
  [`eri_spatial_load()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_load.md)
- `ggspatial` and `sf` added to `Imports`; `cowplot`, `exactextractr`,
  `ggnewscale` added to `Suggests`

## erifunctions 0.5.0

### Phase 4 – Research infrastructure

#### New functions

**Artifact registry** (`R/artifacts.R`) -
[`eri_artifact_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_artifact_upload.md)
– upload a non-standard reference file to `artifacts/{type}/{name}/` in
Azure and register it in `artifacts/_registry.yaml` -
[`eri_artifact_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_artifact_list.md)
– return a tibble of registered artifacts, filtered by type; excludes
archived entries by default -
[`eri_artifact_pull()`](https://thecartercenter.github.io/erifunctions/reference/eri_artifact_pull.md)
– download an artifact to a local destination; auto-records usage in
`research.yaml` if present -
[`eri_artifact_archive()`](https://thecartercenter.github.io/erifunctions/reference/eri_artifact_archive.md)
– soft-delete (sets `archived: true`; file preserved in Azure)

**Research project scaffolding** (`R/research.R`) -
[`eri_research_init()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_init.md)
– scaffold local dirs (`data/`, `figs/`, `outputs/`), write
`research.yaml` manifest, create Azure project directory -
[`eri_research_resume()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_resume.md)
– re-read `research.yaml` and print session summary (last pull, last
log, snapshot count); call at the top of each work session -
[`eri_research_log()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_log.md)
– append a timestamped free-text entry to the `research.yaml` log (lab
notebook) -
[`eri_research_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_list.md)
– list all research projects under `research/` in Azure -
[`eri_research_pull()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_pull.md)
– pull canonical processed data or any Azure path into the local project
with provenance tracking -
[`eri_research_upload_figure()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_upload_figure.md)
– upload a figure to `research/{project}/outputs/figs/` and record in
manifest -
[`eri_research_upload_output()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_upload_output.md)
– serialize an R object via `qs2` and upload to
`research/{project}/outputs/` -
[`eri_research_snapshot()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_snapshot.md)
– freeze the full `data/` directory to a timestamped Azure snapshot with
a `_manifest.yaml`

**Template management** (`R/templates.R`) -
[`eri_template_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_template_list.md)
– list available templates (bundled + Azure-hosted); falls back to
bundled-only on Azure error -
[`eri_template_pull()`](https://thecartercenter.github.io/erifunctions/reference/eri_template_pull.md)
– copy a named template (bundled or Azure) to a local destination -
[`eri_template_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_template_upload.md)
– upload a `.qmd` or `.R` template to Azure and register it for team
sharing

**Research Quarto template** -
`inst/templates/eri_research_workflow.qmd` – epidemiologist research
workflow template; pull with
`eri_template_pull("eri_research_workflow")`

**Smoke tests** - `tests/testthat/test-smoke.R` – live integration test
suite (skipped in CI); covers data analyst and epidemiologist workflows
end-to-end against real Azure and ODK infrastructure; enable with
`Sys.setenv(ERI_SMOKE_TESTS = "true")`

#### Other changes

- Fixed non-ASCII characters (`--` replacing em dashes) in
  `R/research.R`
- [`eri_research_snapshot()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_snapshot.md)
  now validates local `data/` directory before attempting Azure
  connection

## erifunctions 0.4.0

### Phase 3 — ODK integration, data catalog, and onboarding

#### New functions

**ODK form registry** -
[`eri_odk_register()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_register.md)
— register an ODK form in the shared Azure registry
(`odk/registry.yaml`) -
[`eri_odk_deregister()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_deregister.md)
— soft-delete a registered form (preserves sync history) -
[`eri_odk_list_registered()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_list_registered.md)
— list all active forms as a tibble

**ODK sync** -
[`eri_odk_sync()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_sync.md)
— download new submissions for a registered form and write to Azure as
parquet

**Survey health** -
[`eri_survey_status()`](https://thecartercenter.github.io/erifunctions/reference/eri_survey_status.md)
— fetch live submission counts and recency for one form, all forms in a
project, or all projects; S3 class with cli-based print method

**Bulk user management** -
[`eri_odk_bulk_users()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_bulk_users.md)
— read a CSV of assign/remove/create actions, run pre-flight validation
(collects all errors before touching the API), then execute;
`dry_run = TRUE` previews without mutating

**Data catalog** -
[`eri_catalog_register()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_register.md)
— upsert a processed-layer file entry into
`_catalog/data_catalog.yaml` -
[`eri_catalog_query()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_query.md)
— filter catalog entries by country, disease, data_type, layer, or
period -
[`eri_catalog_verify()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_verify.md)
— check each entry exists in Azure; updates `last_verified_at` -
[`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
now automatically registers each promoted file in the catalog

**Onboarding** -
[`eri_onboard_country()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_country.md)
— write a surveillance DQ schema YAML template to your working directory
and create the three-layer Azure blob directories for a new
country/disease -
[`eri_onboard_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_cmr.md)
— write a CMR schema YAML template locally; optionally create CMR Azure
dirs -
[`eri_schema_validate()`](https://thecartercenter.github.io/erifunctions/reference/eri_schema_validate.md)
— validate a local YAML schema file; returns a tidy tibble of structural
issues

**Analyst workflow** - `inst/templates/eri_daily_workflow.qmd` — Quarto
template covering the full analyst daily loop (connections, survey
health, sync, review, approve); copy to your project with
`file.copy(system.file("templates/eri_daily_workflow.qmd", package = "erifunctions"), ".")`

#### Other changes

- [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
  wrapped with catalog registration (fail-silent so a catalog write
  never blocks an approval)
- ODK connection functions refactored to package standards (`cli`,
  `@export`, roxygen docs)

## erifunctions 0.3.0

### Phase 2 — CMR pipeline + DQ anomaly suite

#### New functions

- [`add_anomaly_pct_change()`](https://thecartercenter.github.io/erifunctions/reference/add_anomaly_pct_change.md),
  [`add_anomaly_gaps()`](https://thecartercenter.github.io/erifunctions/reference/add_anomaly_gaps.md),
  [`add_anomaly_consistency()`](https://thecartercenter.github.io/erifunctions/reference/add_anomaly_consistency.md),
  [`add_anomaly_spatial()`](https://thecartercenter.github.io/erifunctions/reference/add_anomaly_spatial.md)
  — full anomaly detection suite
- [`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md)
  — dual-write surveillance ingestion with DQ checks
- [`eri_ingest_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest_cmr.md),
  [`load_cmr_schema()`](https://thecartercenter.github.io/erifunctions/reference/load_cmr_schema.md),
  [`eri_stage_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_stage_cmr.md)
  — CMR monthly report pipeline
- CMR schemas for 7 countries: `eth`, `nga`, `sdn`, `ssd`, `uga`
  (English); `mad`, `tcd` (French) with slug alias support

#### Other changes

- Added `"rb-expansion"` to the pipeline registry
- Added GitHub Actions CI workflow (ubuntu + windows, R release)
- Added `URL` and `BugReports` fields to DESCRIPTION

## erifunctions 0.2.0

### Phase 1 — Azure I/O and pipeline helpers

#### New functions

- [`eri_data_path()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_path.md),
  [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md),
  [`eri_trigger()`](https://thecartercenter.github.io/erifunctions/reference/eri_trigger.md),
  [`eri_stage()`](https://thecartercenter.github.io/erifunctions/reference/eri_stage.md)
- Session and operation logging to Azure `data/logs/_access/`
