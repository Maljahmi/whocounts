toy <- function() {
  d <- toy_survey
  for (g in c("Delta", "Hills", "Islands", "Plains", "Steppe")) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
  d$core <- in_any(d, c("origin1", "origin2"), "Coast")
  d
}
contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")

test_that("in_any() matches any column and never matches missing values", {
  x <- data.frame(a = c("x", "y", NA), b = c(NA, "x", "z"))
  expect_identical(in_any(x, c("a", "b"), "x"), c(TRUE, TRUE, FALSE))
  expect_identical(in_any(x, "b", c("z", NA)), c(FALSE, FALSE, TRUE))
  expect_error(in_any(x, "c", "x"), "Not found in `data`: c")
})

test_that("the example data runs end to end", {
  d <- toy()
  res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"), reference = "white",
                        core = "core", controls = ~ age + I(age^2) + female + educ, fe = "year",
                        weights = "weight", strata = "stratum", cluster = "household",
                        named = list(Narrow = character(0), Wide = contested), label = "Coastal",
                        verbose = FALSE)
  r <- res$results
  expect_equal(nrow(r), 32)
  expect_equal(r$code[r$official], 3)
  expect_identical(r$name[c(1, 32)], c("Narrow", "Wide"))
  expect_equal(r$n_changes[r$official], 0)
  expect_equal(r$moved[r$official], 0)
  expect_true(all(r$se > 0))
  expect_identical(r$change[r$code == 7], "add Islands")
  expect_identical(r$change[r$code == 1], "drop Hills")
  expect_identical(as.data.frame(res), r)

  gi <- group_influence(res)                       # Islands is group 3, not official (code 3)
  expect_equal(gi$at_official[3], r$gap[3 + 4 + 1] - r$gap[3 + 1])
  expect_equal(gi$at_official[2], r$gap[3 + 1] - r$gap[1 + 1])
  expect_equal(gi$average[5], mean(r$gap[r$Steppe == 1]) - mean(r$gap[r$Steppe == 0]))

  out <- utils::capture.output(print(res), s <- summary(res, scale = 100), print(s))
  expect_true(any(grepl("Boundary check for Coastal: 32 definitions", out, fixed = TRUE)))
  expect_true(any(grepl("Joint 95% band", out, fixed = TRUE)))
  expect_true(any(grepl("Does the border matter?", out, fixed = TRUE)))
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_invisible(plot(res))
  expect_invisible(plot(res, joint = FALSE, scale = 100))
  expect_invisible(plot(res, type = "scatter", xvar = "moved"))
})

test_that("breakdown() finds the smallest change that alters the conclusion", {
  d <- toy()
  res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"), reference = "white",
                        core = "core", fe = "year", weights = "weight", strata = "stratum",
                        cluster = "household", label = "Coastal", verbose = FALSE)
  fake <- res
  fake$results$se <- 0.01
  fake$results$gap <- ifelse(fake$results$Islands == 1, -1, 1)
  bd <- breakdown(fake, criterion = "significance")
  expect_equal(bd$code, 7)
  expect_equal(bd$by, "fewest people moved and fewest decisions")
  expect_equal(bd$conclusion, "significant, Coastal lower")
  fake$results$moved[fake$results$code == 15] <- 1e-4   # two decisions, fewer people
  bd <- breakdown(fake, criterion = "significance")
  expect_equal(bd$code, c(15, 7))
  fake$results$gap <- 1
  expect_null(breakdown(fake, criterion = "significance"))
})

test_that("one group, 0/1 columns, character controls, and absorbed controls work", {
  d <- toy()
  d$Delta01 <- as.numeric(d$Delta)
  one <- boundary_check(d, "logwage", "Delta01", official = character(0), reference = "white",
                        core = "core", controls = c("age", "educ"), verbose = FALSE)
  expect_equal(nrow(one$results), 2)
  expect_lt(max(one$check$rel_diff), 1e-8)
  d$year2 <- d$year * 2
  absorbed <- boundary_check(d, "logwage", contested, official = "Delta", reference = "white",
                             core = "core", controls = ~ age + year2, fe = "year", verbose = FALSE)
  expect_identical(absorbed$spec$aliased, "year2")
})

test_that("bad inputs give clear errors", {
  d <- toy()
  bc <- function(...) boundary_check(d, "logwage", ..., reference = "white", verbose = FALSE)
  expect_error(bc(c("Delta", "nope"), official = "Delta"), "Not found in `data`: nope")
  expect_error(bc(contested, official = "Coast"), "`official` names groups that are not in `groups`: Coast")
  expect_error(bc(contested, official = "Delta", named = list(A = "Coast")), "`named$A` names groups",
               fixed = TRUE)
  expect_error(bc(contested, official = "Delta", named = list(official = "Delta")), "cannot use the name")
  d$bad <- ifelse(d$Delta, NA, FALSE)
  expect_error(bc(c("Delta", "bad"), official = "Delta"), "Column `bad` has missing values")
  d$gap <- d$Delta
  expect_error(bc(c("Delta", "gap"), official = "Delta"), "rename the group columns: gap")
  d$neg <- -d$weight
  expect_error(bc(contested, official = "Delta", weights = "neg"), "negative")
  expect_error(bc(contested, official = "Delta", controls = ~ nothing), "not found in `data`: nothing")
  expect_error(bc(contested, official = "Delta", subset = c(TRUE, FALSE)), "`subset` must be")
  expect_error(bc(contested, official = "Delta", joint = "yes"), "`joint` must be")
  res <- bc(contested, official = "Delta")
  expect_error(contrast(res, "Coast"), "Not a named definition or a group")
  expect_error(contrast(res, 99), "No definition has code 99")
})
