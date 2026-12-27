# Contributing

## Report a bug

Open an issue at <https://github.com/Maljahmi/whocounts/issues>. Include
a small example that shows the problem, what you expected, what you got,
and [`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html). Do not
attach survey microdata you are not free to share: reproduce the problem
with simulated data, such as `toy_survey`.

## Run the tests and checks

From the package folder:

``` r

testthat::test_local()
```

``` sh
R CMD build .
R CMD check --as-cran whocounts_*.tar.gz
```

A change to the code needs a test that fails without it. Documentation
is written with roxygen2: edit the comments in `R/`, then run
`roxygen2::roxygenise()`.

## Data

Examples, tests and vignettes use simulated data or public-domain data
only. Do not add data whose terms forbid redistribution, and do not add
anything that identifies a person. The scripts in `validation/` read
their input from paths given in environment variables and ship no data.
