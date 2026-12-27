# A small simulated survey for the examples

Simulated data, not real people; the numbers mean nothing. People aged
25 to 64 in 1,200 households, 30 strata, and three survey years. An
imaginary "Coastal" category has a core (origin Coast) and five
contested origins (Delta, Hills, Islands, Plains, Steppe).

## Usage

``` r
toy_survey
```

## Format

A data frame with one row per person:

- year:

  Survey year: 2019, 2021, or 2023.

- stratum:

  Sampling stratum.

- household:

  Household, the cluster.

- weight:

  Survey weight.

- age:

  Age in years.

- female:

  Logical.

- educ:

  Education, a factor with four levels.

- origin1, origin2:

  First and second origin, `NA` if none.

- white:

  Logical: reports White race. The examples use it as the reference
  group.

- logwage:

  Log wage; `NA` for people without wages.

## Source

Simulated by `data-raw/toy_survey.R` in the package's source repository.
