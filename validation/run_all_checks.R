# FILE: validation/run_all_checks.R
# Installs the package from this folder, rebuilds the help pages, runs the tests, reruns the
# ACS paper's 512 definitions, and tries the newer features on the ACS data.
# OUTPUT: validation/run_log.txt, validation/acs_reproduction.md, validation/acs_new_features.md
# Needs the paper folder (set MENA_ACS_PATH, see reproduce_acs_paper.R). About 15 minutes.
# Run from the package root.

if (!file.exists("DESCRIPTION")) stop("Run this from the package root: Rscript validation/run_all_checks.R")
PKG <- normalizePath(".", winslash = "/")
old <- setwd(PKG)
log <- file("validation/run_log.txt", open = "wt")
sink(log, split = TRUE)
step <- function(...) cat(sprintf("\n==== %s  [%s] ====\n", sprintf(...), format(Sys.time(), "%H:%M:%S")))
finish <- function() { sink(); close(log); setwd(old) }

ok <- tryCatch({
  ## ---- help pages ----
  step("Help pages")
  if (requireNamespace("roxygen2", quietly = TRUE)) roxygen2::roxygenise(PKG) else
    cat("roxygen2 is not installed: man/ and NAMESPACE were not regenerated\n")

  ## ---- install ----
  step("Install")
  if ("package:boundaryrobust" %in% search()) detach("package:boundaryrobust", unload = TRUE)
  install.packages(PKG, repos = NULL, type = "source", quiet = TRUE)
  library(boundaryrobust)
  cat("boundaryrobust", as.character(packageVersion("boundaryrobust")), "on", R.version.string, "\n")

  ## ---- tests ----
  step("Tests")
  if (requireNamespace("testthat", quietly = TRUE)) {
    tt <- as.data.frame(testthat::test_dir("tests/testthat", package = "boundaryrobust",
                                           load_package = "installed", reporter = "summary",
                                           stop_on_failure = FALSE))
    cat(sprintf("\nTESTS: %d passed, %d failed, %d errors, %d skipped\n", sum(tt$passed), sum(tt$failed),
                sum(tt$error), sum(tt$skipped)))
  } else cat("testthat is not installed: tests not run\n")

  ## ---- ACS reproduction ----
  step("ACS reproduction (512 definitions, raw and control set 1)")
  source("validation/reproduce_acs_paper.R", local = TRUE)

  ## ---- newer features on the ACS ----
  step("Group gaps, control set 1 (log points)")
  gg <- group_gaps(set1)
  print(transform(gg, gap = 100 * gap, se = 100 * se, low = 100 * low, high = 100 * high), digits = 3, row.names = FALSE)

  step("Breakdown frontier, control set 1")
  fr <- breakdown_frontier(set1, ratios = c(0, 0.25, 0.5, 0.75, 1.25, 1.5, 2, 3, 4, 5, 6))
  print(transform(fr, target = 100 * target, moved = 100 * moved, gap = 100 * gap, se = 100 * se,
                  diff = 100 * diff, diff_se = 100 * diff_se), digits = 3, row.names = FALSE)

  step("Breakdown by difference, control set 1")
  bd <- breakdown(set1, criterion = "difference")
  if (is.null(bd)) cat("No definition differs from the official one by more than sampling noise.\n") else
    print(bd[, c("by", "change", "n_changes", "moved", "gap", "se", "diff", "diff_se", "conclusion")], digits = 3, row.names = FALSE)
  cat(sprintf("Border test: largest difference %+.2f log points (SE %.2f), joint p %s\n", 100 * set1$joint$border$diff,
              100 * set1$joint$border$se, format.pval(set1$joint$border$p, eps = 1e-4)))

  step("Fixed reference, control set 1")
  fixed <- do.call(boundary_check, c(common, list(controls = ~ AGE + age2 + female + educ5 + foreign + ysm + ysm2,
                                                  fixed_reference = TRUE)))
  rs <- set1$results; rf <- fixed$results
  cmp <- data.frame(reference = c("shrinks (paper)", "fixed"),
                    official = 100 * c(rs$gap[rs$official], rf$gap[rf$official]),
                    lowest = 100 * c(min(rs$gap), min(rf$gap)), highest = 100 * c(max(rs$gap), max(rf$gap)),
                    largest_shift = c(NA, 100 * max(abs(rs$gap - rf$gap))))
  print(cmp, digits = 3, row.names = FALSE)
  named <- !is.na(rs$name)
  print(data.frame(definition = rs$name[named], shrinking = 100 * rs$gap[named], fixed = 100 * rf$gap[named]),
        digits = 3, row.names = FALSE)

  ## ---- write-up ----
  f <- function(v) formatC(100 * v, digits = 2, format = "f", flag = "+")
  md <- c("# boundaryrobust on the ACS study (control set 1, log points)", "",
          sprintf("Run %s with boundaryrobust %s.", format(Sys.Date()), packageVersion("boundaryrobust")), "",
          "## Each group's own gap against the fixed reference (joint 95% band)", "",
          "| Group | Gap | SE | Low | High | Rows | In official |", "|:--|--:|--:|--:|--:|--:|:--|",
          sprintf("| %s | %s | %s | %s | %s | %s | %s |", gg$group, f(gg$gap), formatC(100 * gg$se, digits = 2, format = "f"),
                  f(gg$low), f(gg$high), format(gg$n, big.mark = ","), ifelse(gg$in_official, "yes", "no")), "",
          "## Breakdown frontier", "",
          "| Target (x official) | Reached | Moved (% of official) | Decisions | Change | Gap | Difference (SE) |",
          "|--:|:--|--:|--:|:--|--:|--:|",
          sprintf("| %.2f | %s | %s | %s | %s | %s | %s |", fr$ratio, ifelse(fr$reached, "yes", "no"),
                  ifelse(fr$reached, formatC(100 * fr$moved, digits = 1, format = "f"), ""),
                  ifelse(fr$reached, fr$n_changes, ""), ifelse(fr$reached, fr$change, ""),
                  ifelse(fr$reached, f(fr$gap), ""),
                  ifelse(fr$reached, sprintf("%s (%.2f)", f(fr$diff), 100 * fr$diff_se), "")), "",
          "## Reference: shrinking (paper) versus fixed", "",
          "| Reference | Official | Lowest | Highest |", "|:--|--:|--:|--:|",
          sprintf("| %s | %s | %s | %s |", cmp$reference, f(cmp$official / 100), f(cmp$lowest / 100), f(cmp$highest / 100)), "",
          sprintf("Largest change in any definition's gap from fixing the reference: %.2f log points.", cmp$largest_shift[2]))
  writeLines(md, "validation/acs_new_features.md")
  step("DONE")
  TRUE
}, error = function(e) { cat("\nERROR:", conditionMessage(e), "\n"); step("FAILED"); FALSE })
finish()
