# Intervals for the smallest and the largest gap over all definitions

The lowest and highest estimated gaps are picked after looking at every
definition, so their own intervals are too narrow for them. These
intervals allow for the search. They come from the joint band of
[confint()](https://maljahmi.github.io/whocounts/reference/confint.boundary_check.md):
the interval for the smallest gap runs from the lowest of the band's
lower limits to the lowest of its upper limits, and the interval for the
largest gap from the highest lower limit to the highest upper limit.

## Usage

``` r
range_ci(x, level = 0.95)
```

## Arguments

- x:

  A `boundary_check` object.

- level:

  Confidence level of the joint band used.

## Value

A data frame with two rows: `bound` (`"min"` or `"max"`), `definition`
(the one with the lowest or highest estimate), `estimate`, `low`, and
`high`. The definition with the extreme estimate need not be the one
with the extreme true gap.

## Details

Whenever the joint band covers every definition's gap, both intervals
cover the true smallest and largest gap, so both do at once with
probability at least `level`, as far as the band holds that level. The
reverse does not hold, so the intervals are conservative: usually they
cover more often than `level`. The estimated extremes themselves lean
outward (the smallest of many estimates tends to be too small), so an
estimate need not sit in the middle of its interval. It needs
`boundary_check(joint = TRUE)`.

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
range_ci(res)
#>   bound                      definition    estimate         low       high
#> 1   min core + Delta + Islands + Plains -0.06752676 -0.15619243 0.02113891
#> 2   max                            core  0.03259629 -0.09267859 0.16576545
```
