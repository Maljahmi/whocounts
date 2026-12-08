# FILE: validation/crossfield_nhanes.R
# Read by crossfield_diabetes.R and crossfield_obesity.R: merges the NHANES
# August 2021-August 2023 files.
#
# Source: National Center for Health Statistics (CDC), public domain, no login,
# downloaded 2026-12-04. For each F in DEMO_L, DIQ_L, GHB_L, BMX_L, BPXO_L:
#   https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2021/DataFiles/F.xpt
#   https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2021/DataFiles/F.htm   (codes)
# Expected at $CROSSFIELD_DATA/nhanes_F/F.xpt.
#
# Design, from the documentation: strata SDMVSTRA, PSU SDMVPSU (DEMO_L: 15 strata,
# 2 PSUs each); MEC exam weight WTMEC2YR; GHB_L: analyses that use blood analytes
# use the phlebotomy weight WTPH2YR. No fasting-subsample variable is used.
read_nhanes <- function(f) foreign::read.xport(data_file(paste0("nhanes_", f), paste0(f, ".xpt")))

d <- read_nhanes("DEMO_L")[c("SEQN", "RIDSTATR", "RIAGENDR", "RIDAGEYR", "RIDRETH3", "RIDEXPRG",
                             "WTMEC2YR", "SDMVSTRA", "SDMVPSU")]
add <- function(d, f, vars) {
  x <- read_nhanes(f)[c("SEQN", vars)]
  stopifnot(!anyDuplicated(x$SEQN), all(x$SEQN %in% d$SEQN))
  cbind(d, x[match(d$SEQN, x$SEQN), vars, drop = FALSE])
}
d <- add(d, "DIQ_L", c("DIQ010", "DIQ050", "DIQ070"))
d <- add(d, "GHB_L", c("WTPH2YR", "LBXGH"))
d <- add(d, "BMX_L", c("BMXBMI", "BMXWAIST"))
d <- add(d, "BPXO_L", c("BPXOSY1", "BPXOSY2", "BPXOSY3"))
# systolic blood pressure: the mean of the readings taken (up to three)
d$sbp <- rowMeans(d[c("BPXOSY1", "BPXOSY2", "BPXOSY3")], na.rm = TRUE)
d$sbp[is.nan(d$sbp)] <- NA
d$sex <- factor(d$RIAGENDR, 1:2, c("male", "female"))
d$age <- d$RIDAGEYR                                   # top-coded at 80
d$race <- factor(d$RIDRETH3, c(3, 1, 2, 4, 6, 7),
                 c("NH White", "Mexican American", "Other Hispanic", "NH Black", "NH Asian",
                   "Other or multiracial"))
stopifnot(!anyNA(d$sex), !anyNA(d$race), !anyNA(d$age))
cat("Participants in DEMO_L:", nrow(d), "\n")

# the sample must keep every PSU
psus <- function(keep) length(unique(paste(d$SDMVSTRA, d$SDMVPSU)[keep]))
check_psus <- function(keep) {
  cat(sprintf("PSUs: %d in the file, %d among the rows used; strata: %d and %d\n",
              psus(TRUE), psus(keep), length(unique(d$SDMVSTRA)), length(unique(d$SDMVSTRA[keep]))))
  stopifnot(psus(keep) == psus(TRUE))
}
nhanes_design <- function(w) svydesign(ids = ~SDMVPSU, strata = ~SDMVSTRA, nest = TRUE,
                                       weights = stats::reformulate(w), data = d)
