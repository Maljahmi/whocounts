test_that("replicate-weight standard errors match survey::svrepdesign()", {
  skip_if_not_installed("survey")
  d <- sim(3, lonely = FALSE)
  des <- survey::svydesign(ids = ~hh, strata = ~st, weights = ~w, data = d, nest = TRUE)
  set.seed(4)
  rd <- survey::as.svrepdesign(des, type = "bootstrap", replicates = 30)
  rw <- stats::weights(rd, "analysis")
  for (j in seq_len(ncol(rw))) d[[paste0("rw", j)]] <- rw[, j]
  ctrl <- ~ age + educ
  res <- boundary_check(d, "y", G, official = c("A", "B"), reference = "ref", core = "core",
                        controls = ctrl, fe = "year", weights = "w", repweights = paste0("rw", 1:30),
                        rep_type = "other", rep_scale = rd$scale, rep_rscales = rd$rscales,
                        rep_mse = rd$mse, verbose = FALSE)
  expect_equal(res$spec$variance, "replicate weights")
  expect_lt(max(res$check$rel_diff), 1e-8)
  for (on in list(c("A", "B"), G, character(0))) {
    incat <- d$core | (if (length(on)) Reduce(`|`, d[on]) else FALSE)
    keep <- (incat | d$ref) & !is.na(d$y)
    fit <- survey::svyglm(y ~ D + age + educ + factor(year),
                          design = subset(stats::update(rd, D = as.numeric(incat)), keep))
    i <- if (length(on)) sum(2^(match(on, G) - 1)) + 1 else 1
    expect_equal(res$results$gap[i], stats::coef(fit)[["D"]], tolerance = 1e-9)
    expect_equal(res$results$se[i], survey::SE(fit)[["D"]], tolerance = 1e-8)
  }
  # replicate covariance across definitions, from the replicate estimates themselves
  dev <- sweep(res$replicates, 2, colMeans(res$replicates))
  expect_equal(unname(vcov(res)), rd$scale * crossprod(dev * rd$rscales, dev), tolerance = 1e-12)
})

test_that("rep_type sets the variance scale", {
  d <- sim(5, lonely = FALSE)
  set.seed(6)
  for (j in 1:8) d[[paste0("r", j)]] <- d$w * stats::runif(nrow(d), 0.5, 1.5)
  base <- list(data = d, outcome = "y", groups = c("A", "B"), official = "A", reference = "ref",
               core = "core", weights = "w", repweights = paste0("r", 1:8), verbose = FALSE)
  sdr <- do.call(boundary_check, c(base, list(rep_type = "sdr")))
  other <- do.call(boundary_check, c(base, list(rep_type = "other", rep_scale = 4 / 8)))
  jk1 <- do.call(boundary_check, c(base, list(rep_type = "jk1")))
  expect_equal(sdr$results$se, other$results$se)
  expect_equal(jk1$results$se, sdr$results$se * sqrt((7 / 8) / (4 / 8)))
  expect_error(do.call(boundary_check, c(base, list(rep_type = "other"))), "needs `rep_scale`")
  expect_error(do.call(boundary_check, c(base, list(strata = "st"))), "not both")
})

test_that("negative replicate weights are used with their sign", {
  d <- sim(7, lonely = FALSE)
  set.seed(2)
  R <- 16
  for (j in seq_len(R)) d[[paste0("rw", j)]] <- d$w * (1 + 0.6 * stats::rnorm(nrow(d)))
  expect_true(any(unlist(d[paste0("rw", seq_len(R))]) < 0))
  res <- boundary_check(d, "y", G, official = c("A", "B"), reference = "ref", core = "core",
                        controls = ~ age, fe = "year", weights = "w", repweights = paste0("rw", seq_len(R)),
                        rep_type = "sdr", verbose = FALSE)
  expect_lt(max(res$check$rel_diff), 1e-8)                 # the direct refit runs and agrees
  expect_false(anyNA(res$results$se))
  # the official definition from the normal equations, which take signed weights
  incat <- d$core | d$A | d$B
  s <- (incat | d$ref) & !is.na(d$y)
  X <- stats::model.matrix(~ D + age + factor(year), transform(d, D = as.numeric(incat))[s, ])
  th <- vapply(0:R, function(j) {
    w <- (if (j == 0) d$w else d[[paste0("rw", j)]])[s]
    solve(crossprod(X, X * w), crossprod(X, w * d$y[s]))[2]
  }, numeric(1))
  o <- which(res$results$official)
  expect_equal(res$results$gap[o], th[1], tolerance = 1e-9)
  expect_equal(res$results$se[o], sqrt(4 / R * sum((th[-1] - th[1])^2)), tolerance = 1e-9)
})
