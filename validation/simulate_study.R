# A larger simulation check of the inference in boundaryrobust, over a grid of
# 48 cells: clusters per sample (20, 50, 200), contested groups (3, 6), controls
# (no, yes), variance (linearization, bootstrap replicate weights), and whether
# the border matters (null: no; alternative: group A's gap differs).
#
#   pointwise = share of samples whose official 95% interval covers the true official gap
#   joint     = share whose joint 95% band covers every definition's true gap at once
#   border    = share where the border test rejects at 5% (size under the null,
#               power under the alternative)
#
# Run from the package folder:
#   Rscript validation/simulate_study.R [replications per cell] [workers] [bootstrap]
# With a third argument "bootstrap" only the bootstrap cells are rerun (same cell
# numbers and seeds) and the linearization rows are kept from the csv on disk.
# Writes validation/simulation_study.csv and validation/simulation_study.md.

args <- commandArgs(TRUE)
only_boot <- length(args) >= 3 && args[3] == "bootstrap"
n_sims <- if (length(args) >= 1) as.integer(args[1]) else 500L
workers <- if (length(args) >= 2) as.integer(args[2]) else max(1L, parallel::detectCores() - 4L)

ROWS_PER_CLUSTER <- 20          # rows in every cluster
PER_STRATUM <- 5                # clusters in every stratum
BOOT_REPS <- 100                # bootstrap replicate weights
CORE_SHARE <- 0.15              # population share of the core
CONTESTED_SHARE <- 0.30         # total share of the contested groups, split equally
GAP <- 0.3                      # true gap of the core and of every group under the null
GAP_A <- 0                      # true gap of group A under the alternative

# true gap of each definition: the share-weighted mean over the core and the groups it includes
truth <- function(on, K, alternative) {
  p <- CONTESTED_SHARE / K
  effect <- rep(GAP, K)
  if (alternative) effect[1] <- GAP_A
  (CORE_SHARE * GAP + p * sum(effect[on])) / (CORE_SHARE + p * sum(on))
}

draw <- function(n_cl, K, alternative) {
  groups <- LETTERS[seq_len(K)]
  n <- n_cl * ROWS_PER_CLUSTER
  d <- data.frame(cl = rep(seq_len(n_cl), each = ROWS_PER_CLUSTER))
  d$st <- (d$cl - 1) %/% PER_STRATUM + 1
  d$w <- runif(n, 0.5, 3)
  d$x1 <- rnorm(n)
  d$x2 <- rbinom(n, 1, 0.5)
  g <- sample(c("none", "core", groups), n, TRUE,
              prob = c(1 - CORE_SHARE - CONTESTED_SHARE, CORE_SHARE, rep(CONTESTED_SHARE / K, K)))
  d$core <- g == "core"
  for (k in groups) d[[k]] <- g == k
  d$ref <- g == "none"
  effect <- GAP * (g != "none")
  if (alternative) effect[g == "A"] <- GAP_A
  d$y <- effect + 0.3 * d$x1 + 0.2 * d$x2 + 0.5 * rnorm(n_cl)[d$cl] + rnorm(n)
  d
}

# stratified cluster bootstrap (Rao and Wu): n_h - 1 clusters with replacement in each stratum
boot_weights <- function(d) {
  n_cl <- max(d$cl)
  mult <- replicate(BOOT_REPS, {
    unlist(lapply(seq_len(n_cl / PER_STRATUM), function(h)
      tabulate(sample.int(PER_STRATUM, PER_STRATUM - 1, TRUE), PER_STRATUM) *
        PER_STRATUM / (PER_STRATUM - 1)))
  })
  rw <- d$w * mult[d$cl, ]
  colnames(rw) <- paste0("rw", seq_len(BOOT_REPS))
  cbind(d, rw)
}

one <- function(i, cell) {
  set.seed(100000 * cell$cell + i)
  d <- draw(cell$clusters, cell$K, cell$scenario == "alternative")
  groups <- LETTERS[seq_len(cell$K)]
  a <- list(data = d, outcome = "y", groups = groups, official = c("A", "B"), reference = "ref",
            core = "core", weights = "w", fixed_reference = TRUE, check = FALSE, verbose = FALSE,
            controls = if (cell$controls) ~ x1 + x2)
  if (cell$variance == "linearization") {
    a$strata <- "st"
    a$cluster <- "cl"
  } else {
    a$data <- boot_weights(d)
    a$repweights <- paste0("rw", seq_len(BOOT_REPS))
    a$rep_type <- "bootstrap"
  }
  res <- do.call(boundary_check, a)
  r <- res$results
  tg <- vapply(seq_len(nrow(r)), function(j)
    truth(unlist(r[j, groups]) == 1, cell$K, cell$scenario == "alternative"), numeric(1))
  o <- which(r$official)
  pt <- confint(res, "official", joint = FALSE)
  jb <- confint(res)
  c(pointwise = pt$low <= tg[o] && tg[o] <= pt$high,
    joint = all(jb$low <= tg & tg <= jb$high),
    border = res$joint$border$p < 0.05)
}

grid <- expand.grid(clusters = c(20, 50, 200), K = c(3, 6), controls = c(FALSE, TRUE),
                    variance = c("linearization", "bootstrap"), scenario = c("null", "alternative"),
                    stringsAsFactors = FALSE)
grid$cell <- seq_len(nrow(grid))

if (only_boot) {
  kept <- utils::read.csv("validation/simulation_study.csv")
  kept <- kept[kept$variance == "linearization", ]
  stopifnot(nrow(kept) == 24, all(kept$sims == n_sims))
  grid <- grid[grid$variance == "bootstrap", ]
}

library(parallel)
cl <- makeCluster(workers)
invisible(clusterEvalQ(cl, {
  if (requireNamespace("pkgload", quietly = TRUE) && file.exists("DESCRIPTION")) {
    pkgload::load_all(".", quiet = TRUE)
  } else {
    library(boundaryrobust)
  }
}))
clusterExport(cl, c("ROWS_PER_CLUSTER", "PER_STRATUM", "BOOT_REPS", "CORE_SHARE",
                    "CONTESTED_SHARE", "GAP", "GAP_A", "truth", "draw", "boot_weights", "one"))
cat("workers ready\n")

t0 <- Sys.time()
res <- do.call(rbind, lapply(seq_len(nrow(grid)), function(k) {
  cell <- as.list(grid[k, ])
  out <- do.call(rbind, parLapplyLB(cl, seq_len(n_sims), one, cell = cell))
  p <- colMeans(out)
  mcse <- sqrt(p * (1 - p) / n_sims)
  cat(sprintf("cell %d of %d done (%.1f min)\n", k, nrow(grid),
              as.numeric(difftime(Sys.time(), t0, units = "mins"))))
  flush(stdout())
  data.frame(grid[k, c("scenario", "variance", "clusters", "K", "controls")], sims = n_sims,
             pointwise = p[["pointwise"]], pointwise_mcse = mcse[["pointwise"]],
             joint = p[["joint"]], joint_mcse = mcse[["joint"]],
             border = p[["border"]], border_mcse = mcse[["border"]], row.names = NULL)
}))
stopCluster(cl)
minutes <- as.numeric(difftime(Sys.time(), t0, units = "mins"))
if (only_boot) res <- rbind(res, kept)
res <- res[order(res$scenario != "null", res$variance != "linearization", res$clusters, res$K, res$controls), ]
write.csv(res, "validation/simulation_study.csv", row.names = FALSE)

pct <- function(p, se) sprintf("%.1f (%.1f)", 100 * p, 100 * se)
table_of <- function(s) {
  x <- res[res$scenario == s, ]
  c(sprintf("| Variance | Clusters | K | Controls | Pointwise coverage | Joint coverage | %s |",
            if (s == "null") "Border test size" else "Border test power"),
    "|:--|--:|--:|:--|--:|--:|--:|",
    sprintf("| %s | %d | %d | %s | %s | %s | %s |", x$variance, x$clusters, x$K,
            ifelse(x$controls, "yes", "no"), pct(x$pointwise, x$pointwise_mcse),
            pct(x$joint, x$joint_mcse), pct(x$border, x$border_mcse)))
}
low <- res[res$pointwise < 0.93 | res$joint < 0.93, ]
md <- c(
  "# Simulation study",
  "",
  sprintf("Written by `validation/simulate_study.R`: %d replications in each of %d cells, %s%.0f minutes on %d workers. Percentages, with Monte Carlo standard errors in parentheses. Targets: coverage 95, border test size 5.",
          n_sims, nrow(res), if (only_boot) "the 24 bootstrap cells rerun in " else "", minutes, workers),
  "",
  sprintf("Design: %d rows in every cluster, %d clusters in every stratum, weights uniform on 0.5 to 3, a cluster effect with standard deviation 0.5, core share %.2f, contested groups %.2f in total split equally, fixed reference. The bootstrap cells use %d stratified cluster bootstrap replicate weights. Under the null the core and every group have a true gap of %.1f; under the alternative group A's is %.1f. Group membership and weights are unrelated to the clusters and to the controls, so this is a mild design: it does not cover a category concentrated in a few clusters (see `simulate_concentrated.R`).",
          ROWS_PER_CLUSTER, PER_STRATUM, CORE_SHARE, CONTESTED_SHARE, BOOT_REPS, GAP, GAP_A),
  "",
  "## Null: the border does not matter", "", table_of("null"), "",
  "## Alternative: group A differs", "", table_of("alternative"), "",
  "## Cells with coverage below 93%", "",
  if (!nrow(low)) "None." else
    sprintf("- %s, %s, %d clusters, K = %d, controls %s: pointwise %.1f, joint %.1f", low$scenario,
            low$variance, low$clusters, low$K, ifelse(low$controls, "yes", "no"),
            100 * low$pointwise, 100 * low$joint))
writeLines(md, "validation/simulation_study.md")
cat(md, sep = "\n")
