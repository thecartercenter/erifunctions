# Create, delete, assign, or revoke an ODK app user role

Create, delete, assign, or revoke an ODK app user role

## Usage

``` r
update_odk_app_user_role(
  action,
  con = NULL,
  url = Sys.getenv("ODK_URL"),
  auth = Sys.getenv("ODK_TOKEN"),
  project_id,
  form_id = NULL,
  actor_name = NULL,
  role_id = NULL,
  actor_id = NULL
)
```

## Arguments

- action:

  `chr` One of `"create"`, `"delete"`, `"assign"`, `"revoke"`

- con:

  An `odk_connection` from
  [`init_odk_connection()`](https://thecartercenter.github.io/erifunctions/reference/init_odk_connection.md),
  or `NULL` to use env vars

- url:

  `chr` Server URL (used when `con = NULL`)

- auth:

  `chr` Bearer token (used when `con = NULL`)

- project_id:

  `int` Project ID

- form_id:

  `chr` Form ID; required for `"assign"` and `"revoke"`

- actor_name:

  `chr` Display name; required for `"create"`

- role_id:

  `int` Role ID; required for `"assign"` and `"revoke"`

- actor_id:

  `int` Actor ID; required for `"delete"`, `"assign"`, `"revoke"`

## Value

Named list (for `"create"`) or logical (for all others)

## See also

Other ODK Central functions:
[`download_form_attachments()`](https://thecartercenter.github.io/erifunctions/reference/download_form_attachments.md),
[`download_odk_form()`](https://thecartercenter.github.io/erifunctions/reference/download_odk_form.md),
[`eri_odk_bulk_users()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_bulk_users.md),
[`eri_odk_deregister()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_deregister.md),
[`eri_odk_form_versions()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_form_versions.md),
[`eri_odk_list_registered()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_list_registered.md),
[`eri_odk_purge()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_purge.md),
[`eri_odk_register()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_register.md),
[`eri_odk_sync()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_sync.md),
[`eri_odk_upload()`](https://thecartercenter.github.io/erifunctions/reference/eri_odk_upload.md),
[`list_all_odk_app_users()`](https://thecartercenter.github.io/erifunctions/reference/list_all_odk_app_users.md),
[`list_odk_forms()`](https://thecartercenter.github.io/erifunctions/reference/list_odk_forms.md),
[`list_odk_projects()`](https://thecartercenter.github.io/erifunctions/reference/list_odk_projects.md)
