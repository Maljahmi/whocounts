d <- sim(2)
args <- list(data = d, outcome = "y", groups = G, official = c("A", "B"), reference = "ref",
             core = "core", weights = "w", strata = "st", cluster = "hh",
             named = list(Wide = G, Narrow = character(0)), verbose = FALSE)

test_that("the covariance across definitions matches the brute-force covariance", {
  for (ctrl in list(NULL, ~ age + educ)) {
    res <- do.call(boundary_check, c(args, list(controls = ctrl, fe = "year", joint = TRUE)))
    b <- brute_all(res, d, controls = ctrl, fe = "year")
    V <- brute_cov(d, b$Z)
    expect_equal(unname(vcov(res)), V, tolerance = 1e-9)
    expect_equal(dim(vcov(res)), c(16L, 16L))
  }
})

test_that("the covariance among named definitions does not need joint = TRUE", {
  full <- do.call(boundary_check, c(args, list(controls = ~ age, joint = TRUE)))
  part <- do.call(boundary_check, c(args, list(controls = ~ age, joint = FALSE)))
  expect_null(part$vcov)
  key <- rownames(part$vcov_key)
  expect_equal(part$vcov_key, full$vcov[key, key], tolerance = 1e-10)
  expect_equal(part$results$se, full$results$se, tolerance = 1e-12)
  expect_equal(contrast(part, "Wide"), contrast(full, "Wide"), tolerance = 1e-10)
  expect_error(contrast(part, c("A", "C")), "joint = TRUE")
  expect_error(confint(part, joint = TRUE), "joint = TRUE")
  expect_equal(attr(confint(part), "crit"), stats::qt(0.975, part$results$df))
  expect_error(vcov(part), "joint = TRUE")
})

test_that("contrast() gives the difference and its standard error", {
  res <- do.call(boundary_check, c(args, list(controls = ~ age, fe = "year", joint = TRUE)))
  b <- brute_all(res, d, controls = ~ age, fe = "year")
  cc <- contrast(res, to = list("Wide", c("A", "C"), 0), from = "Narrow")
  i <- c(15, 5, 0) + 1
  expect_equal(cc$diff, b$gap[i] - b$gap[1], tolerance = 1e-9)
  for (k in 1:3) {
    v <- brute_cov(d, b$Z[, i[k]] - b$Z[, 1])
    expect_equal(cc$se[k], sqrt(v[1, 1]), tolerance = 1e-9)
  }
  expect_equal(cc$to, c("Wide", "core + A + C", "Narrow"))
  expect_equal(cc$diff[3], 0)
})

test_that("the joint band is wider than pointwise and narrower than Bonferroni", {
  res <- do.call(boundary_check, c(args, list(controls = ~ age, fe = "year")))
  expect_true(res$spec$joint)                       # 16 definitions: on by default
  band <- confint(res)
  crit <- attr(band, "crit")
  expect_gt(crit, stats::qnorm(0.975))
  expect_lt(crit, stats::qnorm(1 - 0.025 / 16))
  expect_equal(band$high - band$gap, crit * res$results$se)
  point <- confint(res, parm = c("official", "Wide"), joint = FALSE)
  expect_equal(attr(point, "crit"), stats::qt(0.975, res$results$df[c(3, 15) + 1]))
  expect_equal(point$code, c(3, 15))
  # same seed every time, and the caller's random numbers are left alone
  set.seed(9)
  before <- stats::runif(1)
  set.seed(9)
  again <- do.call(boundary_check, c(args, list(controls = ~ age, fe = "year")))
  expect_identical(stats::runif(1), before)
  expect_identical(again$joint$max_t, res$joint$max_t)
})

test_that("with one definition the joint band reduces to the pointwise one", {
  r <- sim_max_abs(matrix(1, 1, 1), B = 20000)
  expect_equal(stats::quantile(r, 0.95, names = FALSE), stats::qnorm(0.975), tolerance = 0.02)
  r2 <- sim_max_abs(diag(2), B = 20000)               # independent: (1 - a)^(1/2) quantile
  expect_equal(stats::quantile(r2, 0.95, names = FALSE), stats::qnorm(1 - (1 - sqrt(0.95)) / 2),
               tolerance = 0.02)
})
