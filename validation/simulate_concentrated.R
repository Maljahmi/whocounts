# Simulation check of the degrees of freedom when the category sits in a few clusters.
# 30 strata of 2 clusters; the category is in 6 of the 60 clusters, one per stratum, in 6 strata.
# The true gap is 0.3 and clusters have their own effect, so the design matters.
#   by_definition = coverage of the official 95% interval with each definition's own df (the default)
#   design_df     = coverage with clusters minus strata (30) for every definition, as before 0.3.2
#   df            = the df the default used
# Run: Rscript validation/simulate_concentrated.R [n_sims]

library(boundaryrobust)

TRUE_GAP <- 0.3

draw <- function(per_cluster = 20) {
  d <- data.frame(st = rep(1:30, each = 2 * per_cluster), cl = rep(1:60, each = per_cluster))
  d$core <- d$cl %in% seq(1, 11, by = 2) & stats::runif(nrow(d)) < 0.5
  d$A <- !d$core & d$cl %in% c(13, 15) & stats::runif(nrow(d)) < 0.3
  d$ref <- !d$core & !d$A
  d$y <- TRUE_GAP * (d$core | d$A) + stats::rnorm(60)[d$cl] + stats::rnorm(nrow(d))
  d
}

n_sims <- as.integer(commandArgs(TRUE)[1])
if (is.na(n_sims)) n_sims <- 2000
set.seed(20261121)
out <- t(vapply(seq_len(n_sims), function(i) {
  d <- draw()
  fit <- function(...) boundary_check(d, "y", "A", official = character(0), reference = "ref", core = "core",
                                      strata = "st", cluster = "cl", check = FALSE, verbose = FALSE, ...)
  new <- fit()
  old <- fit(df = 30)
  cover <- function(res) {
    ci <- confint(res, "official", joint = FALSE)
    ci$low <= TRUE_GAP && TRUE_GAP <= ci$high
  }
  c(by_definition = cover(new), design_df = cover(old), df = new$results$df[new$results$official])
}, numeric(3)))
res <- data.frame(scenario = "category in 6 of 60 clusters", sims = n_sims, t(round(colMeans(out), 3)))
print(res, row.names = FALSE)
write.csv(res, file.path(if (dir.exists("validation")) "validation" else ".", "coverage_concentrated.csv"),
          row.names = FALSE)
