d <- sim(7)
res <- boundary_check(d, "y", G, official = c("A", "B"), reference = "ref", core = "core",
                      controls = ~ age + educ, fe = "year", weights = "w", strata = "st",
                      cluster = "hh", named = list(Wide = G), verbose = FALSE)

test_that("group shares add up to the change, and match a single switch", {
  dc <- decompose_change(res, to = "Wide")
  expect_equal(sum(dc$groups$share), dc$total$change, tolerance = 1e-12)
  expect_equal(dc$groups$group, c("C", "D"))
  expect_equal(dc$groups$change, c("added", "added"))
  one <- decompose_change(res, to = c("A", "B", "C"))
  expect_equal(one$groups$share, one$total$change)
  mixed <- decompose_change(res, to = c("C", "D"), from = c("A", "B"))
  expect_equal(sort(mixed$groups$change), c("added", "added", "dropped", "dropped"))
  expect_equal(sum(mixed$groups$share), mixed$total$change, tolerance = 1e-12)
})

test_that("group shares have the brute-force standard errors", {
  dc <- decompose_change(res, to = "Wide")
  b <- brute_all(res, d, controls = ~ age + educ, fe = "year")
  # with two groups switched, a share is half of each path's step
  sC <- ((b$Z[, 8] - b$Z[, 4]) + (b$Z[, 16] - b$Z[, 12])) / 2
  expect_equal(dc$groups$share[1], ((b$gap[8] - b$gap[4]) + (b$gap[16] - b$gap[12])) / 2, tolerance = 1e-9)
  expect_equal(dc$groups$se[1], sqrt(brute_cov(d, sC)[1, 1]), tolerance = 1e-9)
})

test_that("the category and reference parts add up and match counterfactual refits", {
  dc <- decompose_change(res, to = "Wide")
  s <- dc$sides
  expect_equal(sum(s$average), dc$total$change, tolerance = 1e-12)
  expect_equal(sum(s$category_first), dc$total$change, tolerance = 1e-12)
  expect_equal(sum(s$reference_first), dc$total$change, tolerance = 1e-12)
  cat_old <- d$core | d$A | d$B
  cat_new <- cat_old | d$C | d$D
  # the new category against the old reference: people who joined sit on both sides
  cf1 <- brute(d, NULL, controls = ~ age + educ, fe = "year", incat = cat_new, inref = d$ref & !cat_old)
  cf2 <- brute(d, NULL, controls = ~ age + educ, fe = "year", incat = cat_old, inref = d$ref & !cat_new)
  expect_equal(s$category_first[1], cf1$gap - dc$total$gap_from, tolerance = 1e-9)
  expect_equal(s$reference_first[2], cf2$gap - dc$total$gap_from, tolerance = 1e-9)
})

test_that("identical definitions decompose to nothing", {
  dc <- decompose_change(res, to = "official")
  expect_equal(dc$total$change, 0)
  expect_equal(nrow(dc$groups), 0)
  expect_output(print(dc), "Change in the gap")
})
