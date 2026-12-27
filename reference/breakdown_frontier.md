# How far the border must move to change the gap by a given amount

For each target, a multiple of the official gap, finds the definition
that reaches it while moving the fewest people. A target below 1 asks
how little reclassification shrinks the gap to that share of its
official size (0 erases it, and a negative target reverses it); a target
above 1 asks how little makes it that many times larger. Unlike
[`breakdown()`](https://maljahmi.github.io/whocounts/reference/breakdown.md),
the answer does not depend on a significance threshold.

## Usage

``` r
breakdown_frontier(x, ratios = c(0, 0.25, 0.5, 0.75, 1.25, 1.5, 2, 3))
```

## Arguments

- x:

  A `boundary_check` object.

- ratios:

  Targets, as multiples of the official gap. 1 is the official gap
  itself and is not allowed.

## Value

A data frame with one row per target: `ratio`, `target` (the gap to
reach), `reached`, and for the definition that reaches it with the
fewest people moved, `code`, `change`, `n_changes`, `moved`, `gap`,
`se`, `diff` (its gap minus the official gap) and `diff_se` (`NA` unless
the covariance across definitions was estimated).

## Details

The frontier describes the estimates. A definition that reaches a target
moved the estimated gap that far; whether the difference from the
official gap exceeds sampling noise is in `diff_se`, and
`breakdown(criterion = "difference")` tests it.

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
breakdown_frontier(res)
#>   ratio      target reached code              change n_changes     moved
#> 1  0.00  0.00000000    TRUE    2          drop Delta         1 0.3211093
#> 2  0.25 -0.01050893    TRUE    2          drop Delta         1 0.3211093
#> 3  0.50 -0.02101786    TRUE    2          drop Delta         1 0.3211093
#> 4  0.75 -0.03152678    TRUE    2          drop Delta         1 0.3211093
#> 5  1.25 -0.05254464    TRUE    7         add Islands         1 0.2328927
#> 6  1.50 -0.06305357    TRUE   15 add Islands, Plains         2 0.4518257
#> 7  2.00 -0.08407143   FALSE   NA                <NA>        NA        NA
#> 8  3.00 -0.12610714   FALSE   NA                <NA>        NA        NA
#>            gap         se        diff    diff_se
#> 1  0.004921967 0.04110156  0.04695768 0.02520205
#> 2  0.004921967 0.04110156  0.04695768 0.02520205
#> 3  0.004921967 0.04110156  0.04695768 0.02520205
#> 4  0.004921967 0.04110156  0.04695768 0.02520205
#> 5 -0.057925164 0.03251774 -0.01588945 0.01215628
#> 6 -0.065245590 0.03145723 -0.02320988 0.01881935
#> 7           NA         NA          NA         NA
#> 8           NA         NA          NA         NA
```
