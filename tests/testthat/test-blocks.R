# Large data are processed in blocks of rows (which can cut through a stratum)
# and in chunks of definitions; the answers must not depend on either.

test_that("results do not depend on how rows and definitions are split up", {
  d <- sim(11)
  args <- list(data = d, outcome = "y", groups = G, official = c("A", "B"), reference = "ref",
               core = "core", controls = ~ age + educ, fe = "year", weights = "w", strata = "st",
               cluster = "hh", named = list(Wide = G), verbose = FALSE)
  whole <- do.call(boundary_check, c(args, list(joint = TRUE)))
  op <- options(boundaryrobust.block_rows = 37, boundaryrobust.chunk_defs = 3)
  on.exit(options(op))
  des <- make_design(d$st, d$hh, nrow(d))
  blocks <- make_blocks(list(des = des, row_cluster = des$cluster), 1)
  expect_gt(length(blocks$rows), 10)
  expect_gt(length(blocks$span), 0)                 # some strata are cut between blocks
  split_joint <- do.call(boundary_check, c(args, list(joint = TRUE)))
  split_chunks <- do.call(boundary_check, c(args, list(joint = FALSE)))
  expect_equal(split_joint$results$se, whole$results$se, tolerance = 1e-12)
  expect_equal(split_joint$vcov, whole$vcov, tolerance = 1e-12)
  expect_equal(split_chunks$results$gap, whole$results$gap, tolerance = 1e-12)
  expect_equal(split_chunks$results$se, whole$results$se, tolerance = 1e-12)
  key <- rownames(split_chunks$vcov_key)
  expect_equal(split_chunks$vcov_key, whole$vcov[key, key], tolerance = 1e-12)
})

test_that("replicate weights give the same answers in chunks", {
  d <- sim(12, lonely = FALSE)
  set.seed(13)
  for (j in 1:6) d[[paste0("r", j)]] <- d$w * stats::runif(nrow(d), 0.6, 1.4)
  args <- list(data = d, outcome = "y", groups = G, official = "A", reference = "ref", core = "core",
               controls = ~ age, weights = "w", repweights = paste0("r", 1:6), rep_type = "jk1",
               verbose = FALSE)
  whole <- do.call(boundary_check, args)
  op <- options(boundaryrobust.chunk_defs = 5)
  on.exit(options(op))
  split <- do.call(boundary_check, c(args, list(joint = FALSE)))
  expect_equal(split$results$se, whole$results$se, tolerance = 1e-12)
  expect_equal(split$replicates, whole$replicates, tolerance = 1e-12)
})
