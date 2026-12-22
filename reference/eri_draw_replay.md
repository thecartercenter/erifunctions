# Re-derive a recorded draw and check it matches

Reads a draw's saved files from the project, re-evaluates its
eligibility rule on the frame snapshot, draws again with the recorded
seed and design, and checks that the same units come out with the same
inclusion probabilities. Run it to show a design can be reproduced, or
after upgrading R or the `sampling` package.

## Usage

``` r
eri_draw_replay(label, path = getwd())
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

`TRUE` invisibly when the draw reproduces; an error saying what differs
otherwise.

## See also

Other recorded draws:
[`eri_draw_clusters()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_clusters.md),
[`eri_draw_read()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_read.md),
[`eri_draw_srs()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_srs.md),
[`eri_osm_buildings()`](https://thecartercenter.github.io/erifunctions/reference/eri_osm_buildings.md)
