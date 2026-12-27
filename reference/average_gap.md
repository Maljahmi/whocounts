# The gap averaged over definitions

Instead of choosing one definition, weight each by how plausible it is.
`prob` gives each contested group's probability of belonging in the
category, taken as independent across groups, so the weight of a
definition is the product of `p` over the groups it switches on and
`1 - p` over the groups it switches off. With the default 0.5 every
definition counts the same. The core belongs to every definition.

## Usage

``` r
average_gap(x, prob = 0.5, level = 0.95)
```

## Arguments

- x:

  A `boundary_check` object.

- prob:

  One number between 0 and 1 for every group, or a vector named by group
  with one probability for each.

- level:

  Confidence level.

## Value

A data frame with one row: `gap`, `se`, `df`, `low`, `high`, and
`dropped`. The attribute `weights` holds each definition's weight, named
by code.

## Details

The standard error is `sqrt(w' V w)`, with `V` the covariance of the
gaps across definitions (`boundary_check(joint = TRUE)`), and the
interval uses a t distribution with the smallest degrees of freedom
among the definitions that carry weight. Definitions that cannot be
estimated are left out, the remaining weights are rescaled to add to 1,
and `dropped` says how much weight that was.

The probabilities are yours: the data do not estimate them, and the
interval does not include any doubt about them. The average is a summary
of the definitions' gaps, not the gap of any one set of people.

It stops on an object restricted by
[`keep_definitions()`](https://maljahmi.github.io/whocounts/reference/keep_definitions.md).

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
average_gap(res)
#>           gap        se  df         low       high dropped
#> 1 -0.03043083 0.0284913 140 -0.08675966 0.02589801       0
average_gap(res, c(Delta = 0.9, Hills = 0.9, Islands = 0.5, Plains = 0.2, Steppe = 0.1))
#>           gap         se  df        low      high dropped
#> 1 -0.04671162 0.03138206 140 -0.1087556 0.0153324       0
```
