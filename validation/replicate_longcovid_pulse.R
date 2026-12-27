# Replication C: Blanchflower and Bryson (2023), PLOS ONE, "Long COVID in the United
# States", doi 10.1371/journal.pone.0292672. Census Household Pulse Survey, weeks 46-53.
#
# Question: how much higher is a four-item negative-affect score (anxious, worried,
# little interest, down; each 1-4, summed 4-16) for people with long COVID now, compared
# with people who never had COVID?
#
# INPUT: the eight CSV zips HPS_Week46_PUF_CSV.zip ... HPS_Week53_PUF_CSV.zip from
#   https://www2.census.gov/programs-surveys/demo/datasets/hhp/2022/wk46 ... wk51 and
#   .../hhp/2023/wk52, wk53, saved in any folders under the folder named by the
#   environment variable HPS_DATA (about 500 MB in all). The script unzips one week
#   at a time into a temporary folder, keeps the columns it needs and removes the CSVs.
# OPTIONAL: HPS_REPS=1 also runs the replicate-weight versions (80 weights, about 6 to 9
#   minutes and 2 to 3 GB of memory each); without it only the unweighted and weighted runs.
# OUTPUT: validation/replicate_longcovid_pulse.csv and validation/replicate_longcovid_pulse_limiting.csv
#
# TARGETS, written down from the paper before any data row was read (Table 5, column
# "Combination (OLS)", and the text of Section 4.1):
#   one OLS regression of the 4-16 score on three dummies (short COVID; long COVID, not now;
#   long COVID now), reference never had COVID, plus male, in paid work, age bands, education,
#   race, state and week of interview. Unweighted.
#   Short COVID -0.5609 (t 48.09); long not now 0.5691 (t 26.13); long now 1.6261 (t 76.76);
#   Male -0.4515; In paid work -0.6001; adjusted R2 0.1227; mean of the outcome 7.15;
#   N = 398,246. Text: 59,505 unweighted cases with long COVID, 29,839 of them with symptoms now.
# CODING chosen from the Census data dictionary (column names and value labels only, no
#   data rows) and recorded before any regression was run:
#   never = HADCOVIDRV 2; short = had COVID and LONGCOVID 2; long not now = LONGCOVID 1 and
#   SYMPTMNOW 2; long now = LONGCOVID 1 and SYMPTMNOW 1. Negative codes are missing.
#   Age bands <20, 20-24, ..., 80-84, 85+ from 2022 minus TBIRTH_YEAR; education 7 levels;
#   race: white Hispanic (reference), white non-Hispanic, Black, Asian, other (RRACE with
#   RHISPANIC); male = EGENID_BIRTH 1; paid work = ANYWORK 1; state; week.
# LIMITING (weeks 49-53 only): long COVID now and SYMPTMIMPCT 1 (reduces activities a lot);
#   people with long COVID now who did not answer are left out.
# NOT DONE: no filter was changed to move N toward the published value.
#
# PACKAGE VERSION (a different estimate): each definition against the reference in its own
# regression, not one model with all three dummies. Definitions: Ever (long COVID now or
# not now), Current (now; official). Reference: never had COVID. Two reference choices are
# run and both are reported: people who had COVID but never long symptoms left out ("main"),
# or included in the reference ("incl"). Weights follow the Census Source and Accuracy
# statement (successive difference replication, variance 4/80 times the sum of squared
# differences; pooled weeks: divide the weights by the number of weeks).

suppressPackageStartupMessages(library(data.table))
if (!requireNamespace("pkgload", quietly = TRUE)) stop("pkgload needed to run from the source tree")
pkgload::load_all(".", quiet = TRUE)
setDTthreads(1)

root <- Sys.getenv("HPS_DATA")
if (!nzchar(root)) stop("Set HPS_DATA to the folder that holds the eight HPS_Week46..53_PUF_CSV.zip files (see the header).")
do_reps <- identical(Sys.getenv("HPS_REPS"), "1")

keep <- c("SCRAM", "WEEK", "EST_ST", "PWEIGHT", "TBIRTH_YEAR", "RHISPANIC", "RRACE", "EEDUC", "EGENID_BIRTH",
          "HADCOVIDRV", "LONGCOVID", "SYMPTMNOW", "SYMPTMIMPCT", "ANYWORK", "ANXIOUS", "WORRY", "INTEREST", "DOWN")
repcols <- paste0("PWEIGHT", 1:80)
parts <- vector("list", 8)
for (k in seq_along(46:53)) {
  w <- (46:53)[k]
  z <- list.files(root, sprintf("HPS_Week%d_PUF_CSV\\.zip$", w), recursive = TRUE, full.names = TRUE)
  if (length(z) != 1) stop(sprintf("Expected one HPS_Week%d_PUF_CSV.zip under HPS_DATA, found %d.", w, length(z)))
  tmp <- file.path(tempdir(), sprintf("hps%d", w)); dir.create(tmp, showWarnings = FALSE)
  unzip(z, exdir = tmp)
  pf <- list.files(tmp, "^pulse\\d+_puf_\\d+\\.csv$", full.names = TRUE)
  rf <- list.files(tmp, "^pulse\\d+_repwgt_puf_\\d+\\.csv$", full.names = TRUE)
  p <- fread(pf, select = intersect(keep, names(fread(pf, nrows = 0))))
  if (!"SYMPTMIMPCT" %in% names(p)) p[, SYMPTMIMPCT := NA_integer_]     # asked from week 49 only
  if (do_reps) p <- merge(p, fread(rf, select = c("SCRAM", repcols)), by = "SCRAM", all.x = TRUE, sort = FALSE)
  parts[[k]] <- p
  unlink(tmp, recursive = TRUE)
}
d <- as.data.frame(rbindlist(parts, use.names = TRUE, fill = TRUE)); rm(parts)

neg <- function(x) { x <- as.numeric(x); x[x < 0] <- NA; x }
d$had <- neg(d$HADCOVIDRV); d$lc <- neg(d$LONGCOVID); d$now <- neg(d$SYMPTMNOW)
d$status <- ifelse(d$had == 2, "never",
            ifelse(d$had == 1 & d$lc == 2, "short",
            ifelse(d$had == 1 & d$lc == 1 & d$now == 2, "long_not_now",
            ifelse(d$had == 1 & d$lc == 1 & d$now == 1, "long_now", NA))))
d$affect <- rowSums(sapply(c("ANXIOUS", "WORRY", "INTEREST", "DOWN"), function(v) neg(d[[v]])))
age <- 2022 - neg(d$TBIRTH_YEAR)
d$ageband <- cut(age, c(-Inf, 19, seq(24, 84, 5), Inf), labels = c("<20", paste(seq(20, 80, 5), seq(24, 84, 5), sep = "-"), "85+"))
d$educ <- factor(neg(d$EEDUC))
rr <- neg(d$RRACE); hi <- neg(d$RHISPANIC)
d$race <- factor(ifelse(rr == 1 & hi == 1, "white_hisp", ifelse(rr == 1 & hi == 2, "white_nonhisp",
                 ifelse(rr == 2, "black", ifelse(rr == 3, "asian", ifelse(rr == 4, "other", NA))))),
                 levels = c("white_hisp", "white_nonhisp", "black", "asian", "other"))
d$male <- as.numeric(neg(d$EGENID_BIRTH) == 1)
d$work <- as.numeric(neg(d$ANYWORK) == 1)
d$state <- factor(neg(d$EST_ST)); d$week <- factor(d$WEEK)
d$cc <- complete.cases(d[c("status", "affect", "ageband", "educ", "race", "male", "work", "state")])

cat("\n== Status counts (all rows)\n"); print(table(d$status, useNA = "ifany"))
cat("Complete cases:", sum(d$cc), "(paper N 398,246)\n")

# ---- 1. The published regression, as published ----
s <- d[d$cc, ]
s$short <- s$status == "short"; s$lnn <- s$status == "long_not_now"; s$lnow <- s$status == "long_now"
m <- lm(affect ~ short + lnn + lnow + male + work + ageband + educ + race + state + week, data = s)
co <- coef(summary(m))
pub <- data.frame(term = c("short", "long_not_now", "long_now", "male", "work"),
                  paper = c(-0.5609, 0.5691, 1.6261, -0.4515, -0.6001),
                  ours = unname(co[c("shortTRUE", "lnnTRUE", "lnowTRUE", "male", "work"), 1]),
                  t_ours = unname(co[c("shortTRUE", "lnnTRUE", "lnowTRUE", "male", "work"), 3]))
cat("\n== Table 5, Combination (OLS): paper against ours (lm)\n"); print(pub, digits = 5)
cat(sprintf("N: paper 398,246, ours %s (difference %s); adjusted R2 paper 0.1227, ours %.4f; mean outcome 7.15, ours %.2f\n",
            format(nobs(m), big.mark = ","), format(398246 - nobs(m), big.mark = ","), summary(m)$adj.r.squared, mean(s$affect)))

# ---- 2. The package: each definition against the reference in its own regression ----
d$ever <- d$status %in% c("long_not_now", "long_now"); d$current <- d$status == "long_now"
ctl <- ~ male + work + ageband + educ + race + state + week
run <- function(refmode, mode) {
  d$use <- d$cc & (refmode == "incl" | d$status != "short")
  r <- compare_definitions(d, "affect", c(Current = "current", Ever = "ever"), controls = ctl,
        weights = if (mode == "unweighted") NULL else "PWEIGHT", repweights = if (mode == "replicate") repcols else NULL,
        rep_type = "sdr", subset = "use", verbose = FALSE)
  ct <- contrast(r, "Ever", "Current")
  data.frame(reference = refmode, weights = mode, n_rows = sum(d$use),
             n_current = r$results$n_category[r$results$name %in% "Current"], n_ever = r$results$n_category[r$results$name %in% "Ever"],
             n_reference = r$results$n_reference[1],
             gap_current = r$results$gap[r$results$name %in% "Current"], se_current = r$results$se[r$results$name %in% "Current"],
             gap_ever = r$results$gap[r$results$name %in% "Ever"], se_ever = r$results$se[r$results$name %in% "Ever"],
             diff_ever_minus_current = ct$diff, se_diff = ct$se)
}
modes <- c("unweighted", "weighted", if (do_reps) "replicate")
out <- do.call(rbind, lapply(c("main", "incl"), function(rf) do.call(rbind, lapply(modes, function(md) run(rf, md)))))
cat("\n== Package: gap in the 4-16 score, Current and Ever against never had COVID (own regressions)\n")
print(out, digits = 5, row.names = FALSE)
cat("Unit response rate, week 49: 4.7% (Census Source and Accuracy statement, Table 6).\n")
write.csv(out, "validation/replicate_longcovid_pulse.csv", row.names = FALSE)

# ---- 2b. Three definitions in weeks 49-53, where the "reduces activities a lot" question was asked ----
w5 <- d[d$WEEK >= 49, ]
w5$imp <- neg(w5$SYMPTMIMPCT)
w5$limiting <- w5$current & w5$imp %in% 1
w5$limiting[w5$current & is.na(w5$imp)] <- NA          # long COVID now, impact not answered: left out
run3 <- function(refmode, mode) {
  w5$use <- w5$cc & !is.na(w5$limiting) & (refmode == "incl" | w5$status != "short")
  r <- compare_definitions(w5, "affect", c(Current = "current", Ever = "ever", Limiting = "limiting"), controls = ctl,
        weights = if (mode == "unweighted") NULL else "PWEIGHT", repweights = if (mode == "replicate") repcols else NULL,
        rep_type = "sdr", subset = "use", verbose = FALSE)
  g <- function(n) r$results$gap[r$results$name %in% n]; s <- function(n) r$results$se[r$results$name %in% n]
  ct <- contrast(r, "Limiting", "Current")
  data.frame(reference = refmode, weights = mode, n_rows = sum(w5$use), n_limiting = r$results$n_category[r$results$name %in% "Limiting"],
             gap_current = g("Current"), gap_ever = g("Ever"), gap_limiting = g("Limiting"), se_limiting = s("Limiting"),
             limiting_minus_current = ct$diff, se_diff = ct$se)
}
out3 <- do.call(rbind, c(lapply(c("main", "incl"), function(rf) do.call(rbind, lapply(c("unweighted", "weighted"), function(md) run3(rf, md)))),
                         if (do_reps) list(run3("main", "replicate"))))
cat("\n== Package, weeks 49-53: Limiting (long COVID now, reduces activities a lot) with Current and Ever\n")
print(out3, digits = 5, row.names = FALSE)
write.csv(out3, "validation/replicate_longcovid_pulse_limiting.csv", row.names = FALSE)

# ---- 3. Independent check: the Current gap, unweighted, by lm on the same rows ----
u <- d[d$cc & d$status %in% c("never", "long_now"), ]
u$cur <- u$status == "long_now"
chk <- coef(lm(affect ~ cur + male + work + ageband + educ + race + state + week, data = u))[["curTRUE"]]
cat(sprintf("\nIndependent lm, Current vs never (unweighted, short COVID left out): %.5f; package: %.5f\n",
            chk, out$gap_current[out$reference == "main" & out$weights == "unweighted"]))
