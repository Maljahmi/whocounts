test_that("definitions with too few people are withheld everywhere, with a warning", {
  set.seed(1)
  d <- data.frame(y = rnorm(1000), A = 1:1000 <= 200, B = 1:1000 == 201)
  expect_warning(r <- boundary_check(d, "y", c("A", "B"), "A", verbose = FALSE), "fewer than 10 people")
  expect_equal(is.na(r$results$gap), c(TRUE, FALSE, TRUE, FALSE))
  expect_true(all(is.na(vcov(r)["2", ])))
  expect_true(is.na(group_gaps(r)$gap[2]))
  expect_equal(r$joint$border$n, 1)
  expect_match(border_report(r)$text, "fewer than 10 people in one", all = FALSE)
  old <- boundary_check(d, "y", c("A", "B"), "A", verbose = FALSE, min_n = 1)
  expect_equal(old$results$gap[3], d$y[201] - mean(d$y[-201]))
  expect_equal(old$results$gap[c(2, 4)], r$results$gap[c(2, 4)])
  expect_error(boundary_check(d, "y", "A", "A", min_n = 0), "min_n")
})

test_that("people of zero weight do not count toward min_n, and replicates are withheld too", {
  d <- acs_disability
  d$few <- seq_len(nrow(d)) <= 15
  d$PWGTP[1:8] <- 0
  expect_warning(r <- boundary_check(d, "employed", c("hearing", "few"), "hearing", weights = "PWGTP",
                                     repweights = paste0("PWGTP", 1:80), rep_type = "sdr", verbose = FALSE),
                 "fewer than 10")
  expect_true(is.na(r$results$se[3]))
  expect_true(all(is.na(r$replicates[, 3])))
})

test_that("compare_definitions() warns about small supplied definitions, not small cells", {
  d <- data.frame(y = rep(0:1, 100), a = 1:200 <= 60, b = 1:200 <= 64)
  expect_no_warning(compare_definitions(d, "y", c(A = "a", B = "b"), verbose = FALSE))
  d$b <- 1:200 > 195
  expect_warning(compare_definitions(d, "y", c(A = "a", B = "b"), verbose = FALSE), "1 of 2 definitions")
})

test_that("border_report() gives the range intervals to the lowest and highest gap", {
  set.seed(5)
  n <- 4000
  d <- data.frame(A = seq_len(n) <= 1000, B = seq_len(n) > n - 30)
  d$y <- rnorm(n) + 0.3 * d$A + 0.5 * d$B
  r <- boundary_check(d, "y", c("A", "B"), "A", fixed_reference = TRUE, verbose = FALSE)
  s <- grep("Allowing for the search", border_report(r)$text, value = TRUE)
  expect_match(s, "lowest gap, whichever definition has it")
  expect_no_match(s, "under B")
})

test_that("a control with a large offset is kept", {
  set.seed(1)
  d <- data.frame(A = 1:1000 <= 200, B = 1:1000 > 900, t = 1.7e9 + rnorm(1000, 0, 2e4), k = 1.7e9)
  d$y <- d$A + (d$t - 1.7e9) / 2e3 + rnorm(1000)
  r <- boundary_check(d, "y", c("A", "B"), "A", controls = ~ t + k, verbose = FALSE)
  d$t0 <- d$t - 1.7e9
  expect_equal(r$results$gap[2], unname(coef(lm(y ~ A + t0, d))["ATRUE"]))
  expect_equal(r$spec$aliased, "k")
})

test_that("zero-weight rows do not add degrees of freedom", {
  set.seed(2)
  d <- data.frame(y = rnorm(1000), cl = rep(1:50, each = 20), w = 1)
  d$A <- 1:1000 %% 20 < 5
  d$w[d$A & d$cl > 3] <- 0
  d$B <- 1:1000 %% 20 == 10
  f <- function(z) boundary_check(z, "y", c("A", "B"), "A", weights = "w", cluster = "cl", verbose = FALSE)$results
  expect_equal(f(d)$df, f(d[d$w > 0, ])$df)
})

test_that("compare_definitions() reports dropped rows and takes a 0/1 subset", {
  d <- data.frame(y = rnorm(1000), a = 1:1000 <= 130, b = 1:1000 > 79 & 1:1000 <= 200, s = rep(0:1, 500))
  d$y[1:50] <- NA
  expect_message(compare_definitions(d, "y", c(A = "a", B = "b")), "50 \\(outcome\\)")
  r <- compare_definitions(d, "y", c(A = "a", B = "b"), subset = "s", verbose = FALSE)
  expect_equal(r$spec$n, 475)
})

test_that("a logical outcome is 0/1, min_change passes through, and p is never 0", {
  d <- acs_disability
  three <- c("hearing", "vision", "ambulatory")
  f <- function(d) boundary_check(d, "employed", three, three, weights = "PWGTP", verbose = FALSE)
  a <- f(d)
  expect_equal(f(transform(d, employed = employed == 1))$results, a$results)
  expect_equal(border_fragility(a, min_change = 10)$moved, Inf)
  expect_match(border_report(a, min_change = 10)$text, "by at least 10.00", all = FALSE)
  expect_gt(a$joint$border$p, 0)
})

test_that("summary() makes no comparison with an official definition that has no estimate", {
  d <- data.frame(y = rnorm(100), a = 1:100 <= 30, b = 1:100 > 60)
  r <- suppressWarnings(boundary_check(d, "y", c("a", "b"), character(0), verbose = FALSE))
  s <- capture.output(summary(r))
  expect_match(s, "official definition could not be estimated", all = FALSE)
  expect_no_match(paste(s, collapse = " "), "agree with|NA%")
})
