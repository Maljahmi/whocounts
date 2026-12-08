d <- sim(8)
args <- list(data = d, outcome = "y", groups = G, official = c("A", "B"), reference = "ref",
             core = "core", weights = "w", strata = "st", cluster = "hh", verbose = FALSE)
res <- do.call(boundary_check, args)

test_that("a definition given as groups ignores repeated groups", {
  expect_equal(contrast(res, to = c("C", "C"))$diff, contrast(res, to = "C")$diff)
  expect_equal(contrast(res, to = c("A", "C", "A"))$to, contrast(res, to = c("A", "C"))$to)
  expect_equal(decompose_change(res, to = c("A", "B", "C", "C"))$total$change,
               decompose_change(res, to = c("A", "B", "C"))$total$change)
})

test_that("confint() reads a list element as one definition and refuses bare group names", {
  one <- confint(res, parm = list(c("A", "C")), joint = FALSE)
  expect_equal(one$code, 1 + 4)
  expect_error(confint(res, parm = c("A", "C")), "list")
  expect_equal(confint(res, parm = c(0, 5), joint = FALSE)$code, c(0, 5))
})

test_that("integer outcomes and weights give the same answer as doubles", {
  di <- d
  di$y <- round(di$y * 1e6)
  di$w <- 3000
  a <- args
  a$data <- di
  dbl <- do.call(boundary_check, a)
  di$y <- as.integer(di$y)
  di$w <- as.integer(di$w)
  a$data <- di
  int <- expect_no_warning(do.call(boundary_check, a))
  expect_equal(int$results$gap, dbl$results$gap)
  expect_equal(int$results$se, dbl$results$se)
})

test_that("a design with no degrees of freedom gives an error that names the design", {
  a <- args
  a$strata <- "hh"                                 # every cluster is its own stratum
  expect_error(do.call(boundary_check, a), "no degrees of freedom")
  a$df <- 10
  expect_no_error(do.call(boundary_check, a))
})

test_that("a group that holds every row does not set off the direct-refit warning", {
  da <- toy_survey
  contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
  for (g in contested) da[[g]] <- in_any(da, c("origin1", "origin2"), g)
  da$core <- in_any(da, c("origin1", "origin2"), "Coast")
  da$All <- TRUE
  r <- expect_no_warning(boundary_check(da, "logwage", c(contested, "All"), official = c("Delta", "Hills"),
                                        reference = "white", core = "core",
                                        controls = ~ age + I(age^2) + female + educ, fe = "year",
                                        weights = "weight", strata = "stratum", cluster = "household",
                                        verbose = FALSE))
  expect_true(all(is.na(r$results$gap[r$results$All == 1])))
})

test_that("columns used twice are an error", {
  a <- args
  a$reference <- "A"
  expect_error(do.call(boundary_check, a), "also")
  a <- args
  a$core <- "B"
  expect_error(do.call(boundary_check, a), "also")
  dd <- d
  for (j in 1:4) dd[[paste0("rw", j)]] <- dd$w * runif(nrow(dd), 0.5, 1.5)
  a <- args
  a$data <- dd
  a$strata <- a$cluster <- NULL
  expect_error(do.call(boundary_check, c(a, list(repweights = paste0("rw", c(1, 2, 2, 4)),
                                                rep_type = "bootstrap"))), "more than once")
  dup <- cbind(d, y = d$y)
  a <- args
  a$data <- dup
  expect_error(do.call(boundary_check, a), "more than one column")
})

test_that("replicate weights without rep_type say which scale is assumed; Fay weights have a type", {
  dd <- d
  set.seed(11)
  for (j in 1:8) dd[[paste0("rw", j)]] <- dd$w * runif(nrow(dd), 0.5, 1.5)
  a <- args
  a$data <- dd
  a$strata <- a$cluster <- NULL
  a$repweights <- paste0("rw", 1:8)
  expect_message(do.call(boundary_check, a), "rep_type")
  expect_no_message(do.call(boundary_check, c(a, list(rep_type = "sdr"))))
  fay <- do.call(boundary_check, c(a, list(rep_type = "fay", rep_rho = 0.5)))
  other <- do.call(boundary_check, c(a, list(rep_type = "other", rep_scale = 1 / (8 * 0.5^2))))
  brr <- do.call(boundary_check, c(a, list(rep_type = "brr")))
  expect_equal(fay$results$se, other$results$se)
  expect_equal(fay$results$se, 2 * brr$results$se)
  expect_error(do.call(boundary_check, c(a, list(rep_type = "fay"))), "rep_rho")
})

test_that("coef() returns the gaps, named by code", {
  expect_equal(unname(coef(res)), res$results$gap)
  expect_equal(names(coef(res)), as.character(res$results$code))
})

# 30 strata of 2 clusters, 10 rows each; `where` gives the clusters that hold the category
concentrated <- function(where) {
  s <- data.frame(st = rep(1:30, each = 20), cl = rep(1:60, each = 10), pos = rep(1:10, 60))
  s$core <- s$cl %in% where & s$pos %% 2 == 1
  s$A <- s$cl %in% c(1, 2) & s$pos %in% c(2, 4)
  s$ref <- !s$core & !s$A
  set.seed(1)
  s$y <- rnorm(600) + s$core
  s
}

test_that("degrees of freedom follow the clusters that hold the category", {
  spread <- concentrated(1:60)
  r <- boundary_check(spread, "y", "A", official = character(0), reference = "ref", core = "core",
                      strata = "st", cluster = "cl", verbose = FALSE)
  expect_equal(r$spec$df, 30)                      # clusters minus strata
  expect_equal(r$results$df, c(30, 30))            # both sides are in every cluster
  few <- concentrated(seq(1, 11, by = 2))          # six clusters, in six different strata
  r <- boundary_check(few, "y", "A", official = character(0), reference = "ref", core = "core",
                      strata = "st", cluster = "cl", verbose = FALSE)
  expect_equal(r$spec$df, 30)
  expect_equal(r$results$df, c(6, 6))              # A sits in clusters 1 and 2, one stratum
  ci <- confint(r, "official", joint = FALSE)
  expect_equal(attr(ci, "crit"), stats::qt(0.975, 6))
  expect_gt(attr(confint(r), "crit"), stats::qt(0.975, 6))
  expect_equal(group_gaps(r)$df, c(6, 1))
  fixed <- boundary_check(few, "y", "A", official = character(0), reference = "ref", core = "core",
                          strata = "st", cluster = "cl", df = 12, verbose = FALSE)
  expect_equal(fixed$results$df, c(12, 12))
})

test_that("summary() reports the same breakdown as breakdown()", {
  s <- summary(res)
  expect_identical(s$breakdown, suppressMessages(breakdown(res)))
  expect_equal(s$criterion, "difference")
  expect_message(b <- breakdown(res, criterion = "difference", min_change = 1e6), "No definition")
  expect_null(b)
})

test_that("plot() runs without warnings when definitions have different degrees of freedom", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  named <- do.call(boundary_check, c(args, list(named = list(Wide = G, Narrow = "A", C = "C", D = "D"))))
  expect_gt(length(unique(named$results$df)), 1)
  expect_no_warning(plot(named))
  expect_no_warning(plot(named, joint = FALSE))
  expect_no_warning(plot(named, type = "scatter"))
})
