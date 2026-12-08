d <- sim(8)
d$all <- TRUE
args <- list(data = d, outcome = "y", groups = G, official = c("A", "B"), core = "core",
             controls = ~ age + educ, fe = "year", weights = "w", strata = "st", cluster = "hh",
             verbose = FALSE)
same <- c("results", "vcov", "vcov_key", "joint", "group_gaps", "group_vcov", "check")

test_that("reference = NULL equals a reference column that is TRUE on every row", {
  for (fixed in c(FALSE, TRUE)) {
    a <- c(args, list(fixed_reference = fixed))
    null <- do.call(boundary_check, c(a, list(reference = NULL)))
    all <- do.call(boundary_check, c(a, list(reference = "all")))
    expect_identical(null[same], all[same])
  }
})

test_that("reference is NULL by default and stays the fifth argument", {
  expect_identical(names(formals(boundary_check))[5], "reference")
  expect_null(formals(boundary_check)$reference)
  null <- do.call(boundary_check, args)
  all <- do.call(boundary_check, c(args, list(reference = "all")))
  expect_identical(null$results, all$results)
})
