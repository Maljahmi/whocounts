d <- sim(8)
fit <- function(data = d, ...) {
  boundary_check(data, "y", G, official = c("A", "B"), reference = "ref", core = "core",
                 weights = "w", strata = "st", cluster = "hh", verbose = FALSE, ...)
}
res <- fit()

test_that("range_ci takes the extremes of the joint band", {
  band <- confint(res)
  r <- res$results
  out <- range_ci(res)
  expect_named(out, c("bound", "definition", "estimate", "low", "high"))
  expect_equal(out$bound, c("min", "max"))
  expect_equal(out$estimate, range(r$gap))
  expect_equal(out$low, c(min(band$low), max(band$low)))
  expect_equal(out$high, c(min(band$high), max(band$high)))
  expect_equal(out$definition,
               boundaryrobust:::term_labels(res, r$code[c(which.min(r$gap), which.max(r$gap))]))
  narrow <- range_ci(res, level = 0.8)
  expect_true(all(narrow$low > out$low) && all(narrow$high < out$high))
})

test_that("range_ci skips definitions that cannot be estimated", {
  none <- boundary_check(d, "y", G, official = c("A", "B"), reference = "ref",
                         weights = "w", strata = "st", cluster = "hh", verbose = FALSE)
  out <- range_ci(none)
  expect_false(anyNA(out))
  expect_equal(out$estimate, range(none$results$gap, na.rm = TRUE))
})

test_that("range_ci needs the joint covariance", {
  expect_error(range_ci(fit(joint = FALSE)), "joint = TRUE")
  expect_error(range_ci(res, level = 1), "level")
})

test_that("the intervals cover the true smallest and largest gap often enough", {
  groups <- c("A", "B", "C")
  # true gap: 0.3 for the core, B and C; 0 for A; shares 0.15 and 0.1 each
  truth <- vapply(0:7, function(code) {
    on <- (code %/% c(1, 2, 4)) %% 2 == 1
    (0.15 * 0.3 + 0.1 * sum(c(0, 0.3, 0.3)[on])) / (0.15 + 0.1 * sum(on))
  }, numeric(1))
  reps <- 200
  set.seed(2026)
  cover <- vapply(seq_len(reps), function(i) {
    n <- 1000
    s <- data.frame(cl = rep(1:50, each = 20))
    s$st <- (s$cl - 1) %/% 5 + 1
    g <- sample(c("none", "core", groups), n, TRUE, prob = c(0.55, 0.15, 0.1, 0.1, 0.1))
    s$core <- g == "core"
    for (k in groups) s[[k]] <- g == k
    s$ref <- g == "none"
    s$y <- 0.3 * (g %in% c("core", "B", "C")) + 0.5 * rnorm(50)[s$cl] + rnorm(n)
    r <- boundary_check(s, "y", groups, official = c("A", "B"), reference = "ref", core = "core",
                        strata = "st", cluster = "cl", fixed_reference = TRUE,
                        check = FALSE, verbose = FALSE)
    out <- range_ci(r)
    c(min(truth), max(truth)) >= out$low & c(min(truth), max(truth)) <= out$high
  }, logical(2))
  floor <- 0.95 - 3 * sqrt(0.95 * 0.05 / reps)
  expect_gte(mean(cover[1, ]), floor)
  expect_gte(mean(cover[2, ]), floor)
})
