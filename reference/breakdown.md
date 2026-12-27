# The smallest change to the border that alters the conclusion

Among the definitions that qualify, returns the one that moves the
fewest people and, among those that change the fewest border decisions,
the one that moves the fewest people.

## Usage

``` r
breakdown(x, level = 0.95, criterion = NULL, min_change = 0)
```

## Arguments

- x:

  A `boundary_check` object.

- level:

  Confidence level that decides whether a gap, or a difference, is
  significant.

- criterion:

  `"difference"` or `"significance"`; see above. `NULL` (the default)
  picks `"difference"` when it can.

- min_change:

  For `criterion = "difference"`: the smallest absolute difference from
  the official gap that counts, in units of the outcome.

## Value

Rows of the results table with columns `by` and `conclusion` added (one
row if the same definition does both), plus `diff` and `diff_se` for
`criterion = "difference"`; or `NULL`, with a message, if no definition
qualifies.

## Details

By default, `criterion` is `"difference"` when the covariance across
definitions was estimated (`boundary_check(joint = TRUE)`, the default
up to 512 definitions, or 4,096 with replicate weights), and
`"significance"` otherwise, with a message.

With `criterion = "significance"`, a definition qualifies when its
conclusion differs from the official one: significant versus not, or the
sign of a significant gap. This is easy to state but fragile: a gap
whose t statistic moves from 1.97 to 1.95 counts, although the two gaps
are not distinguishable (Gelman and Stern, 2006).

With `criterion = "difference"`, a definition qualifies when its gap
differs from the official gap by more than sampling noise, and by at
least `min_change`. The difference is tested with the covariance across
definitions, against the simulated distribution of the largest
difference over all definitions, so the test allows for having searched
every definition. It needs `boundary_check(joint = TRUE)`. See also
[`breakdown_frontier()`](https://maljahmi.github.io/whocounts/reference/breakdown_frontier.md).

## References

Gelman, A., and Stern, H. (2006). The difference between "significant"
and "not significant" is not itself statistically significant. *The
American Statistician*, 60(4), 328–331.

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
breakdown(res)
#> No definition's gap differs from the official one by more than sampling noise.
```
