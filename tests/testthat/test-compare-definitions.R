# data with two whole definitions, A (wide) and B (narrow, partly overlapping)
cd_data <- function(seed = 5, n = 1500) {
  set.seed(seed)
  d <- data.frame(st = sample(1:10, n, TRUE), hh = sample(1:400, n, TRUE), w = runif(n, 0.5, 3))
  d$hh <- d$st * 1000 + d$hh                        # clusters nested in strata
  u <- runif(n)
  d$A <- u < 0.30
  d$B <- (u > 0.20 & u < 0.40)                      # overlaps A for u in (0.20, 0.30)
  d$C <- runif(n) < 0.15
  d$y <- 1 - 0.5 * d$A - 0.2 * d$B + rnorm(n)
  d
}
d <- cd_data()
design <- list(weights = "w", strata = "st", cluster = "hh")
cmp <- function(data = d, defs = c(ACS = "A", WG = "B"), ...)
  suppressMessages(compare_definitions(data, "y", defs, weights = "w", strata = "st", cluster = "hh", ...))

by_hand <- function(data = d) {
  data$both <- data$A & data$B
  data$a_only <- data$A & !data$B
  data$b_only <- !data$A & data$B
  data$none <- !data$A & !data$B
  boundary_check(data, "y", c("a_only", "b_only"), official = "a_only", core = "both", reference = "none",
                 fixed_reference = TRUE, weights = "w", strata = "st", cluster = "hh",
                 named = list(ACS = "a_only", WG = "b_only"), joint = TRUE, verbose = FALSE)
}

test_that("compare_definitions equals building the cells by hand", {
  res <- cmp()
  ref <- by_hand()
  expect_s3_class(res, "boundary_check")
  expect_equal(nrow(res$results), 2)
  for (nm in c("ACS", "WG")) {
    a <- res$results[which(res$results$name %in% nm), ]
    b <- ref$results[which(ref$results$name %in% nm), ]
    expect_equal(a$gap, b$gap)
    expect_equal(a$se, b$se)
  }
  expect_equal(contrast(res, "WG", "ACS")$diff, contrast(ref, "WG", "ACS")$diff)
  expect_equal(contrast(res, "WG", "ACS")$se, contrast(ref, "WG", "ACS")$se)
  expect_equal(contrast(res, "WG", "official")$diff, contrast(res, "WG", "ACS")$diff)
})

test_that("compare_definitions equals survey::svyglm and svycontrast", {
  skip_if_not_installed("survey")
  res <- cmp()
  neither <- !d$A & !d$B
  des0 <- survey::svydesign(ids = ~hh, strata = ~st, weights = ~w, data = transform(d, a1 = as.numeric(A), b1 = as.numeric(B)), nest = TRUE)
  gl <- function(col) {
    dd <- subset(des0, d[[col]] | neither)               # a domain of the full design
    f <- survey::svyglm(stats::as.formula(paste("y ~", if (col == "A") "a1" else "b1")), design = dd)
    c(gap = unname(coef(f)[2]), se = unname(sqrt(vcov(f)[2, 2])))
  }
  a <- gl("A"); b <- gl("B")
  r <- res$results
  expect_equal(r$gap[which(r$name == "ACS")], a[["gap"]])
  expect_equal(r$se[which(r$name == "ACS")], a[["se"]])
  expect_equal(r$gap[which(r$name == "WG")], b[["gap"]])
  expect_equal(r$se[which(r$name == "WG")], b[["se"]])
  d$aw <- as.numeric(d$A); d$bw <- as.numeric(d$B)
  des <- survey::svydesign(ids = ~hh, strata = ~st, weights = ~w, data = d, nest = TRUE)
  des <- subset(des, A | B | neither)
  des <- update(des, Ay = A * y, By = B * y, A1 = as.numeric(A), B1 = as.numeric(B))
  tot <- survey::svytotal(~ A1 + B1 + Ay + By, des)
  dif <- survey::svycontrast(tot, quote(By / B1 - Ay / A1))
  ct <- contrast(res, "WG", "ACS")
  expect_equal(ct$diff, unname(coef(dif)))
  expect_equal(ct$se, as.numeric(sqrt(vcov(dif))), tolerance = 1e-8)
})

test_that("it reports the overlap in one line and does not decide silently", {
  m <- capture_messages(compare_definitions(d, "y", c(ACS = "A", WG = "B"), weights = "w", strata = "st", cluster = "hh"))
  expect_length(m, 1)
  expect_match(m, "in both", fixed = TRUE)
  expect_match(m, format(sum(d$A & d$B), big.mark = ","), fixed = TRUE)
  expect_silent(compare_definitions(d, "y", c(ACS = "A", WG = "B"), weights = "w", strata = "st",
                                    cluster = "hh", verbose = FALSE))
})

test_that("nested definitions have an empty cell", {
  d$B2 <- d$A & d$C                                   # inside A
  res <- cmp(d, c(ACS = "A", Narrow = "B2"))
  expect_equal(nrow(res$results), 2)
  expect_false(anyNA(res$results$gap))
  ref <- {
    dd <- d
    dd$core <- dd$A & dd$B2; dd$a_only <- dd$A & !dd$B2; dd$none <- !dd$A
    boundary_check(dd, "y", "a_only", official = "a_only", core = "core", reference = "none",
                   fixed_reference = TRUE, weights = "w", strata = "st", cluster = "hh",
                   named = list(ACS = "a_only", Narrow = character(0)), joint = TRUE, verbose = FALSE)
  }
  expect_equal(sort(res$results$gap), sort(ref$results$gap))
  # the first definition inside the second
  res2 <- cmp(d, c(Narrow = "B2", ACS = "A"))
  expect_equal(nrow(res2$results), 2)
  expect_equal(sort(res2$results$gap), sort(res$results$gap))
})

test_that("three definitions use seven cells", {
  res <- cmp(d, c(ACS = "A", WG = "B", Third = "C"))
  expect_equal(nrow(res$results), 3)
  expect_length(res$groups, 6)
  expect_true(res$spec$has_core)
  neither <- !d$A & !d$B & !d$C
  for (col in c("A", "B", "C")) {
    dd <- d[d[[col]] | neither, ]
    X <- cbind(1, as.numeric(dd[[col]]))
    fit <- lm.wfit(X, dd$y, dd$w)
    nm <- c(A = "ACS", B = "WG", C = "Third")[[col]]
    expect_equal(res$results$gap[which(res$results$name == nm)], unname(fit$coefficients[2]))
  }
  expect_false(is.null(contrast(res, "Third", "WG")$se))
})

test_that("it works with replicate weights", {
  a <- acs_disability
  six <- c("hearing", "vision", "cognitive", "ambulatory", "selfcare", "independent")
  a$any_six <- rowSums(a[six]) > 0
  a$mobility <- a$ambulatory == 1 | a$selfcare == 1 | a$independent == 1
  reps <- paste0("PWGTP", 1:80)
  res <- suppressMessages(compare_definitions(a, "employed", c(Census = "any_six", Mobility = "mobility"),
                                              weights = "PWGTP", repweights = reps, rep_type = "sdr"))
  a$both <- a$any_six & a$mobility; a$c_only <- a$any_six & !a$mobility; a$none <- !a$any_six & !a$mobility
  ref <- boundary_check(a, "employed", "c_only", official = "c_only", core = "both", reference = "none",
                        fixed_reference = TRUE, weights = "PWGTP", repweights = reps, rep_type = "sdr",
                        named = list(Census = "c_only", Mobility = character(0)), joint = TRUE, verbose = FALSE)
  expect_equal(res$results$gap[which(res$results$name == "Census")], ref$results$gap[which(ref$results$name == "Census")])
  expect_equal(res$results$se[which(res$results$name == "Census")], ref$results$se[which(ref$results$name == "Census")])
  expect_equal(res$spec$variance, "replicate weights")
})

test_that("bad input is an error that says what is wrong", {
  d$Bna <- d$B; d$Bna[c(3, 9)] <- NA
  expect_error(cmp(d, c(ACS = "A", WG = "Bna")), "2 missing", fixed = TRUE)
  expect_error(cmp(d, c(ACS = "A", WG = "A")), "identical")
  d$Acopy <- d$A
  expect_error(cmp(d, c(ACS = "A", WG = "Acopy")), "identical")
  expect_error(cmp(d, c(ACS = "A")), "two or three")
  expect_error(cmp(d, c(a = "A", b = "B", c = "C", e = "A")), "two or three")
  expect_error(cmp(d, c("A", "B")), "named")
  d$Z <- FALSE
  expect_error(cmp(d, c(ACS = "A", Empty = "Z")), "no rows")
  d$num <- d$y
  expect_error(cmp(d, c(ACS = "A", Num = "num")), "logical")
  expect_error(cmp(d, c(ACS = "A", Nope = "nothere")), "Not found")
  expect_error(cmp(d, c(ACS = "A", ACS = "B")), "distinct")
})

test_that("a missing value outside the subset is not an error", {
  d$Bna <- d$B; d$Bna[1:5] <- NA
  d$keep <- !is.na(d$Bna)
  res <- cmp(d, c(ACS = "A", WG = "Bna"), subset = "keep")
  expect_equal(nrow(res$results), 2)
})

test_that("a given reference is used and the result works with the other functions", {
  d$ref <- !d$A & !d$B & d$C
  res <- cmp(d, reference = "ref")
  expect_equal(res$spec$fixed_reference, FALSE)
  res <- cmp()
  expect_s3_class(border_report(res), "border_report")
  expect_s3_class(definition_table(res), "data.frame")
  expect_equal(nrow(definition_table(res)), 2)
  pdf(NULL); on.exit(dev.off(), add = TRUE)
  expect_no_error(plot(res))
})

test_that("strata and clusters work without weights", {
  res <- compare_definitions(d, "y", c(ACS = "A", WG = "B"), strata = "st", cluster = "hh", verbose = FALSE)
  ref <- boundary_check(transform(d, both = A & B, a_only = A & !B, none = !A & !B), "y", "a_only",
                        official = "a_only", core = "both", reference = "none", fixed_reference = TRUE,
                        strata = "st", cluster = "hh", named = list(ACS = "a_only", WG = character(0)),
                        verbose = FALSE)
  expect_equal(res$results$gap[which(res$results$name == "ACS")], ref$results$gap[which(ref$results$name == "ACS")])
})

test_that("a survey design can be given", {
  skip_if_not_installed("survey")
  des <- survey::svydesign(ids = ~hh, strata = ~st, weights = ~w, data = d, nest = TRUE)
  a <- suppressMessages(compare_definitions(outcome = "y", definitions = c(ACS = "A", WG = "B"), design = des))
  b <- cmp()
  expect_equal(a$results$gap, b$results$gap)
  expect_equal(a$results$se, b$results$se)
})

test_that("the official definition is labeled 'official' in tidy output, the stored results keep NA", {
  res <- boundary_check(transform(cd_data(), ref = !A), "y", "A", official = "A", reference = "ref", verbose = FALSE)
  expect_true(anyNA(res$results$name))
  ci <- confint(res)
  expect_equal(ci$name[res$results$official], "official")
  expect_true(all(is.na(ci$name[!res$results$official])))
  expect_true(anyNA(res$results$name[res$results$official]))
})

test_that("definition_table can return unrounded numbers", {
  res <- cmp()
  r2 <- definition_table(res)
  rinf <- definition_table(res, digits = Inf)
  expect_identical(rinf, definition_table(res, digits = NULL))
  expect_equal(rinf$gap[1], res$results$gap[res$results$official])
  expect_equal(rinf$se[1], res$results$se[res$results$official])
  expect_true(any(rinf$gap != r2$gap))
  expect_equal(r2$gap, round(rinf$gap, 2))
  expect_type(definition_table(res, digits = Inf, format = "markdown"), "character")
  expect_error(definition_table(res, digits = -1), "non-negative")
})

test_that("border_report names the supplied definitions, not the cells", {
  rep <- border_report(cmp())
  txt <- paste(rep$text, collapse = " ")
  expect_match(txt, "The official definition (ACS)", fixed = TRUE)
  expect_match(txt, "definitions you supplied were compared (ACS, WG)", fixed = TRUE)
  expect_false(grepl("possible definitions", txt, fixed = TRUE))
  expect_false(grepl("a_only|b_only|_only", txt))
})

test_that("the border test line says '1 definition', not '1 definitions'", {
  txt <- paste(border_report(cmp())$text, collapse = " ")
  expect_match(txt, "over 1 definition\\.")
  expect_false(grepl("1 definitions", txt, fixed = TRUE))
  # with three definitions the test covers two, and the plural stays
  txt3 <- paste(border_report(cmp(defs = c(ACS = "A", WG = "B", Z = "C")))$text, collapse = " ")
  expect_match(txt3, "over 2 definitions\\.")
})
