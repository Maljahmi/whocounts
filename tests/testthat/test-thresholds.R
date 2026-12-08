d <- sim(8)
d$y2 <- d$y + 1.5 * (d$D & !d$core)
fit <- function(data = d, outcome = "y", ...) {
  boundary_check(data, outcome, G, official = c("A", "B"), reference = "ref", core = "core",
                 weights = "w", strata = "st", cluster = "hh", verbose = FALSE, ...)
}
named <- list(Wide = G, OnlyC = "C")
full <- fit(named = named)
code <- function(on) sum(2^(match(on, G) - 1))
some <- list(character(0), "A", c("A", "B", "C"), "Wide")
codes <- sort(unique(c(code(c("A", "B")), 0, code("A"), code(c("A", "B", "C")), code(G))))
part <- keep_definitions(full, some)

test_that("cut_groups makes one band per interval, in the order of the breaks", {
  x <- c(0, 0.99, 1, 1.25, 1.49, 1.5, 2, NA)
  out <- cut_groups(x, c(0, 1, 1.25, 1.5))
  expect_s3_class(out, "data.frame")
  expect_named(out, c("from_0_to_1", "from_1_to_1.25", "from_1.25_to_1.5"))
  expect_equal(out[[1]], c(TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, NA))
  expect_equal(out[[2]], c(FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, NA))
  expect_equal(out[[3]], c(FALSE, FALSE, FALSE, TRUE, TRUE, FALSE, FALSE, NA))
  # decreasing breaks: the core is the oldest band, and the bands are still [low, high)
  old <- cut_groups(c(54, 55, 59, 60, 65, 90), c(Inf, 65, 60, 55), labels = c("o65", "o60", "o55"))
  expect_equal(old$o65, c(FALSE, FALSE, FALSE, FALSE, TRUE, TRUE))
  expect_equal(old$o60, c(FALSE, FALSE, FALSE, TRUE, FALSE, FALSE))
  expect_equal(old$o55, c(FALSE, TRUE, TRUE, FALSE, FALSE, FALSE))
  for (bad in list(1, c(1, 1), c(0, 2, 1), c(0, NA), "a"))
    expect_error(cut_groups(x, bad), "`breaks`")
  expect_error(cut_groups("a", 0:1), "`x`")
  expect_error(cut_groups(x, 0:2, labels = "a"), "`labels`")
  expect_error(cut_groups(x, 0:2, labels = c("a", "a")), "`labels`")
})

test_that("nested_definitions gives the K + 1 nested definitions", {
  expect_equal(nested_definitions(c("b", "c")), list(character(0), "b", c("b", "c")))
  expect_error(nested_definitions(c("b", "b")), "`groups`")
  expect_error(nested_definitions(1:2), "`groups`")
})

test_that("keep_definitions keeps the given definitions and the official one", {
  expect_s3_class(part, "boundary_check")
  expect_equal(part$results$code, codes)
  at <- match(codes, full$results$code)
  expect_equal(part$results, full$results[at, ], ignore_attr = "row.names")
  expect_equal(vcov(part), vcov(full)[at, at])
  expect_named(part$named, "Wide")
  expect_equal(unname(coef(part)), unname(coef(full)[at]))
  expect_identical(keep_definitions(full, list(0, "A", c("A", "B", "C"), code(G)))$results, part$results)
  expect_identical(keep_definitions(full, c("official", "Wide"))$results$code, c(code(c("A", "B")), code(G)))
  expect_identical(keep_definitions(part, list("A"))$results$code, sort(c(code("A"), code(c("A", "B")))))
  expect_error(keep_definitions(part, list("D")), "not among")
  expect_error(keep_definitions(full, list("E")), "Not a named")
})

test_that("the joint band and border test are recomputed over the kept set", {
  at <- match(codes, full$results$code)
  expect_identical(part$joint, boundaryrobust:::joint_draws(vcov(full)[at, at], full$results[at, ], full$spec$df))
  expect_lt(attr(confint(part), "crit"), attr(confint(full), "crit"))
  expect_equal(part$joint$border$n, length(codes) - 1)
  every <- keep_definitions(full, as.list(full$results$code))
  expect_identical(every$joint, full$joint)
  expect_identical(every$vcov_key, full$vcov_key)
})

test_that("lookups by definition work on a restricted object", {
  w <- contrast(full, to = "A")
  expect_equal(contrast(part, to = "A"), w)
  expect_equal(contrast(part, to = list("Wide", character(0))), contrast(full, to = list("Wide", character(0))))
  ci <- confint(part, list("A", G), joint = FALSE)
  expect_equal(ci, confint(full, list("A", G), joint = FALSE), ignore_attr = TRUE)
  expect_error(confint(part, list("D")), "not among")
  expect_error(contrast(part, to = code("D")), "No definition has code")
  expect_equal(definition_table(part)$definition, definition_table(full)$definition[1:2])
  expect_equal(tidy_boundary(part)$estimate, part$results$gap)
  expect_equal(nrow(definition_table(part, "all")), length(codes))
  expect_equal(glance_boundary(part)$n.definitions, length(codes))
  expect_equal(range_ci(part)$estimate, range(part$results$gap))
  expect_equal(group_gaps(part), group_gaps(full))
})

test_that("searches run over the kept definitions only", {
  f2 <- fit(outcome = "y2")
  p2 <- keep_definitions(f2, list(c("A", "B", "D"), "A"))
  b <- breakdown(p2)
  expect_equal(b$code[1], code(c("A", "B", "D")))
  expect_true(all(b$conclusion %in% c("gap below the official one", "gap above the official one")))
  expect_equal(b$conclusion[1], if (b$diff[1] < 0) "gap below the official one" else "gap above the official one")
  expect_equal(border_fragility(p2)$gap, b$gap[1])
  expect_true(all(suppressMessages(breakdown(p2, criterion = "significance"))$code %in% p2$results$code))
  expect_true(all(breakdown_frontier(p2)$code %in% c(NA, p2$results$code)))
})

test_that("what needs every definition stops, and nothing averages over a partial set", {
  expect_error(group_influence(part), "every definition")
  expect_error(average_gap(part), "every definition")
  expect_error(decompose_change(part, to = "Wide", from = "A"), "every definition in between")
  # one group apart, or every intermediate kept, is still a complete decomposition
  one <- decompose_change(part, to = c("A", "B", "C"))
  expect_equal(one$groups, decompose_change(full, to = c("A", "B", "C"))$groups)
  expect_equal(one$sides, decompose_change(full, to = c("A", "B", "C"))$sides)
})

test_that("printing, summary and plot say or handle that the set is partial", {
  expect_output(print(part), sprintf("%d of 16 definitions", length(codes)))
  s <- summary(part)
  expect_null(s$influence)
  out <- capture.output(print(s))
  expect_true(any(grepl(sprintf("Restricted to %d of 16 definitions", length(codes)), out)))
  expect_true(any(grepl("Group influence is not shown", out)))
  expect_false(any(grepl("Average change in the gap", out)))
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_silent(plot(part))
  expect_silent(plot(part, type = "scatter"))
})

test_that("an object without the joint covariance can be restricted too", {
  p <- keep_definitions(fit(joint = FALSE, named = named), list("Wide"))
  expect_equal(p$results$code, c(code(c("A", "B")), code(G)))
  expect_null(p$joint)
  expect_equal(contrast(p, to = "Wide"), contrast(full, to = "Wide"))
})

test_that("replicate estimates are subset with the definitions", {
  rd <- d
  set.seed(3)
  for (j in 1:20) rd[[paste0("rw", j)]] <- rd$w * runif(nrow(rd), 0.5, 1.5)
  r <- boundary_check(rd, "y", G, official = "A", core = "core", weights = "w",
                      repweights = paste0("rw", 1:20), rep_type = "bootstrap", verbose = FALSE)
  p <- keep_definitions(r, list(G))
  expect_equal(p$replicates, r$replicates[, c(2, 16)])
})

test_that("a cutoff category matches the direct definition", {
  set.seed(5)
  s <- data.frame(ratio = rexp(2000, 0.5))
  s$y <- 1 - 0.4 * (s$ratio < 1) - 0.1 * (s$ratio < 1.5) + rnorm(2000)
  s <- cbind(s, cut_groups(s$ratio, c(0, 1, 1.25, 1.5), labels = c("u100", "to125", "to150")))
  r <- boundary_check(s, "y", c("to125", "to150"), official = character(0), core = "u100", verbose = FALSE)
  n <- keep_definitions(r, nested_definitions(c("to125", "to150")))
  expect_equal(n$results$code, c(0, 1, 3))
  direct <- vapply(c(1, 1.25, 1.5), function(k) mean(s$y[s$ratio < k]) - mean(s$y[s$ratio >= k]), numeric(1))
  expect_equal(n$results$gap, direct)
})
