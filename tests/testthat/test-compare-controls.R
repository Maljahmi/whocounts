three <- c("cognitive", "ambulatory", "independent")
sets <- list(None = NULL, Age = ~ age, Full = c("age", "sex", "educ"))

test_that("each control set is the boundary_check() result on the shared rows", {
  d <- acs_disability
  d$age[1:50] <- NA
  cc <- compare_controls(d, "employed", three, three, sets, weights = "PWGTP", fixed_reference = TRUE)
  for (s in names(sets)) {
    one <- boundary_check(d[-(1:50), ], "employed", three, three, controls = sets[[s]], weights = "PWGTP",
                          fixed_reference = TRUE, verbose = FALSE)
    expect_equal(unname(cc$gaps[, s]), one$results$gap)
  }
  expect_equal(cc$table$gap, unname(cc$gaps["official", ]))
  g <- cc$gaps[-1, ]
  expect_equal(cc$spread[["definitions"]], mean(apply(g, 2, max) - apply(g, 2, min)))
  expect_equal(cc$spread[["controls"]], mean(apply(g, 1, max) - apply(g, 1, min)))
  expect_output(print(cc, scale = 100), "Changing who counts")
})

test_that("subset and logit models pass through", {
  d <- acs_disability
  d$young <- d$age < 45
  cc <- compare_controls(d, "employed", three, three, sets, subset = "young", model = "logit",
                         fixed_reference = TRUE)
  expect_equal(cc$models$Age$spec$model, "logit")
  expect_equal(cc$models$Full$spec$n, sum(d$young))
})

test_that("bad control sets stop with a reason", {
  f <- function(s) compare_controls(acs_disability, "employed", three, three, s)
  expect_error(f(~age), "two or more")
  expect_error(f(list(~age, ~sex)), "distinct names")
  expect_error(f(list(a = NULL, b = ~nothing)), "nothing")
  expect_error(f(list(a = NULL, b = 3)), "one-sided")
})
