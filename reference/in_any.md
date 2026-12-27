# Flag rows where any of several columns takes one of the given values

Builds a group membership column for
[`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
when a person can qualify through more than one variable, such as a
first ancestry, a second ancestry, and a birthplace.

## Usage

``` r
in_any(data, columns, values)
```

## Arguments

- data:

  A data frame.

- columns:

  Names of the columns to look in.

- values:

  The values that count. Missing values never match.

## Value

A logical vector with one value per row of `data`.

## Examples

``` r
in_any(toy_survey, c("origin1", "origin2"), "Delta")[1:10]
#>  [1] FALSE FALSE FALSE FALSE FALSE FALSE  TRUE  TRUE FALSE FALSE
```
