# Architecture Decision Records

An **Architecture Decision Record (ADR)** captures a single significant decision: the
context that forced it, the decision taken, and the consequences. The point is durability —
so that six months or one long session later, anyone (teammate or AI assistant) can see
*why* the system is the way it is, instead of re-litigating it or inventing a local
workaround. This is the per-decision counterpart to the higher-level
[`roadmap.md`](../roadmap.md).

## Format

Each record is a numbered file, `NNNN-short-title.md`, with these sections:

```markdown
# ADR-NNNN — Title

- **Status:** Proposed | Accepted | Superseded by ADR-XXXX | Accepted — point N amended by ADR-XXXX
- **Date:** YYYY-MM-DD

## Context
What problem or force prompted the decision? Reference concrete code where relevant.

## Decision
The position taken, stated plainly.

## Consequences
What becomes easier, what becomes harder, and what we are explicitly *not* doing.
```

## Conventions

- One decision per file. Keep it short.
- ADRs are append-only: don't rewrite an accepted ADR to change its meaning — add a new ADR
  that supersedes or amends it, and update the old one's status.
  - **Supersede** when the new ADR replaces the old decision wholesale (the old one's status
    becomes `Superseded by ADR-XXXX`).
  - **Amend** when the new ADR revises a single point within an otherwise-still-valid ADR (the
    old one's status becomes `Accepted — point N amended by ADR-XXXX`, and that point gets an
    inline note pointing to the amendment). Prefer this over a full supersession when most of the
    original ADR still holds.
- Link the ADR from the roadmap when it shapes a phase.

## Index

| ADR | Title | Status |
|-----|-------|--------|
| [0001](0001-single-package-with-pkgdown.md) | Stay a single package; discoverability via pkgdown | Accepted |
| [0002](0002-concurrency-safe-metadata.md) | Concurrency-safe, rebuildable metadata stores | Accepted |
| [0003](0003-token-derived-identity.md) | Approver identity from the auth token | Accepted |
| [0004](0004-duckdb-query-layer.md) | Blob as system-of-record + serverless DuckDB query layer | Accepted |
| [0005](0005-pull-then-process.md) | Pull-then-process with provenance | Accepted |
| [0006](0006-research-projects-as-repos.md) | Research projects as separate template-generated repos | Accepted |
| [0007](0007-research-aware-spatial-sourcing.md) | Research-aware spatial sourcing via a `cache` flag | Accepted |
| [0008](0008-baked-azure-auth-defaults.md) | Baked-in Azure auth defaults; interactive AAD as the zero-config default | Accepted |
| [0009](0009-research-data-lifecycle.md) | Research-data lifecycle: Azure is the source, the project is the versioned working copy; addendum: outputs archived on re-upload, tags freeze outputs (#377) | Accepted |
| [0010](0010-odk-repeat-group-tables.md) | ODK repeat groups land as a relational set of tables, approved together | Accepted — point 4 amended by ADR-0019 |
| [0011](0011-unified-schema-naming.md) | One vocabulary for addressing data and schemas (unified schema naming) | Superseded by ADR-0012 |
| [0012](0012-source-measure-data-model.md) | Data is addressed by source *and* measure (the 5-axis path model) | Accepted — point 5 amended by ADR-0020 |
| [0013](0013-odk-submission-backfill.md) | Submission backfill: erifunctions writes records *into* ODK Central | Accepted |
| [0014](0014-feedback-ticket-log.md) | In-package feedback / ticket log in the `data/` blob | Accepted |
| [0015](0015-hsp-mal-cutover-criteria.md) | hsp-mal cutover criteria: N consecutive periods of equivalence | **Superseded by ADR-0027** |
| [0016](0016-metadata-conditional-writes-blob-endpoint.md) | Conditional metadata writes go through the blob endpoint | Accepted |
| [0017](0017-cmr-staged-file-supersession.md) | Superseding staged CMR files: opt-in delete, anchored match | Accepted — mirror-filename cross-reference amended by ADR-0021 |
| [0018](0018-dq-schema-local-overrides.md) | DQ schema local overrides: three-tier resolution, hash-based expiry | Accepted |
| [0019](0019-odk-zero-row-parent-clears-raw-set.md) | A zero-row ODK parent clears the whole raw set, by default | Accepted — amends ADR-0010 point 4 |
| [0020](0020-canonical-country-disease-codes.md) | Canonical, normalized country and disease codes | Accepted — amends ADR-0012 point 5 |
| [0021](0021-mirror-filename-period-leading.md) | Legacy mirror filename leads with period, not country | Superseded by ADR-0025 |
| [0022](0022-cmr-duplicate-field-code-blocks-workbook.md) | A duplicate CMR field code blocks the whole workbook, not just its sheet | Accepted — reverses v0.9.8 |
| [0023](0023-cmr-ingest-stamps-sheet-name.md) | `eri_ingest_cmr()` stamps the real sheet name onto every row | Accepted |
| [0024](0024-cross-sheet-dq-at-staged-layer.md) | Cross-sheet DQ checks: declared in the CMR routing schema, evaluated at staged-layer DQ time; addendum: rules extended to nga/sdn/ssd/ht/mad (#373) | Accepted |
| [0025](0025-mirror-filename-upload-date-3letter-code.md) | Legacy mirror filename: `{period}_{upload_date}_{3-letter country code}` | Accepted — supersedes ADR-0021 |
| [0026](0026-wire-consistency-block-into-cmr-dq-report.md) | `eri_cmr_dq_report()` actually evaluates a schema's `consistency:` block (was silently never called); addendum: skipped rules are recorded and reported (#374) | Accepted |
| [0027](0027-erifunctions-owns-bi-output-contract.md) | erifunctions owns the Power BI output contract; consolidate the contractor pipeline in stages | Accepted — supersedes ADR-0015 |
| [0028](0028-explicit-auth-outranks-ambient-service-principal.md) | A supplied `auth` (or `creds_yaml_path`) outranks ambient service principal credentials; the connection announces its identity, and governed actions warn when it is unverified | Accepted |
| [0029](0029-lf-survey-pipeline.md) | LF survey pipeline and report kit (TAS / EMS / PVS): generic pipeline helpers, WHO decision rules, design-based bounds, recorded draws, standard report render/lint/check | Proposed |
| [0030](0030-recorded-sampling-draws.md) | Recorded sampling draws: a draw is saved when it is made, as a folder of open files (frame snapshot, drawn units with inclusion probabilities, draw.yaml), never overwritten, and replayable; PPS via the `sampling` package; OSM building frames | Accepted |
