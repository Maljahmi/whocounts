# Does the answer depend on who counts, or on the controls?

Runs
[`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
once for each set of control variables you give, on the same rows every
time, and puts the results side by side. It answers which choice moves
the gap more: the definition of the group, or what you adjust for.

## Usage

``` r
compare_controls(data, outcome, groups, official, controls, subset = NULL, ...)

# S3 method for class 'control_check'
print(x, scale = 1, digits = 3, ...)
```

## Arguments

- data:

  A data frame.

- outcome, groups, official:

  As in
  [`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md).

- controls:

  A named list of control sets, each a one-sided formula, a character
  vector of terms, or `NULL` for none, for example
  `list(None = NULL, Age = ~ age, Full = ~ age + sex + educ)`.

- subset:

  As in
  [`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md).

- ...:

  Passed to
  [`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md):
  `weights`, `repweights`, `strata`, `cluster`, `fixed_reference`, `fe`,
  `model` and so on. Not `design`; give its columns.

- x:

  A `control_check` object.

- scale:

  Multiply gaps by this when printing, for example `100`.

- digits:

  Decimal places to print.

## Value

An object of class `control_check`: a list with `table` (one row per
control set: the official gap with its standard error and interval, the
lowest and highest gap over definitions, and the border test's p value),
`gaps` (a matrix of gaps, definitions by control sets), `spread` (the
range of the gap over definitions within each control set, averaged over
sets, and the range over control sets within each definition, averaged
over definitions), and `models` (the `boundary_check` results).

## Details

Rows with a missing value in any control of any set are left out of
every run, so a gap never moves because the sample did. The two spreads
compare estimates and are descriptions, not tests: each set's own joint
band and border test are in `models`. Adding controls changes the
question as well as the answer, so a large spread over controls is not
by itself a sign that a result is fragile. A control that is a
consequence of group membership does not belong in the model at all.

## See also

[`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md),
[`border_report()`](https://maljahmi.github.io/whocounts/reference/border_report.md)

## Examples

``` r
three <- c("cognitive", "ambulatory", "independent")
cc <- compare_controls(acs_disability, "employed", groups = three, official = three,
                       controls = list(None = NULL, Age = ~ age + I(age^2),
                                       Full = ~ age + I(age^2) + sex + educ),
                       weights = "PWGTP", fixed_reference = TRUE)
cc
#> The official definition's gap, and the range over 7 definitions, by control set:
#>  controls    gap    se    low   high lowest highest border_p
#>      None -0.429 0.028 -0.483 -0.374 -0.613  -0.391 < 0.0001
#>       Age -0.419 0.028 -0.473 -0.364 -0.607  -0.388 < 0.0001
#>      Full -0.372 0.027 -0.425 -0.318 -0.550  -0.339 < 0.0001
#> Changing who counts moves the gap by 0.217 on average (lowest to highest); changing the controls moves it by 0.061.
border_report(cc$models$Full, scale = 100)
#> The official definition (cognitive + ambulatory + independent) gives a gap of -37.17 (SE 2.74; 95% interval -42.55 to -31.80).
#> The gap was estimated under 7 of 8 possible definitions.
#> 1 could not be estimated (empty category or reference).
#> Over these definitions the largest gap (farthest below zero) is -55.04 (independent) and the smallest (closest to zero) is -33.93 (cognitive).
#> Allowing for the search over definitions, the 95% interval for the lowest gap, whichever definition has it, is [-64.14, -45.94] and for the highest gap [-41.68, -26.18].
#> 7 of 7 estimated definitions agree with the official definition on sign and significance at the 95% level, the official one included.
#> Border test: the largest difference from the official definition is -17.87 (SE 2.94) for independent; joint p < 0.0001 over 6 definitions.
#> The smallest reclassification that moves the gap by more than sampling noise is drop cognitive, which moves 37.9% of the official category; the gap becomes -49.53.
#> The reference group is the same people under every definition.
#> Standard errors use Taylor linearization for a design with no strata or clusters (each row is its own cluster), with 741 degrees of freedom for the official definition.
#> 
#> | Definition | Gap | SE | 95% CI | People moved (%) |
#> |:--|--:|--:|--:|--:|
#> | official | -37.17 | 2.74 | [-42.55, -31.80] | 0.0 |
```
