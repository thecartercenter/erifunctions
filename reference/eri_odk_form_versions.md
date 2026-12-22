# Audit the published versions of an ODK form

Surveys change forms during fieldwork. This lists every published
version of a form, counts the submissions made on each, and shows which
questions were added, removed or changed type from one version to the
next, so you can see which records used which questions. It reports; it
does not judge what matters for the analysis.

## Usage

``` r
eri_odk_form_versions(
  con = NULL,
  url = Sys.getenv("ODK_URL"),
  auth = Sys.getenv("ODK_TOKEN"),
  project_id,
  form_id
)
```

## Arguments

- con:

  An `odk_connection` from
  [`init_odk_connection()`](https://thecartercenter.github.io/erifunctions/reference/init_odk_connection.md),
  or `NULL` to use env vars

- url:

  `chr` Server URL (used when `con = NULL`)

- auth:

  `chr` Bearer token (used when `con = NULL`)

- project_id:

  `int` Project ID from
  [`list_odk_projects()`](https://thecartercenter.github.io/erifunctions/reference/list_odk_projects.md)

- form_id:

  `chr` Form ID from
  [`list_odk_forms()`](https://thecartercenter.github.io/erifunctions/reference/list_odk_forms.md)

## Value

A list of class `eri_odk_form_versions` with three tibbles:

- `versions`: one row per version, oldest first: `version`,
  `published_at`, `n_fields`, `n_submissions`, and `current` (`TRUE` for
  the version now published). A version that has submissions but is not
  in the published list (for example one made from a draft) is listed
  with `published_at = NA`, and submissions with no recorded version
  under `"(unknown)"`.

- `changes`: one row per question that changed between consecutive
  published versions: `from_version`, `to_version`, `path`, `change`
  (`"added"`, `"removed"` or `"type changed"`), `type_from`, `type_to`.

- `fields`: every version's questions: `version`, `path`, `type`,
  `select_multiple`.

## Details

It reads ODK Central's `/versions` and `/versions/{version}/fields`
endpoints and each submission's `formVersion` from the OData feed.
Nothing is written.

## See also

Other ODK Central functions:
[`download_form_attachments()`](https://thecartercenter.github.io/erifunctions/reference/download_form_attachments.md),
[`download_odk_form()`](https://thecartercenter.github.io/erifunctions/reference/download_odk_form.md),
[`eri_odk_bulk_users()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_bulk_users.md),
[`eri_odk_deregister()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_deregister.md),
[`eri_odk_list_registered()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_list_registered.md),
[`eri_odk_purge()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_purge.md),
[`eri_odk_register()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_register.md),
[`eri_odk_sync()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_sync.md),
[`eri_odk_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_upload.md),
[`list_all_odk_app_users()`](https://thecartercenter.github.io/erifunctions/reference/list_all_odk_app_users.md),
[`list_odk_forms()`](https://thecartercenter.github.io/erifunctions/reference/list_odk_forms.md),
[`list_odk_projects()`](https://thecartercenter.github.io/erifunctions/reference/list_odk_projects.md),
[`update_odk_app_user_role()`](https://thecartercenter.github.io/erifunctions/reference/update_odk_app_user_role.md)

## Examples

``` r
if (FALSE) { # \dontrun{
audit <- eri_odk_form_versions(project_id = 5, form_id = "tas3_household")
audit$versions
audit$changes
} # }
```
