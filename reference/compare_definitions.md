# Compare two or three whole definitions of a group

For the common case where you already have two or three complete
definitions of who is in the group, each a TRUE/FALSE column (for
example disabled under the American Community Survey questions and
disabled under the Washington Group questions), `compare_definitions()`
estimates the gap under each and the difference between them, with the
standard error of the difference.

## Usage

``` r
compare_definitions(
  data = NULL,
  outcome,
  definitions,
  reference = NULL,
  ...,
  label = "category",
  verbose = TRUE
)
```

## Arguments

- data:

  A data frame, or `NULL` when `design` is given.

- outcome:

  Name of the outcome column.

- definitions:

  A named list or named character vector of two or three column names.
  Each column is TRUE/FALSE (or 0/1) for whether the row is in the group
  under that definition. The names label the definitions; the first is
  the official one. Missing values are an error (with the count), except
  in rows left out by `subset`.

- reference:

  Name of a TRUE/FALSE column for the reference group. By default the
  reference is everyone in none of the definitions, and is the same
  people under every definition. When you give one, rows that a
  definition leaves out join the reference only if they qualify, as in
  [`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
  with `fixed_reference = FALSE`; give `fixed_reference = TRUE` to hold
  it fixed.

- ...:

  Passed to
  [`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md):
  `weights`, `strata`, `cluster`, `repweights` and the other
  replicate-weight arguments, `design`, `controls`, `fe`, `subset`,
  `describe`, `joint` and so on. Not `groups`, `official`, `core` or
  `named`, which this function sets.

- label:

  Label for the category, as in
  [`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md).

- verbose:

  Print the line that gives the size of the overlap.

## Value

A `boundary_check` object with the supplied definitions. Its `compare`
element holds the row counts of the cells.

## Details

It builds the cells the definitions cut the sample into (with two
definitions: in both, in the first only, in the second only; with three:
seven cells), runs
[`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
with those cells as the groups and the cell in every definition as the
core, and keeps the supplied definitions. A cell with no rows is left
out, so one definition nested in the other works. The reference is
people in none of the definitions and is the same people under every
definition (`fixed_reference = TRUE`), unless you give `reference`. One
line says how many rows are in each cell.

The result is a
[`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
object restricted with
[`keep_definitions()`](https://maljahmi.github.io/whocounts/reference/keep_definitions.md)
to the supplied definitions, so
[`contrast()`](https://maljahmi.github.io/whocounts/reference/contrast.md),
[`border_report()`](https://maljahmi.github.io/whocounts/reference/border_report.md),
[plot()](https://maljahmi.github.io/whocounts/reference/plot.boundary_check.md),
[`definition_table()`](https://maljahmi.github.io/whocounts/reference/definition_table.md)
and
[summary()](https://maljahmi.github.io/whocounts/reference/summary.boundary_check.md)
work on it. The first definition is the official one. The joint band and
the border test cover the supplied definitions only, so they allow for
choosing among those and no more.

## See also

[`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
for contested groups that are not whole definitions;
[`contrast()`](https://maljahmi.github.io/whocounts/reference/contrast.md)
for the difference between two definitions.

## Examples

``` r
a <- acs_disability
a$any_six <- rowSums(a[c("hearing", "vision", "cognitive", "ambulatory",
                         "selfcare", "independent")]) > 0
a$mobility <- a$ambulatory == 1 | a$selfcare == 1 | a$independent == 1
res <- compare_definitions(a, "employed", c(Census = "any_six", Mobility = "mobility"),
                           weights = "PWGTP", repweights = paste0("PWGTP", 1:80))
#> Overlap: 514 in both (Census and Mobility), 0 in Mobility only, 404 in Census only; 5,061 in none of them.
#> Assuming successive-difference replicate weights (rep_type = "sdr", variance scale 4/R), as in the ACS and CPS. Set `rep_type` if yours are another kind.
contrast(res, "Mobility", "Census")
#>                from       to       diff         se        t            p
#> 1 Census (official) Mobility -0.1831401 0.02546544 -7.19171 3.205659e-10
#>          low       high      corr
#> 1 -0.2338278 -0.1324524 0.6947817
```
