# FILE: validation/crossfield_cps.R
# Who counts as unemployed? U-3 to U-6, CPS Basic Monthly, October 2026.
# INPUT:  https://www2.census.gov/programs-surveys/cps/datasets/2026/basic/oct26pub.zip
#         (U.S. Census Bureau, public domain, no login, downloaded 2026-12-05),
#         unzipped to $CROSSFIELD_DATA/cps_oct26/x/oct26pub.dat
# OUTPUT: validation/crossfield_cps.csv
#
# Positions and codes: cps_dd_record_layout.txt in the same folder on census.gov.
# Weight PWCMPWGT (4 implied decimals), as the public-use documentation directs for
# labor force estimates.
# Definitions: https://www.bls.gov/cps/definitions.htm (U-3 to U-6).
#   unemployed             PEMLR 3, 4                                  (core, U-3)
#   discouraged            PEMLR 5-7 and PRDISC 1                      (U-4 adds)
#   other_marginal         PEMLR 5-7 and PRDISC 2 ("conditionally interested")
#                                                                      (U-5 adds)
#   part_time_economic     PEMLR 1, 2 and PRWKSTAT 3 or 6              (U-6 adds)
# Reference, fixed: employed and not part time for economic reasons. Only the four
# nested definitions are kept. Outcome: bachelor's degree or higher (PEEDUCA >= 43),
# not a labor force variable. Ages 25 to 61. Controls: age, age squared, sex.
#
# STANDARD ERRORS ARE APPROXIMATE. The basic monthly public file has no replicate
# weights and no design variables. Technical Paper 77 describes independent samples
# in each state and DC and sampled housing units, so state is used as the stratum and
# household (HRHHID, HRHHID2) as the cluster. The sample's primary sampling units
# and groups of neighboring housing units are not identified and are ignored, so the
# standard errors are likely too small. BLS's own are not computed this way.
source("validation/crossfield_common.R")

x <- readLines(data_file("cps_oct26", "x", "oct26pub.dat"))
col <- function(from, to) substr(x, from, to)
num <- function(from, to) as.integer(col(from, to))
d <- data.frame(hh = paste(col(1, 15), col(71, 75), num(93, 94)), state = num(93, 94),
                year = num(18, 21), month = num(16, 17), age = num(122, 123),
                sexcode = num(129, 130), PEEDUCA = num(137, 138), PRPERTYP = num(161, 162),
                PEMLR = num(180, 181), PRDISC = num(389, 390), PRWKSTAT = num(416, 417),
                w = as.numeric(col(846, 855)) / 1e4)
rm(x)
stopifnot(all(d$year == 2026), all(d$month == 10))
cat("Records in the file:", nrow(d), "\n")
d <- d[d$PRPERTYP %in% 2 & d$age >= 16, ]
cat("Civilian adults 16 and over:", nrow(d), "\n")
d$w[is.na(d$w) | d$w < 0] <- 0
stopifnot(all(d$PEMLR %in% 1:7))

d$unemployed <- d$PEMLR %in% 3:4
nilf <- d$PEMLR %in% 5:7
d$discouraged <- nilf & d$PRDISC %in% 1
d$other_marginal <- nilf & d$PRDISC %in% 2
d$part_time_economic <- d$PEMLR %in% 1:2 & d$PRWKSTAT %in% c(3, 6)
d$other_employed <- d$PEMLR %in% 1:2 & !d$part_time_economic

# published-rate check: ages 16 and over, not seasonally adjusted
total <- function(v) sum(d$w[v])
lf <- total(d$PEMLR %in% 1:4)
marg <- total(d$discouraged | d$other_marginal)
u3 <- total(d$unemployed) / lf
u4 <- (total(d$unemployed) + total(d$discouraged)) / (lf + total(d$discouraged))
u5 <- (total(d$unemployed) + marg) / (lf + marg)
u6 <- (total(d$unemployed) + marg + total(d$part_time_economic)) / (lf + marg)
cat(sprintf("Computed, 16+, October 2026: U-3 %.2f, U-4 %.2f, U-5 %.2f, U-6 %.2f percent\n",
            100 * u3, 100 * u4, 100 * u5, 100 * u6))
cat(sprintf("Levels (thousands): labor force %.0f, unemployed %.0f, discouraged %.0f, marginally attached %.0f, part time for economic reasons %.0f\n",
            lf / 1e3, total(d$unemployed) / 1e3, total(d$discouraged) / 1e3, marg / 1e3,
            total(d$part_time_economic) / 1e3))

keep <- rep(TRUE, nrow(d))
keep <- filter_step(keep, d$age >= 25 & d$age <= 61, "age outside 25 to 61")
keep <- filter_step(keep, d$w > 0, "composited weight zero")
keep <- filter_step(keep, d$PEEDUCA %in% 31:46, "education missing")
d$insample <- keep
d$bachelors <- as.integer(d$PEEDUCA >= 43)
d$sex <- factor(d$sexcode, 1:2, c("male", "female"))
stopifnot(!anyNA(d$sex))
groups <- c("discouraged", "other_marginal", "part_time_economic")
cat("Rows in each group, ages 25 to 61:\n")
print(colSums(d[keep, c("unemployed", groups, "other_employed")]))
controls <- ~ age + I(age^2) + sex

full <- boundary_check(d, outcome = "bachelors", groups = groups, official = character(0),
                       core = "unemployed", reference = "other_employed", fixed_reference = TRUE,
                       controls = controls, weights = "w", strata = "state", cluster = "hh",
                       subset = "insample", label = "unemployed", verbose = FALSE)
res <- keep_definitions(full, nested_definitions(groups))
design <- svydesign(ids = ~hh, strata = ~state, weights = ~w, data = d, nest = TRUE)
svy <- check_svyglm(res, design, d, controls, "bachelors", d$unemployed, d$other_employed, keep)
nested <- res$results[order(rowSums(res$results[groups])), c("gap", "se", "df")]
print(cbind(measure = c("U-3", "U-4", "U-5", "U-6"), nested), row.names = FALSE)
used <- sum(keep & (d$unemployed | d$discouraged | d$other_marginal | d$part_time_economic | d$other_employed))
save_row("cps", res, svy, "CPS Basic Monthly, October 2026, ages 25 to 61", used, scale = 100,
         average = FALSE)
