d <- sim(6)
args <- list(data = d, outcome = "y", groups = G, official = c("A", "B"), reference = "ref",
             core = "core", weights = "w", strata = "st", cluster = "hh", fe = "year", verbose = FALSE)
res <- do.call(boundary_check, args)
r <- res$results
o <- which(r$official)

test_that("breakdown_frontier() finds the least reclassification that reaches each target", {
  q <- c(-1, 0, 0.5, 1.5, 3, 50)
  f <- breakdown_frontier(res, q)
  expect_equal(f$ratio, q)
  expect_equal(f$target, q * r$gap[o])
  rel <- r$gap / r$gap[o]
  for (i in seq_along(q)) {
    ok <- which(!r$official & (if (q[i] < 1) rel <= q[i] else rel >= q[i]))
    expect_identical(f$reached[i], length(ok) > 0)
    if (!length(ok)) {
      expect_true(is.na(f$moved[i]))
      next
    }
    expect_equal(f$moved[i], min(r$moved[ok]))
    expect_equal(f$gap[i], r$gap[f$code[i] + 1])
    expect_equal(f$diff[i], f$gap[i] - r$gap[o])
    expect_equal(f$diff_se[i], contrast(res, f$code[i])$se, tolerance = 1e-10)
  }
  expect_false(f$reached[6])
  expect_error(breakdown_frontier(res, c(0, 1)), "other than 1")
  # without the covariance across definitions the frontier still works
  part <- do.call(boundary_check, c(args, list(joint = FALSE)))
  fp <- breakdown_frontier(part, q)
  expect_equal(fp$gap, f$gap)
  expect_true(all(is.na(fp$diff_se)))
})

test_that("breakdown() by difference tests the contrast with the official definition", {
  expect_identical(breakdown(res), breakdown(res, criterion = "difference"))
  V <- vcov(res)
  dif <- r$gap - r$gap[o]
  sed <- sqrt(pmax(diag(V) + V[o, o] - 2 * V[, o], 0))
  crit <- stats::quantile(res$joint$border_max, 0.95, names = FALSE)
  expect_gt(crit, stats::qt(0.975, res$spec$df))
  hit <- which(sed > 0 & abs(dif) > crit * sed)
  b <- breakdown(res, criterion = "difference")
  if (!length(hit)) {
    expect_null(b)
  } else {
    expect_equal(b$moved[1], min(r$moved[hit]))
    expect_true(all(abs(b$diff) > crit * b$diff_se))
    expect_true(all(b$conclusion %in% c("gap below the official one", "gap above the official one")))
  }
  # a threshold no definition reaches
  expect_null(breakdown(res, criterion = "difference", min_change = 1e6))
  part <- do.call(boundary_check, c(args, list(joint = FALSE)))
  expect_error(breakdown(part, criterion = "difference"), "joint = TRUE")
})

test_that("a planted difference is found and a null one is not", {
  set.seed(3)
  e <- sim(11)
  e$y <- 1 + 0.02 * e$age + 2 * e$C + stats::rnorm(nrow(e))      # only group C differs
  big <- boundary_check(e, "y", G, official = c("A", "B"), reference = "ref", core = "core",
                        weights = "w", strata = "st", cluster = "hh", fe = "year",
                        fixed_reference = TRUE, verbose = FALSE)
  b <- breakdown(big, criterion = "difference")
  expect_identical(b$change[b$by != "fewest decisions" | nrow(b) == 1][1], "add C")
  e$y <- 1 + 0.02 * e$age + stats::rnorm(nrow(e))                # nothing differs
  null <- boundary_check(e, "y", G, official = c("A", "B"), reference = "ref", core = "core",
                         weights = "w", strata = "st", cluster = "hh", fe = "year",
                         fixed_reference = TRUE, verbose = FALSE)
  expect_null(breakdown(null, criterion = "difference"))
})
