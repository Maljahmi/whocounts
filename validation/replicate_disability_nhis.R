# Replication A: Weeks, Dahlhamer, Madans and Maitland (2021), National Health
# Statistics Reports No. 161, doi 10.15620/cdc:107202. The same NHIS respondents
# classified by the ACS disability questions and by the Washington Group Short Set.
#
# Question: how many adults with a disability are employed under each definition?
#
# INPUT: NHIS 2011 and 2012 public-use files from
#   https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/NHIS/<year>/
#   (samadult, personsx, fmlydisb, funcdisb zips) and the matching SAS programs from
#   https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Program_Code/NHIS/<year>/,
#   each unzipped into data/nhis<year>_<file>/ and data/nhis<year>_code_<FILE>.sas/
#   under the folder named by the environment variable NHIS_DATA.
# OUTPUT: validation/replicate_disability_nhis.csv
#
# TARGETS, written down from the report before any file was opened
# (Table 3, unweighted; Table 4; Methods "Data source" and "Measures"):
#   N = 18,079 sample adults aged 18+, also the family respondent, asked both sets.
#   Percent employed among adults with disability: WG-SS 15.5 (n 272, SE 0.90),
#   ACS 22.4 (n 832, SE 0.74). Table 4 cells: both 1,557; ACS only 2,125;
#   WG only 195; neither 14,108 (total 17,985).
# DEFINITIONS, from the report:
#   ACS: "yes" to any of the five questions hearing, seeing, concentrating,
#     walking, dressing or bathing (errands is not one of the five); all "no" =
#     not disabled; any mix of no with don't know or refused = missing.
#   WG-SS: "a lot of difficulty" or "cannot do at all" on any of the five
#     (seeing, hearing, walking, remembering or concentrating, self-care);
#     "no" or "some" on all = not disabled; don't know or refused with none of
#     those = missing. The communication item is not among the five.
#   Employment: the report does not define it. Chosen here from the NHIS
#   variable DOINGLWP before any result was seen: working for pay or with a job
#   (codes 1 and 2) is employed; every other valid code is not employed.
# Not weighted, as in the report.

suppressPackageStartupMessages({ library(readr); library(survey) })
if (!requireNamespace("pkgload", quietly = TRUE)) stop("pkgload needed to run from the source tree")
pkgload::load_all(".", quiet = TRUE)

root <- Sys.getenv("NHIS_DATA")
if (!nzchar(root)) stop("Set NHIS_DATA to the folder that holds the downloaded NHIS files (see the header).")

# column positions are read from the SAS program that comes with each file
sas_positions <- function(sas, vars) {
  x <- iconv(paste(readLines(sas, warn = FALSE, encoding = "latin1"), collapse = "\n"), "latin1", "ASCII", sub = " ")
  x <- sub(".*\\* INPUT ALL VARIABLES;", "", x)
  x <- sub("\\* DEFINE VARIABLE LABELS.*", "", x)
  out <- lapply(vars, function(v) {
    m <- regmatches(x, regexec(paste0("\\b", v, "\\s+(\\$\\s+)?([0-9]+)\\s*-\\s*([0-9]+)"), x))[[1]]
    if (length(m) < 4) stop("no position for ", v, " in ", sas)
    c(as.integer(m[3]), as.integer(m[4]))
  })
  data.frame(var = vars, start = sapply(out, `[`, 1), end = sapply(out, `[`, 2))
}
read_nhis <- function(year, file, vars) {
  FILE <- toupper(file)
  pos <- sas_positions(file.path(root, sprintf("nhis%d_code_%s.sas", year, FILE), paste0(FILE, ".sas")), vars)
  dat <- file.path(root, sprintf("nhis%d_%s", year, file), paste0(FILE, ".dat"))
  d <- read_fwf(dat, fwf_positions(pos$start, pos$end, pos$var),
                col_types = cols(.default = col_character()), progress = FALSE)
  d <- as.data.frame(d, stringsAsFactors = FALSE)
  d$year <- year
  d
}
key <- c("SRVY_YR", "HHX", "FMX", "FPX")
num <- function(x) suppressWarnings(as.numeric(x))

one_year <- function(year) {
  sa <- read_nhis(year, "samadult", c(key, "AGE_P"))
  pe <- read_nhis(year, "personsx", c(key, "FMRPFLG", "DOINGLWP", "STRAT_P", "PSU_P"))
  fd <- read_nhis(year, "fmlydisb", c(key, "FDRN_FLG", "P2DFHEAR", "P2DFSEE", "P2DFCON", "P2DFWALK", "P2DFDRES"))
  # the 2012 file renames three items (FUNCDISB.sas, 2012: VIS_SS2, HEAR_SS2, MOB_SS2)
  wg_names <- if (year == 2011) c("VIS_SS", "HEAR_SS", "MOB_SS") else c("VIS_SS2", "HEAR_SS2", "MOB_SS2")
  af <- read_nhis(year, "funcdisb", c(key, wg_names, "COG_SS", "UB_SS", "WTFA_AFD"))
  names(af)[match(wg_names, names(af))] <- c("VIS_SS", "HEAR_SS", "MOB_SS")
  m <- merge(sa, pe[setdiff(names(pe), "year")], by = key)
  m <- merge(m, fd[setdiff(names(fd), c("year"))], by = key)
  m <- merge(m, af[setdiff(names(af), "year")], by = key)
  m$year <- year
  m
}
steps <- NULL
note <- function(label, n) { steps <<- rbind(steps, data.frame(step = label, n = n)); cat(sprintf("%-55s %6d\n", label, n)) }

raw <- lapply(2011:2012, function(y) {
  sa <- read_nhis(y, "samadult", c(key, "AGE_P"))
  cat(sprintf("%d: sample adults in the file %d\n", y, nrow(sa)))
  sa
})
d <- do.call(rbind, lapply(2011:2012, one_year))
note("Sample adults with person, family and both disability records", nrow(d))
d <- d[which(num(d$AGE_P) >= 18), ]
note("aged 18 and over", nrow(d))
d <- d[which(d$FMRPFLG == "B"), ]
note("also the family respondent (FMRPFLG = B)", nrow(d))
# respondents asked both sets of questions: the ACS items were asked of this person
# and the WG items were answered
acs_items <- c("P2DFHEAR", "P2DFSEE", "P2DFCON", "P2DFWALK", "P2DFDRES")
wg_items <- c("VIS_SS", "HEAR_SS", "MOB_SS", "COG_SS", "UB_SS")
for (v in c(acs_items, wg_items)) d[[v]] <- num(d[[v]])

# ACS: yes = 1, no = 2, 7/8/9 refused, not ascertained, don't know
acs_any_yes <- rowSums(sapply(acs_items, function(v) d[[v]] %in% 1)) > 0
acs_all_no <- rowSums(sapply(acs_items, function(v) d[[v]] %in% 2)) == length(acs_items)
d$acs <- ifelse(acs_any_yes, TRUE, ifelse(acs_all_no, FALSE, NA))
# WG: 1 no, 2 some, 3 a lot, 4 cannot, 7/8/9 refused, not ascertained, don't know
wg_any_lot <- rowSums(sapply(wg_items, function(v) d[[v]] %in% 3:4)) > 0
wg_all_ok <- rowSums(sapply(wg_items, function(v) d[[v]] %in% 1:2)) == length(wg_items)
d$wg <- ifelse(wg_any_lot, TRUE, ifelse(wg_all_ok, FALSE, NA))
cat(sprintf("ACS missing %d; WG missing %d (report: 5 and 61 cases lost)\n", sum(is.na(d$acs)), sum(is.na(d$wg))))
d$employed <- ifelse(num(d$DOINGLWP) %in% 1:2, 1, ifelse(num(d$DOINGLWP) %in% c(3:5), 0, NA))

both <- d[which(!is.na(d$acs) & !is.na(d$wg)), ]
note("with a valid ACS and WG classification", nrow(both))
cat("\nTable 4 cells (ACS rows, WG columns):\n")
print(table(ACS = both$acs, WG = both$wg))
cat("report: both 1,557; ACS only 2,125; WG only 195; neither 14,108; total 17,985\n")

# "Asked both": the report does not say how it counted; here a person counts as asked
# when not every item of a set is "not ascertained" (code 8), which the files use
# for a set that was not completed.
n8 <- function(items) rowSums(sapply(items, function(v) d[[v]] %in% 8))
asked <- n8(acs_items) < length(acs_items) & n8(wg_items) < length(wg_items)
cat(sprintf("\nAsked both sets: %d (report: 18,079); ACS missing %d (report 5); WG missing %d (report 61)\n",
            sum(asked), sum(asked & is.na(d$acs)), sum(asked & is.na(d$wg))))
both <- d[which(asked & !is.na(d$acs) & !is.na(d$wg)), ]
cat(sprintf("Valid on both: %d (report, Table 4 total: 17,985)\n", nrow(both)))
cat("\nTable 4 cells (ACS rows, WG columns), ours:\n")
print(table(ACS = both$acs, WG = both$wg))
cat("report: both 1,557; ACS only 2,125; WG only 195; neither 14,108; total 17,985\n")

# Descriptive only (the sample is not rebuilt exactly, see above): the Table 3 and
# Table 1 employment figures on our rebuilt sample
emp <- function(x) c(n = sum(!is.na(x$employed)), employed = sum(x$employed, na.rm = TRUE),
                     percent = round(100 * mean(x$employed, na.rm = TRUE), 1))
cat("\nEmployed among WG-SS disabled (report 272 of 1,751 = 15.5):\n"); print(emp(both[which(both$wg), ]))
cat("Employed among ACS disabled (report 832 of 3,709 = 22.4):\n"); print(emp(both[which(both$acs), ]))
cat("Employed in the whole sample (Table 1: 10,134 of 18,061 = 56.1):\n"); print(emp(both))

# ---- Same question on a close but not exact rebuild (18,044 against 17,985 people) ----
# Not matched to the report, see above. The sample is the rebuild as it stands;
# nothing was changed to get closer to the report's counts.
# Groups: counted by both definitions, ACS only, Washington Group only; the reference
# is people disabled under neither, the same people under every definition.
# Unweighted, as in the report, with the NHIS stratum and PSU (STRAT_P, PSU_P).
pkgload::load_all(".", quiet = TRUE)
both$acs_only <- both$acs & !both$wg
both$wg_only <- !both$acs & both$wg
both$both_def <- both$acs & both$wg
both$neither <- !both$acs & !both$wg
both$stratum <- num(both$STRAT_P)
both$psu <- num(both$PSU_P)
both$ok <- !is.na(both$employed)
cat(sprintf("\nWith a valid employment status: %d of %d\n", sum(both$ok), nrow(both)))

res <- boundary_check(both, outcome = "employed", groups = c("acs_only", "wg_only"), core = "both_def",
                      reference = "neither", official = "acs_only", fixed_reference = TRUE,
                      strata = "stratum", cluster = "psu", subset = "ok", describe = ~ employed,
                      named = list(WG = "wg_only", ACS = "acs_only"), label = "disability",
                      verbose = FALSE)
cat("\nEmployment gap against people disabled under neither definition (percentage points):\n")
tab <- definition_table(res)
print(tab)
dif <- contrast(res, "WG", "ACS")
cat("\nWG definition minus ACS definition (the reference is the same people in both):\n")
print(dif)
border_report(res, scale = 100, digits = 1, unit = "percentage points")

# ---- independent check with the survey package ----
both$acs_def <- both$acs; both$wg_def <- both$wg
des <- svydesign(ids = ~psu, strata = ~stratum, weights = ~1, data = both[which(both$ok), ], nest = TRUE)
one <- function(cat_col) {
  dd <- subset(des, get(cat_col) | neither)
  f <- svyglm(as.formula(paste("employed ~", cat_col)), design = dd)
  c(gap = unname(coef(f)[2]), se = unname(sqrt(vcov(f)[2, 2])))
}
sv <- rbind(ACS = one("acs_def"), WG = one("wg_def"))
des <- update(des, A = as.numeric(acs_def), W = as.numeric(wg_def))
des <- update(des, Ay = A * employed, Wy = W * employed)
tot <- svytotal(~ A + W + Ay + Wy, des)
dsv <- svycontrast(tot, quote(Wy / W - Ay / A))
cat("\nsurvey::svyglm and svycontrast, same strata and PSUs:\n")
print(rbind(sv, `WG minus ACS` = c(gap = coef(dsv), se = sqrt(vcov(dsv)))))

r <- res$results[which(res$results$official | !is.na(res$results$name)), ]
out <- data.frame(definition = ifelse(is.na(r$name), "ACS", r$name), gap = r$gap, se = r$se,
                  mean_employed = r$mean_employed, n_category = r$n_category)
out <- out[!duplicated(out$definition), ]
out <- rbind(out, data.frame(definition = "WG minus ACS", gap = dif$diff, se = dif$se, mean_employed = NA, n_category = NA))
write.csv(out, file.path("validation", "replicate_disability_nhis.csv"), row.names = FALSE)
