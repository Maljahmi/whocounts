# Summarize, print, or extract a boundary check

[`summary()`](https://rdrr.io/r/base/summary.html) gives the official
definition's gap, the range over every definition, how many agree with
it on sign and significance, the smallest change to the border that
moves the gap by more than sampling noise (the same answer as
[`breakdown()`](https://maljahmi.github.io/whocounts/reference/breakdown.md),
which falls back to changes in sign or significance when the covariance
across definitions was not estimated), the
[`border_fragility()`](https://maljahmi.github.io/whocounts/reference/border_fragility.md)
share (with the covariance), the joint band and whether the gap differs
across definitions by more than sampling noise (when the covariance
across definitions was estimated), any named definitions, the average
change in the gap from including each group, and the size and makeup of
the category.

## Usage

``` r
# S3 method for class 'boundary_check'
summary(object, level = 0.95, scale = 1, digits = 2, ...)

# S3 method for class 'summary.boundary_check'
print(x, ...)

# S3 method for class 'boundary_check'
print(x, digits = 3, ...)

# S3 method for class 'boundary_check'
as.data.frame(x, row.names = NULL, optional = FALSE, ...)

# S3 method for class 'boundary_check'
coef(object, ...)
```

## Arguments

- object, x:

  A `boundary_check` object, or its summary.

- level:

  Confidence level that decides whether a gap is significant.

- scale:

  Multiply gaps and standard errors by this when printing, for example
  `100` for log points.

- digits:

  Decimal places to print.

- ...:

  Not used.

- row.names, optional:

  Not used.

## Value

[`summary()`](https://rdrr.io/r/base/summary.html) returns an object of
class `summary.boundary_check`.
[`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) returns
the results table, one row per definition, and
[`coef()`](https://rdrr.io/r/stats/coef.html) the gaps, named by
definition code.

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
summary(res, scale = 100)
#> Official definition: -4.20 (SE 3.55). Conclusion at the 95% level: not significant.
#> Definitions checked: 32. Gap ranges from -6.75 to +3.26.
#> The reference group changes with the definition: a group that is switched off joins it when its rows qualify.
#> 30 of 32 agree with the official definition on sign and significance.
#> No definition's gap differs from the official one by more than sampling noise.
#> Border fragility: none; no definition, moving up to 121.1% of the official category, differs by more than sampling noise.
#> Joint 95% band over all definitions: critical value 2.78 (pointwise 1.97); it excludes zero for 0 of 32.
#> Does the border matter? Largest difference from the official definition: +7.46 (SE 4.00) for core; joint p = 0.4143 over 31 definitions.
#> Average change in the gap from including each group, over all definitions:
#>   Delta   -3.61
#>   Islands -2.46
#>   Plains  -1.33
#>   Steppe  +0.94
#>   Hills   -0.21
#> Each group's own gap against the fixed reference (rows in no group):
#>   core    +1.20 (SE 4.91)
#>   Delta   -10.08 (SE 5.51)
#>   Hills   -5.79 (SE 6.48)
#>   Islands -14.42 (SE 4.81)
#>   Plains  -9.28 (SE 6.07)
#>   Steppe  -2.00 (SE 6.16)
#> Size and makeup of the category (official; lowest to highest over definitions):
#>   pop_category 49,951; 20,684 to 83,385
#> Every definition is a separate test: report the whole range, or the joint band, not the definition you prefer.
head(as.data.frame(res))
#>   code Delta Hills Islands Plains Steppe          gap         se          t  df
#> 1    0     0     0       0      0      0  0.032596292 0.04778294  0.6821743 140
#> 2    1     1     0       0      0      0 -0.034875908 0.03845917 -0.9068296 251
#> 3    2     0     1       0      0      0  0.004921967 0.04110156  0.1197513 222
#> 4    3     1     1       0      0      0 -0.042035713 0.03550358 -1.1839851 330
#> 5    4     0     0       1      0      0 -0.026135086 0.03738829 -0.6990179 229
#> 6    5     1     0       1      0      0 -0.061306411 0.03362705 -1.8231276 337
#>   n_category n_reference pop_category pop_reference n_changes     moved
#> 1        184        1016      20683.8      110609.2         2 0.5859174
#> 2        338         932      36969.9      101618.8         1 0.2598752
#> 3        298         928      33911.2      100414.6         1 0.3211093
#> 4        449         844      49950.9       91424.2         0 0.0000000
#> 5        301         987      33042.7      107692.0         3 0.8042818
#> 6        453         905      49138.2       98892.2         2 0.4820554
#>   official name                         change
#> 1    FALSE <NA>              drop Delta, Hills
#> 2    FALSE <NA>                     drop Hills
#> 3    FALSE <NA>                     drop Delta
#> 4     TRUE <NA>            official definition
#> 5    FALSE <NA> add Islands; drop Delta, Hills
#> 6    FALSE <NA>        add Islands; drop Hills
```
