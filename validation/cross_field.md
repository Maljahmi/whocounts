# One check across several borders

`boundary_check()` on seven borders in public-domain U.S. government data. Each gap is the category minus a fixed reference. Lowest and highest are over all definitions, with `range_ci()` intervals, which allow for the search. Fragility is `border_fragility()`: the smallest share of the official category whose reclassification moves the gap by more than sampling noise; "robust up to" means no definition searched does, up to that share. The average weights every definition equally (`average_gap()`), and is not computed where only nested definitions are kept. These are descriptions of one state, one survey cycle or one month, not effects of anything.

| Border | Data | Outcome | Rows | Definitions | Official gap (SE) | Lowest gap | Highest gap | Border fragility | Border test p | Average gap, prob 0.5 |
|:--|:--|:--|--:|--:|--:|--:|--:|:--|--:|--:|
| Disability: which of six difficulties count | ACS 2024, Maine, 25-61 | employed (points) | 5,979 | 63 of 64 | -33.0 (2.7) | -68.8 [-81.7, -55.8] | -19.4 [-34.6, -4.1] | 13.7%: drop hearing | < 0.0001 | -38.8 [-44.2, -33.3] |
| Diabetes: which markers count | NHANES 8/2021-8/2023, 20+ | waist circumference (cm) | 5,470 | 31 of 32 | 13.47 (0.74) | 6.90 [4.65, 8.59] | 13.70 [11.82, 17.06] | 163.6%: add a1c57 | < 0.0001 | 10.82 [9.83, 11.80] |
| Obesity: where the BMI cutoff is | NHANES 8/2021-8/2023, 20+ | systolic BP (mmHg) | 5,766 | 5 | 2.06 (0.53) | 1.24 [-0.22, 2.70] | 2.90 [0.91, 5.17] | 80.4%: add bmi27.5, bmi25 | 0.029 | not computed |
| Poverty: where the line is | ACS 2024, Oklahoma, 25-61 | employed (points) | 16,243 | 5 | -48.8 (1.4) | -59.4 [-63.9, -54.9] | -31.8 [-34.3, -29.3] | 27.0%: add p100_125 | < 0.0001 | not computed |
| Unemployment: U-3 to U-6 (standard errors approximate) | CPS October 2026, U.S., 25-61 | bachelor's degree or higher (points) | 33,549 | 4 | -12.2 (1.8) | -15.6 [-18.6, -12.6] | -12.2 [-16.2, -8.1] | 19.7%: add discouraged, other_marginal | 0.012 | not computed |
| American Indian and Alaska Native: which combinations count | ACS 2024, Oklahoma, 25-61 | employed (points) | 13,364 | 16 | -6.5 (1.6) | -6.9 [-10.7, -3.3] | -5.0 [-8.0, -2.0] | robust up to 95% | 0.425 | -5.9 [-8.4, -3.4] |
| Hispanic: which origins count | ACS 2024, New Mexico, 25-61 | employed (points) | 6,414 | 64 | -3.7 (1.4) | -3.7 [-7.0, -0.3] | -1.7 [-5.2, 1.9] | robust up to 32% | 0.116 | -2.8 [-5.6, 0.0] |

## Disability

Maine, 2024, ages 25 to 61, adjusted for age, sex and education; the reference is people with none of the six difficulties. Every estimable definition has a lower employment rate than the reference, but how much lower runs from about 19 to 69 points. Leaving out hearing difficulty moves the gap by more than sampling noise.

## Diabetes

Five overlapping markers, official = told by a doctor or HbA1c 6.5% or higher, reference = none of the five. Waist circumference, adjusted for age, sex and race and Hispanic origin, is 13.5 cm larger than the reference under the official definition, and between 6.9 cm (HbA1c 5.7 to 6.4 alone) and 13.7 cm (HbA1c 6.5 or higher alone) over all definitions. Adding the 5.7 to 6.4 band to the official definition moves the gap by more than sampling noise. An earlier version of this row used systolic blood pressure, where no definition differed beyond noise (official gap 1.37 mmHg, SE 0.96); waist circumference was then chosen from the documentation and run once.

## Obesity

BMI cutoffs of 40, 35, 30, 27.5 and 25, each compared with BMI under 25. The adjusted gap in systolic blood pressure is 2.9 mmHg at a cutoff of 40, 2.1 at 30 and 1.2 at 25. Only lowering the cutoff all the way to 25 moves it from the official figure by more than sampling noise.

## Poverty

Oklahoma, 2024; cutoffs of 50, 100, 125, 150 and 200 percent of the poverty line, each compared with 200 percent and over. The adjusted employment rate is 59 points lower below 50 percent, 49 points lower below the official line of 100, and 32 points lower below 200. Moving the line to 125 changes the gap by more than sampling noise.

## Unemployment

United States, October 2026, one month. The share of unemployed people (U-3) with a bachelor's degree or higher is 12 points below that of employed people not working part time for economic reasons, and 16 points below when the U-6 groups are added. Adding discouraged and other marginally attached workers (U-5) moves the gap by more than sampling noise. **The standard errors are approximate**: the public file has no replicate weights or design variables, so state is used as the stratum and household as the cluster, and the intervals are likely too narrow.

## American Indian and Alaska Native

Oklahoma, 2024, ages 25 to 61; the reference is White alone, not Hispanic. The employment rate is 5 to 7 points lower than the reference under all 16 definitions, adjusted for age and sex. Which combinations are counted does not move the gap by more than sampling noise.

## Hispanic origin

New Mexico, 2024, ages 25 to 61; Mexican origin is the core and the reference is White alone, not Hispanic. The adjusted employment gap goes from 3.7 points lower with every origin counted (the Census definition) to 1.7 points lower with Mexican origin alone. No definition differs from the official one by more than sampling noise, and four of the six groups have fewer than 70 records.

## Checks and degrees of freedom

The official definition's gap and standard error, from the package and from `survey::svyglm()` on the matching design (NHANES: `svydesign(nest = TRUE)`; ACS: `svrepdesign()`, successive differences, 4/80, `mse = TRUE`; CPS: `svydesign(ids = ~household, strata = ~state, nest = TRUE)`, the same approximation as the package's, so agreement does not validate it):

| Border | Package gap (SE) | svyglm gap (SE) | df over definitions |
|:--|--:|--:|--:|
| disability | -33.046093 (2.694926) | -33.046093 (2.694926) | 79 |
| diabetes | 13.468238 (0.742618) | 13.468238 (0.742618) | 15 |
| obesity | 2.063529 (0.534619) | 2.063529 (0.534619) | 15 |
| poverty | -48.789632 (1.406112) | -48.789632 (1.406112) | 79 |
| cps | -12.150570 (1.809365) | -12.150570 (1.809365) | 949 to 1790 |
| aian | -6.468973 (1.591554) | -6.468973 (1.591554) | 79 |
| hispanic | -3.653365 (1.417496) | -3.653365 (1.417496) | 79 |

NHANES has 15 strata of 2 PSUs; the rows used keep all 30. The diabetes row uses the phlebotomy weight `WTPH2YR`, which the laboratory documentation directs for blood measures; the obesity row uses the exam weight `WTMEC2YR`. No fasting-subsample variable is used.

CPS: the weighted rates computed from the public file for October 2026, ages 16 and over, not seasonally adjusted, are U-3 3.93, U-4 4.19, U-5 4.83 and U-6 7.46 percent (composited weight `PWCMPWGT`; definitions from <https://www.bls.gov/cps/definitions.htm>). The published BLS figures for October 2026, not seasonally adjusted, are 3.9, 4.2, 4.8 and 7.5 (table A-15, <https://www.bls.gov/news.release/empsit.t15.htm>, read 2026-12-05), so the definitions reproduce the official rates. The Census Bureau releases no replicate weights for the basic monthly file; its Technical Paper 77 describes official standard errors based on successive-difference replicates and generalized variance functions.

## Data

ACS and NHANES downloaded 2026-12-04, CPS 2026-12-05. No data is shipped with the package; the scripts read it from `CROSSFIELD_DATA`.

- ACS 2024 1-year PUMS person files, U.S. Census Bureau: <https://www2.census.gov/programs-surveys/acs/data/pums/2024/1-Year/> (`csv_pok.zip`, `csv_pnm.zip`; Maine is the package's `acs_disability`).
- NHANES August 2021-August 2023, National Center for Health Statistics: <https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2021/DataFiles/> (`DEMO_L`, `DIQ_L`, `GHB_L`, `BMX_L`, `BPXO_L`).
- CPS Basic Monthly, October 2026, U.S. Census Bureau: <https://www2.census.gov/programs-surveys/cps/datasets/2026/basic/oct26pub.zip>.
- Scripts: `crossfield_disability.R`, `crossfield_diabetes.R`, `crossfield_obesity.R`, `crossfield_poverty.R`, `crossfield_cps.R`, `crossfield_aian.R`, `crossfield_hispanic.R`, then `crossfield_table.R`.
