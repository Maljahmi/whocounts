# How little reclassification moves the gap by more than sampling noise

The definition that moves the fewest people among those whose gap
differs from the official gap by more than sampling noise: the "fewest
people moved" row of `breakdown(criterion = "difference")`, in one row
of fixed shape. The test allows for having searched every definition.

## Usage

``` r
border_fragility(x, level = 0.95, min_change = 0)
```

## Arguments

- x:

  A `boundary_check` object.

- level:

  Confidence level that decides whether a difference is more than
  sampling noise.

- min_change:

  The smallest difference from the official gap that matters to you, in
  units of the outcome (0.02 for two percentage points). A very large
  sample can tell trivial differences from zero; this ignores them.

## Value

A data frame with one row: `moved` (weighted people entering or leaving,
as a share of the official category), `n_changes` (border decisions),
`change` (in words), `gap`, `diff` (that gap minus the official one),
`diff_se`, and `max_moved`, the largest share moved by any definition
examined. When no definition qualifies, `moved` is `Inf` and the columns
between it and `max_moved` are `NA`.

## Details

It is a statement about the definitions built from the groups you
offered. A different list of groups, or splitting a group in two, can
give a smaller or larger number; it says nothing about reclassifications
that no combination of the groups produces. `moved = Inf` does not show
that the border cannot matter: it says that no definition examined, up
to `max_moved`, differs by more than this sample can detect. A small
sample detects little, so `Inf` is common there and is weak evidence of
robustness. It needs `boundary_check(joint = TRUE)`.

## Examples

``` r
d <- toy_survey
contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
d$core <- in_any(d, c("origin1", "origin2"), "Coast")
res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"),
                      reference = "white", core = "core", fe = "year",
                      weights = "weight", strata = "stratum",
                      cluster = "household", verbose = FALSE)
border_fragility(res)
#>   moved n_changes change gap diff diff_se max_moved
#> 1   Inf        NA   <NA>  NA   NA      NA  1.211247
```
