# Simulation check of the inference in boundaryrobust.
# Every definition has the same true gap (0.3), so the truth is known:
#   pointwise  = share of samples whose official 95% interval covers 0.3 (target 0.95)
#   joint      = share whose joint band covers 0.3 for all 16 definitions at once (target 0.95)
#   border     = share where the border test rejects "no definition differs" (target 0.05)
#   difference = share where breakdown(criterion = "difference") finds a definition (target <= 0.05)
#   signif     = share where breakdown(criterion = "significance") finds one (no target; shown for contrast)
# Run: Rscript validation/simulate_coverage.R [n_sims]

library(boundaryrobust)

G <- c("A", "B", "C", "D")
TRUE_GAP <- 0.3

## ---- one sample ----
draw <- function(n_hh, p_groups) {
  hh <- data.frame(hh = seq_len(n_hh), st = sample(1:20, n_hh, TRUE), size = sample(1:3, n_hh, TRUE))
  d <- hh[rep(seq_len(n_hh), hh$size), ]
  n <- nrow(d)
  d$w <- runif(n, 0.5, 3)
  g <- sample(c("none", "core", G), n, TRUE, prob = c(1 - 0.15 - sum(p_groups), 0.15, p_groups))
  d$core <- g == "core"
  for (k in G) d[[k]] <- g == k
  d$ref <- g == "none"
  u <- rnorm(n_hh)[d$hh]                                  # household effect, so clustering matters
  d$y <- TRUE_GAP * (g != "none") + 0.5 * u + rnorm(n)
  d
}

## ---- one scenario ----
run <- function(label, n_sims, n_hh, p_groups) {
  out <- t(vapply(seq_len(n_sims), function(i) {
    res <- boundary_check(draw(n_hh, p_groups), "y", G, official = c("A", "B"), reference = "ref",
                          core = "core", weights = "w", strata = "st", cluster = "hh",
                          fixed_reference = TRUE, check = FALSE, verbose = FALSE)
    r <- res$results
    o <- which(r$official)
    pt <- confint(res, "official", joint = FALSE)
    jb <- confint(res)
    c(pointwise = pt$low <= TRUE_GAP && TRUE_GAP <= pt$high,
      joint = all(jb$low <= TRUE_GAP & TRUE_GAP <= jb$high),
      border = res$joint$border$p < 0.05,
      difference = !is.null(suppressMessages(breakdown(res, criterion = "difference"))),
      signif = !is.null(suppressMessages(breakdown(res, criterion = "significance"))))
  }, numeric(5)))
  data.frame(scenario = label, sims = n_sims, t(round(colMeans(out), 3)))
}

## ---- scenarios ----
n_sims <- as.integer(commandArgs(TRUE)[1])
if (is.na(n_sims)) n_sims <- 1000
set.seed(20261115)
res <- rbind(
  run("large, balanced groups (1,500 households)", n_sims, 1500, rep(0.10, 4)),
  run("small sample (300 households)", n_sims, 300, rep(0.10, 4)),
  run("one tiny group (about 10 people)", n_sims, 600, c(0.10, 0.10, 0.10, 0.008)))
print(res, row.names = FALSE)
write.csv(res, file.path(if (dir.exists("validation")) "validation" else ".", "coverage_results.csv"), row.names = FALSE)
