# How much each group moves the gap

How much each group moves the gap

## Usage

``` r
group_influence(x)
```

## Arguments

- x:

  A `boundary_check` object. It averages over all \\2^K\\ definitions,
  so it stops on an object restricted by
  [`keep_definitions()`](https://maljahmi.github.io/whocounts/reference/keep_definitions.md).

## Value

A data frame with one row per group: `in_official`, `at_official` (the
change in the gap from switching the group on, starting from the
official definition without it) and `average` (the mean gap over
definitions that include the group minus the mean over those that do
not).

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
group_influence(res)
#>     group in_official  at_official      average
#> 1   Delta        TRUE -0.046957680 -0.036130324
#> 2   Hills        TRUE -0.007159805 -0.002068274
#> 3 Islands       FALSE -0.015889451 -0.024550917
#> 4  Plains       FALSE -0.009750833 -0.013272432
#> 5  Steppe       FALSE  0.007819065  0.009372055
```
