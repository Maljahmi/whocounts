# FILE: validation/crossfield_obesity.R
# Where does obesity start? A threshold border: systolic blood pressure, adults 20
# and over.
# INPUT:  NHANES August 2021-August 2023 (see crossfield_nhanes.R)
# OUTPUT: validation/crossfield_obesity.csv
#
# BMI (BMXBMI) bands: core 40 and over; groups 35-40, 30-35, 27.5-30, 25-27.5.
# Official cutoff 30. Only the five nested definitions are kept. Reference: BMI
# under 25 (underweight included), fixed. Controls: age, age squared, sex, race
# and Hispanic origin. Weight: WTMEC2YR (no variable here comes from blood).
source("validation/crossfield_common.R")
source("validation/crossfield_nhanes.R")

keep <- rep(TRUE, nrow(d))
keep <- filter_step(keep, d$RIDSTATR == 2, "not examined")
keep <- filter_step(keep, d$age >= 20, "under 20")
keep <- filter_step(keep, !d$RIDEXPRG %in% 1, "pregnant at the exam")
keep <- filter_step(keep, !is.na(d$BMXBMI), "no BMI")
keep <- filter_step(keep, !is.na(d$sbp), "no blood pressure reading")
check_psus(keep)

bands <- cut_groups(d$BMXBMI, c(Inf, 40, 35, 30, 27.5, 25),
                    labels = c("bmi40", "bmi35", "bmi30", "bmi27.5", "bmi25"))
bands[is.na(bands)] <- FALSE
d <- cbind(d, bands)
d$under25 <- !is.na(d$BMXBMI) & d$BMXBMI < 25
d$insample <- keep
groups <- c("bmi35", "bmi30", "bmi27.5", "bmi25")
cat("Rows in each band:\n")
print(c(colSums(d[keep, c("bmi40", groups)]), under25 = sum(d$under25[keep])))
controls <- ~ age + I(age^2) + sex + race

full <- boundary_check(d, outcome = "sbp", groups = groups, official = c("bmi35", "bmi30"),
                       core = "bmi40", reference = "under25", fixed_reference = TRUE,
                       controls = controls, weights = "WTMEC2YR", strata = "SDMVSTRA",
                       cluster = "SDMVPSU", subset = "insample", label = "obesity", verbose = FALSE)
res <- keep_definitions(full, nested_definitions(groups))
category <- d$bmi40 | d$bmi35 | d$bmi30
svy <- check_svyglm(res, nhanes_design("WTMEC2YR"), d, controls, "sbp", category, d$under25, keep)
summary(res)
cutoffs <- c("40", "35", "30 (official)", "27.5", "25")
nested <- res$results[order(rowSums(res$results[groups])), c("gap", "se", "df")]
print(cbind(cutoff = cutoffs, nested), row.names = FALSE)
save_row("obesity", res, svy, "NHANES August 2021-August 2023, adults 20 and over", sum(keep),
         average = FALSE)
