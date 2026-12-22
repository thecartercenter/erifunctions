# Draw a simple random sample and record it in the research project

Draws `n` units without replacement from the eligible rows of `frame`,
separately in each stratum if `strata` is given, and saves the draw to
the research project (ADR-0030): the frame snapshot, the drawn units
with their inclusion probabilities, and a `draw.yaml` with the seed,
RNG, design and eligibility rule.
[`eri_draw_replay()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_replay.md)
re-derives the draw from those files.

## Usage

``` r
eri_draw_srs(
  frame,
  n,
  id,
  label,
  seed,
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

- n:

  `int` Units to draw: one number for every stratum, or a named vector
  with one entry per stratum.

- id:

  `chr` Column that identifies a unit. Values must be unique.

- label:

  `chr` Name of the draw, used as its folder name (letters, digits, `-`
  and `_`). A label can be used once per project.

- seed:

  `int` Random seed. Record it in the protocol too.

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

The drawn units (a tibble, or `sf` when `frame` is `sf`) with columns
`draw_label`, `draw_order` and `incl_prob`. The draw's record is
attached as attribute `"eri_draw"`.

## See also

Other recorded draws:
[`eri_draw_clusters()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_clusters.md),
[`eri_draw_read()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_read.md),
[`eri_draw_replay()`](https://thecartercenter.github.io/erifunctions/reference/eri_draw_replay.md),
[`eri_osm_buildings()`](https://thecartercenter.github.io/erifunctions/reference/eri_osm_buildings.md)

## Examples

``` r
if (FALSE) { # \dontrun{
hh <- eri_draw_srs(frame, n = c(urban = 120, rural = 180), id = "building_id",
                   strata = "area", eligible = building %in% c("house", "yes"),
                   label = "households-phase1", seed = 20270108)
} # }
```
