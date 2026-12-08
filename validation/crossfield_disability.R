# FILE: validation/crossfield_disability.R
# INPUT:  the package's own acs_disability (ACS 2024 1-year PUMS, Maine; source,
#         filters and codes in data-raw/acs_disability.R). Nothing is downloaded.
# OUTPUT: validation/crossfield_disability.csv
source("validation/crossfield_common.R")

d <- acs_disability
six <- c("hearing", "vision", "cognitive", "ambulatory", "selfcare", "independent")
reps <- paste0("PWGTP", 1:80)
controls <- ~ age + I(age^2) + sex + educ

# as in vignette("disability")
res <- boundary_check(d, outcome = "employed", groups = six, official = six,
                      fixed_reference = TRUE, controls = controls,
                      weights = "PWGTP", repweights = reps, rep_type = "sdr",
                      label = "disability", verbose = FALSE)

any_dis <- rowSums(d[six]) > 0
des <- svrepdesign(data = d, weights = ~PWGTP, repweights = d[reps],
                   type = "successive-difference", mse = TRUE, combined.weights = TRUE)
svy <- check_svyglm(res, des, d, controls, "employed", category = any_dis, reference = !any_dis)
save_row("disability", res, svy, "ACS 2024 1-year PUMS, Maine, ages 25 to 61", nrow(d), scale = 100)
