# One row per definition, in the broom style

`tidy_boundary()` returns every definition's gap with its test and
interval, and `glance_boundary()` the headline numbers in one row. When
the 'generics' or 'broom' package is loaded, `tidy()` and `glance()` on
a `boundary_check` object do the same. Neither package is needed to call
these functions.

## Usage

``` r
tidy_boundary(x, conf.level = 0.95, joint = FALSE, exponentiate = FALSE)

glance_boundary(x)

# S3 method for class 'boundary_check'
tidy(x, conf.level = 0.95, joint = FALSE, exponentiate = FALSE, ...)

# S3 method for class 'boundary_check'
glance(x, ...)
```

## Arguments

- x:

  A `boundary_check` object.

- conf.level:

  Confidence level for `conf.low` and `conf.high`.

- joint:

  If `TRUE`, the intervals are the joint band of
  [confint()](https://maljahmi.github.io/whocounts/reference/confint.boundary_check.md)
  rather than pointwise intervals. It needs
  `boundary_check(joint = TRUE)`.

- exponentiate:

  If `TRUE`, return odds ratios: `estimate`, `conf.low` and `conf.high`
  are exponentials, and `std.error` stays on the log odds scale, as in
  'broom'. Only for
  `boundary_check(model = "logit", effect = "log_odds")`.

- ...:

  Not used.

## Value

`tidy_boundary()` returns a data frame with one row per definition,
ordered by code: `term` (the definition in words; `"no groups"` for the
empty definition when there is no core), `code`, `estimate`,
`std.error`, `statistic`, `df`, `p.value`, `conf.low`, and `conf.high`.
`glance_boundary()` returns one row: `n.definitions`; `gap.min` and
`gap.max` over the definitions that could be estimated;
`official.estimate` and `official.std.error`; `joint.crit`, the critical
value of the joint 95% band; `border.p.value`, the joint test of whether
any definition differs from the official one; and `fragility`, the
`moved` of
[`border_fragility()`](https://maljahmi.github.io/whocounts/reference/border_fragility.md)
(`Inf` when no definition differs). The last three are `NA` when the
covariance across definitions was not estimated.

## Details

`p.value` is each definition's own two-sided test of a zero gap, from a
t distribution with its degrees of freedom; it is not adjusted for the
number of definitions. `joint = TRUE` changes `conf.low` and `conf.high`
only.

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
head(tidy_boundary(res))
#>                     term code     estimate  std.error  statistic  df    p.value
#> 1                   core    0  0.032596292 0.04778294  0.6821743 140 0.49625586
#> 2           core + Delta    1 -0.034875908 0.03845917 -0.9068296 251 0.36536668
#> 3           core + Hills    2  0.004921967 0.04110156  0.1197513 222 0.90478844
#> 4               official    3 -0.042035713 0.03550358 -1.1839851 330 0.23727109
#> 5         core + Islands    4 -0.026135086 0.03738829 -0.6990179 229 0.48525019
#> 6 core + Delta + Islands    5 -0.061306411 0.03362705 -1.8231276 337 0.06916988
#>      conf.low   conf.high
#> 1 -0.06187315 0.127065729
#> 2 -0.11061970 0.040867888
#> 3 -0.07607719 0.085921124
#> 4 -0.11187761 0.027806180
#> 5 -0.09980413 0.047533957
#> 6 -0.12745178 0.004838956
glance_boundary(res)
#>   n.definitions     gap.min    gap.max official.estimate official.std.error
#> 1            32 -0.06752676 0.03259629       -0.04203571         0.03550358
#>   joint.crit border.p.value fragility
#> 1   2.777499      0.4142586       Inf
```
