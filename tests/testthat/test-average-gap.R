d <- sim(8)
fit <- function(data = d, ...) {
  boundary_check(data, "y", G, official = c("A", "B"), reference = "ref", core = "core",
                 weights = "w", strata = "st", cluster = "hh", verbose = FALSE, ...)
}
res <- fit()
r <- res$results
V <- vcov(res)

test_that("average_gap is the weighted mean over definitions with its joint standard error", {
  p <- c(A = 0.9, B = 0.5, C = 0.2, D = 0.7)
  w <- apply(as.matrix(r[G]), 1, function(z) prod(ifelse(z == 1, p, 1 - p)))
  a <- average_gap(res, p)
  expect_named(a, c("gap", "se", "df", "low", "high", "dropped"))
  expect_equal(a$gap, sum(w * r$gap))
  expect_equal(a$se, sqrt(drop(t(w) %*% V %*% w)))
  expect_equal(a$df, min(r$df))
  expect_equal(c(a$low, a$high), a$gap + c(-1, 1) * qt(0.975, a$df) * a$se)
  expect_equal(a$dropped, 0)
  expect_equal(unname(attr(a, "weights")), w)
  expect_named(attr(a, "weights"), as.character(r$code))
  # names, not positions, match groups
  expect_identical(average_gap(res, p[c(3, 1, 4, 2)]), a)
})

test_that("one number is every group's probability", {
  a <- average_gap(res)
  expect_equal(a$gap, mean(r$gap))
  expect_equal(unname(attr(a, "weights")), rep(1 / 16, 16))
  expect_identical(average_gap(res, 0.3), average_gap(res, c(A = .3, B = .3, C = .3, D = .3)))
  w90 <- average_gap(res, 0.5, level = 0.9)
  expect_lt(w90$high - w90$low, a$high - a$low)
})

test_that("probabilities of 0 and 1 give that single definition exactly", {
  for (i in seq_len(nrow(r))) {
    p <- unlist(r[i, G])
    a <- average_gap(res, p)
    expect_identical(a$gap, r$gap[i])
    expect_identical(a$se, r$se[i])
    expect_identical(a$df, r$df[i])
  }
  expect_identical(average_gap(res, 1)$gap, r$gap[16])
  expect_identical(average_gap(res, 0)$gap, r$gap[1])
})

test_that("definitions that cannot be estimated are dropped and reported", {
  none <- boundary_check(d, "y", G, official = c("A", "B"), reference = "ref",
                         weights = "w", strata = "st", cluster = "hh", verbose = FALSE)
  nr <- none$results
  expect_true(is.na(nr$gap[1]))                          # no core: the empty definition
  a <- average_gap(none)
  expect_equal(a$dropped, 1 / 16)
  expect_equal(a$gap, mean(nr$gap[-1]))
  expect_equal(unname(attr(a, "weights")), c(0, rep(1 / 15, 15)))
  se <- sqrt(sum(vcov(none)[-1, -1]) / 15^2)
  expect_equal(a$se, se)
  expect_error(average_gap(none, 0), "can be estimated")
})

test_that("average_gap checks its input", {
  expect_error(average_gap(fit(joint = FALSE)), "joint = TRUE")
  for (bad in list(1.2, -0.1, NA_real_, "a", c(0.5, 0.5), c(A = .5, B = .5), c(A = .5, B = .5, C = .5, E = .5),
                   c(A = .5, A = .5, B = .5, C = .5, D = .5)))
    expect_error(average_gap(res, bad), "`prob`")
  expect_error(average_gap(res, level = 2), "level")
})
