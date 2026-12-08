# FILE: validation/crossfield_aian.R
# Who is American Indian or Alaska Native? Employment, ages 25 to 61, Oklahoma.
# INPUT:  ACS 2024 1-year PUMS, Oklahoma (see crossfield_acs.R)
# OUTPUT: validation/crossfield_aian.csv
#
# Core: AIAN alone (RAC1P 3, 4 or 5), not Hispanic (HISP 01).
# Groups: AIAN alone and Hispanic; AIAN and White only (RACAIAN, RACWHT,
# RACNUM 2); AIAN and Black only (RACAIAN, RACBLK, RACNUM 2); AIAN in any other
# combination. The combinations include Hispanic and non-Hispanic people.
# Official: AIAN alone, Hispanic or not. Reference: White alone, not Hispanic,
# fixed. Controls: age, age squared, sex.
source("validation/crossfield_common.R")
source("validation/crossfield_acs.R")

d <- read_state("acs_pok", "psam_p40.csv", 40, c("HISP", "RAC1P", "RACAIAN", "RACWHT", "RACBLK", "RACNUM"))
aian <- d$RACAIAN == 1
alone <- d$RAC1P %in% 3:5
hisp <- d$HISP != 1
stopifnot(all(aian[alone]), all(d$RAC1P[aian & !alone] == 9))
d$core <- alone & !hisp
d$alone_hispanic <- alone & hisp
d$and_white <- aian & !alone & d$RACNUM == 2 & d$RACWHT == 1
d$and_black <- aian & !alone & d$RACNUM == 2 & d$RACBLK == 1
d$other_combination <- aian & !alone & !d$and_white & !d$and_black
d$nh_white <- d$RAC1P == 1 & !hisp
groups <- c("alone_hispanic", "and_white", "and_black", "other_combination")
stopifnot(all(rowSums(d[c("core", groups)]) == aian))
cat("Rows in each group:\n")
print(c(colSums(d[c("core", groups)]), nh_white = sum(d$nh_white)))

res <- boundary_check(d, outcome = "employed", groups = groups, official = "alone_hispanic",
                      core = "core", reference = "nh_white", fixed_reference = TRUE,
                      controls = acs_controls, weights = "PWGTP", repweights = reps,
                      rep_type = "sdr", label = "AIAN", verbose = FALSE)
svy <- check_svyglm(res, acs_design(d), d, acs_controls, "employed",
                    category = d$core | d$alone_hispanic, reference = d$nh_white)
summary(res, scale = 100)
used <- sum(aian | d$nh_white)
save_row("aian", res, svy, "ACS 2024 1-year PUMS, Oklahoma, ages 25 to 61", used, scale = 100)
