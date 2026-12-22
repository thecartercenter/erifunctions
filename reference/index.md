# Package index

## Start here

Run these first, and reach for them whenever you’re not sure what to
call next. eri_do() is the guided front door – pick a country and a
file, answer a few prompts, and it runs the pipeline for you.
eri_guide() is deprecated in its favor (see its own page);
eri_task_map() is the plain browsing list, for when you’re calling the
pieces yourself.

- [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)
  **\[experimental\]** : Bring a monthly report into the system,
  interactively (the guided console front door)

- [`eri_guide()`](https://thecartercenter.github.io/erifunctions/reference/eri_guide.md)
  **\[deprecated\]** :

  Look up a task's call and guide (deprecated; use
  [`eri_do()`](https://thecartercenter.github.io/erifunctions/reference/eri_do.md)
  or
  [`eri_task_map()`](https://thecartercenter.github.io/erifunctions/reference/eri_task_map.md))

- [`eri_task_map()`](https://thecartercenter.github.io/erifunctions/reference/eri_task_map.md)
  **\[experimental\]** : Show the task registry: what are you trying to
  do?

- [`eri_data_model()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_model.md)
  **\[experimental\]** : Show the data-addressing model: known sources,
  measures and formats

- [`eri_data_path()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_path.md)
  **\[experimental\]** : Build a canonical blob path in the data/
  container

- [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)
  **\[experimental\]** : Interactively review and resolve a CMR
  workbook's DQ flags, then approve

- [`eri_verbosity()`](https://thecartercenter.github.io/erifunctions/reference/eri_verbosity.md)
  : Control how much erifunctions prints to the console

## Connections & authentication

Authenticate to Azure, ODK, SharePoint, and Teams.

- [`get_azure_storage_connection()`](https://thecartercenter.github.io/erifunctions/reference/get_azure_storage_connection.md)
  : Validate connection to Azure
- [`init_odk_connection()`](https://thecartercenter.github.io/erifunctions/reference/init_odk_connection.md)
  : Initialize an ODK Central connection
- [`eri_sharepoint_connect()`](https://thecartercenter.github.io/erifunctions/reference/eri_sharepoint_connect.md)
  : Connect to a SharePoint site
- [`get_teams_connection()`](https://thecartercenter.github.io/erifunctions/reference/get_teams_connection.md)
  : Connect to Microsoft Teams via the Graph API

## Files in Azure

Read, write, list, and manage files at any path — the layer everything
else builds on.

- [`eri_data_path()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_path.md)
  **\[experimental\]** : Build a canonical blob path in the data/
  container
- [`eri_read()`](https://thecartercenter.github.io/erifunctions/reference/eri_read.md)
  **\[experimental\]** : Read a file
- [`eri_write()`](https://thecartercenter.github.io/erifunctions/reference/eri_write.md)
  **\[experimental\]** : Write an object to a file
- [`eri_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_upload.md)
  **\[experimental\]** : Upload any local file to Azure
- [`eri_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_list.md)
  **\[experimental\]** : List files in a directory
- [`eri_file_exists()`](https://thecartercenter.github.io/erifunctions/reference/eri_file_exists.md)
  **\[experimental\]** : Check whether a file exists
- [`eri_dir_exists()`](https://thecartercenter.github.io/erifunctions/reference/eri_dir_exists.md)
  **\[experimental\]** : Check whether a directory exists
- [`eri_dir_create()`](https://thecartercenter.github.io/erifunctions/reference/eri_dir_create.md)
  **\[experimental\]** : Create a directory
- [`eri_delete()`](https://thecartercenter.github.io/erifunctions/reference/eri_delete.md)
  **\[experimental\]** : Delete a file
- [`eri_dir_delete()`](https://thecartercenter.github.io/erifunctions/reference/eri_dir_delete.md)
  **\[experimental\]** : Delete a directory
- [`erifunctions_io()`](https://thecartercenter.github.io/erifunctions/reference/erifunctions_io.md)
  **\[experimental\]** : Legacy I/O handler for the erifunctions data
  interface
- [`azure_io()`](https://thecartercenter.github.io/erifunctions/reference/azure_io.md)
  : Helper function to read and write key data to the Azure environment

## The pipeline: raw → staged → processed

Every route ends at eri_approve()/eri_approve_cmr(); nothing reaches
processed/ without one of them. Start with the guided review & handback
trio (eri_dq_review, eri_cmr_dq_report, eri_dq_export); the rest are
generic ingest/approval, then CMR-specific routing.

- [`eri_dq_review()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review.md)
  **\[experimental\]** : Interactively review and resolve a CMR
  workbook's DQ flags, then approve

- [`eri_dq_review_note()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_review_note.md)
  **\[experimental\]** : Log a free-text note against a CMR period,
  outside of any single DQ flag

- [`eri_cmr_dq_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_dq_report.md)
  **\[experimental\]** : Run and log DQ checks for a whole CMR workbook,
  one combined report

- [`eri_dq_export()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_export.md)
  : Export a DQ flag report to HTML or markdown

- [`eri_ingest()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest.md)
  **\[experimental\]** : Ingest a local data file: DQ-check and stage it

- [`eri_stage()`](https://thecartercenter.github.io/erifunctions/reference/eri_stage.md)
  **\[experimental\]** : Stage intermediate pipeline output into the
  data/ blob

- [`eri_approve()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve.md)
  **\[experimental\]** : Approve staged data and promote it to processed

- [`eri_trigger()`](https://thecartercenter.github.io/erifunctions/reference/eri_trigger.md)
  **\[deprecated\]** : Trigger a registered GitHub Actions pipeline

- [`eri_ingest_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_ingest_cmr.md)
  **\[experimental\]** : Read and parse a CMR monthly report Excel file

- [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)
  **\[experimental\]** : Split a CMR monthly report into per-disease,
  per-measure staged datasets

- [`eri_stage_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_stage_cmr.md)
  **\[experimental\]** : Stage CMR monthly report files into the data/
  blob

- [`eri_cmr_last_plan()`](https://thecartercenter.github.io/erifunctions/reference/eri_cmr_last_plan.md)
  **\[experimental\]** :

  Reconstruct a past
  [`eri_split_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_split_cmr.md)
  run's routing plan

- [`eri_approve_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_approve_cmr.md)
  **\[experimental\]** : Approve every disease/measure one CMR workbook
  routed to, in one call

- [`load_cmr_schema()`](https://thecartercenter.github.io/erifunctions/reference/load_cmr_schema.md)
  **\[experimental\]** : Load a CMR country schema

## The data-quality engine

The scriptable core under eri_dq_review() — running checks
(run_dq_checks and the anomaly detectors), then the DQ schemas that
define them (view, override, submit).

- [`run_dq_checks()`](https://thecartercenter.github.io/erifunctions/reference/run_dq_checks.md)
  : Run data quality checks on surveillance data
- [`print(`*`<dq_result>`*`)`](https://thecartercenter.github.io/erifunctions/reference/dq_result-methods.md)
  [`summary(`*`<dq_result>`*`)`](https://thecartercenter.github.io/erifunctions/reference/dq_result-methods.md)
  : S3 methods for dq_result objects
- [`dq_report()`](https://thecartercenter.github.io/erifunctions/reference/dq_report.md)
  : Print a formatted DQ summary report
- [`add_anomaly_pct_change()`](https://thecartercenter.github.io/erifunctions/reference/add_anomaly_pct_change.md)
  **\[experimental\]** : Flag rows with unusual period-over-period
  percent change
- [`add_anomaly_gaps()`](https://thecartercenter.github.io/erifunctions/reference/add_anomaly_gaps.md)
  **\[experimental\]** : Flag missing time periods in surveillance data
- [`add_anomaly_consistency()`](https://thecartercenter.github.io/erifunctions/reference/add_anomaly_consistency.md)
  **\[experimental\]** : Flag cross-field consistency violations defined
  in a schema
- [`add_anomaly_spatial()`](https://thecartercenter.github.io/erifunctions/reference/add_anomaly_spatial.md)
  **\[experimental\]** : Validate admin unit names against a spatial
  reference
- [`load_dq_schema()`](https://thecartercenter.github.io/erifunctions/reference/load_dq_schema.md)
  : Load a DQ schema
- [`eri_dq_schema_path()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_schema_path.md)
  **\[experimental\]** : Resolve the local file path of the currently
  active DQ schema
- [`eri_dq_schema_status()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_schema_status.md)
  **\[experimental\]** : List local DQ schema overrides
- [`eri_dq_schema_edit()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_schema_edit.md)
  **\[experimental\]** : Fork the active DQ schema into a local,
  editable override
- [`eri_dq_schema_reset()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_schema_reset.md)
  **\[experimental\]** : Delete a local DQ schema override
- [`eri_dq_schema_submit()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_schema_submit.md)
  **\[experimental\]** : Submit a local DQ schema override for a
  maintainer to fold in

## Catalog & querying

What approved data exists, and SQL across it.

- [`eri_catalog_register()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_register.md)
  : Register a processed-layer file in the data catalog
- [`eri_catalog_remove()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_remove.md)
  : Remove a file's entry from the data catalog
- [`eri_catalog_query()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_query.md)
  : Query the data catalog
- [`eri_catalog_verify()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_verify.md)
  : Verify that catalog entries still exist in Azure
- [`eri_catalog_rebuild()`](https://thecartercenter.github.io/erifunctions/reference/eri_catalog_rebuild.md)
  : Rebuild the data catalog by scanning the processed layer
- [`eri_query()`](https://thecartercenter.github.io/erifunctions/reference/eri_query.md)
  : Query processed data with SQL (serverless DuckDB)

## Dataset comparison & cutover

Diff a new dataset against a reference, dirty clean data, and gate the
cutover.

- [`eri_compare()`](https://thecartercenter.github.io/erifunctions/reference/eri_compare.md)
  : Reconcile two datasets and report the differences
- [`eri_inject_anomalies()`](https://thecartercenter.github.io/erifunctions/reference/eri_inject_anomalies.md)
  : Inject controllable anomalies into a clean dataset
- [`eri_simulate_check()`](https://thecartercenter.github.io/erifunctions/reference/eri_simulate_check.md)
  : Confirm the cutover comparison catches injected divergence
- [`eri_cutover_check()`](https://thecartercenter.github.io/erifunctions/reference/eri_cutover_check.md)
  : Compare a stream's period and record it in the cutover ledger
- [`eri_cutover_status()`](https://thecartercenter.github.io/erifunctions/reference/eri_cutover_status.md)
  : Report a stream's cutover readiness from the ledger

## Flags, logs & audit

The durable record behind the pipeline: persist DQ flags, triage and
close the backlog, and reconstruct what happened to any dataset.

- [`eri_dq_log()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_log.md)
  : Persist data-quality flags to the log backlog

- [`eri_dq_flag_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_flag_resolve.md)
  **\[experimental\]** :

  Triage a single DQ flag within a logged
  [`eri_dq_log()`](https://thecartercenter.github.io/erifunctions/reference/eri_dq_log.md)
  entry

- [`eri_logs()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs.md)
  : List the operation / DQ log backlog for triage

- [`eri_logs_resolve()`](https://thecartercenter.github.io/erifunctions/reference/eri_logs_resolve.md)
  : Mark a log entry as handled

- [`eri_audit()`](https://thecartercenter.github.io/erifunctions/reference/eri_audit.md)
  **\[experimental\]** : Reconstruct a chronological audit trail for a
  dataset

- [`print(`*`<eri_audit_trail>`*`)`](https://thecartercenter.github.io/erifunctions/reference/print.eri_audit_trail.md)
  :

  Print method for an `eri_audit_trail`

## ODK

Registry & sync (register, deregister, list, sync, upload) first, then
survey monitoring, then browsing/downloading from the server, then user
admin.

- [`eri_odk_register()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_register.md)
  : Register an ODK form in the shared Azure registry
- [`eri_odk_deregister()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_deregister.md)
  : Deregister an ODK form from the shared Azure registry
- [`eri_odk_purge()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_purge.md)
  : Permanently remove an ODK form from the shared Azure registry
- [`eri_odk_list_registered()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_list_registered.md)
  : List all actively registered ODK forms
- [`eri_odk_sync()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_sync.md)
  : Sync an ODK form's submissions to Azure
- [`eri_odk_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_upload.md)
  : Bulk-create ODK Central submissions from a tabular extract
- [`eri_survey_status()`](https://thecartercenter.github.io/erifunctions/reference/eri_survey_status.md)
  : ODK form submission metrics
- [`print(`*`<survey_status>`*`)`](https://thecartercenter.github.io/erifunctions/reference/print.survey_status.md)
  : Print method for survey_status objects
- [`list_odk_projects()`](https://thecartercenter.github.io/erifunctions/reference/list_odk_projects.md)
  : List ODK projects
- [`list_odk_forms()`](https://thecartercenter.github.io/erifunctions/reference/list_odk_forms.md)
  : List ODK forms within a project
- [`download_odk_form()`](https://thecartercenter.github.io/erifunctions/reference/download_odk_form.md)
  : Download all submissions from an ODK form
- [`eri_odk_form_versions()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_form_versions.md)
  : Audit the published versions of an ODK form
- [`download_form_attachments()`](https://thecartercenter.github.io/erifunctions/reference/download_form_attachments.md)
  : Download all media attachments from an ODK form
- [`eri_odk_bulk_users()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_bulk_users.md)
  : Manage ODK app users in bulk from a validated CSV
- [`list_all_odk_app_users()`](https://thecartercenter.github.io/erifunctions/reference/list_all_odk_app_users.md)
  : List all app users in an ODK project
- [`list_odk_form_users()`](https://thecartercenter.github.io/erifunctions/reference/list_odk_form_users.md)
  : List users assigned to an ODK form
- [`update_odk_app_user_role()`](https://thecartercenter.github.io/erifunctions/reference/update_odk_app_user_role.md)
  : Create, delete, assign, or revoke an ODK app user role

## Spatial

Admin boundaries, LandScan population, spatial joins, linking survey
forms to sampled units by GPS, and reconciling free-text place names
(eri_spatial_reconcile) to admin units.

- [`eri_spatial_load()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_load.md)
  : Load admin boundary from Azure

- [`eri_spatial_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_upload.md)
  : Upload a new admin boundary shapefile to Azure

- [`eri_spatial_promote()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_promote.md)
  :

  Promote a research-project boundary to the canonical `/spatial` store

- [`eri_spatial_join()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_join.md)
  : Join point data to admin boundaries

- [`eri_link_by_gps()`](https://thecartercenter.github.io/erifunctions/reference/eri_link_by_gps.md)
  : Link survey forms to sampled units by GPS

- [`eri_spatial_reconcile()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_reconcile.md)
  : Reconcile free-text place names to canonical admin units

- [`eri_spatial_pop()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_pop.md)
  : Extract population from LandScan into spatial polygons

- [`eri_bbox_expand()`](https://thecartercenter.github.io/erifunctions/reference/eri_bbox_expand.md)
  : Expand a bounding box by a distance in metres

- [`eri_landscan_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_landscan_upload.md)
  : Upload a LandScan population raster to Azure

- [`eri_landscan_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_landscan_list.md)
  : List LandScan rasters available in Azure

## Epi analytics

Time, incidence & curves (disease-agnostic) first, then the LF- and
oncho-specific functions.

- [`eri_incidence_rate()`](https://thecartercenter.github.io/erifunctions/reference/eri_incidence_rate.md)
  : Compute incidence rate per population
- [`eri_case_summary()`](https://thecartercenter.github.io/erifunctions/reference/eri_case_summary.md)
  : Summarise case data by grouping columns
- [`eri_epidemic_curve()`](https://thecartercenter.github.io/erifunctions/reference/eri_epidemic_curve.md)
  : Standard epidemic curve
- [`eri_epiweek_date()`](https://thecartercenter.github.io/erifunctions/reference/eri_epiweek_date.md)
  : Convert CDC epiweek and year to a Date
- [`eri_study_week()`](https://thecartercenter.github.io/erifunctions/reference/eri_study_week.md)
  : Calculate study week relative to an index date
- [`eri_date_to_epiweek()`](https://thecartercenter.github.io/erifunctions/reference/eri_date_to_epiweek.md)
  : Convert a Date to a CDC epiweek number
- [`eri_epiweek_range()`](https://thecartercenter.github.io/erifunctions/reference/eri_epiweek_range.md)
  : Filter data to an epiweek range
- [`eri_lf_pooled_prev()`](https://thecartercenter.github.io/erifunctions/reference/eri_lf_pooled_prev.md)
  : Pooled prevalence estimator for LF antigen surveys
- [`eri_lf_program_levels()`](https://thecartercenter.github.io/erifunctions/reference/eri_lf_program_levels.md)
  : Standard LF programme status levels
- [`eri_lf_tas_summary()`](https://thecartercenter.github.io/erifunctions/reference/eri_lf_tas_summary.md)
  : Summarise LF TAS antigen test results
- [`eri_lf_status_map()`](https://thecartercenter.github.io/erifunctions/reference/eri_lf_status_map.md)
  : LF programme status choropleth map
- [`eri_oncho_program_levels()`](https://thecartercenter.github.io/erifunctions/reference/eri_oncho_program_levels.md)
  : OEPA onchocerciasis program status levels
- [`eri_oncho_status_map()`](https://thecartercenter.github.io/erifunctions/reference/eri_oncho_status_map.md)
  : Choropleth map of OEPA oncho program status by focus

## Reporting & visual style

Brand/themes/colors, then tables & maps, then Excel workbooks, then HTML
& PowerPoint.

- [`eri_brand_colors()`](https://thecartercenter.github.io/erifunctions/reference/eri_brand_colors.md)
  : Carter Center brand colour palette
- [`eri_brand_ggplot_theme()`](https://thecartercenter.github.io/erifunctions/reference/eri_brand_ggplot_theme.md)
  : ERI-branded ggplot2 theme
- [`eri_color_scheme()`](https://thecartercenter.github.io/erifunctions/reference/eri_color_scheme.md)
  : ERI standard colour schemes
- [`eri_plot_theme()`](https://thecartercenter.github.io/erifunctions/reference/eri_plot_theme.md)
  : ERI standard ggplot2 themes
- [`eri_table()`](https://thecartercenter.github.io/erifunctions/reference/eri_table.md)
  : ERI-branded formatted table
- [`eri_map_choropleth()`](https://thecartercenter.github.io/erifunctions/reference/eri_map_choropleth.md)
  : Choropleth map from a shapefile and data frame
- [`eri_map_incidence()`](https://thecartercenter.github.io/erifunctions/reference/eri_map_incidence.md)
  : Incidence choropleth map
- [`eri_map_points()`](https://thecartercenter.github.io/erifunctions/reference/eri_map_points.md)
  : Point overlay map
- [`eri_map_inset()`](https://thecartercenter.github.io/erifunctions/reference/eri_map_inset.md)
  : Add an inset reference map to a main map
- [`eri_report_excel()`](https://thecartercenter.github.io/erifunctions/reference/eri_report_excel.md)
  : Write a multi-sheet ERI-branded Excel report
- [`eri_wb_create()`](https://thecartercenter.github.io/erifunctions/reference/eri_wb_create.md)
  : Create an ERI-branded Excel workbook
- [`eri_wb_add_sheet()`](https://thecartercenter.github.io/erifunctions/reference/eri_wb_add_sheet.md)
  : Add a styled data sheet to an ERI workbook
- [`eri_wb_save()`](https://thecartercenter.github.io/erifunctions/reference/eri_wb_save.md)
  : Save an ERI workbook to disk
- [`eri_report_html()`](https://thecartercenter.github.io/erifunctions/reference/eri_report_html.md)
  : Render an ERI-branded self-contained HTML report
- [`eri_report_qmd_template()`](https://thecartercenter.github.io/erifunctions/reference/eri_report_qmd_template.md)
  : Copy the bundled ERI report Quarto template
- [`eri_pptx_create()`](https://thecartercenter.github.io/erifunctions/reference/eri_pptx_create.md)
  : Create an ERI-branded PowerPoint presentation
- [`eri_pptx_add_title()`](https://thecartercenter.github.io/erifunctions/reference/eri_pptx_add_title.md)
  : Add a title slide to an ERI PowerPoint
- [`eri_pptx_add_section()`](https://thecartercenter.github.io/erifunctions/reference/eri_pptx_add_section.md)
  : Add a section divider slide to an ERI PowerPoint
- [`eri_pptx_add_table()`](https://thecartercenter.github.io/erifunctions/reference/eri_pptx_add_table.md)
  : Add a data table slide to an ERI PowerPoint
- [`eri_pptx_add_plot()`](https://thecartercenter.github.io/erifunctions/reference/eri_pptx_add_plot.md)
  : Add a ggplot figure slide to an ERI PowerPoint
- [`eri_pptx_save()`](https://thecartercenter.github.io/erifunctions/reference/eri_pptx_save.md)
  : Save an ERI PowerPoint to disk

## Research projects & artifacts

Project lifecycle (scaffold, track provenance, snapshot) first, then
artifacts & templates.

- [`eri_research_init()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_init.md)
  : Initialise a new research project
- [`eri_research_scaffold()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_scaffold.md)
  : Scaffold a new research-project repository
- [`eri_research_resume()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_resume.md)
  : Resume a research project session
- [`eri_research_log()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_log.md)
  : Add an entry to the research lab notebook
- [`eri_research_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_list.md)
  : List all research projects in Azure
- [`eri_research_pull()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_pull.md)
  : Pull data from Azure into a research project
- [`eri_research_status()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_status.md)
  : Report the data state of a research project
- [`eri_research_upload_figure()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_upload_figure.md)
  : Upload a figure to the research project outputs in Azure
- [`eri_research_upload_output()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_upload_output.md)
  : Upload an R object to the research project outputs in Azure
- [`eri_research_snapshot()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_snapshot.md)
  : Snapshot the full research project data directory to Azure
- [`eri_research_tag()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_tag.md)
  : Tag a reproducible, citable version of a research project
- [`eri_artifact_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_artifact_upload.md)
  : Upload a non-standard reference file to the artifact registry
- [`eri_artifact_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_artifact_list.md)
  : List registered artifacts
- [`eri_artifact_pull()`](https://thecartercenter.github.io/erifunctions/reference/eri_artifact_pull.md)
  : Download an artifact from the registry to a local destination
- [`eri_artifact_archive()`](https://thecartercenter.github.io/erifunctions/reference/eri_artifact_archive.md)
  : Archive an artifact (soft-delete)
- [`eri_template_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_template_list.md)
  : List available Quarto and R templates
- [`eri_template_pull()`](https://thecartercenter.github.io/erifunctions/reference/eri_template_pull.md)
  : Copy a template to a local destination
- [`eri_template_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_template_upload.md)
  : Upload a custom template to Azure

## Sampling draws

Draw a sample through erifunctions so the frame, seed, design and
inclusion probabilities are saved with the research project and the draw
can be re-derived (ADR-0030).

- [`eri_osm_buildings()`](https://thecartercenter.github.io/erifunctions/reference/eri_osm_buildings.md)
  : Build a building frame from an OpenStreetMap extract
- [`eri_draw_srs()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_srs.md)
  : Draw a simple random sample and record it in the research project
- [`eri_draw_clusters()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_clusters.md)
  : Draw a cluster sample and record it in the research project
- [`eri_draw_read()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_read.md)
  : Read a recorded draw
- [`eri_draw_replay()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_replay.md)
  : Re-derive a recorded draw and check it matches

## Collaboration: SharePoint, Teams & feedback

Share files via SharePoint, post notifications to Teams, and file/triage
the team’s internal feedback log.

- [`eri_sharepoint_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_sharepoint_list.md)
  : List files in a SharePoint document library folder
- [`eri_sharepoint_read()`](https://thecartercenter.github.io/erifunctions/reference/eri_sharepoint_read.md)
  : Read a file from SharePoint into R
- [`eri_sharepoint_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_sharepoint_upload.md)
  : Upload a local file to a SharePoint document library
- [`eri_teams_send()`](https://thecartercenter.github.io/erifunctions/reference/eri_teams_send.md)
  : Send a message to Microsoft Teams
- [`eri_notify_dq()`](https://thecartercenter.github.io/erifunctions/reference/eri_notify_dq.md)
  : Send a DQ result summary to Microsoft Teams
- [`eri_feedback()`](https://thecartercenter.github.io/erifunctions/reference/eri_feedback.md)
  : Log a piece of feedback to the shared ticket log
- [`eri_feedback_list()`](https://thecartercenter.github.io/erifunctions/reference/eri_feedback_list.md)
  : List logged feedback
- [`eri_feedback_status()`](https://thecartercenter.github.io/erifunctions/reference/eri_feedback_status.md)
  : Move a feedback ticket through the triage lifecycle
- [`eri_feedback_board()`](https://thecartercenter.github.io/erifunctions/reference/eri_feedback_board.md)
  : Summarise the feedback backlog by status
- [`eri_feedback_report()`](https://thecartercenter.github.io/erifunctions/reference/eri_feedback_report.md)
  : Write a weekly feedback report (HTML or markdown)

## Onboarding new programs

Scaffold schemas and Azure directories for a new country, disease, or
CMR.

- [`eri_onboard_country()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_country.md)
  : Scaffold a new country/disease surveillance setup
- [`eri_onboard_disease()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_disease.md)
  : Scaffold DQ schema YAML files for a new disease program
- [`eri_onboard_cmr()`](https://thecartercenter.github.io/erifunctions/reference/eri_onboard_cmr.md)
  : Scaffold a new country CMR schema
- [`eri_schema_validate()`](https://thecartercenter.github.io/erifunctions/reference/eri_schema_validate.md)
  : Validate a local DQ schema YAML file
