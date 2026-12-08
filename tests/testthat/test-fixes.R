d <- sim(8)
args <- list(data = d, outcome = "y", groups = G, official = c("A", "B"), reference = "ref",
             core = "core", weights = "w", strata = "st", cluster = "hh", verbose = FALSE)

test_that("the joint band uses the design degrees of freedom", {
  few <- do.call(boundary_check, c(args, list(df = 3)))
  pw <- stats::qt(0.975, 3)
  expect_gt(attr(confint(few), "crit"), pw)
  expect_gt(attr(group_gaps(few), "crit"), pw)
  expect_gt(stats::quantile(few$joint$border_max, 0.95, names = FALSE), pw)
  # with df = Inf the band is the normal sup-t band
  inf <- do.call(boundary_check, c(args, list(df = Inf)))
  expect_lt(attr(confint(inf), "crit"), attr(confint(few), "crit"))
  expect_gt(attr(confint(inf), "crit"), stats::qnorm(0.975))
})

test_that("replicate weights without the full-sample weight are an error", {
  for (j in 1:4) d[[paste0("rw", j)]] <- d$w * runif(nrow(d), 0.5, 1.5)
  a <- args
  a$data <- d
  a$weights <- a$strata <- a$cluster <- NULL
  expect_error(do.call(boundary_check, c(a, list(repweights = paste0("rw", 1:4),
                                                rep_type = "bootstrap"))),
               "`weights`")
})

test_that("controls that give non-finite values are an error, not a silent drop", {
  d$inc <- d$age - 30                              # some zero and negative values
  a <- args
  a$data <- d
  expect_error(do.call(boundary_check, c(a, list(controls = ~ log(inc)))), "non-finite")
  d$inc <- d$age
  a$data <- d
  expect_silent(do.call(boundary_check, c(a, list(controls = ~ log(inc)))))
})

test_that("breakdown() tests differences by default when it can", {
  res <- do.call(boundary_check, args)
  expect_identical(breakdown(res), breakdown(res, criterion = "difference"))
  part <- do.call(boundary_check, c(args, list(joint = FALSE)))
  expect_message(b <- breakdown(part), "significance")
  expect_identical(b, breakdown(part, criterion = "significance"))
})
