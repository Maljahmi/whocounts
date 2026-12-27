# The difference in the gap between two definitions

Two definitions share most of their rows, so their gaps are strongly
correlated and the standard error of their difference is much smaller
than if they were independent. `contrast()` uses the estimated
covariance.

## Usage

``` r
contrast(x, to, from = "official", level = 0.95)
```

## Arguments

- x:

  A `boundary_check` object.

- to, from:

  Definitions. Each can be given in four ways:

  - a name from `named`, such as `"Wide"`;

  - `"official"`;

  - a code, the number in the `code` column of the results (a single
    number);

  - a character vector of the groups switched on, such as
    `c("Delta", "Hills")` (`character(0)` for the core alone).

  `to` can be a list of several. A single string that names both a group
  and a named definition is read as the named definition.

- level:

  Confidence level for the interval.

## Value

A data frame with one row per pair: `from`, `to`, `diff` (gap of `to`
minus gap of `from`), `se`, `t`, `p`, `low`, `high`, and `corr`, the
correlation of the two gaps.

## Details

Any pair works when
[`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
ran with `joint = TRUE`; otherwise both definitions must be the official
one or in `named`.

## Examples

``` r
d <- toy_survey
contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
d$core <- in_any(d, c("origin1", "origin2"), "Coast")
res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"),
                      reference = "white", core = "core", fe = "year",
                      weights = "weight", strata = "stratum",
                      cluster = "household", named = list(Wide = contested),
                      verbose = FALSE)
contrast(res, to = list(contested, c("Delta", "Hills", "Islands")))
#>       from                             to         diff         se          t
#> 1 official                           Wide -0.008506869 0.02306446 -0.3688302
#> 2 official core + Delta + Hills + Islands -0.015889451 0.01215628 -1.3070984
#>           p         low        high      corr
#> 1 0.7124908 -0.05387879 0.036865048 0.7686032
#> 2 0.1920893 -0.03980302 0.008024118 0.9398613

# the four ways to name a definition
contrast(res, to = "Wide")                              # a name
#>       from   to         diff         se          t         p         low
#> 1 official Wide -0.008506869 0.02306446 -0.3688302 0.7124908 -0.05387879
#>         high      corr
#> 1 0.03686505 0.7686032
contrast(res, to = "Wide", from = "official")           # "official"
#>       from   to         diff         se          t         p         low
#> 1 official Wide -0.008506869 0.02306446 -0.3688302 0.7124908 -0.05387879
#>         high      corr
#> 1 0.03686505 0.7686032
contrast(res, to = 31, from = 3)                        # codes
#>       from   to         diff         se          t         p         low
#> 1 official Wide -0.008506869 0.02306446 -0.3688302 0.7124908 -0.05387879
#>         high      corr
#> 1 0.03686505 0.7686032
contrast(res, to = contested, from = c("Delta", "Hills"))  # vectors of groups
#>       from   to         diff         se          t         p         low
#> 1 official Wide -0.008506869 0.02306446 -0.3688302 0.7124908 -0.05387879
#>         high      corr
#> 1 0.03686505 0.7686032
```
