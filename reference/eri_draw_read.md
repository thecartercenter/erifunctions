# Read a recorded draw

Read a recorded draw

## Usage

``` r
eri_draw_read(label, path = getwd())
```

## Arguments

- label:

  `chr` The draw's label.

- path:

  `chr` Project root. The draw's files must be in `sampling/<label>/`;
  pull them with
  [`eri_research_pull()`](https://thecartercenter.github.io/erifunctions/reference/eri_research_pull.md)
  from the Azure path in `research.yaml` if they are not.

## Value

A list: `spec` (the contents of `draw.yaml`), `frame` (the frame
snapshot, with columns `.eligible` and `.excluded`) and `units` (the
drawn units).

## See also

Other recorded draws:
[`eri_draw_clusters()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_clusters.md),
[`eri_draw_replay()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_replay.md),
[`eri_draw_srs()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_srs.md),
[`eri_osm_buildings()`](https://thecartercenter.github.io/erifunctions/reference/eri_osm_buildings.md)
