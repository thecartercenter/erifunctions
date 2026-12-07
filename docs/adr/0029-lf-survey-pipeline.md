# ADR-0029 — LF survey pipeline and report kit (TAS / EMS / PVS)

- **Status:** Proposed
- **Date:** 2026-12-04

## Context

Two lymphatic filariasis (LF) surveys have now been analysed and reported end to end on erifunctions: an
epidemiological monitoring survey (EMS) and a post-validation surveillance (PVS) survey. Each is a research
project under ADR-0006, pulling ODK data through `eri_research_pull()` with provenance in `research.yaml`
(ADR-0005, ADR-0009). Both had to build the same things outside the package.

**Data pipeline.** Both needed an XLSForm-derived codebook, a recode of the two-stage antigen test (rapid test,
then a confirmatory retest), linkage of lab results to people by barcode, de-duplication that keeps the dropped
rows, missing-value handling that respects each list's codes rather than a blanket "99 = NA", exact prevalence
confidence intervals, and a site-level decision rule with a "pending lab result" state. ODK research raw data also
has no staged-to-`eri_approve()` path.

**Reports.** Each study repo carries its own copy of the same report scaffolding:

- a Quarto render script that makes Quarto's R process use the project's renv library
- a linter that rejects hand-typed numbers in report prose (every number must be computed)
- a rendered-docx checker (PRELIMINARY banner, continuous Table and Figure numbering, caption counts)
- number-to-text helpers and a docx table-of-contents writer

The copies have already diverged. Both reports also needed the decision rules of the WHO 2025 LF manual (*Monitoring
and epidemiological assessment of mass drug administration*, second edition), which erifunctions does not encode.

- TAS (chapter 7, Box 2): a one-sided test of prevalence below 1%, antigen for *W. bancrofti* or antibody for
  *Brugia*, with at most a 5% chance of passing at 1% and at least 75% power at 0.25%. Cluster samples multiply the
  sample size and the critical cut-off by a design effect of 2.0, or 1.5 when the survey population is under 2,400.
  The decision rules themselves (n and d) are tabulated by survey population N in **Table 11** (printed p. 36),
  computed with the hypergeometric. For large N they are not the smallest binomial sample meeting both conditions:
  for N > 50,000 Table 11 gives 846 / d = 3 (systematic) and 1,692 / d = 6 (cluster), against a binomial minimum
  of 628 / 2 and 1,256 / 4. Section 7.3.5 says how to pick a row when a survey falls short of its sample size.
- EMS (section 6.3.5): a site passes if antigen prevalence is below 2% or microfilaria (Mf) prevalence is below 1%,
  in people aged 20 and older, on the point estimates. The Mf denominator is everyone tested for antigen, and an
  antigen-positive person with no Mf result counts as Mf-positive. The evaluation unit passes only if every site
  passes.
- PVS (chapter 10): no protocol of its own. Targeted PVS surveys reuse the methods above.

A weighted survey also needs design-based bounds. `survey::svyciprop(method = "beta")` does not cap the
Korn-Graubard effective sample size at the actual n, so with very few positives the bound can come out tighter than
a simple random sample of the same size.

**Sampling.** The PVS survey's sampling frame and draw scripts lived in an untracked folder and were lost. Its
inclusion probabilities had to be reconstructed from the delivered sample by rebuilding the frame from
OpenStreetMap and recovering the eligibility rules. A draw made through erifunctions, saving its frame, seed, rules
and probabilities to the research project, would have prevented that.

## Decision

erifunctions owns the generic LF survey pipeline and a standard survey report kit. A study repo keeps only its
`report.qmd`, `config.yml` and study-specific analysis scripts.

This is one decision, ownership; the numbered items below are its scope, not separate decisions. They are kept in
one record because they come from the same two surveys and only make sense together. Where an item makes a choice
of its own (how a WHO rule is encoded, how draws are recorded), that choice gets its own ADR when it is designed.

1. **Pipeline helpers** (issues a-f, i, k, l): ODK form type handling, `eri_odk_codebook()`, the antigen recode,
   `eri_link_by_barcode()`, `eri_dedupe()`, `eri_lf_site_decision()`, `eri_research_pull(pattern =)`, the ODK
   research staging/approval design, and a form-version audit.
2. **Bounds** (g): `eri_prev_ci()` for exact intervals and `eri_prev_bounds()` for survey designs (Korn-Graubard with
   the effective n capped at n, Clopper-Pearson on the Kish effective n, ICC-deflated bounds; one- or two-sided).
3. **WHO decision rules** (q): `eri_lf_tas_decision()` and `eri_lf_ems_decision()`, each returning the result with
   the manual section it implements. The TAS planning size and cut-off come from Table 11 for the survey
   population N; the binomial minimum is reported only as a labelled extra.
4. **Report kit** (h, j, m, n, o, p): a docx survey-report template in `inst/templates/`, `eri_report_render()`,
   `eri_report_lint_numbers()`, `eri_report_check_docx()`, report text helpers and the TOC writer, and
   `eri_research_upload_file()` for rendered documents.
5. **Recorded draws** (r): `eri_draw_srs()` and `eri_draw_clusters()` save the frame snapshot, seed, eligibility
   rules, drawn units and inclusion probabilities to the research project, with a building-frame builder from an
   OpenStreetMap extract clipped to `eri_spatial_load()` boundaries.
6. **Linkage** (s): `eri_link_by_gps()` links forms to sampled units by nearest drawn point within a distance.
7. **Fixes** (t, u): research provenance from `eri_spatial_load(cache = TRUE)`, and the brand theme's default
   x-axis label rotation.
8. **Migration** (v): a guide to replacing a study repo's local copies with the package functions.

The decision-rule functions cite the WHO manual. A change in WHO guidance becomes a package change with a NEWS
entry, not an edit hidden in one report.

## Consequences

- New LF surveys start from `eri_research_scaffold()` and the report template instead of copying a previous
  study repo.
- Existing study repos migrate when they next re-render, then delete their local copies (v).
- Sampling designs become reproducible from Azure: a lost laptop folder no longer loses the design.
- The package takes on survey statistics (bounds, the TAS rule). These need unit tests against known values
  (binomial identities and the rows of WHO Table 11) because a wrong bound changes a programme decision.
- Not in scope: a general survey-analysis framework. erifunctions wraps the `survey` package for the bounds the
  WHO rules need and does not replace it.
- Not in scope: a PVS protocol. WHO has not set one; erifunctions encodes the rules WHO has set and reports which
  one each result is compared with.

## Issues

| Item | Issue |
|------|-------|
| (a) | #407 |
| (b) | #408 |
| (c) | #409 |
| (d) | #410 |
| (e) | #411 |
| (f) | #412 |
| (g) | #413 |
| (h) | #414 |
| (i) | #415 |
| (j) | #416 |
| (k) | #417 |
| (l) | #418 |
| (m) | #419 |
| (n) | #420 |
| (o) | #421 |
| (p) | #422 |
| (q) | #423 |
| (r) | #424 |
| (s) | #425 |
| (t) | #426 |
| (u) | #427 |
| (v) | #428 |
