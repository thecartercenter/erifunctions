# ADR-0030 — Recorded sampling draws

- **Status:** Accepted
- **Date:** 2026-12-22
- **Issue:** #424 (ADR-0029 item r)

## Context

ADR-0029 gave erifunctions the job of making survey samples reproducible and left the record format
to its own ADR. The Miragoâne post-validation surveillance survey is why it matters. Its sampling
frame and draw scripts lived in an untracked folder and were lost. Its inclusion probabilities then
had to be rebuilt from the delivered sample: the frame was rebuilt from OpenStreetMap, the
eligibility rules were recovered, and the redraws done in the field were reconstructed. A draw is a
design decision with consequences for every estimate the survey makes. It has to survive the laptop
it was made on.

The next survey to draw a sample, the Dominican Republic Southwest PVS/TAS, has not settled its
cluster design yet. So the functions take the design as arguments (frame in, design parameters in,
seeded, recorded draw out) and are not built around one design.

## Decision

1. **A draw is made through erifunctions and recorded when it is made.**
   - `eri_draw_srs()` draws a simple random sample, stratified if asked.
   - `eri_draw_clusters()` draws clusters with equal probability or probability proportional to
     size, optionally followed by a simple random sample of units in each drawn cluster.
   - Both save the draw to the research project before returning it. `dry_run = TRUE` draws without
     saving, to try a design.
2. **The record is a folder of open files** (Nishant's choice, 2026-12-22, over a single R object).
   It lives at `sampling/<label>/` in the project and at `research/<project>/sampling/<label>/` on
   Azure:
   - `frame.parquet` (or `frame.gpkg` for a spatial frame): the whole frame as it was, with
     `.eligible` and `.excluded` columns.
   - `units.parquet` (or `.gpkg`): the drawn units with `incl_prob` and, for cluster designs,
     `incl_prob_cluster` and `incl_prob_within`.
   - `draw.yaml` records:
     - the seed and RNG kinds, the method and design (sample sizes by stratum, size measure, units
       per cluster);
     - the eligibility rule as text, with frame, eligible and excluded counts;
     - the earlier draws excluded, the frame source (for example the OpenStreetMap extract and its
       MD5);
     - MD5 hashes of the two tables, and the erifunctions, `sampling` and R versions.

   Anyone can read them without R. `research.yaml` lists each draw under `draws:`.
3. **A draw is never overwritten.** A label is used once per project, and a new draw takes a new
   label. The check covers the local project and Azure, so a draw recorded from another copy of
   the project is not replaced. The upload, the copy into the project and the `research.yaml`
   entry happen as one step: if any part fails, what was written is removed, so nothing is left
   half-recorded and the label can be tried again.
4. **Reproducible by construction.**
   - The draw runs under a fixed RNG (Mersenne-Twister, Inversion, Rejection) set from the seed,
     without disturbing the caller's random state.
   - Strata are processed in a locale-independent sorted order, and clusters and units in frame
     order.
   - The eligibility rule may use only the frame's columns, literal values and a short list of
     comparison, logical, arithmetic and string functions. It is checked at draw time by re-reading
     the saved text. Its parsed form is checked against that list before it is run, at draw time and
     at replay, because `draw.yaml` can be edited by anyone with write access to the project.
   - `eri_draw_replay()` re-evaluates the rule on the snapshot, draws again and checks that the same
     units come out with the same probabilities.
5. **Multi-phase designs** pass `exclude =` the labels of earlier draws. Their units are not eligible,
   and each phase records its own eligible frame. That is what a combined probability across phases
   needs. Computing combined probabilities is left to the analysis, because it depends on how the
   phases relate.
6. **Probabilities come from the `sampling` package** (Tillé; CRAN, maintained), a new import.
   - `srswor()` draws simple random samples.
   - `inclusionprobabilities()` with `UPsystematic()` draws PPS clusters. A cluster whose size would
     give it a probability of 1 or more is taken with certainty.
   - Systematic PPS follows the order in which clusters first appear in the frame, so sorting the
     frame geographically gives implicit stratification. Joint probabilities are not recorded.
7. **A building frame from OpenStreetMap.** `eri_osm_buildings()` reads the buildings of an extract
   (for example a Geofabrik `.osm.pbf`) through GDAL's OSM driver, with a packaged `osmconf.ini`
   that switches on `osm_version` and `osm_timestamp`. It keeps the buildings with a point on their
   surface inside a boundary from `eri_spatial_load()`. The extract's name, MD5 and newest edit time
   travel with the frame into `draw.yaml`.

## Consequences

- A survey's design can be re-derived from Azure alone. Losing a laptop no longer loses a sample.
- Field substitutions (a team visiting a neighbour when a drawn house is empty) are still outside the
  record. A survey that redraws records each redraw as a new phase with `exclude =`.
- `sampling` joins the hard dependencies. It is small (MASS, lpSolve) and only used here.
- The record format is fixed by this ADR. Changing it (another file type, a different RNG) is a new
  ADR, because old records must stay readable by `eri_draw_read()` and `eri_draw_replay()`.
