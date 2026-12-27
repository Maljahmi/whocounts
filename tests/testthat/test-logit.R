six <- c("hearing", "vision", "cognitive", "ambulatory", "selfcare", "independent")
three <- six[1:3]
rw <- paste0("PWGTP", 1:80)

logit_toy <- function(...) {
  d <- toy_survey
  g5 <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
  for (g in g5) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
  d$core <- in_any(d, c("origin1", "origin2"), "Coast")
  d$hi <- as.numeric(d$logwage > stats::median(d$logwage, na.rm = TRUE))
  list(d = d, res = boundary_check(d, "hi", g5, c("Delta", "Hills"), reference = "white", core = "core",
                                   controls = ~ age + female, fe = "year", weights = "weight",
                                   strata = "stratum", cluster = "household", model = "logit",
                                   verbose = FALSE, ...))
}

test_that("log odds and their linearized standard errors match svyglm()", {
  skip_if_not_installed("survey")
  a <- logit_toy(effect = "log_odds")
  d <- a$d
  des <- survey::svydesign(~household, strata = ~stratum, weights = ~weight, data = d, nest = TRUE)
  for (on in list(c("Delta", "Hills"), character(0), c("Islands", "Steppe"))) {
    des$variables$inn <- as.numeric(d$core | rowSums(d[on]) > 0)
    des$variables$smp <- des$variables$inn == 1 | d$white
    m <- survey::svyglm(hi ~ inn + age + female + factor(year), subset(des, smp), family = quasibinomial(),
                        control = list(epsilon = 1e-12))
    r <- a$res$results[row_of(a$res, def_index(a$res, on)), ]
    expect_equal(r$gap, unname(coef(m)["inn"]), tolerance = 1e-6)
    expect_equal(r$se, unname(survey::SE(m)["inn"]), tolerance = 1e-6)
  }
})

test_that("probability differences match glm() under every replicate weight", {
  d <- acs_disability
  res <- boundary_check(d, "employed", three, three, fixed_reference = TRUE, controls = ~ age + sex,
                        weights = "PWGTP", repweights = rw, rep_type = "sdr", model = "logit", verbose = FALSE)
  none <- rowSums(d[three]) == 0
  one <- function(on, w) {
    d$inn <- as.numeric(rowSums(d[on]) > 0)
    d$w <- w / mean(w)
    s <- d[(d$inn == 1 | none) & w > 0, ]
    m <- glm(employed ~ inn + age + sex, data = s, weights = w, family = quasibinomial(),
             control = list(epsilon = 1e-12))
    p <- function(v) predict(m, transform(s, inn = v), type = "response")
    weighted.mean(p(1) - p(0), s$w)
  }
  for (on in list(three, "vision")) {
    est <- one(on, d$PWGTP)
    se <- sqrt(4 / 80 * sum((vapply(rw, function(v) one(on, d[[v]]), 0) - est)^2))
    r <- res$results[row_of(res, def_index(res, on)), ]
    expect_equal(r$gap, est, tolerance = 1e-6)
    expect_equal(r$se, se, tolerance = 1e-5)
  }
})

test_that("the linearized error of a probability difference matches the jackknife", {
  set.seed(4)
  n <- 240
  d <- data.frame(g = rep(c(TRUE, FALSE), length.out = n), x = rnorm(n), w = runif(n, 1, 3))
  d$y <- rbinom(n, 1, plogis(-0.3 + 0.7 * d$g + 0.6 * d$x))
  fit <- function(d) boundary_check(d, "y", "g", "g", controls = ~x, weights = "w", model = "logit",
                                    verbose = FALSE, check = FALSE)$results
  r <- fit(d)[2, ]
  jack <- vapply(seq_len(n), function(i) fit(d[-i, ])$gap[2], 0)
  expect_equal(r$se, sqrt((n - 1) / n * sum((jack - r$gap)^2)), tolerance = 0.03)
})

test_that("without controls the logit difference is the linear gap", {
  f <- function(...) boundary_check(acs_disability, "employed", three, three, fixed_reference = TRUE,
                                    weights = "PWGTP", verbose = FALSE, ...)
  a <- f()
  b <- f(model = "logit")
  expect_equal(a$results$gap, b$results$gap, tolerance = 1e-8)
  expect_equal(a$results$se, b$results$se, tolerance = 1e-3)
})

test_that("the other functions work on a logit result, and odds ratios are exponentials", {
  a <- logit_toy(effect = "log_odds")$res
  expect_s3_class(contrast(a, "official", c("Delta")), "data.frame")
  expect_null(decompose_change(a, c("Delta", "Hills", "Plains"))$sides)
  expect_true(any(grepl("odds ratio is", border_report(a)$text)))
  expect_equal(nrow(group_gaps(a)), 6)
  or <- tidy_boundary(a, exponentiate = TRUE)
  expect_equal(or$estimate, exp(a$results$gap))
  expect_equal(or$conf.low, exp(tidy_boundary(a)$conf.low))
  expect_error(tidy_boundary(logit_toy()$res, exponentiate = TRUE), "log_odds")
  expect_output(print(logit_toy()$res), "predicted probability")
})

test_that("a definition with no finite odds ratio is not estimable, with a warning", {
  d <- data.frame(y = c(rep(1, 20), rep(0:1, 40)), a = rep(c(TRUE, FALSE), c(20, 80)),
                  b = rep(c(FALSE, TRUE, FALSE), c(20, 30, 50)))
  expect_warning(r <- boundary_check(d, "y", c("a", "b"), c("a", "b"), fixed_reference = TRUE,
                                     model = "logit", verbose = FALSE), "no logit estimate")
  expect_equal(is.na(r$results$gap), c(TRUE, TRUE, FALSE, FALSE))
})

test_that("bad logit requests stop with a reason", {
  expect_error(boundary_check(toy_survey, "logwage", "white", "white", model = "logit"), "0 and 1")
  expect_error(boundary_check(acs_disability, "employed", three, three, effect = "log_odds"), "needs `model")
})
