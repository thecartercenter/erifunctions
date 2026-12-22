# Link survey forms to sampled units by GPS

Finds, for each form, the nearest sampled unit and links the two when
they are within `max_dist` metres. Distances are great-circle metres on
WGS84 (computed by sf with s2). The function does not choose between
competing forms: units with more than one linked form are listed for
review, as are forms with no unit close enough or no GPS.

## Usage

``` r
eri_link_by_gps(
  forms,
  units,
  unit_id,
  max_dist = 50,
  form_id = NULL,
  form_coords = c("lon", "lat"),
  unit_coords = c("lon", "lat")
)
```

## Arguments

- forms:

  Survey forms: an `sf` point object, or a data frame with longitude and
  latitude columns named in `form_coords`.

- units:

  Sampled units, such as the units of a recorded draw
  ([`eri_draw_read()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_read.md)):
  an `sf` point object, or a data frame with the columns named in
  `unit_coords`. Every unit needs a location and a unique id.

- unit_id:

  `chr` Column of `units` that identifies a unit.

- max_dist:

  `num` Largest distance, in metres, at which a form is linked. Default
  50.

- form_id:

  `chr` or `NULL`. Column of `forms` that identifies a form, used in the
  list of units with more than one form. `NULL` (default) uses the row
  number.

- form_coords, unit_coords:

  `chr` Longitude and latitude columns, in that order, for a data frame
  input (WGS84 decimal degrees). Ignored for `sf` input.

## Value

An `eri_gps_link` object, a list with:

- `links`: every form, as a tibble, with `gps_unit` (the nearest unit),
  `gps_dist_m` (metres to it) and `gps_status`: `"linked"`, `"too_far"`
  (nearest unit beyond `max_dist`) or `"no_gps"`. `gps_unit` and
  `gps_dist_m` are kept for `"too_far"` forms, to help review.

- `unmatched`: the rows of `links` that are not `"linked"`.

- `multiple`: units with more than one linked form: `gps_unit`,
  `n_forms` and `forms` (the form ids, comma-separated).

- `max_dist`: the distance used.

## Examples

``` r
units <- data.frame(unit = c("u1", "u2"), lon = c(-72.70, -72.71), lat = c(18.45, 18.46))
forms <- data.frame(key = c("f1", "f2", "f3"), lon = c(-72.7001, -72.7002, -72.80),
                    lat = c(18.4501, 18.4500, 18.50))
lk <- eri_link_by_gps(forms, units, unit_id = "unit", form_id = "key")
lk
#> GPS link within 50 m: 3 forms.
#> • Linked: 2
#> • Nearest unit too far: 1
#> • No GPS: 0
#> • Units with more than one form: 1
lk$links
#> # A tibble: 3 × 6
#>   key     lon   lat gps_unit gps_dist_m gps_status
#>   <chr> <dbl> <dbl> <chr>         <dbl> <chr>     
#> 1 f1    -72.7  18.5 u1             15.3 linked    
#> 2 f2    -72.7  18.4 u1             21.1 linked    
#> 3 f3    -72.8  18.5 u2          10482.  too_far   
```
