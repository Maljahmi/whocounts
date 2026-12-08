d <- sim(1)
args <- list(data = d, outcome = "y", groups = G, official = c("A", "B"), reference = "ref",
             core = "core", weights = "w", strata = "st", cluster = "hh", verbose = FALSE)

expect_matches_brute <- function(res, d, strata = "st", cluster = "hh", ...) {
  b <- brute_all(res, d, ...)
  est <- !is.na(b$gap)
  expect_equal(is.na(res$results$gap), !est)
  expect_equal(res$results$gap[est], b$gap[est], tolerance = 1e-9)
  se <- sqrt(diag(brute_cov(d, b$Z[, est, drop = FALSE], strata, cluster)))
  expect_equal(res$results$se[est], se, tolerance = 1e-9)
}

test_that("raw gaps within fixed effects match a brute-force refit", {
  res <- do.call(boundary_check, c(args, list(fe = "year")))
  expect_matches_brute(res, d, fe = "year")
  expect_lt(max(res$check$rel_diff), 1e-8)
})

test_that("adjusted gaps match a brute-force refit", {
  ctrl <- ~ age + I(age^2) + educ
  res <- do.call(boundary_check, c(args, list(controls = ctrl, fe = "year")))
  expect_matches_brute(res, d, controls = ctrl, fe = "year")
  expect_lt(max(res$check$rel_diff), 1e-8)
})

test_that("no fixed effects, design, weights, or core", {
  res <- boundary_check(d, "y", G, official = "A", reference = "ref", verbose = FALSE)
  expect_matches_brute(res, d, strata = NULL, cluster = NULL, w = rep(1, nrow(d)), core = NULL)
  expect_true(is.na(res$results$gap[1]))           # nothing switched on and no core: no category
  expect_equal(sum(is.na(res$results$gap)), 1)
  adj <- boundary_check(d, "y", G, official = "A", reference = "ref", controls = ~ age, verbose = FALSE)
  expect_matches_brute(adj, d, strata = NULL, cluster = NULL, w = rep(1, nrow(d)), core = NULL,
                       controls = ~ age)
})

test_that("a subset is estimated on, and the design still uses every row", {
  sub <- d$age < 50
  res <- do.call(boundary_check, c(args, list(controls = ~ age, fe = "year", subset = sub)))
  expect_matches_brute(res, d, controls = ~ age, fe = "year", subset = sub)
})

test_that("several fixed-effect columns are interacted", {
  d$half <- d$age < 45
  res <- do.call(boundary_check, c(list(data = d), args[-1], list(controls = ~ educ, fe = c("year", "half"))))
  d$year_half <- paste(d$year, d$half)
  expect_matches_brute(res, d, controls = ~ educ, fe = "year_half")
})

test_that("row order and how clusters are numbered within strata do not matter", {
  ctrl <- ~ age + I(age^2) + educ
  a <- do.call(boundary_check, c(args, list(controls = ctrl, fe = "year")))
  s <- d[sample(nrow(d)), ]
  s$hh <- stats::ave(s$hh, s$st, FUN = function(v) match(v, unique(v)))
  b <- do.call(boundary_check, c(list(data = s), args[-1], list(controls = ctrl, fe = "year")))
  expect_equal(b$results$gap, a$results$gap, tolerance = 1e-12)
  expect_equal(b$results$se, a$results$se, tolerance = 1e-10)
})

test_that("gaps and standard errors match survey::svyglm()", {
  skip_if_not_installed("survey")
  ctrl <- ~ age + I(age^2) + educ
  res <- do.call(boundary_check, c(args, list(controls = ctrl, fe = "year")))
  op <- options(survey.lonely.psu = "adjust")
  on.exit(options(op))
  des <- survey::svydesign(ids = ~hh, strata = ~st, weights = ~w, data = d, nest = TRUE)
  for (on in list(c("A", "B"), G, "C")) {
    incat <- d$core | Reduce(`|`, d[on])
    keep <- (incat | d$ref) & !is.na(d$y)
    fit <- survey::svyglm(y ~ D + age + I(age^2) + educ + factor(year),
                          design = subset(stats::update(des, D = as.numeric(incat)), keep))
    i <- sum(2^(match(on, G) - 1)) + 1
    expect_equal(res$results$gap[i], stats::coef(fit)[["D"]], tolerance = 1e-9)
    expect_equal(res$results$se[i], survey::SE(fit)[["D"]], tolerance = 1e-8)
  }
})
