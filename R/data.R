#' A small simulated survey for the examples
#'
#' Simulated data, not real people; the numbers mean nothing. People aged 25
#' to 64 in 1,200 households, 30 strata, and three survey years. An imaginary
#' "Coastal" category has a core (origin Coast) and five contested origins
#' (Delta, Hills, Islands, Plains, Steppe).
#'
#' @format A data frame with one row per person:
#' \describe{
#'   \item{year}{Survey year: 2019, 2021, or 2023.}
#'   \item{stratum}{Sampling stratum.}
#'   \item{household}{Household, the cluster.}
#'   \item{weight}{Survey weight.}
#'   \item{age}{Age in years.}
#'   \item{female}{Logical.}
#'   \item{educ}{Education, a factor with four levels.}
#'   \item{origin1, origin2}{First and second origin, `NA` if none.}
#'   \item{white}{Logical: reports White race. The examples use it as the
#'     reference group.}
#'   \item{logwage}{Log wage; `NA` for people without wages.}
#' }
#' @source Simulated by `data-raw/toy_survey.R` in the package's source
#'   repository.
"toy_survey"

#' Disability and employment in Maine, from the 2024 American Community Survey
#'
#' Civilians aged 25 to 61 in Maine who were not in institutions, from the
#' American Community Survey (ACS) 2024 1-year Public Use Microdata Sample
#' (PUMS). Real survey records, public domain. It is one state and one year,
#' included for illustration; use the full PUMS for research.
#'
#' Of 14,824 person records in the Maine file, 8,717 were outside ages 25 to
#' 61, 14 were in the armed forces (`ESR` 4 or 5), and 114 were in
#' institutional group quarters (`RELSHIPP` 37), leaving 5,979. The
#' dictionary's not-applicable codes for these variables apply only to
#' younger ages, and none occurs here. Answers that the Census Bureau imputed
#' are included.
#'
#' @format A data frame with 5,979 rows and 91 columns:
#' \describe{
#'   \item{hearing, vision, cognitive, ambulatory, selfcare, independent}{The
#'     six ACS disability questions (PUMS `DEAR`, `DEYE`, `DREM`, `DPHY`,
#'     `DDRS`, `DOUT`): `TRUE` for "yes". The Census Bureau counts a person as
#'     having a disability when any is `TRUE`.}
#'   \item{employed}{1 if employed (`ESR` 1 or 2), 0 if unemployed or not in
#'     the labor force (`ESR` 3 or 6).}
#'   \item{age}{Age in years (`AGEP`).}
#'   \item{sex}{`male` or `female` (`SEX`).}
#'   \item{educ}{Education in four levels (`SCHL`): codes 1 to 15, 16 to 17,
#'     18 to 20, and 21 to 24.}
#'   \item{PWGTP}{Person weight.}
#'   \item{PWGTP1, PWGTP2, PWGTP3, PWGTP4, PWGTP5, PWGTP6,
#'     PWGTP7, PWGTP8, PWGTP9, PWGTP10, PWGTP11, PWGTP12,
#'     PWGTP13, PWGTP14, PWGTP15, PWGTP16, PWGTP17, PWGTP18,
#'     PWGTP19, PWGTP20, PWGTP21, PWGTP22, PWGTP23, PWGTP24,
#'     PWGTP25, PWGTP26, PWGTP27, PWGTP28, PWGTP29, PWGTP30,
#'     PWGTP31, PWGTP32, PWGTP33, PWGTP34, PWGTP35, PWGTP36,
#'     PWGTP37, PWGTP38, PWGTP39, PWGTP40, PWGTP41, PWGTP42,
#'     PWGTP43, PWGTP44, PWGTP45, PWGTP46, PWGTP47, PWGTP48,
#'     PWGTP49, PWGTP50, PWGTP51, PWGTP52, PWGTP53, PWGTP54,
#'     PWGTP55, PWGTP56, PWGTP57, PWGTP58, PWGTP59, PWGTP60,
#'     PWGTP61, PWGTP62, PWGTP63, PWGTP64, PWGTP65, PWGTP66,
#'     PWGTP67, PWGTP68, PWGTP69, PWGTP70, PWGTP71, PWGTP72,
#'     PWGTP73, PWGTP74, PWGTP75, PWGTP76, PWGTP77, PWGTP78,
#'     PWGTP79, PWGTP80}{The 80 replicate weights, of the
#'     successive-difference kind (`rep_type = "sdr"`).}
#' }
#' @source U.S. Census Bureau, American Community Survey 2024 1-year Public
#'   Use Microdata Sample, Maine person file,
#'   <https://www2.census.gov/programs-surveys/acs/data/pums/2024/1-Year/csv_pme.zip>,
#'   downloaded 2026-12-04. Built by `data-raw/acs_disability.R` in the
#'   package's source repository.
#' @references U.S. Census Bureau (2025). American Community Survey 2024
#'   1-year Public Use Microdata Sample.
"acs_disability"
