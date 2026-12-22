# erifunctions V2: Development Phases Roadmap

> **Status:** living document. This is the shared, version-controlled north star for V2.
> Update it as phases land or decisions change, and record any architectural decision as an
> ADR under [`docs/adr/`](adr/). See [`CLAUDE.md`](../CLAUDE.md) for the working conventions
> that keep development aligned with this roadmap, and [`vision.md`](vision.md) for the
> founding brief this plan derives from.
>
> **Where we are (2026-08-28):** Phases 0–2 complete. **Phase 3 has been redefined.** The data
> science consultancy that built and operated the legacy pipelines ended in August 2026. Rather
> than retiring those pipelines on an equivalence streak, erifunctions is **taking over the
> Power BI output contract** and then consolidating the rest of that pipeline in stages, on our
> own timetable. The streak-based cutover criteria are superseded by
> [ADR-0027](adr/0027-erifunctions-owns-bi-output-contract.md). Phase 4 (ODK live pilot + the
> "Mimic" dashboard) is unchanged and still pending a direction call.

## Context

`erifunctions` is the Carter Center ERI team's R package: the API through which Data
Analysts (DAs) and Epidemiologists (Epis) interact with TCC's Azure-centred data system
across countries (Haiti, DR, Uganda, OEPA) and diseases. V1 was built fast and organically
through **seven phases (v0.2.0 → v0.8.0)** and already ships most of the founding vision: the
3-layer data model + approval gate (`R/dal.R`), DQ engine (`R/dq.R`), CMR/surveillance
ingest, ODK lifecycle, data catalog, research scaffolding (`R/research.R`),
spatial/epi/reporting, SharePoint/Teams, and onboarding.

So **V2 is not a greenfield refactor.** It is: (1) resolve the architecture decisions V1
deferred, (2) harden V1 for real non-developer users, (3) fill the functional gaps the
vision implies, and (4) keep design intent under version control so it survives across
sessions and teammates.

**All three pilots (`dr_irs`, CMR/surveillance, and ODK) are first-class V2 work.**
`dr_irs` leads simply because its data is already available; the real CMR and ODK uploads
are ~a week out. Critically, the CMR/surveillance and ODK phases are **not blocked on those
uploads**: they can be developed against the data already in Azure (`staged/`, `raw/`) as a
**simulation harness**, with real-data validation following when the uploads land. Caveat:
much of the staged Excel is *already clean*, so to exercise the DQ and cleaning-rule paths
the harness must **synthesize realistic anomalies** into a copy of that clean data rather
than assume dirty input.

```mermaid
flowchart TD
    P0["Phase 0: Governance scaffolding<br/>roadmap.md, ADRs, CLAUDE.md, pkgdown"]
    P1["Phase 1: dr_irs vertical slice<br/>Epi research workflow end-to-end"]
    P2["Phase 2: Architecture hardening<br/>concurrency, identity, query layer"]
    P3["Phase 3: own the Power BI output contract<br/>then consolidate the contractor pipeline"]
    P4["Phase 4: ODK live pilot (Uganda)<br/>cleaning rules, edit tracking, dashboard"]
    P5["Phase 5: DA breadth helpers<br/>ad-hoc, log triage, new-dataset onboarding"]
    P0 --> P1 --> P2 --> P3 --> P4 --> P5
    P2 -. "needed before multi-user<br/>surveillance pilots" .-> P3
```

The ordering puts the chosen first pilot (`dr_irs`, single-analyst, low-stakes, exercises
the most novel research machinery) ahead of the multi-user surveillance pilots, and inserts
architecture hardening (concurrency/identity) *before* concurrent surveillance approval
becomes load-bearing.

---

## Architecture decisions

Each decision below is captured as a standalone ADR. They are the substance of the founding
brief's "Some Questions" section (see [`vision.md`](vision.md)).

| ADR | Decision | Resolves |
|-----|----------|----------|
| [0001](adr/0001-single-package-with-pkgdown.md) | Stay a single package; solve discoverability with pkgdown grouped reference + role vignettes | "Split into eriauth/eriresearch/…?" |
| [0002](adr/0002-concurrency-safe-metadata.md) | Make catalog/registry writes concurrency-safe (ETag/optimistic) and rebuildable | "Do we need a formal database?" |
| [0003](adr/0003-token-derived-identity.md) | Derive approver identity from the auth token, not a self-declared env var | Approval-gate integrity |
| [0004](adr/0004-duckdb-query-layer.md) | Keep blob as system-of-record; add a serverless DuckDB query layer | "Better use of Azure storage?" |
| [0005](adr/0005-pull-then-process.md) | Confirm pull-then-process; provenance via the pull entry points | "Pull-then-process vs push?" |
| [0006](adr/0006-research-projects-as-repos.md) | Research projects are separate repos generated from a template, depending on erifunctions | "How to organise Epi analysis code?" |
| [0007](adr/0007-research-aware-spatial-sourcing.md) | Research-aware spatial sourcing: a `cache` flag on `eri_spatial_load()` delegating to `eri_research_pull()` | Reproducible spatial inputs (Phase 1) |
| [0008](adr/0008-baked-azure-auth-defaults.md) | Bake non-secret auth constants into the package; default to interactive AAD auth | Zero-config login (Phase 2 precondition, brought forward) |
| [0009](adr/0009-research-data-lifecycle.md) | Azure is the source, the research project the versioned working copy; pulls archive + dedup, canonical writes gated | Reproducible research inputs (Phase 1) |
| [0010](adr/0010-odk-repeat-group-tables.md) | ODK repeat groups land as a relational set of tables (one Parquet per export table), approved together | ODK repeat-form fidelity (Phase 4) |
| [0012](adr/0012-source-measure-data-model.md) | Address data by 5 axes splitting data_source (channel) from data_type (measure); general ingest core + legacy adapters | Coherent data-addressing model (#175); supersedes ADR-0011 |
| [0013](adr/0013-odk-submission-backfill.md) | Write records *into* ODK Central (submission backfill): deterministic instanceID idempotency, columns map by field name, repeats reuse ADR-0010 | `eri_odk_upload()` (Phase 4, #211) |
| [0014](adr/0014-feedback-ticket-log.md) | In-package feedback / ticket log in the `data/` blob (capture now via `eri_feedback()`, reusing ADR-0002/0003); triage is a later feature | Tight adoption feedback loop (#237) |
| [0015](adr/0015-hsp-mal-cutover-criteria.md) | ~~hsp-mal cutover gate: N=3 consecutive equivalent periods~~ **Superseded by ADR-0027** | Objective Phase-3 cutover criteria (#245) |
| [0016](adr/0016-metadata-conditional-writes-blob-endpoint.md) | Conditional metadata writes (ETag optimistic concurrency) go through the blob endpoint, not the Data Lake Gen2 endpoint | ADR-0002 concurrency implementation detail |
| [0017](adr/0017-cmr-staged-file-supersession.md) | Superseding staged CMR files: opt-in delete, anchored match; detect-and-report by default | CMR re-run hygiene (DQ workflow redesign, phase 2) |
| [0018](adr/0018-dq-schema-local-overrides.md) | DQ schema local overrides: three-tier resolution (local → Azure → bundled), hash-based expiry, never-silent envelope markers | DQ schema override lifecycle (DQ workflow redesign, phase 3) |
| [0019](adr/0019-odk-zero-row-parent-clears-raw-set.md) | A zero-row ODK parent clears the whole raw set by default (`overwrite = TRUE`); amends ADR-0010 point 4 | Delete-and-resync workflow correctness (#303) |
| [0020](adr/0020-canonical-country-disease-codes.md) | Canonical, normalized (lowercase + trim) `country`/`disease`, validated against a registry; amends ADR-0012 point 5 | Prevent case-drift path duplication (#303/#306) |
| [0021](adr/0021-mirror-filename-period-leading.md) | Legacy `projects`-blob mirror filename leads with period (`{period}_{country}_{timestamp}`), matching the real convention — superseded by ADR-0025 | CMR pilot-session filename mismatch |
| [0022](adr/0022-cmr-duplicate-field-code-blocks-workbook.md) | A duplicate CMR field code blocks the whole workbook, not just its sheet; reverses the v0.9.8 per-sheet-tolerant behavior | CMR pilot-session template-defect handling |
| [0023](adr/0023-cmr-ingest-stamps-sheet-name.md) | `eri_ingest_cmr()` stamps the real sheet name onto every row, so a combined schema (e.g. training) can discriminate its sources | `training_type` discriminator for rolled-up measures |
| [0024](adr/0024-cross-sheet-dq-at-staged-layer.md) | Cross-sheet DQ checks (`cross_consistency:`) declared on the CMR routing schema, evaluated at staged-layer DQ time, workbook-level findings | Cross-sheet DQ checks (DQ workflow redesign follow-on) |
| [0025](adr/0025-mirror-filename-upload-date-3letter-code.md) | Legacy mirror filename corrected to `{period}_{upload_date}_{3-letter country code}`, matching the legacy pipeline owner's actual parsing convention | `eri_feedback` #8 (Zack's pipeline couldn't find the most recent file) |
| [0026](adr/0026-wire-consistency-block-into-cmr-dq-report.md) | `eri_cmr_dq_report()` now chains `add_anomaly_consistency()`, so every schema's `consistency:` block actually runs (was silently inert since the feature shipped); a rule that cannot run is now recorded and reported, not mistaken for a pass (#374 addendum) | Training-tabs consistency check surfaced the gap (issue #334) |
| [0027](adr/0027-erifunctions-owns-bi-output-contract.md) | erifunctions produces the Power BI inputs directly; the contractor pipeline consolidates in stages, adapters retire at cutover rather than on a streak | The consultancy ended; the streak had no operator (#344) |
| [0028](adr/0028-explicit-auth-outranks-ambient-service-principal.md) | A supplied `auth` or `creds_yaml_path` outranks ambient service principal credentials; the connection announces its identity, and governed actions warn when ADR-0003's verified-identity guarantee has lapsed to the self-declared fallback | Maintainer silently authenticated as the service principal (issue #357) |
| [0029](adr/0029-lf-survey-pipeline.md) | **Proposed.** erifunctions owns the generic LF survey pipeline and a standard survey report kit: WHO TAS/EMS decision rules, design-based bounds, recorded sampling draws, render/lint/docx-check | Two LF surveys (EMS, PVS) each carried their own copy of the same pipeline and report scaffolding (#367) |
| [0030](adr/0030-recorded-sampling-draws.md) | A sampling draw is made through erifunctions and saved when it is made: frame snapshot, drawn units with inclusion probabilities and `draw.yaml` (seed, RNG, design, eligibility rule, hashes, versions), never overwritten, replayable with `eri_draw_replay()` | The Miragoâne PVS frame and draw scripts were lost and its probabilities had to be rebuilt (#424) |

---

## Phase 0: Governance & shared memory scaffolding  *(landed)*

Moves design intent out of the gitignored `sandbox/` and into the repo so teammates and
fresh sessions inherit it.

- **`docs/roadmap.md`**: this document.
- **`docs/adr/`**: the six ADRs above plus a README explaining the format.
- **`CLAUDE.md`** (repo root), concise project memory: purpose, the 3-layer model +
  approval gate, naming conventions, where ADRs/roadmap live, the "global vs local solution"
  guardrail, and the pre-PR check routine.
- **`_pkgdown.yml`**: grouped function reference (ADR-0001) + articles from existing vignettes.
- **`.github/workflows/pkgdown.yaml`**: build/deploy the documentation site.
- README version banner fix + roadmap link.

**Verification:** `R CMD check` clean; `pkgdown::build_site()` renders with the grouped
reference; ADRs and roadmap render; links resolve. (Built in CI; this repo's dev container
has no local R.)

---

## Phase 1: `dr_irs` vertical slice (Epi research, end-to-end)  *(first pilot)*

Drive the real DR IRS interrupted-time-series study end-to-end with the package. **The
package's role here is to *source data reproducibly* and *maintain study-data discipline*,
not to do the analysis.** Epidemiologists run the ITS themselves (matching, windowing,
modelling, counterfactuals) in the research repo (ADR-0006); the package removes the friction
around getting data in, keeping it reproducible, and producing standard figures. The
scaffolding already fits, `eri_research_init("dr_irs_2024", "dr", "malaria", …)` is the
documented example.

**Required input:** `dr_irs.R` and the structure of its IRS / incidence / spatial inputs
(local, gitignored).

1. **Source the data with provenance.** IRS is not routinely reported, so digitized IRS data
   enters via `eri_artifact_upload()` → `eri_artifact_pull()`; malaria incidence comes from
   the surveillance `processed/` layer via `eri_research_pull()`; spatial (admin boundaries,
   LandScan) is sourced from the Azure `spatial/` blob via `eri_spatial_load()` /
   `eri_spatial_pop()`. **Gap:** spatial reads from Azure without caching. Cache every input
   into the project and record it in `research.yaml` for reproducibility. Exercise the
   surveillance pipeline (`eri_ingest` → `eri_stage` → `eri_approve`) by updating incidence
   with a newer country dataset, then re-pulling.
2. **Reconcile inputs for sourcing** (not analysis): a thin, opt-in geocoding/admin-unit
   reconciliation helper mapping free-text localities to canonical admin units
   (`eri_spatial_join`). The ITS matching/windowing/modelling stays in the research repo.
3. **Version-tag-linked-to-publication** (genuine gap): `eri_research_snapshot()` freezes
   `data/` but gives no named tag binding *data + code commit + outputs* to a publication.
   Add `eri_research_tag(label, …)` recording snapshot ref + analysis git SHA + output
   manifest, so an analysis is reproducible from a citation, including across data updates.
4. **Research-repo template** (ADR-0006): port `dr_irs` into a standalone repo from the new
   template as the reference example (this is where the ITS analysis lives).
5. **(Stretch) figures:** thin helpers on top of `eri_map_*` / `eri_brand_ggplot_theme()` for
   the recurring study figures.
6. **Epidemiologist documentation** *(done)*: a role-oriented, copy-paste **worked example** of the
   full research lifecycle on safe public data (`vignettes/epi-research-guide.Rmd`, using
   `mtcars`), superseding the older `research-workflow` vignette. This also seeds the **task-guide
   framework** (one guide per user role × task), tracked in [`guides.md`](guides.md), the live
   index of which guides exist and which are still missing.

**Verification:** a `test-smoke.R`-style live test (`ERI_SMOKE_TESTS=true`): init → pull IRS
artifact + incidence + spatial (cached, with provenance) → [analysis runs in the example
research repo] → upload outputs → `eri_research_tag()`; update incidence through the pipeline
and re-tag; re-pull the original tag on a clean checkout and reproduce its figure.

---

## Phase 2: Architecture hardening

Implements ADR-0002/0003/0004 before multi-user surveillance pilots make concurrency and
identity load-bearing.

> **Update (2026-06-16):** the *interactive-auth enablement* half of ADR-0003 landed early,
> zero-config browser auth via baked non-secret defaults ([ADR-0008](adr/0008-baked-azure-auth-defaults.md)),
> because epidemiologists couldn't use the package without it. Token-derived approver identity
> (`.eri_token_identity()`, below) remains the Phase 2 work.
- ~~Concurrency-safe + rebuildable catalog/registries (`R/catalog.R`, `R/odk_registry.R`,
  `R/artifacts.R`); add `eri_catalog_rebuild()`.~~ **Shipped**: catalog/registry/artifact writes go
  through `.eri_yaml_update()` (read-with-ETag, conditional `If-Match`/`If-None-Match` write, re-read +
  retry on 412); `eri_catalog_rebuild()` reconstructs the catalog from the processed-layer parquet
  listing (ADR-0002). **Closes Phase 2.**
- ~~`.eri_token_identity()`; `eri_approve()` uses verified identity.~~ **Shipped**: governed actions
  (approve `approved_by`, catalog `registered_by`, op-logs) record the verified Azure AD token identity;
  `ERI_ANALYST_ID` is the service-principal fallback (ADR-0003).
- ~~`eri_query()` DuckDB-over-parquet read layer.~~ **Shipped**: catalog-driven roll-ups + explicit-table
  joins over processed parquet via an in-process DuckDB session (`duckdb`/`DBI` as Suggests). Brought
  forward to close the DA ad-hoc-request task ahead of the rest of Phase 2 (concurrency-safe metadata
  and token identity), which has since shipped.

**Verification:** concurrent-writer unit test shows no lost updates; a spoofed
`ERI_ANALYST_ID` no longer changes `approved_by`; `eri_query()` SQL across two processed
datasets returns a correct join.

---

## Phase 3: take over the Power BI output contract; consolidate the contractor pipeline

erifunctions becomes the producer of the outputs the dashboards read, then absorbs the rest of
the contractor pipeline in stages.

*Orientation for readers new to this phase:* **RBLF** is the river blindness / lymphatic filariasis
country-expansion programme, whose monthly country submissions one contractor pipeline processes;
**Hispaniola malaria** is the other. **`{blob_prefix}`** is a pipeline's per-environment folder root
inside the `projects` container. The **raw drop** is the blob folder where filled country templates
land. The **portal** is the Entra-gated Azure Static Web App that serves the data-quality reports.

> **Status (2026-08-28): REDEFINED.** The tooling listed below shipped and works. The *plan* it
> served did not survive contact with the handover, and has been replaced.

### Why this changed

The original phase aimed to make `data/` authoritative and retire the contractor pipeline "on
evidence" — an equivalence streak comparing our output against theirs, then adapter retirement
([ADR-0015](adr/0015-hsp-mal-cutover-criteria.md), now superseded by
[ADR-0027](adr/0027-erifunctions-owns-bi-output-contract.md)).
Ingesting the August 2026 consultancy close-out established three things that undo that plan:

1. **The reference side of the comparison had no operator.** ADR-0015's gate compares our
   `data/staged` output against `projects/…/intermediate/` — the **output of the contractor
   pipeline**. Earning the streak therefore requires running that pipeline every period for at
   least three periods. Nobody was assigned to, and assigning someone would extend the legacy
   system's life by months to earn evidence for retiring it. This is a staffing and cost
   judgement, not a structural impossibility: the gate *could* be satisfied if we chose to staff
   it. We are choosing not to. (The binding to `intermediate/` comes from ADR-0015's policy, not
   from `eri_compare()`, which also accepts a plain data frame and remains useful for one-off
   reconciliation.)
2. **There is no continuity risk for the gate to protect against.** The repositories are
   org-owned and already administered by the ERI team, and the pipelines are `workflow_dispatch`
   Actions. We can run everything the contractor ran. The gate was designed to de-risk losing a
   system we are not losing.
3. **The real constraint is narrower than a pipeline.** The DAs are ready to work entirely in
   erifunctions, but the outputs must keep landing where Power BI reads them. That is a contract
   of a few files, not a system.

`projects/` is therefore **not** legacy space we are migrating off. It is a live system of record
that erifunctions will write to deliberately.

**On dev/prod storage.** This roadmap has no dev-versus-prod storage-account concept, and
`eridev` is a compiled-in constant (`R/dal.R:17`). The contractor's own plan named a second,
currently **empty and never-credentialed** account, `eriprod`, as the candidate target for a prod
cutover, alongside the alternative of using the bare (non-`-dev`) prefix on `eridev`. Both
contractor pipelines presently read and write the dev prefixes, and their reporting publishes from
the dev data area. We are inheriting that state, not resolving it: no prod cutover is planned in
these stages, and taking one on would mean flipping storage on both pipeline repos together.
Recording it here so a successor can tell "deliberately deferred" from "never considered".

### The contract

For RBLF it is exactly three files, in the `projects` container:

```
{blob_prefix}/BI_inputs/all_treatment.parquet    # discriminator column: disease
{blob_prefix}/BI_inputs/all_training.parquet     # discriminator column: type
{blob_prefix}/BI_inputs/all_dmdi.parquet
```

`eri_ingest(mirror_pipeline=)` already writes the `intermediate/` layer immediately upstream of
those, so the gap is one consolidation step. The Hispaniola malaria contract is a different shape
— a CSV bound onto a frozen 2015–2024 history — and is specified separately.

### The stages

| Stage | What | Tracking |
|---|---|---|
| 1 | Write the BI contract down as a reviewed spec. | #344, closed — ADR-0027 |
| 2 | erifunctions writes `BI_inputs/`; the contractor pipeline's data path stops being needed. | #349 |
| 3 | Remove the `eri_do("cmr")` round-trip through the contractor's raw drop. | #350 |
| 4 | Resolve the template-config duplication; one authoritative representation. | #351 |
| 5 | The malaria BI contract. | #354 |
| 6 | Port the monitoring report and portal bundle; the portal becomes the Power BI replacement. | — |
| 7 | Archive the contractor pipeline repo. | — |

Standalone work the stages do not gate: the ISO3 country-code alignment (#345), absorbing the
branding package (#346), CODAB admin boundaries into the spatial store (#347), service-principal-first
auth (#348). ~~Deprecating `eri_trigger()`~~ **Shipped** (#342, PR #362): it dispatched a workflow
that no longer exists in `health-hsp-malaria`. **The DAL container default (#331)** — warn-only
half **shipped** (PR #363): the DAL verbs now `cli_warn` when their ambient connection lands
outside `data`. Whether the default itself should change to `data` is still open (CLAUDE.md).

Sequencing principle: the BI files are the only artefact with a hard external consumer. Everything
else moves on our timetable. Tracked on the
[ERI systems handover project board](https://github.com/orgs/thecartercenter/projects/1).

### What stays coupled after Stage 2

Writing the BI outputs cuts the *data* coupling, not these:

- **The reporting chain** — the RBLF report publish triggers the malaria repo's site publish,
  which deploys the portal. That is contractor code until Stage 6, and since the portal is the
  Power BI replacement target it is the strategically heaviest piece, not the least important.
- **The template-config duplication** — the contractor's `config/versions/{year}.yaml` and our
  `inst/schemas/cmr/*.yaml` describe the same workbooks from two angles and have already drifted
  once. Stage 4.

### Shipped tooling, and what became of it

Everything below shipped and is offline-tested. `eri_compare()` remains genuinely useful for
one-off reconciliation; what is retired is the *policy* built on top of it.

- ~~**`eri_compare()`**: diff `eri_ingest()`'s `data/staged` output against the
  `projects/intermediate` (hsp-mal) output.~~ **Shipped** (#244): keyed row+value reconciliation,
  schema diff, numeric/NA-aware, `strict_schema` flag; returns an `eri_comparison` object.
- ~~Define written **cutover criteria** (N consecutive periods of equivalence) as an ADR.~~ **Done**
  ([ADR-0015](adr/0015-hsp-mal-cutover-criteria.md), #246): per-stream value/row parity
  (`strict_schema = FALSE`) for N=3 consecutive periods, recorded in a cutover ledger, human-triggered.
  Pins the `equivalent` semantics so policy and `eri_compare()` can't drift.
- ~~**Cutover ledger**: record each period's comparison + compute the streak.~~ **Shipped** (#250),
  now **inert**: `eri_cutover_check()` records a period and `eri_cutover_status()` reports the streak
  vs N. With ADR-0015 superseded, eligibility never accrues. That fails safe — `eri_do()` derives
  `mirror_pipeline` from `eri_cutover_status()$eligible`, so the wizard keeps mirroring, which is
  exactly the behaviour Stages 2–3 need. Their roxygen still describes the retired gate and needs
  updating (#356).
- ~~**Simulation harness**: anomaly-injection so the DQ and reconciliation paths are genuinely
  exercised against otherwise-clean data.~~ **Shipped**: `eri_inject_anomalies()` (#248) dirties clean
  data reproducibly; `eri_simulate_check()` (#254) injects + reconciles in one call to confirm the gate
  catches a divergence.
- ~~Harden `eri_ingest_cmr()` / `eri_stage()`; fold DQ failures into the log-triage surface.~~ **Done**:
  CMR period/sheet hardening (#252); the DQ→triage fold was already in place (`eri_ingest()` persists
  flags via `eri_dq_log()` into the `eri_logs()` backlog), and stage/ingest already have full op-log +
  tryCatch capture.
- **Training/testing sandbox for the CMR pipeline** — shipped a synthetic `atlantis` CMR schema
  (`inst/schemas/cmr/atlantis.yaml`) so the full `eri_split_cmr → eri_approve → eri_read` flow runs
  end-to-end without writing into a real country's namespace. Deliberately **narrow** (CMR-only) for
  now; a general first-class "registered sandbox" namespace usable across pipelines (ODK, general
  ingest, research) is a candidate for a future ADR rather than one fake schema per pipeline.
- **Retire the legacy adapters** that [ADR-0012](adr/0012-source-measure-data-model.md) isolates: the
  `projects`-blob dual-write (`mirror_pipeline`), `.eri_pipeline_registry`, `.eri_schema_country_map`,
  and the `rblf` combined code. **Now gated on Stage 3**, not on a streak — the adapters come out once
  erifunctions writes the BI outputs and the contractor pipeline no longer needs our raw-drop upload.
- ~~Cutover criteria as an equivalence streak ([ADR-0015](adr/0015-hsp-mal-cutover-criteria.md)).~~
  **Superseded by [ADR-0027](adr/0027-erifunctions-owns-bi-output-contract.md)** — the criteria
  compare our output against a pipeline nobody is assigned to keep running. Correctness of the BI
  outputs is now established by one comparison against the contractor consolidation over the same
  inputs, before cutover, rather than an accruing multi-period streak.

**The next operational step** is Stage 1 (#344): write the BI output contract down as a spec and
have its open questions answered while the contractor is still available to answer them. The most
important of those is which country code values the BI files carry, because that decides whether the
ISO3 alignment (#345) can emit `mdg` or must keep emitting `mad` — the code
[`inst/registry/data_model.yaml`](../inst/registry/data_model.yaml) currently sanctions — until the
dashboards are repointed.

**DQ workflow redesign (shipped, pilot-feedback-driven):** the SDN/SSD CMR pilot surfaced a
recurring pain point — a DA fixing DQ flags had no structured way to note *what* they fixed or *why*,
and no way to trace a `processed/` figure back to the exact source bytes it came from. A design consult
scoped an 8-phase plan to close this: (1) raw retention + source hashing on every ingest path — **shipped**
(this doc's entry, NEWS 0.9.11); (2) CMR re-run hygiene (staged-file supersession, DQ-log supersession,
`excel_row` provenance) — **shipped and validated**: these three landmine fixes actually landed in
PR #272 the same week, *before* the design consult was even commissioned (`supersede_staged` /
ADR-0017, `eri_cmr_dq_report(supersede = TRUE)`, `excel_row` in `eri_ingest_cmr()`); the consult's own
review confirmed nothing else was missing, and a live end-to-end run against the `atlantis` sandbox
(2026-07-10: split → flag an invalid district → fix → re-split with `supersede_staged` → re-report →
`eri_approve_cmr()`) confirmed exactly one file set gets promoted, with all test artifacts cleaned up
afterward; (3) DQ schema override lifecycle — **shipped** ([ADR-0018](adr/0018-dq-schema-local-overrides.md)):
three-tier resolution (local override → Azure → bundled) inside `load_dq_schema()`,
`eri_dq_schema_path/edit/status/reset()`, sidecar metadata, hash-based retire-on-upstream-change (an
override is retired, never kept forever or silently discarded, once the Azure/bundled copy it forked
from changes), `schema_source`+`schema_hash` carried from the schema through `run_dq_checks()` into
every `dq_flags` log entry; (4) `eri_feedback()` context/attachment + `eri_dq_schema_submit()` —
**shipped**: `eri_feedback()` gained optional `context` (a named list, e.g. dataset axes) and
`attachment` (a local file uploaded to `_feedback/attachments/{token}/`, *before* the log append so a
failed upload never leaves a dangling reference) params, both backward-compatible (`NULL` default,
legacy-shaped tickets read fine); `eri_dq_schema_submit()` packages a live local schema override into
a `dq`-area ticket with an auto-drafted human-readable diff against the schema it forked from (typed
alias/allowed-values edits shown as set diffs, everything else as before → after), the full override
file attached, and the four ADR-0012 axes as `context` — a maintainer folds it in by updating the
Azure `schemas/` blob directly (`load_dq_schema()` already prefers it), not by cutting a release; (5)
`eri_audit()` — **shipped**, as an event-level operation timeline (this note originally described it
as walking a value's byte-level lineage `processed → staged → raw`; the actual Q5 design settled on
reconstructing the sequence of *operations*, not literally re-deriving lineage from raw bytes — the
gap is closed by also carrying `source_hash`, below, rather than by a separate lineage walker): a new
`R/audit.R` explodes every log entry across the given axes into one row per event (a file staged, a
workbook split with its routing plan, a DQ check run, each individual flag resolved, a whole log
entry closed out, an approval — cashing in `eri_approve_cmr()`'s `dq_reviewed` cross-reference), each
row also carrying the entry's `source_hash` when one was recorded (Phase 1) so a power user CAN trace
which exact bytes backed a step, not only which operation ran; returned as a single chronological
(oldest-first) tibble with its own `cli`-rendered print method; no CMR-specific entry point needed
(leaving the axes unscoped already enumerates the `rblf/cmr` split/approve coordinate alongside
every fanned-out measure — validated live against a real atlantis split → dq → approve trail);
(6) `eri_approve_cmr()` force-approve path — **shipped**: `force = TRUE` requires a non-empty
`justification` (no interactive confirmation gate here — that's Phase 7's job, since this scriptable
core has to work unattended in scripts/CI), approves despite an outstanding measure, annotates each
bypassed `dq_flags` entry `handled` via `eri_logs_resolve(..., forced = TRUE)` (never silently
resolved, never left rotting the open backlog forever) with a note pointing back at the approval's
own log, and records `forced`/`justification`/`bypassed` on that log; `eri_audit()` renders both the
forced approval and the bypass annotation in red with a `[FORCED]` prefix rather than folding them in
as ordinary events — sequenced deliberately after Phase 5 so the override is born fully auditable,
never before. Live-validated against a real atlantis force-approval end-to-end; (7)
`eri_dq_review()`, an interactive wrapper over the existing scriptable core — **shipped**: pure
orchestration in new `R/dq_review.R` (no new mutations of its own) over `eri_cmr_dq_report()`,
`eri_dq_flag_resolve()`/`eri_logs_resolve()`, `eri_dq_schema_edit()`/`eri_dq_schema_submit()`,
`eri_split_cmr()`, and `eri_approve_cmr()` (including its force path, with a typed
period-confirmation gate this interactive layer adds on top of the scriptable core's mandatory
justification); refuses to run non-interactively (`rlang::is_interactive()`); `rstudioapi` added
to `Suggests` only, guarded behind `.eri_open_file()`. A semi-live validation run (real Azure core
calls, only the prompt helpers scripted) caught a real design bug before it shipped: the loop
originally re-ran the DQ check at the top of every iteration, so marking a flag not-important
(which doesn't touch the underlying data) would get re-flagged as a brand-new "open" issue
forever — fixed by tracking the flags tibble in-memory between loop iterations and only
re-fetching on an explicit "Re-run" action; (8) `eri_dq_export()` + guide convergence — **shipped**:
new `R/dq_export.R` renders a DQ flags tibble to a self-contained HTML (with a print stylesheet, so
browser print-to-PDF works cleanly, avoiding a pagedown/weasyprint dependency) or Markdown file,
organised by `sheet` when present; deliberately generalised beyond the CMR case to also accept a
plain `run_dq_checks()` flags tibble (`column`/`value`/`issue` only — no `sheet`/`excel_row`/`status`),
rendering one flat table instead of per-sheet sections; shares its page shell/CSS/table helpers with
`eri_feedback_report()` via a new `R/reports_lite.R` (both are hand-rolled rather than routed through
`eri_report_html()`, which hard-requires Quarto); wired into `eri_dq_review()`'s "Print report" menu
item, which now hands it the in-session flags tibble (including any `status`/`note` triage from that
session) instead of only printing to console. Closes the loop the whole redesign started from: a DA's
DQ triage now produces a structured, attributable handback artifact instead of an ad hoc table. All 8
phases of the DQ workflow redesign are now shipped.

**Cross-sheet DQ checks (shipped, 2026-07-30, follow-on to the DQ workflow redesign):** every check
above still operates on one already-loaded sheet at a time. Emalee's report from Ethiopia's most
recent CMR (population must match between the RB and LF Treatment tabs for the same district;
treatment activity for a district should imply training activity, and vice versa) needed something
none of the 8 phases built: a check that spans *multiple* sheets. Shipped as
[ADR-0024](adr\0024-cross-sheet-dq-at-staged-layer.md): a new declarative `cross_consistency:` block
on the CMR routing schema (`inst/schemas/cmr/{country}.yaml`, the one artifact that knows a whole
workbook's sheet-to-measure map), evaluated by `eri_cmr_dq_report()` against each sheet's own
already-canonical DQ output and surfaced as a workbook-level `dq_flags` entry (not attributable to
one measure) through the same `eri_dq_review()`/`eri_dq_export()`/`eri_approve_cmr()` chain every
other DQ flag already uses. Rules shipped for `eth` first, then extended to `nga`, `sdn`, `ssd`, `ht` and `mad`
in #373 (ADR-0024 addendum); the engine (`R/dq_cross.R`) is general and any other RBLF country can opt
in by editing its own routing schema's YAML once it has the tabs and real data to check against.

**Docs site & guidance system redesign (in progress):** the DQ workflow redesign's biggest lesson —
collapsing "remember N functions in the right order" into "answer a guided menu" — prompted a second
Fable design consult on the pkgdown documentation site itself, asking whether the same idea
generalizes beyond DQ to the whole package. The consult proposed an 8-phase plan: (1) reference
architecture — **shipped**: `_pkgdown.yml`'s reference index consolidated from 17 module-shaped
groups (which mirrored `R/` source files — "Data pipeline" vs. "Data quality" vs. "Logs & triage" all
described one lifecycle a user experiences as a single loop) to 15 lifecycle-shaped groups, functions
within each ordered by what to reach for first rather than alphabetically; a new "Start here" group
surfaces `eri_data_model()`, `eri_data_path()`, `eri_dq_review()`, and `eri_verbosity()` regardless of
which lifecycle group they'd otherwise sit in (`eri_data_path()`/`eri_dq_review()` also cross-listed
in their original lifecycle groups); degenerate/overlapping groups merged ("Data catalog" +
"Querying", "SharePoint & Teams" + "Feedback"); a docs-only, single-file change, verified lossless
(152 unique reference topics before and after, only the two intentional cross-listings added). A
same-PR review pass also caught two `desc:`-vs-actual-order mismatches (the DQ-schema functions'
view/override/submit claim, and ODK's server-vs-admin split) and fixed both. The consult's own
proposal to use pkgdown's `subtitle:` field for sub-grouping *within* a
group's `contents:` turned out not to be how pkgdown actually works — `subtitle` is a whole-section
heading, like `title`, not a per-item nesting key — and was caught by a real CI failure
(`build_reference_index()`: "contents[1] must be a string") before merge; reverted to flat,
thoughtfully-ordered lists. (2) article metadata + path navigation — **shipped**: a metadata strip
(`::: {.eri-guide-meta}`, a pandoc fenced div styled from a new `pkgdown/extra.css`) added to all 25
vignettes, naming its type (Walkthrough/Desk reference/Deep-dive), a time estimate, what it needs
(nothing/Azure/Azure+ODK), and whether it's sandbox-safe (runs on `atlantis` or fully offline vs.
touches/illustrates a real country); the README's guide table gained matching Time/Needs/Sandbox
columns. Prev/next path footers (`::: {.eri-path-nav}`) added, but to **7 articles, not the ~14
originally estimated** — reading the package's own authoritative "in order" text
(`getting-started.Rmd`, `docs/guides.md`) before implementing found the real strict sequence is only
`connections-guide` (shared first step) → then either the 3-step DA core
(`da-onboard-guide` → `da-ingest-guide` → `da-logs-guide`) or the 3-step Epi core
(`epi-research-guide` → `epi-reconcile-guide` → `epi-dq-guide`); CMR/ODK/ad-hoc/reporting/
QC-feedback/survey-report are explicitly "feeds/tasks you reach for as needed," not forced
continuations, so they got a metadata strip but not an invented linear "step N of 10." Verified with
a full local `pkgdown::build_site()` (unlocked via `RSTUDIO_PANDOC` pointing at RStudio's bundled
Quarto Pandoc — see this redesign's own Phase 1 note above on the CI-only-catchable `subtitle:`
bug), not just `check_pkgdown()`: every reference page and all 25 articles built clean, `extra.css` copied and
linked, both fenced-div classes render correctly in the actual output. Found but out of scope to fix
here: `epi-analytics.Rmd`'s code chunks reference undefined objects (`result`, `population_data`, …)
and aren't actually runnable as shipped — logged as a nice-to-have. (3) the task registry —
**shipped**: a bundled `inst/registry/task_map.yaml`, a tree of ~31 common DA/Epi tasks grouped into
8 categories (get set up, bring data in, check quality & approve, work the backlog, use approved
data, run a research study, places & maps, add a new program); each leaf names a representative
call, an optional guide slug, and the reference functions it touches, plus optional `next:` ids
laying groundwork for phase 6's epilogues without building them yet. Deliberately simplified relative
to the consult's fuller future-facing schema (`ask`/`needs`/`sandbox`/`steps` fields meant for
`eri_guide()`) — phase 5 can extend the schema later without restructuring it now. `R/task_registry.R`
mirrors `R/data_model.R`'s exact loading convention (`.eri_task_map()` internal loader,
`eri_task_map()` exported console printer, cross-listed in "Start here"). `tests/testthat/test-task-map.R`
makes the registry self-checking: every `reference:` name is a real exported function, every `guide:`
slug matches a real `vignettes/*.Rmd` file, every `call:` template parses as valid R, every `next:` id
resolves, every leaf id is unique — an unverifiable claim in the YAML is now a test failure, not a
stale doc. The generated [task-index article](https://thecartercenter.github.io/erifunctions/articles/task-index.html)
("What are you trying to do?") reads the bundled registry directly (`yaml::read_yaml()` +
`system.file()`, the same pattern already used elsewhere in vignettes for bundled `extdata`) in a real
executed chunk and renders a `knitr::kable()` table, so it can't drift from the YAML the way
hand-written prose could; added to the "Quick reference & onboarding" article group and README's
guide bullet list, alongside the other desk references. (4) the front door — **shipped**: a new
`pkgdown/index.md`, which pkgdown prefers over `README.md` as the home page when both exist (lookup
order is `pkgdown/index.md` → `index.md` → `README.md`). Placed inside `pkgdown/` — already
`.Rbuildignore`d for `pkgdown/extra.css`/`pkgdown/favicon/` from earlier phases — rather than at the
package root: a first draft placed it at the root and a review pass, reading the actual CI log
rather than trusting the green check mark, caught that `R CMD check` flags a root-level `index.md`
with a real "Non-standard file/directory found at top level" NOTE; relocating avoided it entirely.
Built for a site visitor rather than a GitHub browser: two role cards (Data Analyst /
Epidemiologist), each showing its ordered path and a link into the paced-onboarding/analytics
follow-on; a callout to the task-index article for "what are you trying to do?"; a Mermaid diagram
of the raw → staged → processed pipeline with the `eri_approve()` gate; and an install snippet
(reconciled to match README's `devtools::install_github()`, not a second, quietly-diverging
`remotes::install_github()`). `README.md`'s own content is unchanged aside from the routine
version-line bump — it stays the GitHub landing page and the fuller reference (install steps,
environment variables, contributing) the new homepage links out to, rather than being duplicated.
Verified locally via `pkgdown:::build_home()` rather than a full `build_site()` (the home page
alone doesn't need the reference/article build to render, and re-run after the relocation); this
surfaced a real pkgdown mechanic worth remembering — `man/figures/*` images referenced from
root-level markdown are rewritten to `reference/figures/*` on the built site, and resolving that
path requires `copy_figures()` to have run (a `build_site()` step my minimal harness had to call
explicitly). (5) `eri_guide()` — **shipped**: an `eri_dq_review()`-style interactive console wizard
(`R/guide.R`) walking the task registry — pick a category, pick a task, see its call/guide/reference
functions. Reuses `R/dq_review.R`'s exact `.eri_prompt_menu()`/`utils::menu()` primitives rather
than inventing a second prompt convention. The "run guardrail" from this redesign's own earlier
phrasing turned out not to need a new schema field: whether a task is safe to run with no
fabricated arguments is determined mechanically, by checking whether its `call:` string parses to
zero arguments (`.eri_guide_zero_arg()`) — the same string `test-task-map.R` already verifies
parses as R at all. Only 4 of the ~32 tasks qualify (`get_azure_storage_connection()`,
`eri_data_model()` ×2, `eri_template_list()`); everything else can only be shown, with its guide
opened via `utils::vignette()`. Real per-function argument collection (so more than 4 tasks could
ever be run from the wizard) is deliberately left to Phase 7 ("wizard depth") rather than building
it now for a schema that doesn't need it yet — the same "don't design for a hypothetical future
requirement" call already made in Phase 3. `tests/testthat/test-guide.R` mirrors
`test-dq_review.R`'s scripted-`.eri_prompt_menu()` mocking pattern exactly, plus one test that
cross-checks `.eri_guide_zero_arg()`'s classification against every call actually in the bundled
registry, not just synthetic examples. Cross-linked from `pkgdown/index.md`, `README.md`, and
`_pkgdown.yml`'s "Start here" reference group.
(6) next-step epilogues on pipeline functions — **shipped**: 5 pipeline functions
(`eri_spatial_reconcile()`, `eri_split_cmr()`, `eri_ingest()`, `eri_approve_cmr()`,
`eri_research_init()`) now print a one-line "Next:" hint on success, sourced from the task
registry's own `next:` field via a new internal `.eri_task_epilogue()` (`R/task_registry.R`) —
gated at "full" verbosity like every other narration, never new logic duplicated across five
files. The hook point itself is a new optional per-leaf `epilogue_after:` field naming one of the
leaf's own `reference:` functions as the unambiguous completion point; only 5 of the ~32 tasks got
one, because most multi-reference leaves (e.g. "log progress and manage artifacts," six functions
called routinely throughout a study, not once at a clean "done" moment) have no single call that
means "finished this task," and hooking one anyway would guess wrong and fire at the wrong time —
those are deliberately left unhooked rather than forced, matching the same "don't force a fit"
call already made for `eri_guide()`'s run guardrail in Phase 5. `test-task-map.R` gained 3 new
integrity checks (`epilogue_after:` must be in the leaf's own `reference:` list, must have a
`next:` to point to, and must be unique across the tree) plus 3 runtime tests exercising
`.eri_task_epilogue()` directly. (7) wizard depth + doc audit — **shipped**: `eri_guide()` gained a
`task_id` deep link (`eri_guide("check_cmr")` jumps straight to a task's detail screen) and session
memory (remembers the last-visited category via the same `getOption()`/`options()` convention as
`eri_verbosity()`, offers to "Continue in ..." it next time). "Preflight checks" scoped
conservatively rather than built speculatively: real per-function argument collection (letting more
than the 4 zero-arg tasks run from the wizard) stays out of scope, since most leaves mix simple
strings with real R objects (a data frame, an sf shapefile) a console prompt can't safely fabricate
— "Run it now"'s existing `tryCatch`-and-report (Phase 5) is treated as the guardrail against a
live call failing, rather than inventing a new per-arg-type schema for uncertain benefit. A registry
accuracy sweep (checking every `call:` template's required arguments against the real function
signature, not just that it parses) found two real, pre-existing bugs: `start_project`'s
`eri_research_init(project_name)` dropped 3 required arguments, and `population_totals`'s
`eri_spatial_pop(boundaries)` used a parameter name that doesn't exist on the real function
(`shapefile`) — both fixed, and `test-task-map.R` gained a permanent check for this whole class of
bug. A roxygen title/`@family` audit (via `roxygen2::parse_package()`, not eyeballing) checked all
157 exported functions' titles and found exactly one real issue (fixed); added `@family` tags to 25
functions across 3 tight, already-vetted clusters (CMR pipeline, DQ schema override, ODK Central) —
a first pass, not an exhaustive sweep, since `_pkgdown.yml`'s reference index already covers
cross-function discovery at the browse level. **A serious near-miss surfaced and fixed before
merge**: a bug in a *test* (a `scripted()` mock closure re-created fresh inside its own wrapper, so
it never advanced past its first response) sent `eri_guide()`'s menu loop into an infinite "Run it
now" loop on a zero-argument task whose call is `get_azure_storage_connection()` — real, and it hit
the live `eridev` Azure tenant repeatedly until the runaway process was killed (no data written; a
read-only auth handshake, but real API calls against live infrastructure from what was meant to be
an offline test). Fixed the test bug and a second, related infinite-loop bug it exposed (a mock
that never returned an "Exit" choice for the top-level menu). And (8) an evidence-gated,
deliberately-deferred client-side decision-tree wizard on the site itself — not yet started.

**Course correction, same session: `eri_do()`, the unified interactive pipeline wizard (v0.9.28+,
in progress).** The maintainer's verdict on the 8-phase docs-site redesign above: it optimized
*discoverability* (can a DA find the right guide) when the real ask, stated explicitly up front,
was *execution simplicity* (can a DA do the job without learning the tool) — a DA bringing in a
monthly CMR still had to memorize an ordered sequence of functions and hand-construct an Azure
path. Commissioned a design consult (Opus) to correct direction; full document at
`docs/design/interactive-wizard-consult.md`. Verdict, verified against the actual code: the
"9-function ordeal" was inflated — 2 steps are read-only inspection and the last 4 are already one
function (`eri_dq_review()`); the real new build is upload → stage → split, then hand off to the
DQ-review loop that already works. **Phase A (ships first): `eri_do()`** (`R/wizard.R`) — a
menu-driven wizard covering the CMR flow end to end: pick a country (pick-list, never typed), pick
a local file (`rstudioapi::selectFile()`/`file.choose()`, never a typed Azure path), confirm the
filename-detected month, then upload/stage/split run automatically and hand off directly into
`.eri_dq_review_loop()` — `eri_dq_review()`'s main loop, extracted (no behavior change to the
exported function) so both callers share it rather than duplicating the control flow.
`mirror_pipeline` is auto-detected from `eri_cutover_status()$eligible` per constituent
disease/measure stream and never asked about (unknown/errored streams default to mirroring, the
safe direction). Built as concrete R control flow, not a declarative `flow_map.yaml`/`kind:`-
dispatch schema — the consult's own design proposed one, but building a mini-DSL for a single
consumer (Phase A has exactly one flow) is the premature abstraction this whole redesign has
repeatedly avoided elsewhere; that generalization is deferred until Phase B gives it two more real
consumers (surveillance ingest, ODK) to abstract from. Every mutation stays one already-tested
scriptable-core call (`eri_upload()`, `eri_stage_cmr()`, `eri_split_cmr()`, and via the DQ loop,
`eri_cmr_dq_report()`/`eri_dq_flag_resolve()`/`eri_logs_resolve()`/`eri_approve_cmr()`) — `eri_do()`
collects inputs and calls them, never reimplements pipeline logic, and every one of those functions
remains fully usable directly in a script or CI. **Phase B (ingest flow) shipped as v0.9.29** —
`.eri_flow_ingest()`, on the same shared helpers (`.eri_prompt_pick_file()`, `.eri_wizard_step()`,
`.eri_wizard_confirm()`), plus 2 new ones a genuinely open (non-registry-backed) country/disease
space needed: `.eri_prompt_pick_or_type()` (a pick-list with a typed "Other" escape hatch, for
values like disease that ADR-0012 deliberately leaves unregistered) and
`.eri_wizard_prompt_country_code()` (validated free-typed country, since `eri_ingest()` — unlike
CMR's rb-expansion pipeline — is deliberately not country-locked, so there's no registry to build a
pick-list from). **ODK was deliberately NOT bundled into the same PR**: ingest's period turned out
to be free-form text matched against the staged filename (`eri_approve()`'s own documented
behavior), not CMR's fixed `YYYYMM` convention, and its DQ flags land in the generic `eri_logs()`
backlog, not `eri_cmr_dq_report()`'s per-sheet shape `eri_dq_review()`'s loop is built for — both
different enough from CMR to deserve their own careful verification, discovered only by reading
`eri_approve()`'s real behavior and `da-ingest-guide.Rmd` directly rather than assuming CMR's shape
generalized. So Phase B's DQ step is a summary + a pointer at the existing scriptable triage tools,
not a full interactive per-flag walker — smaller than CMR's, and honestly scoped that way in
NEWS.md rather than overstating parity. This is exactly the "generalize from what a second flow
actually needs, not from what was guessed" case Phase A's own header comment anticipated. **Phase
C.1 (ODK sync) shipped as v0.9.30** — `.eri_flow_odk()`, built after reading `da-odk-guide.Rmd` in
full: connect via `init_odk_connection()`, pick a project and form from what's actually visible
(`list_odk_projects()`/`list_odk_forms()`, never a typed ID), register with `eri_odk_register()`
if `eri_odk_list_registered()` shows it isn't already (asking only country/disease — the server URL
comes from the live connection), then `eri_odk_sync()`. Deliberately stops at `research/raw/`: there
is no automated stage-then-approve path for ODK data — the real guide shows a manual `eri_write()`
step after ad hoc quality-checking — so the flow hands off there honestly rather than fabricating an
approve step the tooling doesn't support. With three real flows now built (CMR, ingest, ODK), the
consult's proposed declarative `flow_map.yaml`/`kind:`-dispatch schema is now a settled "no": the
three don't share enough top-level shape to warrant it, only the low-level helper vocabulary
(`.eri_prompt_pick_country()`, `.eri_wizard_confirm()`, `.eri_wizard_step()`, etc.) is genuinely
shared — recorded as such in `R/wizard.R`'s own header comment rather than left as a deferred
question. **Phase C.2 (onboarding) shipped as v0.9.31** — `.eri_flow_onboard()` covers all three
real onboarding shapes from `da-onboard-guide.Rmd`: a surveillance country/disease
(`eri_onboard_country()`), a CMR country (`eri_onboard_cmr(create_dirs = TRUE)`), and an NTD
disease's MDA/prevalence schemas (`eri_onboard_disease()`, local-only — no Azure folders at all).
Each sub-flow dry-runs first, confirms, then writes for real; deliberately stops once the schema
template is written and the folders exist, per the guide's own golden rule ("onboarding scaffolds;
it doesn't finish for you") — filling in disease-specific columns, validating, and submitting via
pull request stay a human step the wizard doesn't fabricate. **A real bug surfaced building this**:
the shared `.eri_wizard_prompt_country_code()` (also used by Phase B's ingest flow) validated typed
codes against `^[a-z]{2,4}$`, which would have silently rejected the package's own `atlantis`
sandbox demo country (8 letters) — exactly the example its own warning message names as valid.
Onboarding is precisely the flow where a DA types a brand-new code, so this surfaced immediately;
widened to `^[a-z]{2,15}$` with a regression test locking in the `atlantis` case. **review-agent
also caught a real scope drift**: the surveillance/CMR sub-flows silently defaulted `language` to
English, dropping the design consult's explicit "language from a pick-list" call — a real gap for
ERI's own Francophone countries (Haiti) — fixed with a shared `.eri_wizard_prompt_language()`
prompt before merge.

**Phase C.3 (retire `eri_guide()`, doc cut) shipped as v0.9.32.** `eri_guide()` is deprecated
(`.Deprecated()`) and narrowed rather than deleted outright: `eri_guide(task_id)` still shows a
task's call/guide/reference with no menu, and a no-argument call now just prints `eri_task_map()`'s
full listing — the menu-driven wizard itself (`.eri_guide_show_task()`, session memory, "run it
now") is gone, since it could only ever run 4 of ~32 tasks and everything else just described what
the vignettes already do. Deleting the export outright was considered and rejected: it's a real,
already-shipped tool with possible script/muscle-memory dependents, so narrowing to a working
lookup is the gentler transition the consult itself offered as an alternative.

**The documentation cut turned out far smaller than the consult estimated, and re-auditing why
mattered more than hitting its number.** The consult (written before Phases A/B/C.1/C.2 shipped)
assumed 7 DA pipeline guides were walkthroughs `eri_do()` fully replaces and proposed folding them
into one ~10-vignette set (26 → ~11). Re-checking against what actually shipped: each pipeline
guide already got a "prefer to just do it? run `eri_do()`" callout as its own phase landed, so the
redirect the consult wanted was delivered incrementally, not deferred here; `da-odk-guide` and
`da-onboard-guide` cover real ground the wizard doesn't automate (survey monitoring, app-user
management, filling in/validating/submitting a schema) and cutting them would have destroyed
non-redundant domain knowledge; `da-dq-review-guide` and `da-logs-guide` document the *exact*
interactive loop/tools the wizard hands off into or points at, not competing walkthroughs; and
`da-qc-feedback-guide` has no wizard overlap at all. The real, narrow redundancy was two
quick-reference pages (`da-cheatsheet`, `orientation`) whose "which pipeline?" decision trees
purely duplicated `eri_do()`'s menu — both trimmed to a one-line pointer, everything else in them
kept. Added the missing wizard-context callouts to `da-dq-review-guide`/`da-logs-guide`. **Net: zero
vignettes deleted** — forcing a cut to match a stale, pre-shipment estimate would have been solving
to a guessed number rather than to genuine overlap, exactly the CLAUDE.md guardrail against
designing for a hypothetical rather than a verified need. `onboarding.Rmd`'s ingestion-spine days
now point at `eri_do()` as the primary path; its "Competency checklist" heading also dropped the
"DA + mentor sign off" framing (a standalone DA-rules complaint raised earlier in this session,
addressed here since the file was already being revised).

**Follow-up, same session: `vignettes/da-do-guide.Rmd` shipped as v0.9.33.** A gap noticed only
after Phase C.3 closed the loop: each of the four flows got its own "prefer to just do it? run
`eri_do()`" callout in its pipeline guide as it shipped, but nothing ever documented the wizard's
own menu as a whole, a tour of `eri_do()` itself, the way `eri_dq_review()` has
`da-dq-review-guide.Rmd`. New guide walks the top-level menu and all five paths (CMR, ingest, ODK,
onboarding, DQ-review shortcut) with their real prompts, verified directly against `R/wizard.R`'s
source since `eri_do()` is interactive-only and none of it could be executed inside the document
(illustrated, not live-captured, the same honest convention `da-cmr-guide.Rmd`/`da-odk-guide.Rmd`
already use). Deliberately stays a tour, not a redo of the domain-knowledge walkthroughs — each
section points at its pipeline's own guide for real captured output and depth. Cross-linked from
`_pkgdown.yml`, `docs/guides.md`, `getting-started.Rmd`, and every existing pipeline guide's own
`eri_do()` callout.

**Phase D (deep links + a real overwrite protection) shipped as v0.9.34.** The consult's own scope
for this phase was one line — "progress-detection polish, `eri_do('cmr')` deep-links,
feedback-on-confusing-flag" — so it needed the same re-audit-against-reality treatment Phase C.3
gave the doc-cutting plan, rather than executing it literally. **`eri_do(flow = NULL)`** shipped as
designed: `"cmr"`/`"ingest"`/`"odk"`/`"onboard"`/`"review"` jump straight into that flow, skipping
the top menu, one shared dispatch table (`.ERI_DO_FLOWS`/`.eri_do_run_flow()`) backing both the
menu and the deep-link so they can't diverge. **"Feedback-on-confusing-flag" turned out to already
be served, for the flows that have a DQ step at all**: the CMR flow and the `"review"` shortcut
both hand off into `eri_dq_review()`'s loop, where `eri_dq_schema_submit()` is already wired in —
ingest/ODK have no DQ-flag-schema step inside the wizard by their own earlier-phase design, so for
those two it means "reachable directly," not "exposed in the wizard." No new hook added either way.
**Extending CMR's resume-detection to ingest/ODK turned out not to be real polish**: ingest's
period is free text with no fixed key until `eri_approve()` is actually called (a resume check
would need new, fragile core logic just to guess at what would be approved), and ODK's
`eri_odk_sync()` has no partial-sync state to resume from at all (full re-download/overwrite every
call) — its "already registered" check is the only persistent state there is, and it already does
the right thing.
**Investigating "progress-detection" surfaced a genuine, previously-undiscovered gap instead**:
`eri_onboard_country()`/`eri_onboard_cmr()`/`eri_onboard_disease()` all unconditionally overwrite an
existing local schema file with a fresh blank template — real data loss for a DA who re-runs
onboarding after already filling in the TODOs. Added `.eri_wizard_confirm_onboard_write()` (a
`file.exists()` check before the real write, no new core function needed) to all three onboarding
sub-flows. **A real bug caught by the new test suite, not manual review**: the `flow=` validation
error initially used `{.val {.ERI_DO_FLOWS}}` inside `cli::cli_abort()`, which errors in current
`cli` because an interpolated expression starting with `.` is reserved for cli styles — fixed by
assigning to a plain local variable first, caught immediately by the "unrecognized flow name" test.
`vignettes/da-do-guide.Rmd` updated with both the deep-link examples and the overwrite-protection
transcript. **This closes out the interactive-wizard course correction end to end — Phases A
through D are all shipped.**

**Post-ship validation, same session: the `da-fresh-user` subagent ran `eri_do()` live against the
real `atlantis` sandbox, shipped as v0.9.35.** The same "run it, don't just re-read it" discipline
`da-dq-review-guide.Rmd` got earlier this session, applied to the whole wizard + its new tour guide
post-Phase-D. Found real gaps a hand-verified-from-source guide hadn't surfaced: the top menu
reappearing after every flow was never stated plainly (only implied by contrast); ingest's "Approve
anyway?" gate checks the whole outstanding backlog for a dataset, not just the file just brought
in, live-confirmed to fire on a clean ingest because of an unrelated earlier flag; a real grammar
bug (`cli`'s `{?y/ies}` pluralizes the noun but not the verb — "1 log entry need review" should be
"needs") that the guide had faithfully reproduced straight from live output; and the "Cancelling
out" section over-promising that every stopped flow narrates, when an early cancel (nothing staged
yet) is silent by design. All fixed, plus two copy-edits and an explicit deprecation note on
`eri_guide()` in `_pkgdown.yml`'s reference group description. What held up well and is worth
protecting: every menu/prompt/confirmation transcript Dana checked live matched the guide almost
verbatim — real validation that writing an interactive-function guide from source, then correcting
with a live render pass, produces an accurate result.

---

## Phase 4: ODK live pilot (Uganda survey)

Developed against existing synced ODK submissions (simulation); validated against the live
Uganda form once it launches. Exercises register/sync/status and fills two named gaps.
Forms with **repeat groups** now sync as a relational set of tables in `raw/`
([ADR-0010](adr/0010-odk-repeat-group-tables.md)), which the cleaning-rules layer, edit
tracking, and dashboard below all build on:
- **Live cleaning-rules layer**: versioned, declarative cleaning applied *on read* for
  dashboards while `raw/` stays pristine, distinct from the slow `approve` gate. New
  `cleaning_rules` concept layered on the DQ schema engine (`R/dq.R`).
- **Manual-edit tracking**: capture ODK Central submission edit history during
  `eri_odk_sync()` so direct edits are auditable.
- **Submission backfill** (`eri_odk_upload()`), the inverse of `download_odk_form()` /
  `eri_odk_sync()`: bulk-create submissions on an existing **published** form from a CSV/Excel table,
  for migrating paper or legacy records into ODK Central. Maps columns → form fields via the form's
  `/fields` schema,
  builds one instance XML per row, and POSTs each to `.../forms/{id}/submissions` with a
  **deterministic `instanceID`** so re-runs are idempotent (HTTP 409 = already loaded → skip).
  A `dry_run`/validation pass (required-field, choice-list, and type/format checks, dates and
  geopoints especially) runs before anything is sent, and the call returns a per-row outcome
  tibble (`created` / `skipped` / `failed`) rather than aborting the batch on one bad row. Flat
  forms first; **repeat groups** reuse the ADR-0010 relational-table convention (parent + child
  CSVs joined on `PARENT_KEY`) as a fast-follow. Attachments are out of scope, the REST
  submission endpoint excludes them. Independent of the live-pilot timing.
- Quarto **survey dashboard** template (replacing PowerBI) built on `R/reports_html.R`.

**Verification:** sync the form; introduce a manual edit and confirm capture; a cleaning rule
changes the dashboard view but not `raw/`; dashboard renders the indicator set (counts, age
range, map, positives, open-text, DQ flags).

---

## Phase 5: DA breadth helpers

The remaining DA tasks, once the spine is solid.
- **Ad-hoc request** helpers on top of `eri_query()` (lookups/figures for presentations).
- **Error/log triage** surface: the structured op-logs already written to Azure `…/logs/`
  need a reader, `eri_logs()` to list/filter/triage a backlog and mark items handled.
- **New-dataset onboarding** generalised (IRS as the worked example) so adding a
  country/disease/data-type doesn't require core edits; extends `R/onboarding.R`.

**Verification:** `eri_logs()` surfaces a seeded error backlog; an ad-hoc cross-country query
returns expected numbers; onboarding a new data type round-trips ingest→approve→catalog.

---

## Inputs needed from the team (before the relevant phase)
- **Phase 1:** `dr_irs.R` and example IRS + incidence data shapes.
- **Phase 2:** confirmation of the Azure AD app registration / RBAC so all DAs/Epis can use
  interactive browser auth (ADR-0003 assumes token identity is available to every user).
- **Phases 3–4:** not blocked on the real uploads, built against existing Azure
  `staged/raw` + synced ODK data as a simulation, then re-validated when the real CMR/ODK
  uploads arrive. Phase 4 also needs ODK Central audit-log/permissions for edit tracking.
