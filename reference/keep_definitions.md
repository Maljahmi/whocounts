# Restrict a boundary check to some of its definitions

Not every combination of groups is always a sensible definition: with
cutoffs, a category that skips a band is not. `keep_definitions()` keeps
the definitions you give, and always the official one. Their gaps,
standard errors and degrees of freedom do not change. The joint critical
value and the test of whether the border matters are recomputed over the
kept set only, so they allow for searching that set and no more.

## Usage

``` r
keep_definitions(x, definitions)
```

## Arguments

- x:

  A `boundary_check` object.

- definitions:

  A list with one element per definition, each a vector of groups, a
  name from `named`, `"official"`, or a code; or a vector of codes or of
  names.

## Value

A `boundary_check` object with the kept definitions, ordered by code.

## Details

Choose the set before looking at the gaps. A set picked because of its
results makes the joint band and the tests meaningless.

On the result,
[summary()](https://maljahmi.github.io/whocounts/reference/summary.boundary_check.md),
[plot()](https://maljahmi.github.io/whocounts/reference/plot.boundary_check.md),
[confint()](https://maljahmi.github.io/whocounts/reference/confint.boundary_check.md),
[`contrast()`](https://maljahmi.github.io/whocounts/reference/contrast.md),
[`breakdown()`](https://maljahmi.github.io/whocounts/reference/breakdown.md),
[`breakdown_frontier()`](https://maljahmi.github.io/whocounts/reference/breakdown_frontier.md),
[`border_fragility()`](https://maljahmi.github.io/whocounts/reference/border_fragility.md),
[`range_ci()`](https://maljahmi.github.io/whocounts/reference/range_ci.md),
[`tidy_boundary()`](https://maljahmi.github.io/whocounts/reference/tidy_boundary.md)
and
[`definition_table()`](https://maljahmi.github.io/whocounts/reference/definition_table.md)
refer to the kept definitions, and
[`group_gaps()`](https://maljahmi.github.io/whocounts/reference/group_gaps.md)
is unchanged.
[`group_influence()`](https://maljahmi.github.io/whocounts/reference/group_influence.md)
and
[`average_gap()`](https://maljahmi.github.io/whocounts/reference/average_gap.md)
stop, because both need every definition;
[`decompose_change()`](https://maljahmi.github.io/whocounts/reference/decompose_change.md)
stops unless every definition between the two is kept. Named definitions
that are not kept are dropped.

## Examples

``` r
set.seed(1)
d <- data.frame(ratio = rexp(2000, 0.5))
d$employed <- rbinom(2000, 1, ifelse(d$ratio < 1, 0.4, 0.7))
d <- cbind(d, cut_groups(d$ratio, c(0, 1, 1.25, 1.5), c("u100", "to125", "to150")))
res <- boundary_check(d, "employed", c("to125", "to150"), official = character(0),
                      core = "u100", verbose = FALSE)
keep_definitions(res, nested_definitions(c("to125", "to150")))
#> Boundary check for category: 3 of 4 definitions from 2 contested groups
#> Outcome employed; no controls; no fixed effects; 2,000 rows; 2,000 clusters in 1 strata
#> Official definition (core): gap -0.285 (SE 0.022)
#> Kept definitions: -0.285 to -0.212; 3 of 3 agree with the official one on sign and significance (significant, category lower)
#> Joint 95% band: critical value 2.24
```
