# FILE: validation/crossfield_hispanic.R
# Which origins count as Hispanic? Employment, ages 25 to 61, New Mexico.
# INPUT:  ACS 2024 1-year PUMS, New Mexico (see crossfield_acs.R). New Mexico, not
#         Oklahoma: Oklahoma has 38 "Spaniard" and 76 "all other" records at 25-61.
# OUTPUT: validation/crossfield_hispanic.csv
#
# Detailed origin HISP. Core: Mexican (02), the largest. Groups: Spaniard (23);
# all other Spanish/Hispanic/Latino (24); Puerto Rican (03); Cuban (04); Central
# American (06-12); Dominican or South American (05, 13-22). Every Hispanic code
# is in the core or a group, so the official definition (all on) is HISP != 01.
# Reference: White alone (RAC1P 1), not Hispanic, fixed. Controls: age, age
# squared, sex.
source("validation/crossfield_common.R")
source("validation/crossfield_acs.R")

d <- read_state("acs_pnm", "psam_p35.csv", 35, c("HISP", "RAC1P"))
stopifnot(all(d$HISP %in% 1:24))
codes <- list(spaniard = 23, all_other = 24, puerto_rican = 3, cuban = 4,
              central_american = 6:12, dominican_or_south_american = c(5, 13:22))
for (g in names(codes)) d[[g]] <- d$HISP %in% codes[[g]]
d$core <- d$HISP == 2
d$nh_white <- d$RAC1P == 1 & d$HISP == 1
groups <- names(codes)
stopifnot(all(rowSums(d[c("core", groups)]) == (d$HISP != 1)))
cat("Rows in each group:\n")
print(c(colSums(d[c("core", groups)]), nh_white = sum(d$nh_white)))

res <- boundary_check(d, outcome = "employed", groups = groups, official = groups,
                      core = "core", reference = "nh_white", fixed_reference = TRUE,
                      controls = acs_controls, weights = "PWGTP", repweights = reps,
                      rep_type = "sdr", label = "Hispanic", verbose = FALSE)
svy <- check_svyglm(res, acs_design(d), d, acs_controls, "employed",
                    category = d$HISP != 1, reference = d$nh_white)
summary(res, scale = 100)
group_gaps(res)
used <- sum(d$HISP != 1 | d$nh_white)
save_row("hispanic", res, svy, "ACS 2024 1-year PUMS, New Mexico, ages 25 to 61", used, scale = 100)
