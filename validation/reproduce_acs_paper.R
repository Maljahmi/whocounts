# FILE: validation/reproduce_acs_paper.R
# INPUT:  the ACS paper folder (mena-acs-boundaries): output/analytic_subsample.csv.gz and
#         output/T12_boundary_definitions.csv, written by its R/22_boundary.R
# OUTPUT: validation/acs_reproduction.md (differences only, no microdata)
#
# Reruns the paper's 512-definition boundary check with the package and compares every
# gap and standard error with the paper's own results. Runs only on a machine with the
# paper's IPUMS subsample; reads the paper folder and writes nothing there. About 10
# minutes. Run from the package root after installing the package.

PAPER <- Sys.getenv("MENA_ACS_PATH")   # the paper folder (mena-acs-boundaries)
if (!nzchar(PAPER) || !dir.exists(PAPER))
  stop("Set MENA_ACS_PATH to the paper folder, for example Sys.setenv(MENA_ACS_PATH = \"path/to/mena-acs-boundaries\").")
OUT <- "validation/acs_reproduction.md"
library(boundaryrobust)

## ---- the paper's data and groups (copied from its R/22_boundary.R) ----
here <- setwd(PAPER)
source("config.R"); source("R/ladder_definitions.R"); source("R/utils_gap.R")
a <- as.data.frame(load_subsample())
paper <- read.csv(file.path(OUT_DIR, "T12_boundary_definitions.csv"), check.names = FALSE)
paper_time <- file.mtime(file.path(OUT_DIR, "T12_boundary_definitions.csv"))
paper_pairs <- read.csv(file.path(OUT_DIR, "CHECK_rung_differences.csv"))   # R/21_checks.R, section B3
setwd(here)

BLOCK_OF_ORIGIN <- c(
  "Lebanese" = "CORE", "Egyptian" = "CORE", "Syrian" = "CORE", "Iraqi" = "CORE",
  "Algerian" = "ArabOther", "Libyan" = "ArabOther", "Moroccan" = "ArabOther", "Tunisian" = "ArabOther",
  "Gulf (Bahraini, Kuwaiti, Qatari, Emirati, Omani)" = "ArabOther", "Jordanian" = "ArabOther",
  "Saudi" = "ArabOther", "Yemeni" = "ArabOther", "Palestinian" = "ArabOther",
  "Arab / Middle Eastern, generic" = "Generic",
  "Berber" = "Stateless", "Kurdish" = "Stateless", "Assyrian / Chaldean / Syriac" = "Stateless",
  "Iranian" = "Iranian", "Turkish" = "TurkCyp", "Cypriot" = "TurkCyp", "Israeli" = "Israeli",
  "Armenian" = "Caucasus", "Azerbaijani" = "Caucasus", "Georgian" = "Caucasus",
  "Sudanese" = "HornSahel", "Somali" = "HornSahel", "Djiboutian" = "HornSahel",
  "Mauritanian" = "HornSahel", "Comorian" = "HornSahel")
GROUPS <- c("ArabOther", "Generic", "Stateless", "Iranian", "TurkCyp", "Israeli", "IsrPalBirth", "Caucasus", "HornSahel")
LADDER_DEFS <- list(OMB = c("Iranian", "Israeli"),
                    D1 = c("ArabOther", "Generic", "Stateless"),
                    D2 = c("ArabOther", "Generic", "Stateless", "Iranian"),
                    D3 = c("ArabOther", "Generic", "Stateless", "Iranian", "TurkCyp"),
                    D4 = c("ArabOther", "Generic", "Stateless", "Iranian", "TurkCyp", "Israeli", "IsrPalBirth"),
                    D5 = c("ArabOther", "Generic", "Stateless", "Iranian", "TurkCyp", "Israeli", "IsrPalBirth", "Caucasus"),
                    D6 = GROUPS)
ladder_anc <- as.integer(unlist(lapply(RUNG_NAMES, function(k) names(LADDER[[k]]))))
ladder_bpl <- as.integer(unlist(lapply(RUNG_NAMES, function(k) names(BPL_LADDER[[k]]))))
blk <- function(code, map, valid) { o <- unname(map[as.character(code)]); o[!(code %in% valid)] <- NA; unname(BLOCK_OF_ORIGIN[o]) }
b1 <- blk(as.integer(a$ANCESTR1D), ANC_ORIGIN, ladder_anc)
b2 <- blk(as.integer(a$ANCESTR2D), ANC_ORIGIN, ladder_anc)
b3 <- blk(as.integer(a$BPLD), BPL_ORIGIN, ladder_bpl)
b3[as.integer(a$BPLD) == 53400] <- "IsrPalBirth"
for (g in GROUPS) a[[g]] <- b1 %in% g | b2 %in% g | b3 %in% g
a$core <- b1 %in% "CORE" | b2 %in% "CORE" | b3 %in% "CORE"
stopifnot(all((rowSums(as.matrix(a[GROUPS])) > 0 | a$core) == (a$is_mena == 1)),
          !any(a$nhwhite_ref == 1 & a$is_mena == 1))

## ---- the same check through the package ----
# reference: the 5% NH White sample, plus MENA rows that are NH White by race and
# switched out of the category (the paper's D-11 "shrink" rule)
a$reference <- a$nhwhite_ref == 1 | (a$is_mena == 1 & a$nhw_race == 1)
a$earner <- a$in_earn %in% TRUE
common <- list(data = a, outcome = "logy", groups = GROUPS, official = LADDER_DEFS$OMB,
               reference = "reference", core = "core", fe = "YEAR", weights = "w_analysis",
               strata = "strata_id", cluster = "cluster_id", subset = "earner",
               named = LADDER_DEFS, label = "MENA")
raw <- do.call(boundary_check, common)
set1 <- do.call(boundary_check, c(common, list(controls = ~ AGE + age2 + female + educ5 + foreign + ysm + ysm2)))

# differences between rungs, control set 1, against the paper's own stacked-influence check
pairs <- do.call(rbind, lapply(strsplit(paper_pairs$pair, " minus "), function(p) contrast(set1, to = p[1], from = p[2])))
pairs$paper_diff <- paper_pairs$diff / 100
pairs$paper_se <- paper_pairs$se_diff / 100
pairs$paper_corr <- paper_pairs$corr

## ---- compare ----
r <- raw$results
same <- c(code = identical(as.numeric(paper$code), r$code),
          switches = all(as.matrix(paper[GROUPS]) == as.matrix(r[GROUPS])),
          rows = identical(as.numeric(paper$n_mena), as.numeric(r$n_category)),
          decisions = identical(as.integer(paper$n_changes), r$n_changes),
          descriptions = identical(paper$change_from_OMB, r$change),
          ladder_names = identical(ifelse(is.na(paper$ladder) | paper$ladder == "", NA, paper$ladder), r$name))
d <- function(x, y) max(abs(x - y))
tab <- rbind(
  c("Largest difference in a gap", sprintf("%.1e", d(r$gap, paper$raw_gap)), sprintf("%.1e", d(set1$results$gap, paper$set1_gap))),
  c("Largest difference in a standard error", sprintf("%.1e", d(r$se, paper$raw_se)), sprintf("%.1e", d(set1$results$se, paper$set1_se))),
  c("Largest relative difference in a standard error", sprintf("%.1e", max(abs(r$se / paper$raw_se - 1))), sprintf("%.1e", max(abs(set1$results$se / paper$set1_se - 1)))),
  c("Largest difference in people moved (share)", sprintf("%.1e", d(r$moved, paper$moved_share)), ""),
  c("Direct-refit check (relative to the SE)", sprintf("%.1e", max(raw$check$rel_diff)), sprintf("%.1e", max(set1$check$rel_diff))),
  c("Largest difference from the paper's rung contrasts: difference, SE, correlation", "",
    sprintf("%.1e, %.1e, %.1e", d(pairs$diff, pairs$paper_diff), d(pairs$se, pairs$paper_se), d(pairs$corr, pairs$paper_corr))),
  c("Joint 95% critical value over the 512 definitions", sprintf("%.2f", attr(confint(raw), "crit")), sprintf("%.2f", attr(confint(set1), "crit"))),
  c("Run time, with the covariance across all 512 definitions", sprintf("%.0f s", raw$seconds), sprintf("%.0f s", set1$seconds)))
md <- c("# Reproducing the ACS paper's boundary check",
        "",
        sprintf("Run %s with boundaryrobust %s, against `output/T12_boundary_definitions.csv` in the paper folder (written %s by `R/22_boundary.R`).",
                format(Sys.Date()), packageVersion("boundaryrobust"), format(paper_time, "%Y-%m-%d %H:%M")),
        "",
        sprintf("%s rows in the estimation sample, %s clusters in %s strata, 512 definitions.",
                format(raw$spec$n, big.mark = ","), format(raw$spec$n_clusters, big.mark = ","), format(raw$spec$n_strata, big.mark = ",")),
        "",
        "| | Raw (year FE) | Control set 1 |",
        "|:--|--:|--:|",
        sprintf("| %s | %s | %s |", tab[, 1], tab[, 2], tab[, 3]),
        "",
        sprintf("Identical to the paper: %s.", paste(sprintf("%s %s", names(same), ifelse(same, "yes", "NO")), collapse = "; ")))
writeLines(md, OUT)
cat(md, sep = "\n")
cat("\n")
print(pairs[, c("from", "to", "diff", "paper_diff", "se", "paper_se", "corr", "paper_corr")], digits = 6)
summary(set1, scale = 100)
