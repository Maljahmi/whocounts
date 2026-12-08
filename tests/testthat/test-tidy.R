d <- sim(8)
args <- list(data = d, outcome = "y", groups = G, official = c("A", "B"), reference = "ref",
             core = "core", weights = "w", strata = "st", cluster = "hh",
             named = list(Wide = G), verbose = FALSE)
res <- do.call(boundary_check, args)
r <- res$results

test_that("tidy_boundary() gives one row per definition with the gaps and their tests", {
  t <- tidy_boundary(res)
  expect_named(t, c("term", "code", "estimate", "std.error", "statistic", "df", "p.value",
                    "conf.low", "conf.high"))
  expect_identical(t$code, r$code)
  expect_identical(t$estimate, r$gap)
  expect_identical(t$std.error, r$se)
  expect_equal(t$statistic, r$gap / r$se)
  expect_identical(t$df, r$df)
  expect_equal(t$p.value, 2 * stats::pt(-abs(r$gap / r$se), r$df))
  expect_equal(t$term[r$official], "official")
  expect_equal(t$term[16], "Wide")
  expect_equal(t$term[1], "core")
  ci <- confint(res, level = 0.9, joint = FALSE)
  t9 <- tidy_boundary(res, conf.level = 0.9)
  expect_equal(t9$conf.low, ci$low)
  expect_equal(t9$conf.high, ci$high)
  band <- confint(res, joint = TRUE)
  tj <- tidy_boundary(res, joint = TRUE)
  expect_equal(tj$conf.low, band$low)
  expect_equal(tj$conf.high, band$high)
})

test_that("tidy_boundary() labels the empty definition when there is no core", {
  a <- args
  a$core <- NULL
  t <- tidy_boundary(do.call(boundary_check, a))
  expect_equal(t$term[1], "no groups")
  expect_true(is.na(t$estimate[1]) && is.na(t$p.value[1]) && is.na(t$conf.low[1]))
})

test_that("glance_boundary() gives one row of headline numbers", {
  g <- glance_boundary(res)
  expect_equal(nrow(g), 1)
  expect_named(g, c("n.definitions", "gap.min", "gap.max", "official.estimate",
                    "official.std.error", "joint.crit", "border.p.value", "fragility"))
  expect_equal(g$n.definitions, 16)
  expect_equal(c(g$gap.min, g$gap.max), range(r$gap))
  expect_equal(c(g$official.estimate, g$official.std.error), c(r$gap[r$official], r$se[r$official]))
  expect_equal(g$joint.crit, attr(confint(res), "crit"))
  expect_equal(g$border.p.value, res$joint$border$p)
  plain <- do.call(boundary_check, c(args, list(joint = FALSE)))
  g <- glance_boundary(plain)
  expect_true(is.na(g$joint.crit) && is.na(g$border.p.value))
  expect_error(tidy_boundary(plain, joint = TRUE), "joint = TRUE")
  expect_error(tidy_boundary(lm(y ~ 1, d)), "boundary_check")
})

test_that("tidy() and glance() from generics dispatch to the same results", {
  skip_if_not_installed("generics")
  expect_identical(generics::tidy(res, conf.level = 0.9), tidy_boundary(res, conf.level = 0.9))
  expect_identical(generics::glance(res), glance_boundary(res))
})
