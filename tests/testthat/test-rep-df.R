d <- sim(8)
d$few <- (d$st - 1) %% 3 * 2 + d$hh %% 2 + 1       # 6 clusters in 3 strata
d$fst <- (d$st - 1) %% 3 + 1

fit <- function(data, R, ...) {
  boundary_check(data, "y", G, official = c("A", "B"), reference = "ref", core = "core",
                 weights = "w", repweights = paste0("rw", seq_len(R)), rep_type = "bootstrap",
                 verbose = FALSE, ...)
}

boot <- function(data, ids, strata, R) {
  des <- survey::svydesign(ids = ids, strata = strata, weights = ~w, data = data, nest = TRUE)
  set.seed(4)
  rd <- survey::as.svrepdesign(des, type = "bootstrap", replicates = R)
  rw <- stats::weights(rd, "analysis")
  for (j in seq_len(R)) data[[paste0("rw", j)]] <- rw[, j]
  list(data = data, design = rd)
}

test_that("replicate degrees of freedom are survey::degf() when the replicates span few dimensions", {
  skip_if_not_installed("survey")
  b <- boot(d, ~few, ~fst, 60)
  res <- fit(b$data, 60)
  expect_lt(res$spec$df, 10)
  expect_equal(res$spec$df, survey::degf(b$design))
  expect_equal(unique(res$results$df), survey::degf(b$design))
  expect_equal(unique(group_gaps(res)$df), survey::degf(b$design))
  expect_equal(attr(confint(res, joint = FALSE), "crit"), stats::qt(0.975, survey::degf(b$design)))
})

test_that("replicate degrees of freedom stay at replicates minus one when there are many clusters", {
  skip_if_not_installed("survey")
  b <- boot(d, ~hh, ~st, 60)
  res <- fit(b$data, 60)
  expect_equal(res$spec$df, 59)
  expect_equal(survey::degf(b$design), 59)
})

test_that("rows outside the estimation sample count toward the rank, and df overrides it", {
  skip_if_not_installed("survey")
  b <- boot(d, ~few, ~fst, 60)
  part <- fit(b$data, 60, subset = b$data$age < 40)
  expect_equal(part$spec$df, survey::degf(b$design))
  expect_equal(fit(b$data, 60, df = 25)$spec$df, 25)
})

test_that("identical replicate weights leave no degrees of freedom", {
  dd <- d
  for (j in 1:5) dd[[paste0("rw", j)]] <- dd$w * 1.1
  expect_error(fit(dd, 5), "no degrees of freedom")
})
