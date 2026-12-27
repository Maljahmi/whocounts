# Each group's own gap against a fixed reference

Every definition's gap blends the gaps of the groups it includes. This
reports the pieces: the gap for the core and for each contested group,
each estimated against the same reference, the `reference` rows that
belong to no contested group and not to the core. The model, controls,
fixed effects, and standard errors are those of
[`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md).
No border decision changes these numbers, so they show directly which
groups pull the category's gap up or down.

## Usage

``` r
group_gaps(x, level = 0.95, joint = TRUE)
```

## Arguments

- x:

  A `boundary_check` object.

- level:

  Confidence level.

- joint:

  If `TRUE` (the default), `low` and `high` form a simultaneous band
  over the groups; if `FALSE`, pointwise intervals.

## Value

A data frame with one row for the core (if any) and one per group:
`group`, `gap`, `se`, `t`, `df`, `low`, `high`, `n` (rows), `pop` (sum
of weights), and `in_official`. The critical value is attribute `crit`.
A row is in a group's estimate if it belongs to that group and not to
the core, so a row in two groups counts in both.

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
group_gaps(res)
#>     group         gap         se          t  df        low        high   n
#> 1    core  0.01196911 0.04906109  0.2439635 140 -0.1205005  0.14443876 184
#> 2   Delta -0.10082855 0.05509771 -1.8299953 113 -0.2495977  0.04794056 154
#> 3   Hills -0.05789612 0.06477414 -0.8938154  83 -0.2327925  0.11700028 114
#> 4 Islands -0.14418991 0.04814535 -2.9948875  91 -0.2741870 -0.01419283 117
#> 5  Plains -0.09284148 0.06069037 -1.5297563  83 -0.2567113  0.07102836 111
#> 6  Steppe -0.01999503 0.06159786 -0.3246059  89 -0.1863152  0.14632512 117
#>       pop in_official
#> 1 20683.8        TRUE
#> 2 16286.1        TRUE
#> 3 13227.4        TRUE
#> 4 12358.9       FALSE
#> 5 11825.6       FALSE
#> 6 13092.1       FALSE
```
