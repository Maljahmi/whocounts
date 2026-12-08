# FILE: validation/crossfield_acs.R
# Read by crossfield_aian.R and crossfield_hispanic.R: one state's ACS 2024 1-year
# person file, civilians aged 25 to 61 not in institutions.
#
# Source: U.S. Census Bureau, public domain, no login, downloaded 2026-12-04.
#   https://www2.census.gov/programs-surveys/acs/data/pums/2024/1-Year/csv_pok.zip  (Oklahoma)
#   https://www2.census.gov/programs-surveys/acs/data/pums/2024/1-Year/csv_pnm.zip  (New Mexico)
#   https://www2.census.gov/programs-surveys/acs/tech_docs/pums/data_dict/PUMS_Data_Dictionary_2024.txt
# Expected unzipped: $CROSSFIELD_DATA/acs_pok/x/psam_p40.csv and
# acs_pnm/x/psam_p35.csv.
#
# Codes (data dictionary): ESR 1, 2 employed, 3 unemployed, 6 not in labor force,
# 4, 5 armed forces; RELSHIPP 37 institutional group quarters; SEX 1 male, 2
# female; HISP 01 not Hispanic. Person weight PWGTP, replicates PWGTP1-80,
# successive-difference variance 4/80 centered at the full-sample estimate.
reps <- paste0("PWGTP", 1:80)

read_state <- function(folder, file, state, vars) {
  raw <- utils::read.csv(data_file(folder, "x", file))[c("STATE", "AGEP", "SEX", "ESR", "RELSHIPP",
                                                         vars, "PWGTP", reps)]
  stopifnot(all(raw$STATE == state))
  cat("Person records in the file:", nrow(raw), "\n")
  keep <- rep(TRUE, nrow(raw))
  keep <- filter_step(keep, raw$AGEP >= 25 & raw$AGEP <= 61, "age outside 25 to 61")
  keep <- filter_step(keep, !raw$ESR %in% c(4, 5), "armed forces, ESR 4 or 5")
  keep <- filter_step(keep, raw$RELSHIPP != 37, "institutional group quarters, RELSHIPP 37")
  d <- raw[keep, ]
  stopifnot(all(d$ESR %in% c(1, 2, 3, 6)), all(d$SEX %in% 1:2))
  d$employed <- as.integer(d$ESR %in% 1:2)
  d$age <- d$AGEP
  d$sex <- factor(d$SEX, 1:2, c("male", "female"))
  cat("Negative replicate weights among the rows used:", sum(d[reps] < 0), "\n")
  d
}

acs_controls <- ~ age + I(age^2) + sex

acs_design <- function(d) svrepdesign(data = d, weights = ~PWGTP, repweights = d[reps],
                                      type = "successive-difference", mse = TRUE,
                                      combined.weights = TRUE)
