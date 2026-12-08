# FILE: validation/crossfield_poverty.R
# Where is the poverty line? A threshold border: employment, ages 25 to 61, Oklahoma.
# INPUT:  ACS 2024 1-year PUMS, Oklahoma (see crossfield_acs.R)
# OUTPUT: validation/crossfield_poverty.csv
#
# POVPIP, the income-to-poverty ratio in percent, 501 for 501 or more; blank (not
# applicable) rows are dropped. Core: under 50. Bands 50-100, 100-125, 125-150,
# 150-200, each including its lower end. Official cutoff 100. Only the five nested
# definitions are kept. Reference: 200 and over, fixed. Controls: age, age
# squared, sex. Oklahoma rather than New Mexico: the larger file.
source("validation/crossfield_common.R")
source("validation/crossfield_acs.R")

d <- read_state("acs_pok", "psam_p40.csv", 40, "POVPIP")
cat(sprintf("  dropped %6d (POVPIP blank); %d left\n", sum(is.na(d$POVPIP)), sum(!is.na(d$POVPIP))))
d <- d[!is.na(d$POVPIP), ]
bands <- cut_groups(d$POVPIP, c(0, 50, 100, 125, 150, 200),
                    labels = c("under50", "p50_100", "p100_125", "p125_150", "p150_200"))
d <- cbind(d, bands)
d$over200 <- d$POVPIP >= 200
groups <- c("p50_100", "p100_125", "p125_150", "p150_200")
cat("Rows in each band:\n")
print(c(colSums(d[c("under50", groups)]), over200 = sum(d$over200)))

full <- boundary_check(d, outcome = "employed", groups = groups, official = "p50_100",
                       core = "under50", reference = "over200", fixed_reference = TRUE,
                       controls = acs_controls, weights = "PWGTP", repweights = reps,
                       rep_type = "sdr", label = "poverty", verbose = FALSE)
res <- keep_definitions(full, nested_definitions(groups))
category <- d$under50 | d$p50_100
svy <- check_svyglm(res, acs_design(d), d, acs_controls, "employed", category, d$over200)
nested <- res$results[order(rowSums(res$results[groups])), c("gap", "se", "df")]
print(cbind(cutoff = c("50", "100 (official)", "125", "150", "200"), nested), row.names = FALSE)
save_row("poverty", res, svy, "ACS 2024 1-year PUMS, Oklahoma, ages 25 to 61", nrow(d), scale = 100,
         average = FALSE)
