# A plain report of one result, in one call

Collects the facts a reader needs from a
[`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
result into a few sentences and a table, so they can be pasted into a
paper or a note. It computes nothing new: every number comes from
[`glance_boundary()`](https://maljahmi.github.io/whocounts/reference/tidy_boundary.md),
[`range_ci()`](https://maljahmi.github.io/whocounts/reference/range_ci.md),
[`border_fragility()`](https://maljahmi.github.io/whocounts/reference/border_fragility.md),
[`definition_table()`](https://maljahmi.github.io/whocounts/reference/definition_table.md)
or the border test stored in `x`.

## Usage

``` r
border_report(
  x,
  scale = 1,
  digits = 2,
  unit = NULL,
  group_labels = NULL,
  file = NULL,
  min_change = 0
)

# S3 method for class 'border_report'
print(x, ...)

# S3 method for class 'border_report'
plot(x, ...)
```

## Arguments

- x:

  A `boundary_check` object.

- scale:

  Multiply gaps, standard errors, and intervals by this, for example
  `100` for a 0/1 outcome read in percentage points.

- digits:

  Decimal places.

- unit:

  A unit appended to gaps, for example `"percentage points"`.

- group_labels:

  Display labels for the groups, a character vector named by group, used
  in the text and the table.

- file:

  A path ending in `.md`. If given, the text and the markdown table are
  written there and a message says so. Any other extension is an error.

- min_change:

  As in
  [`border_fragility()`](https://maljahmi.github.io/whocounts/reference/border_fragility.md):
  ignore differences from the official gap smaller than this, in units
  of the outcome (before `scale`).

- ...:

  For [`print()`](https://rdrr.io/r/base/print.html), ignored. For
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html), passed to
  [`plot.boundary_check()`](https://maljahmi.github.io/whocounts/reference/plot.boundary_check.md),
  which overrides the report's `scale` and `group_labels`.

## Value

An object of class `border_report`: a list with `text` (a character
vector of sentences), `table` (the data frame from
[`definition_table()`](https://maljahmi.github.io/whocounts/reference/definition_table.md)),
`x` (the result), and the arguments `scale`, `digits`, `unit` and
`group_labels`. [`print()`](https://rdrr.io/r/base/print.html) shows the
text and the table, and
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws
[`plot.boundary_check()`](https://maljahmi.github.io/whocounts/reference/plot.boundary_check.md)
with the report's `scale` and `group_labels`.

## Details

The text states facts only: the official gap with its standard error and
interval, how many definitions were estimated, the lowest and highest
gap with intervals that allow for the search
([`range_ci()`](https://maljahmi.github.io/whocounts/reference/range_ci.md)),
how many definitions agree with the official one on sign and
significance, the border test, the border fragility, the rule for the
reference group, and how the standard errors were computed. If no
definition moves the gap by more than sampling noise, it says how far
the search went. It makes no causal claims.

What cannot be computed is left out and named in one sentence: without
the covariance across definitions (`joint = FALSE`) there is no joint
band, interval for the extremes, border test or fragility. On a result
restricted by
[`keep_definitions()`](https://maljahmi.github.io/whocounts/reference/keep_definitions.md)
the counts, band and test cover the kept definitions only, and the text
says so. It does not write anything unless `file` is given.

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
border_report(res, scale = 100, unit = "log points x 100")
#> The official definition (core + Delta + Hills) gives a gap of -4.20 log points x 100 (SE 3.55; 95% interval -11.19 to 2.78).
#> The gap was estimated under 32 of 32 possible definitions.
#> Over these definitions the gap runs from -6.75 (core + Delta + Islands + Plains) to 3.26 log points x 100 (core), so its sign depends on the definition.
#> Allowing for the search over definitions, the 95% interval for the lowest gap, whichever definition has it, is [-15.59, 2.08] and for the highest gap [-9.23, 16.53] log points x 100.
#> 30 of 32 estimated definitions agree with the official definition on sign and significance at the 95% level, the official one included.
#> Border test: the largest difference from the official definition is 7.46 log points x 100 (SE 4.00) for core; joint p = 0.4143 over 31 definitions.
#> No definition examined moved the gap by more than sampling noise, up to 121.1% of the category. In a small sample this can mean only that the data cannot tell.
#> The reference group changes with the definition: a group that is switched off joins it when its rows qualify.
#> Standard errors use Taylor linearization for the stratified, clustered design (30 strata, 1,200 clusters), with 330 degrees of freedom for the official definition.
#> 
#> | Definition | Gap | SE | 95% CI | People moved (%) |
#> |:--|--:|--:|--:|--:|
#> | official | -4.20 | 3.55 | [-11.19, 2.78] | 0.0 |
```
