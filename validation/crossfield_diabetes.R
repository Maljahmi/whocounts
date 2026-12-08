# FILE: validation/crossfield_diabetes.R
# Which markers count as diabetes? Waist circumference, adults 20 and over.
# Outcome: BMXWAIST (cm), chosen before running it: measured in the exam, part of no
# marker's definition, and a measure of central body fat, on which people with and
# without diabetes plausibly differ. (An earlier version used systolic blood pressure.)
# INPUT:  NHANES August 2021-August 2023 (see crossfield_nhanes.R)
# OUTPUT: validation/crossfield_diabetes.csv
#
# Markers (overlapping, no core):
#   told       DIQ010 = 1, ever told by a doctor you have diabetes
#   a1c65      LBXGH >= 6.5
#   medicine   DIQ050 = 1 (insulin) or DIQ070 = 1 (diabetic pills)
#   borderline DIQ010 = 3, "borderline"
#   a1c57      LBXGH 5.7 to 6.4
# Official: told or a1c65. Reference: none of the five, fixed. Controls: age, age
# squared, sex, race and Hispanic origin (RIDRETH3).
# Weight: WTPH2YR, as GHB_L.htm directs for blood analytes. The same run with the
# exam weight WTMEC2YR is printed for comparison.
source("validation/crossfield_common.R")
source("validation/crossfield_nhanes.R")

keep <- rep(TRUE, nrow(d))
keep <- filter_step(keep, d$RIDSTATR == 2, "not examined")
keep <- filter_step(keep, d$age >= 20, "under 20")
keep <- filter_step(keep, !d$RIDEXPRG %in% 1, "pregnant at the exam")
keep <- filter_step(keep, d$DIQ010 %in% 1:3, "DIQ010 refused, don't know or missing")
keep <- filter_step(keep, !is.na(d$LBXGH), "no HbA1c")
keep <- filter_step(keep, d$WTPH2YR > 0, "phlebotomy weight zero")
keep <- filter_step(keep, !is.na(d$BMXWAIST), "no waist circumference")
check_psus(keep)

yes <- function(x) !is.na(x) & x
d$told <- yes(d$DIQ010 == 1)
d$a1c65 <- yes(d$LBXGH >= 6.5 - 1e-8)
d$medicine <- yes(d$DIQ050 == 1) | yes(d$DIQ070 == 1)
d$borderline <- yes(d$DIQ010 == 3)
d$a1c57 <- yes(d$LBXGH >= 5.7 - 1e-8 & d$LBXGH < 6.5 - 1e-8)
d$insample <- keep
d$WTPH2YR[is.na(d$WTPH2YR)] <- 0
groups <- c("told", "a1c65", "medicine", "borderline", "a1c57")
cat("Rows with each marker:\n")
print(colSums(d[keep, groups]))
controls <- ~ age + I(age^2) + sex + race

run <- function(w) boundary_check(d, outcome = "BMXWAIST", groups = groups, official = c("told", "a1c65"),
                                  fixed_reference = TRUE, controls = controls, weights = w,
                                  strata = "SDMVSTRA", cluster = "SDMVPSU", subset = "insample",
                                  label = "diabetes", verbose = FALSE)
res <- run("WTPH2YR")
category <- d$told | d$a1c65
reference <- rowSums(d[groups]) == 0
svy <- check_svyglm(res, nhanes_design("WTPH2YR"), d, controls, "BMXWAIST", category, reference, keep)
summary(res)
save_row("diabetes", res, svy, "NHANES August 2021-August 2023, adults 20 and over", sum(keep))

cat("\nWith the exam weight WTMEC2YR instead:\n")
alt <- run("WTMEC2YR")
a <- alt$results[alt$results$official, ]
cat(sprintf("official %.3f (SE %.3f); range %.3f to %.3f; border p %.4g; fragility %.4g\n",
            a$gap, a$se, min(alt$results$gap, na.rm = TRUE), max(alt$results$gap, na.rm = TRUE),
            alt$joint$border$p, border_fragility(alt)$moved))
