# Confidence intervals for every definition, pointwise or joint

With `joint = TRUE`, the intervals form a simultaneous band: with
probability `level`, every definition's interval covers its gap at once.
The critical value is the `level` quantile of the largest \\\|t\|\\
across definitions, simulated from their estimated correlation (the
sup-t band of Montiel Olea and Plagborg-Moller, 2019), so it is far
below a Bonferroni correction when the definitions overlap heavily.

## Usage

``` r
# S3 method for class 'boundary_check'
confint(object, parm, level = 0.95, joint = !is.null(object$joint), ...)
```

## Arguments

- object:

  A `boundary_check` object.

- parm:

  Definitions to return: a vector of codes, or of names from `named` and
  `"official"`; or a list, each element one definition as
  [`contrast()`](https://maljahmi.github.io/whocounts/reference/contrast.md)
  reads it (so `list(c("A", "B"))` is the definition that switches on
  groups A and B). All definitions by default.

- level:

  Confidence level.

- joint:

  If `TRUE` (the default when the covariance across definitions was
  estimated), a simultaneous band; if `FALSE`, pointwise intervals.

- ...:

  Not used.

## Value

A data frame with `code`, `name`, `gap`, `low`, and `high`, and the
critical value as attribute `crit` (one per row for pointwise intervals
when the definitions' degrees of freedom differ).

## Details

The band is not needed to claim that the gap has the same sign under
every definition. That claim holds, with no correction for the number of
definitions, when every definition's own test rejects with that sign (an
intersection-union test; Berger, 1982). The band is for statements about
the values themselves, such as a range that covers every definition's
gap at once.

## References

Berger, R. L. (1982). Multiparameter hypothesis testing and acceptance
sampling. *Technometrics*, 24(4), 295–300.

Montiel Olea, J. L., and Plagborg-Moller, M. (2019). Simultaneous
confidence bands: Theory, implementation, and an application to SVARs.
*Journal of Applied Econometrics*, 34(1), 1–17.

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
band <- confint(res)
attr(band, "crit")
#> [1] 2.777499
head(band)
#>   code     name          gap        low       high
#> 1    0     <NA>  0.032596292 -0.1001208 0.16531337
#> 2    1     <NA> -0.034875908 -0.1416962 0.07194440
#> 3    2     <NA>  0.004921967 -0.1092376 0.11908153
#> 4    3 official -0.042035713 -0.1406469 0.05657547
#> 5    4     <NA> -0.026135086 -0.1299810 0.07771087
#> 6    5     <NA> -0.061306411 -0.1547055 0.03209271
```
