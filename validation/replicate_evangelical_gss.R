# Replication B: Burge and Lewis (2018), "Measuring Evangelicals: Practical
# Considerations for Social Scientists", Politics and Religion 11(4), and its
# corrigendum, doi 10.1017/S1755048318000603. Evangelical by affiliation (RELTRAD)
# or by born-again Protestant self-identification; GSS 2016 party identification.
#
# Question: how much does mean party identification (1 strong Democrat to 7 strong
# Republican) of evangelicals differ between the two definitions?
#
# INPUT (folders named by environment variables):
#   GSS_DATA   folder holding GSS2016.dta, from
#              https://gss.norc.org/content/dam/gss/get-the-data/documents/stata/2016_stata.zip
#   BURGE_CODE folder holding R_Coding_GSS.R, Figure_2_3_corrected.R, making_baprot.R,
#              final_fig1_corrected.R from https://github.com/ryanburge/measuring_evangelicals
#              and https://github.com/ryanburge/reltrad/tree/master/GSS
#              The authors' RELTRAD
#              coding is run from that file as it is; nothing is copied here.
#
# TARGET, written down from the corrigendum before the GSS file was opened:
#   "the difference in party identification for each of the two measures in the GSS
#   in 2016 is 0.26", self-ID minus affiliation, on a 1 to 7 scale (text of the
#   corrigendum, section "Statistical significance versus substantive difference").
#   The two means are in corrected Figure 2, an image; they are taken from the
#   authors' code run on this file (target from the code).
# THE AUTHORS' CODING (Figure_2_3_corrected.R, final_fig1_corrected.R):
#   affiliation: `evangelical`, the RELTRAD evangelical category (R_Coding_GSS.R).
#   self-ID: relig == 1 (Protestant), reborn == 1 (born again), race != 2 (not Black).
#   pid = partyid + 1, rows with pid <= 7 kept (partyid 7, another party, is dropped).
#   mean = weighted.mean(pid, wtss); SE = sd(pid) / sqrt(n), the sd and n unweighted.
# `evangelical` is not created in the files read; it is taken to be reltrad ==
# "evangelical" from R_Coding_GSS.R.

suppressPackageStartupMessages({ library(dplyr); library(haven); library(car); library(survey) })
pkgload::load_all(".", quiet = TRUE)
gss_dir <- Sys.getenv("GSS_DATA")
code_dir <- Sys.getenv("BURGE_CODE")
if (!nzchar(gss_dir) || !nzchar(code_dir)) stop("Set GSS_DATA (folder with GSS2016.dta) and BURGE_CODE (folder with the authors' R files); see the header.")

gss <- as_tibble(read_dta(file.path(gss_dir, "GSS2016.dta")))
cat("GSS 2016 respondents:", nrow(gss), "\n")

# The authors' coding expects `denom` to hold the detailed denomination codes
# (10 to 70, as in the cumulative file). In this release of the 2016 file `denom`
# is the broad 1 to 7 variable and the detailed codes, with the same value labels
# (10 american baptist association ... 60 other, 70 no denomination), are in
# `denom_7222` ("Specific denomination"). The first run, with `denom` left as it
# is, classified only 217 evangelicals and left 1,088 of 1,380 Protestants
# unclassified; that run is reported in validation/replications.md.
if (Sys.getenv("USE_BROAD_DENOM") != "1") gss$denom <- gss$denom_7222

# the authors' RELTRAD coding, run as published (its first lines read a file; skipped)
src <- readLines(file.path(code_dir, "R_Coding_GSS.R"), warn = FALSE)
src <- src[-grep("read_dta|^library", src)]
eval(parse(text = src))
gss$evangelical <- as.numeric(gss$reltrad == "evangelical")

# ---- the authors' calculation, as in Figure_2_3_corrected.R (GSS 2016 only) ----
gss <- gss %>% mutate(relig = zap_labels(relig), reborn = zap_labels(reborn),
                      race = zap_labels(race), partyid = zap_labels(partyid))
gss$selfid <- as.numeric(gss$relig %in% 1 & gss$reborn %in% 1 & !(gss$race %in% 2))
gss$pid <- gss$partyid + 1
authors <- function(sel, w = "wtss") {
  x <- gss[which(sel & gss$pid <= 7), ]
  m <- weighted.mean(x$pid, x[[w]], na.rm = TRUE)
  s <- sd(x$pid, na.rm = TRUE)
  c(n = nrow(x), mean = m, sd = s, se = s / sqrt(nrow(x)))
}
a_aff <- authors(gss$evangelical == 1)
a_self <- authors(gss$selfid == 1)
cat("\nAuthors' calculation (wtss; SE = sd / sqrt(n)):\n")
print(rbind(affiliation = a_aff, self_id = a_self))
cat(sprintf("Difference, self-ID minus affiliation: %.3f (corrigendum: 0.26)\n", a_self["mean"] - a_aff["mean"]))

# ---- our version: overlapping groups, GSS weights and design ----
# groups: affiliation only, self-ID only, both; reference: in neither (fixed)
d <- as.data.frame(gss[c("id", "pid", "evangelical", "selfid", "wtss", "wtssall", "vstrat", "vpsu")])
d$ok <- !is.na(d$pid) & d$pid <= 7
d$both <- d$evangelical == 1 & d$selfid == 1
d$aff_only <- d$evangelical == 1 & d$selfid == 0
d$self_only <- d$evangelical == 0 & d$selfid == 1
d$neither <- d$evangelical == 0 & d$selfid == 0

run <- function(w) boundary_check(d, outcome = "pid", groups = c("aff_only", "self_only"), core = "both",
                                  official = "aff_only", reference = "neither", fixed_reference = TRUE,
                                  weights = w, strata = "vstrat", cluster = "vpsu", subset = "ok",
                                  describe = ~ pid, named = list(`self-ID` = "self_only"),
                                  label = "evangelical", verbose = FALSE)
res <- run("wtss")
print(res$results[c("name", "aff_only", "self_only", "gap", "se", "mean_pid", "pop_category")])
# the difference between the two definitions' means, with its standard error
ct <- contrast(res, "self-ID", "official")
print(ct)

# ---- an independent calculation with the survey package ----
des <- svydesign(ids = ~vpsu, strata = ~vstrat, weights = ~wtss, data = d, nest = TRUE)
ds <- subset(des, ok)
ds <- update(ds, A = as.numeric(evangelical == 1), S = as.numeric(selfid == 1))
ds <- update(ds, Ap = A * pid, Sp = S * pid)
tot <- svytotal(~ A + S + Ap + Sp, ds)
mean_aff <- svycontrast(tot, quote(Ap / A))
mean_self <- svycontrast(tot, quote(Sp / S))
dif <- svycontrast(tot, quote(Sp / S - Ap / A))
cat("\nsurvey::svycontrast, wtss, strata vstrat, PSU vpsu:\n")
print(rbind(affiliation = c(mean = coef(mean_aff), se = sqrt(vcov(mean_aff))),
            self_id = c(mean = coef(mean_self), se = sqrt(vcov(mean_self))),
            difference = c(mean = coef(dif), se = sqrt(vcov(dif)))))

# NORC's design note names WTSSALL or WTSSNR as the weight to use with vstrat and vpsu;
# the same calculation with WTSSALL, reported next to the authors' weight (wtss)
res_all <- run("wtssall")
print(contrast(res_all, "self-ID", "official"))
cat(sprintf("Category means with wtssall: affiliation %.3f, self-ID %.3f\n",
            res_all$results$mean_pid[res_all$results$official],
            res_all$results$mean_pid[!is.na(res_all$results$name)]))
# the interval the authors' method implies for the difference, treating the two groups
# as independent (they overlap: 611 self-ID, 658 affiliation, 423 in both; the overlap is not used here)
se_ind <- sqrt(a_aff["se"]^2 + a_self["se"]^2)
cat(sprintf("Authors' standard errors combined as independent: %.4f; package, design-based and allowing for overlap: %.4f\n",
            se_ind, ct$se))
cat("Overlap counts (valid pid):\n")
print(colSums(d[d$ok, c("both", "aff_only", "self_only", "neither")]))
