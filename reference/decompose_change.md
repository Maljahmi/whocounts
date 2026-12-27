# Why the gap moves between two definitions

Splits the change in the gap from one definition to another two ways.

## Usage

``` r
decompose_change(x, to, from = "official")

# S3 method for class 'boundary_decomposition'
print(x, scale = 1, digits = 3, ...)
```

## Arguments

- x:

  A `boundary_check` object.

- to, from:

  Definitions: a code, a name from `named`, `"official"`, or a character
  vector of the groups switched on.

- scale:

  Multiply gaps by this when printing, for example `100` for log points.

- digits:

  Decimal places to print.

- ...:

  Not used.

## Value

An object of class `boundary_decomposition`: a list with `total` (the
two gaps and the change), `groups` (each differing group, whether it is
added or dropped, its share, and its standard error), and `sides` (the
category and reference parts, under each order and averaged).

## Details

**By group.** Each group that differs between the two definitions gets
its Shapley share of the change: its effect on the gap when it is
switched, averaged over every order in which the differing groups could
be switched. The shares add up to the change exactly, and every
intermediate definition is already estimated, so nothing is refit.
Standard errors need the covariance across definitions (`joint = TRUE`
in
[`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)).

**By side.** Moving the border changes two things: who is in the
category, and who is in the reference (people switched out of the
category can join the reference). The category part is the change from
redrawing the category with the reference held fixed; the reference part
is the change from redrawing the reference with the category held fixed;
each is averaged over the two orders, so they add up to the change.
While one side is held fixed, a person can sit on both sides and is
counted once on each. This part refits two counterfactual regressions
from the cell totals that
[`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
keeps, so it has no standard errors.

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
decompose_change(res, to = contested)
#> Change in the gap from official to core + Delta + Hills + Islands + Plains + Steppe: -0.009 (SE 0.023)
#>   (-0.042 to -0.051)
#> By group (Shapley shares, which add up to the change):
#>   Islands added   -0.014 (SE 0.010)
#>   Plains  added   -0.006 (SE 0.014)
#>   Steppe  added   +0.011 (SE 0.015)
#> By side (averaged over both orders):
#>   category  -0.007
#>   reference -0.001
```
