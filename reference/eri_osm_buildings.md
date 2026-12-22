# Build a building frame from an OpenStreetMap extract

Reads the buildings (closed ways and relations tagged `building`) from
an OpenStreetMap extract, for example a country `.osm.pbf` from
Geofabrik, and keeps those inside `boundary`. Each building keeps its
OSM id, version and edit time, so the frame records exactly which edit
of the map it used. Pass the result to
[`eri_draw_srs()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_srs.md)
or
[`eri_draw_clusters()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_clusters.md):
the draw saves the frame and the extract's details with it.

## Usage

``` r
eri_osm_buildings(pbf, boundary = NULL)
```

## Arguments

- pbf:

  `chr` Path to an OpenStreetMap extract (`.osm.pbf` or `.osm`).

- boundary:

  `sf` or `NULL` Polygons to keep buildings inside, such as a study area
  from
  [`eri_spatial_load()`](https://thecartercenter.github.io/erifunctions/reference/eri_spatial_load.md).
  A building is kept when a point on its surface falls inside. `NULL`
  keeps every building in the extract.

## Value

An `sf` of building polygons (WGS 84) with columns `osm_id` (`"w123"`
for a way, `"r123"` for a relation), `osm_version`, `osm_timestamp`,
`building`, and `lon` / `lat` of a point on each building's surface.
Attribute `"eri_source"` records the extract's file name, MD5, newest
edit time and the GDAL version.

## Details

Reading uses GDAL's OSM driver through `sf`, with the package's
`inst/gdal/osmconf.ini` (GDAL's default with `osm_version` and
`osm_timestamp` switched on).

## See also

Other recorded draws:
[`eri_draw_clusters()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_clusters.md),
[`eri_draw_read()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_read.md),
[`eri_draw_replay()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_replay.md),
[`eri_draw_srs()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_srs.md)

## Examples

``` r
if (FALSE) { # \dontrun{
sw <- eri_spatial_load("dr", level = 2) |> dplyr::filter(adm2_name %in% c("Barahona", "Bahoruco"))
buildings <- eri_osm_buildings("dominican-republic-latest.osm.pbf", boundary = sw)
} # }
```
