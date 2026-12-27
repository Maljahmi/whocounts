# A table of definitions for a paper

The official definition and the named ones, or every definition, with
each gap, its standard error, its pointwise 95% interval, and the people
moved: the weighted number who enter or leave the category relative to
the official definition, as a percentage of the official category.

## Usage

``` r
definition_table(
  x,
  which = c("named", "all"),
  scale = 1,
  digits = 2,
  format = c("data.frame", "markdown", "latex")
)
```

## Arguments

- x:

  A `boundary_check` object.

- which:

  `"named"` (the default) for the official definition followed by those
  in `named`, or `"all"` for every definition, ordered by code.

- scale:

  Multiply gaps, standard errors, and intervals by this, for example
  `100` for log points.

- digits:

  Decimal places. `Inf` or `NULL` returns the numbers unrounded
  (`moved_pct` too); the markdown and LaTeX tables then print 15
  significant digits.

- format:

  `"data.frame"`, `"markdown"`, or `"latex"`.

## Value

For `"data.frame"`, a data frame with `definition`, `gap`, `se`, `low`,
`high`, and `moved_pct` (one decimal place). For `"markdown"` and
`"latex"`, a character vector of lines; print it with `cat(sep = "\n")`.
A value that cannot be estimated shows as `--`. The LaTeX table is a
`tabular` environment that needs no extra packages.

## Details

The intervals are pointwise. For the joint band use
[confint()](https://maljahmi.github.io/whocounts/reference/confint.boundary_check.md)
or `tidy_boundary(joint = TRUE)`.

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
definition_table(res, scale = 100)
#>   definition   gap   se    low high moved_pct
#> 1   official -4.20 3.55 -11.19 2.78       0.0
#> 2       Wide -5.05 3.13 -11.20 1.10      66.9
cat(definition_table(res, scale = 100, format = "markdown"), sep = "\n")
#> | Definition | Gap | SE | 95% CI | People moved (%) |
#> |:--|--:|--:|--:|--:|
#> | official | -4.20 | 3.55 | [-11.19, 2.78] | 0.0 |
#> | Wide | -5.05 | 3.13 | [-11.20, 1.10] | 66.9 |
cat(definition_table(res, scale = 100, format = "latex"), sep = "\n")
#> \begin{tabular}{lrrrr}
#> \hline
#> Definition & Gap & SE & 95\% CI & People moved (\%) \\
#> \hline
#> official & -4.20 & 3.55 & [-11.19, 2.78] & 0.0 \\
#> Wide & -5.05 & 3.13 & [-11.20, 1.10] & 66.9 \\
#> \hline
#> \end{tabular}
```
