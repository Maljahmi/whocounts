# FILE: data-raw/toy_survey.R
# OUTPUT: data/toy_survey.rda
#
# The simulated survey used in the examples. The numbers mean nothing. Run from
# the package root.

set.seed(20261005)
origins <- c("Coast", "Delta", "Hills", "Islands", "Plains", "Steppe")

# 30 strata over three survey years, 40 households in each
strata <- data.frame(stratum = 1:30, year = rep(c(2019L, 2021L, 2023L), each = 10),
                     base_weight = round(runif(30, 40, 160)))
hh <- data.frame(household = 1:1200, stratum = rep(strata$stratum, each = 40))
hh$size <- sample(1:3, nrow(hh), replace = TRUE, prob = c(0.5, 0.35, 0.15))
hh$origin <- sample(c(NA, origins), nrow(hh), replace = TRUE,
                    prob = c(0.62, 0.10, 0.07, 0.06, 0.05, 0.05, 0.05))
hh$effect <- rnorm(nrow(hh), 0, 0.15)

d <- hh[rep(seq_len(nrow(hh)), hh$size), ]
n <- nrow(d)
d$year <- strata$year[d$stratum]
d$weight <- round(strata$base_weight[d$stratum] * runif(n, 0.7, 1.3), 1)
d$age <- sample(25:64, n, replace = TRUE)
d$female <- runif(n) < 0.5
d$educ <- factor(sample(c("less than HS", "HS", "some college", "BA+"), n, replace = TRUE,
                        prob = c(0.1, 0.3, 0.3, 0.3)),
                 levels = c("less than HS", "HS", "some college", "BA+"))

# origins are shared within a household; some people also have a second origin
d$origin1 <- d$origin
d$origin2 <- ifelse(runif(n) < 0.12, sample(origins, n, replace = TRUE), NA)
d$origin2[!is.na(d$origin2) & !is.na(d$origin1) & d$origin2 == d$origin1] <- NA

# the reference group: White race, more common in some origins than others
white_share <- c(Coast = 0.7, Delta = 0.6, Hills = 0.85, Islands = 0.3, Plains = 0.75, Steppe = 0.5)
first <- ifelse(is.na(d$origin1), d$origin2, d$origin1)
d$white <- runif(n) < ifelse(is.na(first), 0.8, white_share[first])

effect <- c(Coast = -0.03, Delta = -0.12, Hills = 0.06, Islands = -0.25, Plains = 0.04, Steppe = -0.10)
e1 <- ifelse(is.na(d$origin1), 0, effect[d$origin1])
e2 <- ifelse(is.na(d$origin2), 0, effect[d$origin2])
d$logwage <- 9.6 + 0.045 * d$age - 0.00045 * d$age^2 + c(0, 0.25, 0.4, 0.7)[as.integer(d$educ)] -
  0.15 * d$female + c(0, 0.04, 0.09)[match(d$year, c(2019L, 2021L, 2023L))] + e1 + 0.5 * e2 +
  d$effect + rnorm(n, 0, 0.45)
d$logwage[runif(n) < 0.15] <- NA                     # no wages

toy_survey <- d[, c("year", "stratum", "household", "weight", "age", "female", "educ",
                    "origin1", "origin2", "white", "logwage")]
rownames(toy_survey) <- NULL
save(toy_survey, file = "data/toy_survey.rda", compress = "xz")
