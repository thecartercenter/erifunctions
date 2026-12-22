# Register an ODK form in the shared Azure registry

Appends a new entry to `odk/registry.yaml` in the `data/` Azure blob.
Errors if the `(server_url, project_id, form_id)` triple is already
active.

## Usage

``` r
eri_odk_register(
  project_id,
  form_id,
  country,
  disease,
  server_url,
  form_display_name = NULL,
  con = NULL,
  data_con = NULL
)
```

## Arguments

- project_id:

  `int` ODK Central project ID.

- form_id:

  `str` ODK Central form ID (xmlFormId).

- country:

  `str` Country code (e.g. `"uga"`). Must be a known ERI country (see
  [`eri_data_model()`](https://thecartercenter.github.io/erifunctions/reference/eri_data_model.md))
  – unknown values error.

- disease:

  `str` Disease name (e.g. `"oncho"`; extensible – unknown values warn).

- server_url:

  `str` ODK Central server URL (e.g. `"https://odk.example.org"`).

- form_display_name:

  `str` or `NULL` Human-readable form name. Defaults to `form_id`.

- con:

  `odk_connection` or `NULL` ODK connection from
  [`init_odk_connection()`](https://thecartercenter.github.io/erifunctions/reference/init_odk_connection.md).
  Not used for registry writes, but included for consistency with other
  ODK functions.

- data_con:

  Azure container object for the `data/` blob. If `NULL`, connects
  automatically.

## Value

The new registry entry (invisibly).

## Details

Both `country` and `disease` are normalized (lowercase + trim) before
being stored, so casing typos like `"UGA"` are silently corrected rather
than erroring or drifting into a differently-cased path later
(ADR-0020).

## See also

Other ODK Central functions:
[`download_form_attachments()`](https://thecartercenter.github.io/erifunctions/reference/download_form_attachments.md),
[`download_odk_form()`](https://thecartercenter.github.io/erifunctions/reference/download_odk_form.md),
[`eri_odk_bulk_users()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_bulk_users.md),
[`eri_odk_deregister()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_deregister.md),
[`eri_odk_form_versions()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_form_versions.md),
[`eri_odk_list_registered()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_list_registered.md),
[`eri_odk_purge()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_purge.md),
[`eri_odk_sync()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_sync.md),
[`eri_odk_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_upload.md),
[`list_all_odk_app_users()`](https://thecartercenter.github.io/erifunctions/reference/list_all_odk_app_users.md),
[`list_odk_forms()`](https://thecartercenter.github.io/erifunctions/reference/list_odk_forms.md),
[`list_odk_projects()`](https://thecartercenter.github.io/erifunctions/reference/list_odk_projects.md),
[`update_odk_app_user_role()`](https://thecartercenter.github.io/erifunctions/reference/update_odk_app_user_role.md)

## Examples

``` r
if (FALSE) { # \dontrun{
eri_odk_register(
  project_id = 7, form_id = "RiverProspection",
  country = "uga", disease = "oncho",
  server_url = "https://odk.example.org"
)
} # }
```
