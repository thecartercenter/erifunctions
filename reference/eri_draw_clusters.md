# Draw a cluster sample and record it in the research project

Draws `n_clusters` clusters in each stratum, either with equal
probability or with probability proportional to a size measure
(systematic PPS on the frame's cluster order), and optionally
`units_per_cluster` units in each drawn cluster. The draw is saved to
the research project as for
[`eri_draw_srs()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_srs.md).

## Usage

``` r
eri_draw_clusters(
  frame,
  cluster,
  n_clusters,
  label,
  seed,
  size = NULL,
  units_per_cluster = NULL,
  id = NULL,
  strata = NULL,
  eligible = NULL,
  exclude = NULL,
  phase = 1L,
  path = getwd(),
  dry_run = FALSE,
  data_con = NULL
)
```

## Arguments

- frame:

  `data.frame` or `sf` The sampling frame, one row per unit. Its row
  order is kept.

- cluster:

  `chr` Column that identifies a cluster.

- n_clusters:

  `int` Clusters to draw: one number for every stratum, or a named
  vector with one entry per stratum.

- label:

  `chr` Name of the draw, used as its folder name (letters, digits, `-`
  and `_`). A label can be used once per project.

- seed:

  `int` Random seed. Record it in the protocol too.

- size:

  `chr` or `NULL` Size measure for PPS: a numeric column, summed over a
  cluster's eligible rows, or `".units"` for the count of its eligible
  rows. `NULL` draws clusters with equal probability.

- units_per_cluster:

  `int` or `NULL` Units to draw at random in each drawn cluster. A
  cluster with fewer eligible units gives all of them. `NULL` returns
  the drawn clusters.

- id:

  `chr` or `NULL` Column that identifies a unit. Needed for a second
  stage.

- strata:

  `chr` or `NULL` Column holding each unit's stratum.

- eligible:

  An expression evaluated on `frame`, `TRUE` for eligible rows, for
  example `building %in% c("house", "yes") & area_m2 >= 20`. It may use
  the frame's columns and literal values only, so that it can be
  re-evaluated from `draw.yaml`. `NULL` makes every row eligible.

- exclude:

  `chr` or `NULL` Labels of earlier draws in this project. Their drawn
  units are not eligible in this draw (a later phase drawing from what
  is left).

- phase:

  `int` Phase number, recorded for multi-phase designs.

- path:

  `chr` Project root holding `research.yaml`.

- dry_run:

  `lgl` If `TRUE`, draw and return the sample without saving anything.
  Use it to check a design; the real draw is the one that is recorded.

- data_con:

  Azure container for the `data/` blob. If `NULL`, connects
  automatically.

## Value

The drawn clusters, or with a second stage the drawn units, with columns
`draw_label`, `draw_order`, `incl_prob` (overall), `incl_prob_cluster`
and, with a second stage, `incl_prob_within`.

## Details

The frame can list clusters (one row per cluster) or units (one row per
unit with its cluster). A second stage needs a unit frame. Systematic
PPS follows the order in which clusters first appear in `frame`: sort it
geographically first if you want implicit stratification. A cluster
whose size would give it a probability of 1 or more is taken with
certainty.

## See also

Other recorded draws:
[`eri_draw_read()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_read.md),
[`eri_draw_replay()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_replay.md),
[`eri_draw_srs()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_srs.md),
[`eri_osm_buildings()`](https://thecartercenter.github.io/erifunctions/reference/eri_osm_buildings.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Barrios with probability proportional to 2022 population, then 15 buildings in each
sample <- eri_draw_clusters(buildings, cluster = "barrio", n_clusters = 30,
                            size = "pop_2022", units_per_cluster = 15, id = "osm_id",
                            label = "southwest-main", seed = 20270108)
} # }
```
