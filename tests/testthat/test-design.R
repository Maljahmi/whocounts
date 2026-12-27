skip_if_not_installed("survey")

d <- sim(8)
d$stage2 <- seq_len(nrow(d))                       # a second stage: persons within households
make <- function(data, ...) survey::svydesign(ids = ~hh, strata = ~st, weights = ~w, data = data, nest = TRUE, ...)
des <- make(d)
d$w <- as.numeric(stats::weights(des))             # 1 / (1 / w), so both routes see the same bits
base <- list(outcome = "y", groups = G, official = c("A", "B"), reference = "ref", core = "core",
             controls = ~ age + educ, fe = "year", verbose = FALSE)
by_design <- function(design, ...) do.call(boundary_check, c(base, list(design = design, ...)))
by_name <- function(data, ...) do.call(boundary_check, c(list(data = data), base, list(...)))
same <- c("results", "vcov", "vcov_key", "joint", "group_gaps", "group_vcov", "check")

set.seed(3)
rdes <- survey::as.svrepdesign(des, type = "bootstrap", replicates = 40)
with_reps <- function(data, design) {
  rw <- stats::weights(design, "analysis")
  for (j in seq_len(ncol(rw))) data[[paste0("rw", j)]] <- as.numeric(rw[, j])
  data$pw <- as.numeric(stats::weights(design, "sampling"))
  data
}

# svyglm on the design itself, for the official definition and the widest one
expect_svyglm <- function(res, design) {
  op <- options(survey.lonely.psu = "adjust")
  on.exit(options(op))
  v <- design$variables
  for (on in list(c("A", "B"), G)) {
    incat <- v$core | rowSums(as.matrix(v[on])) > 0
    des_d <- stats::update(design, D = as.numeric(incat))
    keep <- (incat | v$ref) & !is.na(v$y)
    fit <- survey::svyglm(y ~ D + age + educ + factor(year), design = des_d[keep, ])
    row <- res$results[def_code(on, G) + 1, ]
    expect_equal(row$gap, unname(stats::coef(fit)["D"]), tolerance = 1e-8)
    expect_equal(row$se, unname(survey::SE(fit)["D"]), tolerance = 1e-8)
  }
}

test_that("a linearization design gives the same results as naming its columns", {
  res <- by_design(des)
  named <- by_name(d, weights = "w", strata = "st", cluster = "hh")
  expect_identical(res[same], named[same])
  expect_svyglm(res, des)
})

test_that("data can be given with the design, to add columns made after it", {
  extra <- d
  extra$A2 <- extra$A
  res <- do.call(boundary_check, utils::modifyList(
    c(list(data = extra, design = des), base), list(groups = c("A2", "B", "C", "D"), official = c("A2", "B"))))
  expect_identical(res$results$gap, by_design(des)$results$gap)
  expect_error(by_design(des, data = d[-1, ]), "same rows")
  expect_error(by_design(des, data = d[rev(seq_len(nrow(d))), ]), "same rows")
})

test_that("a design without clusters or strata matches the call without them", {
  simple <- survey::svydesign(ids = ~1, weights = ~w, data = d)
  dd <- d
  dd$w <- as.numeric(stats::weights(simple))
  expect_identical(by_design(simple)$results, by_name(dd, weights = "w")$results)
})

test_that("only the first stage of a multistage design is used, with a message", {
  two <- survey::svydesign(ids = ~ hh + stage2, strata = ~st, weights = ~w, data = d, nest = TRUE)
  expect_message(res <- by_design(two), "first stage")
  expect_identical(res$results, by_design(des)$results)
  expect_svyglm(res, two)
})

test_that("a replicate design gives the same results as naming its columns", {
  res <- by_design(rdes)
  dd <- with_reps(d, rdes)
  named <- by_name(dd, weights = "pw", repweights = paste0("rw", 1:40), rep_type = "other",
                   rep_scale = rdes$scale, rep_rscales = rdes$rscales, rep_mse = rdes$mse)
  expect_identical(res[same], named[same])
  expect_svyglm(res, rdes)
})

test_that("unequal rscales and the mse setting of a replicate design are carried over", {
  for (mse in c(TRUE, FALSE)) {
    jk <- survey::as.svrepdesign(
      survey::svydesign(ids = ~hh, strata = ~st, weights = ~w, data = d[d$st != 13, ], nest = TRUE),
      type = "JKn", mse = mse)
    expect_gt(length(unique(jk$rscales)), 1)
    res <- by_design(jk)
    expect_svyglm(res, jk)
  }
})

test_that("a calibrated replicate design is accepted: its replicates carry the calibration", {
  cal <- survey::calibrate(rdes, ~factor(year), population = c(sum(d$w), sum(d$w) / 3, sum(d$w) / 3))
  expect_svyglm(by_design(cal), cal)
})

test_that("a subset design that keeps every sampled cluster is accepted", {
  first <- !duplicated(d$hh)
  sub <- des[first | d$age < 45, ]
  expect_svyglm(by_design(sub), sub)
})

test_that("designs that cannot be reproduced are refused", {
  popd <- d
  popd$pop <- 1000
  expect_error(by_design(survey::svydesign(ids = ~hh, strata = ~st, fpc = ~pop, data = popd, nest = TRUE)),
               "finite population correction")
  expect_error(by_design(survey::svydesign(ids = ~1, fpc = ~ I(rep(0.1, nrow(d))), data = d, pps = "brewer")),
               "finite population correction")
  two <- survey::twophase(id = list(~1, ~1), subset = ~ I(age < 45), data = d)
  expect_error(by_design(two), "two-phase")
  tot <- sum(d$w)
  years <- data.frame(year = 2001:2003, Freq = tot / 3)
  expect_error(by_design(survey::postStratify(des, ~year, years)), "calibrated")
  expect_error(by_design(survey::rake(des, list(~year), list(years))), "calibrated")
  expect_error(by_design(survey::calibrate(des, ~factor(year), population = c(tot, tot / 3, tot / 3))),
               "calibrated")
  expect_error(by_design(des[d$st <= 6 & d$hh %% 2 == 0, ]), "subset")
  expect_error(by_design(d), "svydesign")
})

test_that("zero rscales with centering at the replicate mean are refused", {
  z <- rdes
  z$rscales[1] <- 0
  z$mse <- FALSE
  expect_error(by_design(z), "rscales")
})

test_that("design cannot be combined with the column arguments", {
  for (a in list(list(weights = "w"), list(strata = "st"), list(cluster = "hh"),
                 list(repweights = "w"), list(rep_type = "brr"), list(rep_scale = 1),
                 list(rep_rscales = 1), list(rep_mse = FALSE), list(rep_rho = 0.5)))
    expect_error(do.call(by_design, c(list(des), a)), "design")
})

test_that("design is the last argument, so positional calls are unchanged", {
  f <- names(formals(boundary_check))
  expect_identical(f[1:5], c("data", "outcome", "groups", "official", "reference"))
  expect_identical(tail(f, 4), c("design", "model", "effect", "min_n"))
  expect_error(do.call(boundary_check, base), "data")
})
