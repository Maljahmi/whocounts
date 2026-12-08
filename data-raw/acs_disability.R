# Builds data/acs_disability.rda from the ACS 2024 1-year PUMS person file for
# Maine, and checks the build.
#
# Source (downloaded 2026-12-04, U.S. Census Bureau, public domain):
#   https://www2.census.gov/programs-surveys/acs/data/pums/2024/1-Year/csv_pme.zip
#   https://www2.census.gov/programs-surveys/acs/tech_docs/pums/data_dict/PUMS_Data_Dictionary_2024.txt
#   https://www2.census.gov/programs-surveys/acs/tech_docs/pums/estimates/pums_estimates_24.csv
#
# Run from the package folder, with PUMS_DIR the folder that holds csv_pme.zip
# unzipped into a subfolder x/ and pums_estimates_24.csv:
#   PUMS_DIR=... Rscript data-raw/acs_disability.R

dir <- Sys.getenv("PUMS_DIR")
if (!nzchar(dir)) stop("Set PUMS_DIR to the folder with the PUMS files.")

reps <- paste0("PWGTP", 1:80)
dis <- c(hearing = "DEAR", vision = "DEYE", cognitive = "DREM", ambulatory = "DPHY",
         selfcare = "DDRS", independent = "DOUT")
need <- c("STATE", "AGEP", "SEX", "SCHL", "ESR", "RELSHIPP", "DIS", dis, "PWGTP", reps)
raw <- utils::read.csv(file.path(dir, "x", "psam_p23.csv"))[need]
stopifnot(all(raw$STATE == 23))
cat("Person records in the file:", nrow(raw), "\n")

## ---- universe: civilians aged 25 to 61, not in institutions ----------------------
step <- function(d, keep, what) {
  cat(sprintf("  dropped %5d (%s); %d left\n", sum(!keep), what, sum(keep)))
  d[keep, ]
}
d <- step(raw, raw$AGEP >= 25 & raw$AGEP <= 61, "age outside 25 to 61")
# ESR is blank (not applicable) only under age 16, so it should not be here
stopifnot(!anyNA(d$ESR))
d <- step(d, !d$ESR %in% c(4, 5), "armed forces, ESR 4 or 5")
d <- step(d, d$RELSHIPP != 37, "institutional group quarters, RELSHIPP 37")

# The dictionary's blank codes are age limits (DREM, DPHY, DDRS under 5; DOUT
# under 15; SCHL under 3), so nothing in this universe should be blank.
for (v in c(dis, "SCHL", "SEX", "DIS")) stopifnot(!anyNA(d[[v]]), is.numeric(d[[v]]))
for (v in dis) stopifnot(all(d[[v]] %in% 1:2))
stopifnot(all(d$SEX %in% 1:2), all(d$SCHL %in% 1:24))

acs_disability <- data.frame(lapply(dis, function(v) d[[v]] == 1))
acs_disability$employed <- as.integer(d$ESR %in% c(1, 2))      # 3 unemployed and 6 not in labor force are 0
acs_disability$age <- as.integer(d$AGEP)
acs_disability$sex <- factor(d$SEX, 1:2, c("male", "female"))
acs_disability$educ <- cut(d$SCHL, c(0, 15, 17, 20, 24),
                           c("less than high school", "high school or GED",
                             "some college or associate", "bachelor's or higher"))
acs_disability <- cbind(acs_disability, d[c("PWGTP", reps)])
rownames(acs_disability) <- NULL

# the six questions reproduce the Census Bureau's own disability recode (DIS 1 = with)
any_dis <- rowSums(acs_disability[names(dis)]) > 0
stopifnot(identical(unname(any_dis), d$DIS == 1))

## ---- checks -----------------------------------------------------------------------
library(survey)
as_design <- function(x) svrepdesign(data = x, weights = ~PWGTP, repweights = x[reps],
                                     type = "successive-difference", mse = TRUE,
                                     combined.weights = TRUE)     # survey sets scale 4/80

# 1. The replicate formula against the Census Bureau's published user-verification
#    estimates, computed on the whole person file
pub <- utils::read.csv(file.path(dir, "pums_estimates_24.csv"))
pub <- pub[pub$STATE == 23, ]
all_des <- as_design(raw)
cat("\nPublished PUMS estimates against this file (estimate and standard error):\n")
rows <- list("Total males (SEX=1)" = quote(SEX == 1), "Total females (SEX=2)" = quote(SEX == 2),
             "Age 25-34" = quote(AGEP >= 25 & AGEP <= 34), "Age 35-44" = quote(AGEP >= 35 & AGEP <= 44),
             "Age 45-54" = quote(AGEP >= 45 & AGEP <= 54), "Age 55-59" = quote(AGEP >= 55 & AGEP <= 59))
for (nm in names(rows)) {
  tot <- svytotal(~ as.numeric(x), update(all_des, x = eval(rows[[nm]], all_des$variables)))
  p <- pub[pub$CHARACTERISTIC == nm, ]
  cat(sprintf("  %-22s published %7.0f (%5.0f)   computed %7.0f (%5.0f)\n", nm,
              as.numeric(p$PUMS_EST_24), as.numeric(p$PUMS_SE_24), coef(tot), SE(tot)))
  stopifnot(abs(coef(tot) - as.numeric(p$PUMS_EST_24)) < 0.5, abs(SE(tot) - as.numeric(p$PUMS_SE_24)) < 1)
}

# 2. The universe count and the share with any disability: survey on the whole file
#    (as a subpopulation) against sums on the built data
sub <- subset(all_des, AGEP >= 25 & AGEP <= 61 & !ESR %in% c(4, 5) & RELSHIPP != 37)
count <- svytotal(~ as.numeric(DIS %in% 1:2), sub)
share <- svymean(~ as.numeric(DIS == 1), sub)
built <- function(w) c(sum(w), sum(w[any_dis]) / sum(w))
b <- built(acs_disability$PWGTP)
R <- vapply(reps, function(r) built(acs_disability[[r]]), numeric(2))
b_se <- sqrt(4 / 80 * rowSums((R - b)^2))
cat(sprintf("\nUniverse (weighted): survey %.0f (SE %.0f), built data %.0f (SE %.0f)\n",
            coef(count), SE(count), b[1], b_se[1]))
cat(sprintf("Share with any disability: survey %.5f (SE %.5f), built data %.5f (SE %.5f)\n",
            coef(share), SE(share), b[2], b_se[2]))
stopifnot(abs(coef(count) - b[1]) < 1e-6, abs(SE(count) - b_se[1]) < 1e-6,
          abs(coef(share) - b[2]) < 1e-12, abs(SE(share) - b_se[2]) < 1e-12)

cat("\nRows:", nrow(acs_disability), " weighted:", sum(acs_disability$PWGTP), "\n")
cat("Rows with each difficulty:\n")
print(colSums(acs_disability[names(dis)]))
cat("Smallest replicate weight:", min(acs_disability[reps]), "\n")
save(acs_disability, file = "data/acs_disability.rda", compress = "xz", version = 2)
cat("File size (bytes):", file.size("data/acs_disability.rda"), "\n")
