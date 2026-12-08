# FILE: validation/crossfield_table.R
# INPUT:  validation/crossfield_{disability,diabetes,obesity,poverty,cps,aian,hispanic}.csv
# OUTPUT: validation/cross_field.md
# Run from the package root, after the seven row scripts. The sentences under the
# table are written by hand: reread them if any number changes.
names_ <- c("disability", "diabetes", "obesity", "poverty", "cps", "aian", "hispanic")
x <- do.call(rbind, lapply(names_, function(n) utils::read.csv(sprintf("validation/crossfield_%s.csv", n))))
rownames(x) <- x$border

label <- c(disability = "Disability: which of six difficulties count",
           diabetes = "Diabetes: which markers count",
           obesity = "Obesity: where the BMI cutoff is",
           poverty = "Poverty: where the line is",
           cps = "Unemployment: U-3 to U-6 (standard errors approximate)",
           aian = "American Indian and Alaska Native: which combinations count",
           hispanic = "Hispanic: which origins count")
data_ <- c(disability = "ACS 2024, Maine, 25-61",
           diabetes = "NHANES 8/2021-8/2023, 20+",
           obesity = "NHANES 8/2021-8/2023, 20+",
           poverty = "ACS 2024, Oklahoma, 25-61",
           cps = "CPS October 2026, U.S., 25-61",
           aian = "ACS 2024, Oklahoma, 25-61",
           hispanic = "ACS 2024, New Mexico, 25-61")
outcome <- c(disability = "employed (points)", diabetes = "waist circumference (cm)",
             obesity = "systolic BP (mmHg)", poverty = "employed (points)",
             cps = "bachelor's degree or higher (points)", aian = "employed (points)", hispanic = "employed (points)")

# ACS and CPS rows are in percentage points, NHANES rows in cm or mmHg
f <- function(v, n) formatC(v, format = "f", digits = if (x[n, "unit_scale"] == 100) 1 else 2)
interval <- function(n, est, lo, hi) sprintf("%s [%s, %s]", f(x[n, est], n), f(x[n, lo], n), f(x[n, hi], n))
row <- function(n) {
  r <- x[n, ]
  fragility <- if (is.finite(r$fragility_moved))
    sprintf("%.1f%%: %s", 100 * r$fragility_moved, r$fragility_change)
  else sprintf("robust up to %.0f%%", 100 * r$fragility_max_moved)
  defs <- if (r$definitions == r$definitions_all) r$definitions
  else sprintf("%d of %d", r$definitions, r$definitions_all)
  cells <- c(label[[n]], data_[[n]], outcome[[n]], format(r$rows, big.mark = ","), defs,
             sprintf("%s (%s)", f(r$official_gap, n), f(r$official_se, n)),
             interval(n, "low_estimate", "low_low", "low_high"),
             interval(n, "high_estimate", "high_low", "high_high"),
             fragility,
             if (r$border_p < 1e-4) "< 0.0001" else sprintf("%.3f", r$border_p),
             if (is.na(r$average_gap)) "not computed" else interval(n, "average_gap", "average_low", "average_high"))
  paste0("| ", paste(cells, collapse = " | "), " |")
}
head_ <- c("Border", "Data", "Outcome", "Rows", "Definitions", "Official gap (SE)", "Lowest gap",
           "Highest gap", "Border fragility", "Border test p", "Average gap, prob 0.5")
table_ <- c(paste0("| ", paste(head_, collapse = " | "), " |"),
            "|:--|:--|:--|--:|--:|--:|--:|--:|:--|--:|--:|",
            vapply(names_, row, character(1)))

text <- list(
  disability = c("## Disability",
    "Maine, 2024, ages 25 to 61, adjusted for age, sex and education; the reference is people with none of the six difficulties. Every estimable definition has a lower employment rate than the reference, but how much lower runs from about 19 to 69 points. Leaving out hearing difficulty moves the gap by more than sampling noise."),
  diabetes = c("## Diabetes",
    "Five overlapping markers, official = told by a doctor or HbA1c 6.5% or higher, reference = none of the five. Waist circumference, adjusted for age, sex and race and Hispanic origin, is 13.5 cm larger than the reference under the official definition, and between 6.9 cm (HbA1c 5.7 to 6.4 alone) and 13.7 cm (HbA1c 6.5 or higher alone) over all definitions. Adding the 5.7 to 6.4 band to the official definition moves the gap by more than sampling noise. An earlier version of this row used systolic blood pressure, where no definition differed beyond noise (official gap 1.37 mmHg, SE 0.96); waist circumference was then chosen from the documentation and run once."),
  obesity = c("## Obesity",
    "BMI cutoffs of 40, 35, 30, 27.5 and 25, each compared with BMI under 25. The adjusted gap in systolic blood pressure is 2.9 mmHg at a cutoff of 40, 2.1 at 30 and 1.2 at 25. Only lowering the cutoff all the way to 25 moves it from the official figure by more than sampling noise."),
  poverty = c("## Poverty",
    "Oklahoma, 2024; cutoffs of 50, 100, 125, 150 and 200 percent of the poverty line, each compared with 200 percent and over. The adjusted employment rate is 59 points lower below 50 percent, 49 points lower below the official line of 100, and 32 points lower below 200. Moving the line to 125 changes the gap by more than sampling noise."),
  cps = c("## Unemployment",
    "United States, October 2026, one month. The share of unemployed people (U-3) with a bachelor's degree or higher is 12 points below that of employed people not working part time for economic reasons, and 16 points below when the U-6 groups are added. Adding discouraged and other marginally attached workers (U-5) moves the gap by more than sampling noise. **The standard errors are approximate**: the public file has no replicate weights or design variables, so state is used as the stratum and household as the cluster, and the intervals are likely too narrow."),
  aian = c("## American Indian and Alaska Native",
    "Oklahoma, 2024, ages 25 to 61; the reference is White alone, not Hispanic. The employment rate is 5 to 7 points lower than the reference under all 16 definitions, adjusted for age and sex. Which combinations are counted does not move the gap by more than sampling noise."),
  hispanic = c("## Hispanic origin",
    "New Mexico, 2024, ages 25 to 61; Mexican origin is the core and the reference is White alone, not Hispanic. The adjusted employment gap goes from 3.7 points lower with every origin counted (the Census definition) to 1.7 points lower with Mexican origin alone. No definition differs from the official one by more than sampling noise, and four of the six groups have fewer than 70 records."))

md <- c("# One check across several borders",
        "",
        "`boundary_check()` on seven borders in public-domain U.S. government data. Each gap is the category minus a fixed reference. Lowest and highest are over all definitions, with `range_ci()` intervals, which allow for the search. Fragility is `border_fragility()`: the smallest share of the official category whose reclassification moves the gap by more than sampling noise; \"robust up to\" means no definition searched does, up to that share. The average weights every definition equally (`average_gap()`), and is not computed where only nested definitions are kept. These are descriptions of one state, one survey cycle or one month, not effects of anything.",
        "",
        table_,
        "",
        unlist(lapply(text[names_], function(t) c(t[1], "", t[2], ""))),
        "## Checks and degrees of freedom",
        "",
        "The official definition's gap and standard error, from the package and from `survey::svyglm()` on the matching design (NHANES: `svydesign(nest = TRUE)`; ACS: `svrepdesign()`, successive differences, 4/80, `mse = TRUE`; CPS: `svydesign(ids = ~household, strata = ~state, nest = TRUE)`, the same approximation as the package's, so agreement does not validate it):",
        "",
        "| Border | Package gap (SE) | svyglm gap (SE) | df over definitions |",
        "|:--|--:|--:|--:|",
        sprintf("| %s | %.6f (%.6f) | %.6f (%.6f) | %s |", names_, x$official_gap, x$official_se,
                x$svyglm_gap, x$svyglm_se,
                ifelse(x$df_min == x$df_max, x$df_min, paste(x$df_min, "to", x$df_max))),
        "",
        "NHANES has 15 strata of 2 PSUs; the rows used keep all 30. The diabetes row uses the phlebotomy weight `WTPH2YR`, which the laboratory documentation directs for blood measures; the obesity row uses the exam weight `WTMEC2YR`. No fasting-subsample variable is used.",
        "",
        "CPS: the weighted rates computed from the public file for October 2026, ages 16 and over, not seasonally adjusted, are U-3 3.93, U-4 4.19, U-5 4.83 and U-6 7.46 percent (composited weight `PWCMPWGT`; definitions from <https://www.bls.gov/cps/definitions.htm>). The published BLS figures for October 2026, not seasonally adjusted, are 3.9, 4.2, 4.8 and 7.5 (table A-15, <https://www.bls.gov/news.release/empsit.t15.htm>, read 2026-12-05), so the definitions reproduce the official rates. The Census Bureau releases no replicate weights for the basic monthly file; its Technical Paper 77 describes official standard errors based on successive-difference replicates and generalized variance functions.",
        "",
        "## Data",
        "",
        "ACS and NHANES downloaded 2026-12-04, CPS 2026-12-05. No data is shipped with the package; the scripts read it from `CROSSFIELD_DATA`.",
        "",
        "- ACS 2024 1-year PUMS person files, U.S. Census Bureau: <https://www2.census.gov/programs-surveys/acs/data/pums/2024/1-Year/> (`csv_pok.zip`, `csv_pnm.zip`; Maine is the package's `acs_disability`).",
        "- NHANES August 2021-August 2023, National Center for Health Statistics: <https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2021/DataFiles/> (`DEMO_L`, `DIQ_L`, `GHB_L`, `BMX_L`, `BPXO_L`).",
        "- CPS Basic Monthly, October 2026, U.S. Census Bureau: <https://www2.census.gov/programs-surveys/cps/datasets/2026/basic/oct26pub.zip>.",
        "- Scripts: `crossfield_disability.R`, `crossfield_diabetes.R`, `crossfield_obesity.R`, `crossfield_poverty.R`, `crossfield_cps.R`, `crossfield_aian.R`, `crossfield_hispanic.R`, then `crossfield_table.R`.")
writeLines(md, "validation/cross_field.md")
cat(table_, sep = "\n")
