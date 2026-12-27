# The nested definitions of ordered groups

For groups in order from the core outward, such as the bands of
[`cut_groups()`](https://maljahmi.github.io/whocounts/reference/cut_groups.md),
the definitions that respect the order: none of them, the first, the
first two, and so on.

## Usage

``` r
nested_definitions(groups)
```

## Arguments

- groups:

  Group names, in order.

## Value

A list of `length(groups) + 1` character vectors, for
[`keep_definitions()`](https://maljahmi.github.io/whocounts/reference/keep_definitions.md).

## Examples

``` r
nested_definitions(c("to125", "to150"))
#> [[1]]
#> character(0)
#> 
#> [[2]]
#> [1] "to125"
#> 
#> [[3]]
#> [1] "to125" "to150"
#> 
```
