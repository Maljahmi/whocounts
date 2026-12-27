# Replications of three published results

Three published results were rebuilt from public files and then run through whocounts. In each case the target was written down from the paper before any data row was read (for the long COVID replication the targets and definitions were set before the files were downloaded, and the variable coding was recorded after reading the Census data dictionary but before any regression) (the files are `replicate_disability_nhis.R`, `replicate_evangelical_gss.R`, `replicate_longcovid_pulse.R`). No filter, weight or code was changed to move a result toward its target. Data are not shipped with the package; the scripts read file locations from environment variables (see each header).

| Paper | Target | Match verdict |
|---|---|---|
| Weeks, Dahlhamer, Madans and Maitland (2021), National Health Statistics Reports No. 161 | Table 4 sample and overlap cells, then the percentages employed | Not matched: sample 0.3% over the report's; the package version is run on that close rebuild and labeled as such |
| Burge and Lewis (2018), *Politics and Religion*, with the corrigendum | GSS 2016 difference in mean party identification, 0.26 | Approximate: 0.28 from the authors' own method on the current GSS file |
| Blanchflower and Bryson (2023), *PLOS ONE* | Table 5, "Combination (OLS)", long COVID now, 1.6261 on N = 398,246 | Approximate: 1.6256 on N = 397,676 (570 fewer rows); the count of people with long COVID now is exactly the paper's 29,839 |

## A. Disability, two official definitions (NHIS 2011 and 2012)

**Question.** How many adults does each of the two federal disability definitions (the American Community Survey six-item set, and the Washington Group short set) count, and how do the two overlap?

**Source.** Weeks et al. (2021), doi 10.15620/cdc:107202, https://www.cdc.gov/nchs/data/nhsr/nhsr161-508.pdf. Table 4 gives the sample and the overlap cells; the report's employment percentages are the second target.

**Sample rebuild, ours against the report (family respondents aged 18 and over with both disability item sets, NHIS 2011 and 2012 combined).**

| Cell | Report (Table 4) | Rebuilt | Difference |
|---|---|---|---|
| Disabled by both | 1,557 | 1,601 | +44 |
| ACS only | 2,125 | 2,136 | +11 |
| Washington Group only | 195 | 196 | +1 |
| Neither | 14,108 | 14,111 | +3 |
| Total with both classified | 17,985 | 18,044 | +59 |

Employment among people disabled by the Washington Group set: report 272 (15.5%); rebuilt 265 of 1,796 (14.8%). Among those disabled by the ACS set: report 832 (22.4%); rebuilt 806 of 3,733 (21.6%). Whole sample: report 56.1%; rebuilt 55.0%.

**Verdict: not matched.** The rebuilt sample is 59 people (0.3%) larger than the report's, and the extra people are mostly in the "both" cell (+44). The report's sample restriction is not fully spelled out in the text I could read (for example how proxy answers or incomplete interviews were handled), and the layout files do not say. I did not try restrictions until the cells matched. The percentages employed also differ in the third digit, probably for the same reason, and because the employment definition used here (working for pay, or with a job but not at work, against everyone else; unpaid family work counted as not employed) was fixed in advance and is my reading of the report.

### Same question on a close but not exact rebuild (18,044 against 17,985 people)

The verdict above stands: **not matched**. The sample was not changed to get closer to the report; this section runs the package on the rebuild as it is, and its numbers are not the report's. Unweighted, as in the report, with the NHIS stratum and PSU (`STRAT_P`, `PSU_P`; 300 strata, 600 PSUs, 2011 and 2012 taken as one design). 18,027 of the 18,044 people have a valid employment status and are used.

Groups: disabled under both definitions (core, 1,601), ACS only (2,136), Washington Group only (196). The reference is people disabled under neither (14,111), the same people under every definition. Definitions: ACS = core + ACS only (official); WG = core + WG only. The outcome is employed (1) against not employed (0), so a gap is a difference in the employed share.

| | Gap against neither (points) | SE | Share employed in the category |
|---|---|---|---|
| ACS definition (official) | -42.6 | 0.83 | 21.6% |
| Washington Group definition | -49.4 | 0.92 | 14.8% |
| WG minus ACS | -6.8 (95% interval -8.5 to -5.2) | 0.83 | |

- The two definitions give different employment gaps: the Washington Group set, which counts fewer people with greater difficulty, gives a gap 6.8 points larger. The standard error of the difference (0.83) allows for the two gaps sharing the same reference people and most of the category (correlation 0.55 between the two gap estimates).
- Over all four definitions the package can form from the three groups (core only, ACS, WG, and both added), every gap is below zero and every joint-band interval excludes zero: the gap runs from -51.9 (core only) to -41.9 points (everyone in any group), and the largest difference from the ACS definition is -9.3 points (SE 0.8), joint p < 0.0001 over 3 comparisons. The joint critical value is 2.30 against 1.97 pointwise.
- The employment percentages are not the report's (14.8% and 21.6% against 15.5% and 22.4%), for the reasons given above.

**Survey-package comparison.** `survey::svydesign(ids = ~psu, strata = ~stratum, nest = TRUE)` with `svyglm(employed ~ category)` on each definition and its reference, and `svycontrast()` for the difference, gives the same numbers: ACS -0.425810 (SE 0.008301), WG -0.494172 (SE 0.009188), WG minus ACS -0.068362 (SE 0.008303). They agree with the package's to every digit printed.

**What the package adds.** One call gives both official definitions, the two pieces that make them differ (the people only one definition counts), the standard error of the difference with the covariance between the two gaps, and the joint band over every combination. The by-hand route takes one `svyglm()` per definition plus a hand-built contrast through totals, as in the script.

**Code length.** Package version, from the prepared data: `boundary_check()` call, 6 lines; `contrast()`, 1 line. The survey-package check that gives the same two gaps and their difference: 12 lines. Data preparation (the rebuild, about 90 lines) is the same for both and is not counted. I did not look for published code for the report, so no length comparison with the authors' code is made.

**Files used (all from ftp.cdc.gov/pub/Health_Statistics/NCHS/, public, no login).** `Datasets/NHIS/{2011,2012}/`: samadult.zip (3,125,619 / 3,940,488 bytes), fmlydisb.zip (371,262 / 398,985), funcdisb.zip (273,682 / 127,396), personsx.zip (4,804,184 / 5,143,436), adltdisb.zip (146,582 / 153,052; downloaded, not used). `Program_Code/NHIS/{2011,2012}/`: SAS input programs for those files, used to read the column positions. `Dataset_Documentation/NHIS/{2011,2012}/`: layouts and survey descriptions (PDF), read for definitions.

## B. Evangelicals by affiliation or by self-identification (GSS 2016)

**Question.** Does mean party identification (1 strong Democrat to 7 strong Republican) of evangelicals differ between counting them by religious affiliation (RELTRAD) and counting them as born-again Protestants who are not Black?

**Source.** Burge and Lewis (2018), doi 10.1017/S1755048318000299, and its corrigendum, doi 10.1017/S1755048318000603 (open on Cambridge Core). The corrigendum text says the difference in party identification between the two measures in the GSS in 2016 is 0.26 on the 1 to 7 scale. The two means are in its corrected Figure 2 (an image) and are not in the text; they are taken from the authors' public code, `Figure_2_3_corrected.R` (github.com/ryanburge/measuring_evangelicals), which was read, not copied into the package. The affiliation variable comes from the authors' `R_Coding_GSS.R` (github.com/ryanburge/reltrad/GSS), run as published.

**Authors' coding as read in their code.** Affiliation: RELTRAD evangelical. Self-identification: Protestant (`relig` 1), born again (`reborn` 1), not Black (`race` not 2). Party identification is `partyid + 1`, keeping values up to 7 (the "other party" code is dropped). Mean weighted by `wtss`; standard error is the standard deviation divided by the square root of n, with the standard deviation and n unweighted. That is a simple-random-sample standard error: it does not use the weights or the survey design.

**Target against ours.**

| | Corrigendum | Authors' method on the file used here | Package, `contrast()` |
|---|---|---|---|
| Mean, affiliation | in Figure 2 (image) | 4.542 (n = 658) | 4.542 |
| Mean, self-identification | in Figure 2 (image) | 4.820 (n = 611) | 4.820 |
| Difference, self-ID minus affiliation | 0.26 | 0.278 | 0.278 |
| Standard error of the difference | not reported | 0.1105 if the two authors' standard errors are combined as if independent (0.0788 and 0.0774) | 0.0662, design-based, allowing for the overlap |

**Verdict: approximate, and the coding was corrected after a first run.** On the first run the authors' RELTRAD code, applied as published to the file as downloaded, classified only 217 evangelicals and gave a difference of 0.716. That was because this release of the 2016 file keeps the detailed denomination codes in `denom_7222` and the broad 1 to 7 codes in `denom`, while the authors' code needs the detailed ones. I changed `denom` to `denom_7222` (documented in the script header; the value labels of `denom_7222` are the detailed list the code expects) and ran again; the change was not chosen by looking at the result. With it, the authors' own calculation gives 0.278, which rounds to 0.28, against 0.26 in the corrigendum. Likely reason for the remaining difference, not tested because testing would mean changing the data: the release of the 2016 file (the current NORC release, GSS2016.dta, 1,137,098 bytes) differs from the one the authors used.

**Survey-package check.** `survey::svydesign(ids = ~vpsu, strata = ~vstrat, weights = ~wtss, nest = TRUE)` with `svycontrast()` gives the same means and a difference of 0.2784093 with standard error 0.0662175, identical to the package's `contrast()` output to seven digits.

**Weights.** NORC's note on design variables (GSS design variables.pdf) names WTSSALL or WTSSNR as the weight to use with `vstrat` and `vpsu`. The authors use `wtss`, and so does the headline row above. With `wtssall` the two category means are unchanged to three decimals (4.542 and 4.820).

**What the package adds.** The two definitions overlap (423 respondents are in both, 235 only by affiliation, 188 only by self-identification), and the package uses the overlap: the standard error of the difference is 0.066, against 0.11 when two separate standard errors are combined as if the groups were independent. The authors' standard errors use neither the weights nor the survey design; the design-based standard error of each mean is about 0.09 to 0.10 for these two groups, against 0.079 and 0.077. The package also reports, in one call, the gap to the people in neither group for each definition and the joint band.

**Code length, counted fairly.** Only the parts that do the same job (the party-identification means, their standard errors and intervals for the GSS, affiliation and self-identification) are compared. The authors' script: `Figure_2_3_corrected.R` lines 96 to 121, 26 lines for the two groups, ending in two means and two intervals; it contains no difference test. Package version: `boundary_check()` and `contrast()`, 6 lines (the `run` function and the call to `contrast()` in the script), ending in both means, both gaps to the reference, the joint band and the test of the difference with its standard error. The survey-package check, which gives the same difference and standard error, is 9 lines. Data preparation is counted separately: the authors' RELTRAD coding file is about 170 lines and the self-identification coding about 10; in this replication the same RELTRAD file is used for the affiliation variable on both sides, and 8 further lines build the group indicators. The lengths are not otherwise comparable: the authors' script also draws the figures for all five survey waves and the CCES, and the package version covers GSS 2016 only.

**File used.** `https://gss.norc.org/content/dam/gss/get-the-data/documents/stata/2016_stata.zip`, 1,137,098 bytes (GSS2016.dta, 4,647,605 bytes unzipped; 2,867 respondents), in the folder named by `GSS_DATA`. The authors' code files were read from raw.githubusercontent.com and kept in the folder named by `BURGE_CODE` (not part of the package).

## C. Long COVID and a negative-affect score (Household Pulse, weeks 46 to 53)

**Question.** How much higher is a four-item negative-affect score (anxious, worried, little interest, down; each 1 to 4, summed 4 to 16) for people with long COVID now, compared with people who never had COVID?

**Source.** Blanchflower and Bryson (2023), "Long COVID in the United States", PLOS ONE, doi 10.1371/journal.pone.0292672 (open access, PMC10621843). Table 5, last column ("Combination (OLS)"). One regression with three dummies at once (short COVID; long COVID, not now; long COVID now), reference never had COVID, plus male, in paid work, age bands, education, race, state and week of interview. Unweighted.

**Target against ours (`lm`, as published).**

| | Paper | Ours |
|---|---|---|
| Short COVID | -0.5609 (t 48.09) | -0.5644 (t -48.32) |
| Long COVID, not now | 0.5691 (t 26.13) | 0.5684 (t 26.09) |
| Long COVID now | 1.6261 (t 76.76) | 1.6256 (t 76.52) |
| Male | -0.4515 | -0.4506 |
| In paid work | -0.6001 | -0.6011 |
| N | 398,246 | 397,676 |
| Adjusted R2 | 0.1227 | 0.1229 |
| Mean of the outcome | 7.15 | 7.15 |
| Unweighted cases with long COVID now, before dropping incomplete rows (26,699 are in the regression) | 29,839 (text) | 29,839 |
| Unweighted cases with long COVID (now or not), before dropping incomplete rows | 59,505 (text) | 59,505 with `LONGCOVID` = 1; 59,357 of them also answer whether symptoms are present now (148 do not) |

**Verdict: approximate.** The coefficients agree to within 0.004 and the count of people with long COVID now (29,839, over all rows before dropping incomplete ones) is exactly the paper's and so is the count with long COVID at all (59,505), but N is 570 rows (0.14%) below the paper's, so this is not an exact match. The difference was not chased: no filter, weight or code was changed to move N toward the published figure. The paper's data were the eight weekly files at www2.census.gov/programs-surveys/demo/datasets/hhp (weeks 46 to 53, 461,550 rows here); how it treated missing answers is not fully stated, and the controls were coded from the Census data dictionary as described in the script header (age bands from 2022 minus birth year, race with white Hispanic as the reference, which the paper's table notes imply).

**What the package version is, and is not.** The package compares each definition with the reference in its own regression, so it is a different estimate from the paper's single model with all three dummies, and the two are not meant to be equal. Definitions: *Current* (long COVID now; official) and *Ever* (long COVID now or not now); Current is inside Ever. Two choices of reference are both reported, and the package does not say which is right: people who had COVID but never long symptoms ("short COVID") are left out of the reference (*main*), or they are in it (*incl*). Controls as above. Gap = difference in the 4 to 16 score, adjusted.

| Reference | Weights | Rows | Current gap (SE) | Ever gap (SE) | Ever minus Current (SE) |
|---|---|---|---|---|---|
| Never only (short left out) | none | 267,449 | 1.602 (0.024) | 1.094 (0.018) | -0.508 (0.015) |
| Never only | person weight | 267,449 | 1.751 (0.052) | 1.141 (0.039) | -0.610 (0.034) |
| Never only | 80 replicate weights | 267,449 | 1.751 (0.052) | 1.141 (0.040) | -0.610 (0.034) |
| Never plus short | none | 397,676 | 1.841 (0.024) | 1.334 (0.017) | -0.506 (0.016) |
| Never plus short | person weight | 397,676 | 1.997 (0.050) | 1.386 (0.037) | -0.611 (0.034) |
| Never plus short | 80 replicate weights | 397,676 | 1.997 (0.053) | 1.386 (0.039) | -0.611 (0.033) |

The person-weight rows use the weights alone, with no strata or clusters (the public file has none), so their standard errors are not the Census Bureau's method; the replicate-weight rows are. The two sets of standard errors differ little here: for the gaps, 0.3% to 1.0% larger with replicate weights when short COVID is left out and 6% to 7% larger when it is in the reference, and 2% to 3% smaller for the difference.

**Weeks 49 to 53, three definitions.** The question whether long-term symptoms reduce the ability to carry out day-to-day activities (`SYMPTMIMPCT`) was asked only from week 49, as the paper says. In those five weeks (293,619 rows in all; the estimates use 161,958 rows in the main run and 253,783 with short COVID in the reference; the paper gives 288,951 for these weeks) a third definition, *Limiting* (long COVID now and reduces activities "a lot"; 3,581 people in the main run, the 31 people with long COVID now and no answer to the question left out (9 of them otherwise complete)), sits inside Current. Gap against never had COVID: Current 1.585, Ever 1.086, Limiting 3.405 (unweighted, main reference); with the person weight 1.759, 1.154 and 3.506; Limiting minus Current 1.82 (SE 0.056) unweighted and 1.75 (SE 0.094) with replicate weights. Never plus short in the reference: 1.844, 1.344 and 3.671 unweighted; 2.017, 1.408 and 3.768 weighted.

**Weights.** The files contain `PWEIGHT` and 80 replicate weights `PWEIGHT1` to `PWEIGHT80` (separate `repwgt` file in each zip). The Census Bureau's Source and Accuracy statement (Phase 3.6, week 49, pp. 12 to 13, https://www2.census.gov/programs-surveys/demo/technical-documentation/hhp/Phase3-6_Source_and_Accuracy_Week49.pdf) says: "The Census Bureau uses successive difference replication to estimate the standard errors", with variance 4/80 times the sum over the 80 replicates of the squared difference from the full-sample estimate (Judkins 1990); that is `rep_type = "sdr"`, the package default scale 4/80, centered at the full-sample estimate (`mse`). For pooled weeks it says to divide the unit-level weights, full and replicate, by the number of weeks combined; that is a constant rescale, which leaves regression coefficients and the replicate variance of coefficients unchanged, so the weights were used as released. Only the main-reference weeks 49 to 53 row has a replicate-weight run in the three-definition table. The paper does not use weights in Table 5. The same statement gives the unit response rate for week 49 as 4.7%. The weights include a nonresponse adjustment, but with a 4.7% response rate, bias from nonresponse may remain.

**Independent check.** Run separately from the shipped script (the script itself repeats only the unweighted Current check by `lm()`). For the Current gap, the Ever gap and their difference (never-only reference, person weights), `survey::svrepdesign(type = "other", scale = 4/80, rscales = 1, mse = TRUE)` with `withReplicates()` gives 1.7513 (SE 0.05202), 1.1413 (SE 0.03953) and -0.6100 (SE 0.03350), the same as the package to the printed digits (SE 0.052015, 0.039532, 0.033504). The unweighted gaps equal `lm()` on the same rows (1.60170 and 1.09392).

**Cost.** On 397,676 rows with 83 control columns (state, week, age, education, race, male, work) the package took 19.6 seconds unweighted, 20.2 seconds with the person weight and 549 seconds with 80 replicate weights (267,449 rows: 12.3, 12.0 and 341 seconds). Peak memory was 1.7, 1.9 and 2.4 GB of working set (R heap 1.7, 2.0, 2.9 GB). Version 0.7.0, one R process, no parallel workers, on a laptop with other programs open.

**Files.** The eight `HPS_Week46_PUF_CSV.zip` to `HPS_Week53_PUF_CSV.zip` files (67.8, 62.9, 50.6, 55.4, 45.7, 66.8, 77.0 and 74.6 MB; 501.0 MB, 477.8 MiB, in all) from www2.census.gov/programs-surveys/demo/datasets/hhp/2022/wk46 to wk51 and .../2023/wk52, wk53, in the folder named by `HPS_DATA`. Run `HPS_DATA=<folder> Rscript validation/replicate_longcovid_pulse.R` from the package folder (add `HPS_REPS=1` for the replicate-weight rows, which need about 2.5 GB of memory and 6 to 9 minutes each). Output: `validation/replicate_longcovid_pulse.csv` and `validation/replicate_longcovid_pulse_limiting.csv`.

## Not done in this report

- The STEM occupations check (Speer 2020) was assessed for feasibility only and has not been run.
