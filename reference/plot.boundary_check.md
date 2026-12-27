# Plot every definition's gap

`type = "curve"` (the default) draws a specification curve: every
definition's gap with its confidence interval, sorted from lowest to
highest, above a grid that marks which groups each definition switches
on. When the covariance across definitions was estimated, the joint band
is drawn behind the pointwise intervals. `type = "scatter"` plots each
gap against the size of the category, the share of people moved, or the
number of border decisions changed. The official definition and any
named definitions are highlighted.

## Usage

``` r
# S3 method for class 'boundary_check'
plot(
  x,
  type = c("curve", "scatter"),
  level = 0.95,
  scale = 1,
  joint = !is.null(x$joint),
  xvar = c("n_category", "moved", "n_changes"),
  main = NULL,
  xlab = NULL,
  ylab = NULL,
  group_labels = NULL,
  caption = TRUE,
  ...
)
```

## Arguments

- x:

  A `boundary_check` object.

- type:

  `"curve"` or `"scatter"`.

- level:

  Confidence level for the intervals.

- scale:

  Multiply gaps by this, for example `100` for log points.

- joint:

  Draw the joint band (curve only).

- xvar:

  For `type = "scatter"`: rows in the category (`"n_category"`), people
  moved in or out as a share of the official category (`"moved"`), or
  border decisions changed from the official definition (`"n_changes"`).

- main, xlab, ylab:

  Title and axis labels; `NULL` for the defaults.

- group_labels:

  Display labels for the groups in the grid (curve only): a named
  character vector such as `c(NorthAfrica = "North African")`, with the
  names of group columns. Groups not named keep their column names.

- caption:

  If `TRUE` (the default), the curve says under its title what the bars
  are; `FALSE` drops that line, for a figure with its own caption.

- ...:

  Passed to [`plot()`](https://rdrr.io/r/graphics/plot.default.html).

## Value

`x`, invisibly.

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
plot(res, scale = 100)

plot(res, type = "scatter", scale = 100)
```
