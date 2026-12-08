d <- sim(8)
fit <- function(data = d, ...) {
  boundary_check(data, "y", G, official = c("A", "B"), reference = "ref", core = "core",
                 weights = "w", strata = "st", cluster = "hh", verbose = FALSE, ...)
}
quiet <- fit()                                          # no definition differs beyond noise
d2 <- d
d2$y <- d2$y + 1.5 * (d2$D & !d2$core)                  # switching D on moves the gap a lot
res <- fit(d2)
cols <- c("moved", "n_changes", "change", "gap", "diff", "diff_se", "max_moved")

test_that("border_fragility is breakdown's fewest-people definition", {
  f <- border_fragility(res)
  b <- breakdown(res, criterion = "difference")[1, ]
  expect_named(f, cols)
  expect_equal(nrow(f), 1)
  for (v in setdiff(cols, "max_moved")) expect_identical(f[[v]], b[[v]], info = v)
  expect_equal(f$max_moved, max(res$results$moved[!res$results$official & !is.na(res$results$gap)]))
  expect_lte(f$moved, f$max_moved)
})

test_that("with nothing beyond noise, moved is Inf and max_moved says how far was searched", {
  expect_silent(f <- border_fragility(quiet))
  expect_named(f, cols)
  expect_equal(f$moved, Inf)
  expect_true(all(is.na(f[c("n_changes", "change", "gap", "diff", "diff_se")])))
  expect_equal(f$max_moved, max(quiet$results$moved[!quiet$results$official & !is.na(quiet$results$gap)]))
})

test_that("border_fragility needs the joint covariance", {
  expect_error(border_fragility(fit(joint = FALSE)), "joint = TRUE")
  expect_error(border_fragility(1), "boundary_check")
})

test_that("glance_boundary and summary report fragility", {
  expect_equal(glance_boundary(res)$fragility, border_fragility(res)$moved)
  expect_true(is.na(glance_boundary(fit(joint = FALSE))$fragility))
  expect_output(print(summary(res)), "Border fragility: ")
  expect_output(print(summary(quiet)), "Border fragility: none")
  expect_false(any(grepl("Border fragility", capture.output(print(summary(fit(joint = FALSE)))))))
})
