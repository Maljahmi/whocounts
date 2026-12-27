# Bands of a continuous variable, for a category defined by a cutoff

When a category is defined by a cutoff, such as income below 100, 125,
or 150 percent of a poverty line, or age 55, 60, or 65 and over, cut the
variable at the candidate cutoffs. Each band between two cutoffs is then
a group that
[`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
can switch in and out, and the first band, the one every definition
includes, can be the `core`.

## Usage

``` r
cut_groups(x, breaks, labels = NULL)
```

## Arguments

- x:

  A numeric variable.

- breaks:

  At least two cutoffs, in order from the core outward: increasing
  (`c(0, 1, 1.25, 1.5)` for "below a line") or decreasing
  (`c(Inf, 65, 60, 55)` for "this age and over"). Every band includes
  its lower end and excludes its upper end, whichever way the breaks
  run.

- labels:

  A distinct name for each band; by default `"from_<lower>_to_<upper>"`.

## Value

A data frame with one `TRUE`/`FALSE` column per interval between
consecutive breaks, in the order of the breaks, to
[`cbind()`](https://rdrr.io/r/base/cbind.html) onto the data. A missing
`x` is missing in every column.

## See also

[`nested_definitions()`](https://maljahmi.github.io/whocounts/reference/nested_definitions.md),
[`keep_definitions()`](https://maljahmi.github.io/whocounts/reference/keep_definitions.md)

## Examples

``` r
head(cut_groups(c(0.4, 1.1, 1.3, 2), c(0, 1, 1.25, 1.5)))
#>   from_0_to_1 from_1_to_1.25 from_1.25_to_1.5
#> 1        TRUE          FALSE            FALSE
#> 2       FALSE           TRUE            FALSE
#> 3       FALSE          FALSE             TRUE
#> 4       FALSE          FALSE            FALSE
cut_groups(c(50, 57, 62, 70), c(Inf, 65, 60, 55))
#>   from_65_to_Inf from_60_to_65 from_55_to_60
#> 1          FALSE         FALSE         FALSE
#> 2          FALSE         FALSE          TRUE
#> 3          FALSE          TRUE         FALSE
#> 4           TRUE         FALSE         FALSE
```
