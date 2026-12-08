d <- sim(5)
args <- list(data = d, outcome = "y", groups = G, official = c("A", "B"), reference = "ref",
             core = "core", weights = "w", strata = "st", cluster = "hh", verbose = FALSE)
in_group <- Reduce(`|`, d[G])

test_that("fixed_reference keeps the same reference under every definition", {
  res <- do.call(boundary_check, c(args, list(controls = ~ age + educ, fe = "year", fixed_reference = TRUE)))
  fits <- lapply(seq_len(16), function(i) {
    on <- G[unlist(res$results[i, G]) == 1]
    incat <- d$core | (if (length(on)) Reduce(`|`, d[on]) else FALSE)
    brute(d, on, controls = ~ age + educ, fe = "year", incat = incat,
          inref = d$ref & !in_group & !d$core)
  })
  gap <- vapply(fits, `[[`, numeric(1), "gap")
  Z <- vapply(fits, `[[`, numeric(nrow(d)), "z")
  expect_equal(res$results$gap, gap, tolerance = 1e-9)
  expect_equal(unname(vcov(res)), brute_cov(d, Z), tolerance = 1e-9)
  expect_length(unique(res$results$n_reference), 1)
  expect_true(res$spec$fixed_reference)
  # the default reference shrinks as the category grows
  shrink <- do.call(boundary_check, c(args, list(controls = ~ age + educ, fe = "year")))
  expect_gt(length(unique(shrink$results$n_reference)), 1)
  expect_error(do.call(boundary_check, c(args, list(fixed_reference = NA))), "TRUE or FALSE")
})

test_that("group_gaps() matches a brute-force refit of each group against the fixed reference", {
  for (ctrl in list(NULL, ~ age + educ)) {
    res <- do.call(boundary_check, c(args, list(controls = ctrl, fe = "year")))
    gg <- group_gaps(res, joint = FALSE)
    expect_identical(gg$group, c("core", G))
    inref <- d$ref & !in_group & !d$core
    fits <- lapply(c("core", G), function(g)
      brute(d, character(0), controls = ctrl, fe = "year",
            incat = if (g == "core") d$core else d[[g]] & !d$core, inref = inref))
    expect_equal(gg$gap, vapply(fits, `[[`, numeric(1), "gap"), tolerance = 1e-9)
    V <- brute_cov(d, vapply(fits, `[[`, numeric(nrow(d)), "z"))
    expect_equal(gg$se, sqrt(diag(V)), tolerance = 1e-9)
    expect_equal(unname(res$group_vcov), V, tolerance = 1e-9)
    expect_equal(attr(gg, "crit"), stats::qt(0.975, gg$df))
    expect_identical(gg$in_official, c(TRUE, TRUE, TRUE, FALSE, FALSE))
    band <- group_gaps(res)
    expect_gt(attr(band, "crit"), max(attr(gg, "crit")))
    expect_lt(attr(band, "crit"), stats::qt(1 - 0.025 / 5, min(gg$df)))
  }
  # the same numbers whichever reference the definitions use
  fixed <- do.call(boundary_check, c(args, list(controls = ~ age + educ, fe = "year", fixed_reference = TRUE)))
  expect_equal(fixed$group_gaps, res$group_gaps, tolerance = 1e-12)
  # no core
  nc <- do.call(boundary_check, c(args[names(args) != "core"], list(fe = "year")))
  expect_identical(group_gaps(nc)$group, G)
  out <- utils::capture.output(print(summary(res)))
  expect_true(any(grepl("Each group's own gap against the fixed reference", out, fixed = TRUE)))
})

test_that("group_gaps() works with replicate weights", {
  set.seed(8)
  for (j in 1:12) d[[paste0("rw", j)]] <- d$w * stats::rexp(nrow(d))
  res <- boundary_check(d, "y", G, official = c("A", "B"), reference = "ref", core = "core",
                        controls = ~ age, fe = "year", weights = "w", repweights = paste0("rw", 1:12),
                        rep_type = "bootstrap", verbose = FALSE)
  gg <- group_gaps(res, joint = FALSE)
  inref <- d$ref & !in_group & !d$core
  th <- vapply(0:12, function(j) {
    w <- if (j == 0) d$w else d[[paste0("rw", j)]]
    brute(d, character(0), controls = ~ age, fe = "year", w = w, incat = d$A & !d$core, inref = inref)$gap
  }, numeric(1))
  expect_equal(gg$gap[2], th[1], tolerance = 1e-9)
  expect_equal(gg$se[2], sqrt(sum((th[-1] - th[1])^2) / 11), tolerance = 1e-9)
  expect_equal(res$spec$df, 11)
})

test_that("critical values use the design degrees of freedom", {
  res <- do.call(boundary_check, c(args, list(fe = "year")))
  expect_equal(res$spec$df, res$spec$n_clusters - res$spec$n_strata)
  z <- do.call(boundary_check, c(args, list(fe = "year", df = Inf)))
  expect_equal(attr(confint(z, joint = FALSE), "crit"), stats::qnorm(0.975))
  cc <- contrast(res, "D")
  expect_equal(cc$p, 2 * stats::pt(-abs(cc$t), min(res$results$df[c(3, 8) + 1])))   # official and D
  expect_error(do.call(boundary_check, c(args, list(df = 0))), "at least 1")
})
