# Times boundary_check() against refitting every definition with survey::svyglm()
# on simulated data, and checks that the two give the same gaps and standard errors.
# Run from the package folder:  Rscript validation/benchmark_svyglm.R
# Writes validation/benchmark_svyglm.md.

if (requireNamespace("pkgload", quietly = TRUE) && file.exists("DESCRIPTION")) {
  pkgload::load_all(".", quiet = TRUE)
} else {
  library(boundaryrobust)
}
library(survey)
options(survey.lonely.psu = "adjust")

set.seed(1)
n <- 20000
groups <- paste0("g", 1:6)
hh <- sample.int(5000, n, replace = TRUE)              # clusters
d <- data.frame(household = hh, stratum = (hh - 1) %% 50 + 1)
d$year <- sample(2019:2023, n, replace = TRUE)
d$weight <- runif(n, 0.5, 3)
d$x1 <- rnorm(n, 40, 10)
d$x2 <- rbinom(n, 1, 0.5)
kind <- sample(c("none", "core", groups), n, replace = TRUE, prob = c(0.52, 0.12, rep(0.06, 6)))
d$core <- kind == "core"
for (g in groups) d[[g]] <- kind == g | runif(n) < 0.02   # a few rows are in two groups
d$ref <- runif(n) < ifelse(kind == "none", 0.9, 0.5)
d$y <- 1 + 0.01 * d$x1 + 0.2 * d$x2 + 0.05 * (d$year - 2019) - 0.2 * d$core -
  0.1 * d$g1 + 0.1 * d$g2 + rnorm(n)

run <- function() boundary_check(d, "y", groups, official = c("g1", "g2"), reference = "ref",
                                 core = "core", controls = ~ x1 + x2, fe = "year",
                                 weights = "weight", strata = "stratum", cluster = "household",
                                 verbose = FALSE)
times <- vapply(1:3, function(i) system.time(res <<- run())[["elapsed"]], numeric(1))

svy_loop <- function() {
  des <- svydesign(ids = ~household, strata = ~stratum, weights = ~weight, data = d, nest = TRUE)
  t(vapply(seq_len(nrow(res$results)), function(i) {
    on <- groups[unlist(res$results[i, groups]) == 1]
    incat <- d$core | rowSums(as.matrix(d[on])) > 0
    des$variables$D <- as.numeric(incat)
    keep <- incat | d$ref
    fit <- svyglm(y ~ D + x1 + x2 + factor(year), design = subset(des, keep))
    c(gap = unname(coef(fit)["D"]), se = unname(SE(fit)["D"]))
  }, numeric(2)))
}
svy_time <- system.time(svy <- svy_loop())[["elapsed"]]

gap_diff <- max(abs(res$results$gap - svy[, "gap"]))
se_diff <- max(abs(res$results$se - svy[, "se"]))
stopifnot(nrow(svy) == 64, gap_diff < 1e-8, se_diff < 1e-8)

cpu <- Sys.getenv("PROCESSOR_IDENTIFIER", unset = "not recorded")
out <- c(
  "# boundary_check() against a loop of survey::svyglm()",
  "",
  "Written by `validation/benchmark_svyglm.R`. Simulated data: 20,000 rows, 6 contested groups (64 definitions), a core, 50 strata, household clusters, two controls, and year fixed effects.",
  "",
  "| Method | Seconds |",
  "|:--|--:|",
  sprintf("| `boundary_check()`, median of 3 runs | %.2f |", median(times)),
  sprintf("| loop of 64 `svyglm()` fits on subset designs, 1 run | %.2f |", svy_time),
  "",
  sprintf("Largest absolute difference over the 64 definitions: gap %.1e, standard error %.1e.", gap_diff, se_diff),
  "",
  "`boundary_check()` also estimates the covariance across all 64 definitions, the joint band, the group gaps, and its own direct refits in that time; the loop gives gaps and standard errors only. The times depend on the machine and on the size of the problem.",
  "",
  sprintf("%s; survey %s; boundaryrobust %s; %s; processor %s.", R.version.string,
          packageVersion("survey"), packageVersion("boundaryrobust"), Sys.info()[["sysname"]], cpu))
writeLines(out, "validation/benchmark_svyglm.md")
cat(out, sep = "\n")
