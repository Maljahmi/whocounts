# boundaryrobust

How far would a category's border have to move to change a measured gap?

When a category's border is contested (which origins count as Middle Eastern or North African, as Hispanic, or as Asian), a gap measured between that category and a reference group depends on where the border is drawn. `boundaryrobust` takes the contested groups, switches each one in and out, and estimates the gap under every resulting definition: 2^K definitions for K groups. It reports:

- the range of the gap over all definitions, and a joint confidence band that covers every definition at once;
- the smallest change to the border that moves the gap by more than sampling noise;
- whether the gap differs across definitions by more than sampling noise, and the standard error of the difference between any two definitions;
- how much each group moves the gap, and why: who joined the category versus how the reference group shifted;
- how the category's size and makeup change with its border.

Standard errors are design-based: Taylor linearization for stratified, clustered samples, or replicate weights such as the American Community Survey's.

It was built for a study of how the MENA category's border changes measured earnings gaps in the American Community Survey, where nine contested groups give 512 definitions.

## Installation

```r
# install.packages("remotes")
remotes::install_github("Maljahmi/boundaryrobust")
```

## Example

`toy_survey` is simulated, and its numbers mean nothing. It has an imaginary "Coastal" category with a core origin (Coast) and five contested origins. A person is in a group if either of their two origins is.

```r
library(boundaryrobust)
d <- toy_survey
contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
d$core <- in_any(d, c("origin1", "origin2"), "Coast")

res <- boundary_check(d, outcome = "logwage", groups = contested,
                      official = c("Delta", "Hills"), reference = "white", core = "core",
                      controls = ~ age + I(age^2) + female + educ, fe = "year",
                      weights = "weight", strata = "stratum", cluster = "household",
                      named = list(Wide = contested), label = "Coastal")
summary(res, scale = 100)
#> Official definition: -4.49 (SE 3.18). Conclusion at the 95% level: not significant.
#> Definitions checked: 32. Gap ranges from -6.75 to +2.74.
#> The reference group changes with the definition: a group that is switched off joins it when its rows qualify.
#> 28 of 32 agree with the official definition on sign and significance.
#> No definition's gap differs from the official one by more than sampling noise.
#> Joint 95% band over all definitions: critical value 2.77 (pointwise 1.97); it excludes zero for 0 of 32.
#> Does the border matter? Largest difference from the official definition: +4.99 (SE 2.37) for core + Hills; joint p = 0.2798 over 31 definitions.
#> Named definitions:
#>   Wide -4.56 (SE 2.80)
#> Average change in the gap from including each group, over all definitions:
#>   Delta   -4.23
#>   Islands -2.71
#>   Steppe  +0.78
#>   Plains  +0.44
#>   Hills   -0.36
#> Each group's own gap against the fixed reference (rows in no group):
#>   core    +0.77 (SE 4.36)
#>   Delta   -11.54 (SE 5.25)
#>   Hills   -5.26 (SE 5.47)
#>   Islands -13.80 (SE 4.59)
#>   Plains  -1.88 (SE 4.77)
#>   Steppe  -0.69 (SE 5.60)
#> Size and makeup of the category (official; lowest to highest over definitions):
#>   pop_category 49,951; 20,684 to 83,385
#> Every definition is a separate test: report the whole range, or the joint band, not the definition you prefer.

plot(res, scale = 100)
```

![Specification curve: the gap under each of the 32 definitions, sorted, with pointwise intervals and the joint band, above a grid of the groups each definition includes](man/figures/README-curve.png)

```r
print(decompose_change(res, to = "Wide"), scale = 100, digits = 2)
#> Change in the gap from official to Wide: -0.07 (SE 2.00)
#>   (-4.49 to -4.56)
#> By group (Shapley shares, which add up to the change):
#>   Islands added   -1.75 (SE 0.89)
#>   Plains  added   +0.79 (SE 1.13)
#>   Steppe  added   +0.88 (SE 1.32)
#> By side (averaged over both orders):
#>   category  +0.11
#>   reference -0.18
```

Four of the 32 definitions are significant where the official one is not, but none of them differs from the official gap by more than sampling noise, so the summary does not call that a change. The vignette, `vignette("boundaryrobust")`, walks through every function, and `vignette("overlapping-markers")` is a worked example with overlapping markers, a 0/1 outcome and replicate weights.

## On real data

`vignette("disability")` asks which of the six American Community Survey difficulties count as a disability (`acs_disability`: Maine, 2024, ages 25 to 61, one state and one year). Under the standard definition, all six, the adjusted employment rate is 33.0 points lower (SE 2.7) than for people with none. Over the 63 definitions that can be estimated the gap runs from 19.4 to 68.8 points lower, and dropping hearing alone moves it by more than sampling noise. `border_fragility()` puts that change at 13.7% of the official category. `average_gap()`, weighting every definition equally, gives 38.8 points lower (95% interval 33.3 to 44.2). `range_ci()`, allowing for the search, puts the largest shortfall between 55.8 and 81.7 points and the smallest between 4.1 and 34.6.

The same check on seven borders in public-domain U.S. government data. Gaps are in percentage points for the ACS and CPS rows, cm for waist circumference and mmHg for systolic blood pressure, with intervals for the lowest and highest gap from `range_ci()`. Each row is one state, one survey cycle or one month and describes it, no more. The unemployment row's standard errors are approximate, because the public CPS file does not describe its sample design. Sentences on each row, the checks against `survey::svyglm()`, sources and scripts are in [validation/cross_field.md](validation/cross_field.md).

| Border | Data | Outcome | Rows | Definitions | Official gap (SE) | Lowest gap | Highest gap | Border fragility | Border test p | Average gap, prob 0.5 |
|:--|:--|:--|--:|--:|--:|--:|--:|:--|--:|--:|
| Disability: which of six difficulties count | ACS 2024, Maine, 25-61 | employed (points) | 5,979 | 63 of 64 | -33.0 (2.7) | -68.8 [-81.7, -55.8] | -19.4 [-34.6, -4.1] | 13.7%: drop hearing | < 0.0001 | -38.8 [-44.2, -33.3] |
| Diabetes: which markers count | NHANES 8/2021-8/2023, 20+ | waist circumference (cm) | 5,470 | 31 of 32 | 13.47 (0.74) | 6.90 [4.65, 8.59] | 13.70 [11.82, 17.06] | 163.6%: add a1c57 | < 0.0001 | 10.82 [9.83, 11.80] |
| Obesity: where the BMI cutoff is | NHANES 8/2021-8/2023, 20+ | systolic BP (mmHg) | 5,766 | 5 | 2.06 (0.53) | 1.24 [-0.22, 2.70] | 2.90 [0.91, 5.17] | 80.4%: add bmi27.5, bmi25 | 0.029 | not computed |
| Poverty: where the line is | ACS 2024, Oklahoma, 25-61 | employed (points) | 16,243 | 5 | -48.8 (1.4) | -59.4 [-63.9, -54.9] | -31.8 [-34.3, -29.3] | 27.0%: add p100_125 | < 0.0001 | not computed |
| Unemployment: U-3 to U-6 (standard errors approximate) | CPS October 2026, U.S., 25-61 | bachelor's degree or higher (points) | 33,549 | 4 | -12.2 (1.8) | -15.6 [-18.6, -12.6] | -12.2 [-16.2, -8.1] | 19.7%: add discouraged, other_marginal | 0.012 | not computed |
| American Indian and Alaska Native: which combinations count | ACS 2024, Oklahoma, 25-61 | employed (points) | 13,364 | 16 | -6.5 (1.6) | -6.9 [-10.7, -3.3] | -5.0 [-8.0, -2.0] | robust up to 95% | 0.425 | -5.9 [-8.4, -3.4] |
| Hispanic: which origins count | ACS 2024, New Mexico, 25-61 | employed (points) | 6,414 | 64 | -3.7 (1.4) | -3.7 [-7.0, -0.3] | -1.7 [-5.2, 1.9] | robust up to 32% | 0.116 | -2.8 [-5.6, 0.0] |

## Functions

| Function | What it gives |
|:--|:--|
| `boundary_check()` | Every definition's gap and standard error, with the covariance across definitions, from column names or a 'survey' design object (`design =`) |
| `summary()`, `print()`, `coef()` | The range, whether any definition moves the gap by more than sampling noise, the joint band, the test of whether the border matters, and each group's average effect |
| `plot()` | A specification curve, or a scatter of gaps against the category's size |
| `definition_table()` | The official and named definitions, or all, as a data frame, markdown or LaTeX table |
| `tidy_boundary()`, `glance_boundary()` | One row per definition, or one row of headline numbers; also `tidy()` and `glance()` with 'generics' or 'broom' |
| `confint()`, `vcov()` | Pointwise or joint intervals for any definitions; the full covariance |
| `contrast()` | The difference between two definitions, with its standard error |
| `decompose_change()` | Why the gap moves between two definitions: by group and by side |
| `breakdown()`, `group_influence()` | The smallest change that moves the gap by more than sampling noise; each group's effect |
| `breakdown_frontier()` | The least reclassification that shrinks or grows the gap to a given multiple of its official size |
| `group_gaps()` | Each group's own gap against a fixed reference, with a joint band |
| `border_fragility()` | The smallest reclassification that moves the gap by more than sampling noise |
| `average_gap()` | The gap averaged over definitions, weighted by each group's probability of belonging |
| `range_ci()` | Intervals for the smallest and largest gap that allow for the search |
| `cut_groups()`, `nested_definitions()`, `keep_definitions()` | Categories defined by a cutoff: bands, the nested definitions, and a result restricted to them |
| `in_any()` | Membership when a person can qualify through several variables |

## What it estimates

- **The category.** A row is in the category if it is in the core or belongs to any group the definition switches on. A row can belong to several groups, for example through a first and a second ancestry.
- **The reference.** A row outside the category is in the reference if its `reference` column is `TRUE`; otherwise it leaves the sample. Without `reference`, everyone outside the category is in the reference. People switched out of the category join the reference only if they qualify for it, so the reference shrinks as the category grows. For a fixed reference, mark only rows outside every group and the core.
- **The gap.** The coefficient on category membership in a weighted least-squares regression, with optional controls (`controls`) and fixed effects (`fe`).
- **Standard errors.** Taylor linearization for a stratified, clustered design, the same estimator as `survey::svyglm()`: clusters nested in strata, no finite population correction, and a stratum with one cluster centered at the grand mean (`survey.lonely.psu = "adjust"`). Rows outside the estimation sample still count toward the design, as in `survey::subset()`. Or replicate weights (`repweights`), with the scale set by `rep_type` (say which kind yours are: `"sdr"`, `"jk1"`, `"brr"`, `"fay"`, or `"bootstrap"`), as in `survey::svrepdesign()`. Or pass a design object from the 'survey' package as `design =`; see "Survey design objects" in `?boundary_check`.
- **Degrees of freedom.** With linearization, each definition has its own: the clusters that hold someone from the category (or the reference, if that is fewer), counted stratum by stratum and never more than clusters minus strata. A category that sits in a few clusters gets wider intervals than the full design would give. With replicate weights it is the rank of the replicate-weight matrix minus one (as in `survey::degf()`), at most replicates minus one. See "Degrees of freedom" in `?boundary_check`.
- **Joint inference.** The sup-t band (Montiel Olea and Plagborg-Møller 2019): the critical value is the 95th percentile of the largest |t| across definitions, simulated from their estimated correlation.

## Speed

The rows are read once into totals by cell. Each definition's regression is solved from those totals, with the fixed effects partialled out, so nothing is refit from scratch, and one more pass over the rows gives every standard error and the covariance across definitions. On an ACS extract with 702,015 rows, 1.2 million clusters, and 40,803 strata, all 512 definitions with the covariance across them took 122 seconds raw and 139 seconds with seven controls and year fixed effects, on a laptop (version 0.3.2). On simulated data with 20,000 rows and 64 definitions, `boundary_check()` took 1.56 seconds, including the covariance across definitions, and a loop of `survey::svyglm()` over subset designs took 7.25 seconds for the gaps and standard errors alone; the two agreed to within 1e-14 ([validation/benchmark_svyglm.md](validation/benchmark_svyglm.md)).

## Checks

- `tests/` compares every definition's gap, standard error, and covariance with a brute-force refit (explicit dummies, `lm.wfit()`, and the variance summed cluster by cluster), to within 1e-9, and compares gaps and standard errors with `survey::svyglm()` for both linearization and replicate weights.
- `boundary_check()` refits the official definition and the widest one directly and warns if the fast algebra disagrees (`check = TRUE`, the default).
- `validation/simulate_coverage.R` draws 1,000 samples in each of three settings where every definition has the same true gap. The pointwise intervals covered it 94.7% to 96.5% of the time, the joint band covered all 16 definitions at once 94.6% to 95.6% of the time, and the test of whether the border matters rejected 4.8% to 5.8% of the time ([validation/coverage_results.csv](validation/coverage_results.csv)). In the same samples `breakdown(criterion = "significance")` reported a change in up to 54%, which is why `breakdown()` tests differences by default and `breakdown_frontier()` exists.
- `validation/simulate_concentrated.R` puts the category in 6 of 60 clusters. With each definition's own degrees of freedom the official 95% interval covered the true gap in 94.0% of 2,000 samples; with clusters minus strata for every definition, as before 0.3.2, it covered in 88.9% ([validation/coverage_concentrated.csv](validation/coverage_concentrated.csv)).
- `validation/simulate_study.R` runs 500 samples in each of 48 designs (20 to 200 clusters, 3 or 6 groups). With linearization the official 95% interval covered 93.4% to 96.6% of the time, the joint band 90.4% to 96.2%, and the 5% border test rejected a true null 5.0% to 8.2% of the time; with 100 bootstrap replicate weights the figures were 92.8% to 96.4%, 91.8% to 96.8%, and 3.4% to 8.0%. Joint coverage still falls short of 95% in some designs, as low as 90.4% with 20 clusters, so read the joint band with some caution there ([validation/simulation_study.md](validation/simulation_study.md)).
- `validation/` reruns the ACS study's 512 definitions and compares them with the study's own code: every gap and standard error matches to within 1e-12, and the standard errors of differences between definitions match the study's separate calculation ([validation/acs_reproduction.md](validation/acs_reproduction.md)).

## Related work

Specification-curve and multiverse tools, such as [specr](https://cran.r-project.org/package=specr), [speccurvieR](https://cran.r-project.org/package=speccurvieR) and [multiverse](https://cran.r-project.org/package=multiverse), run an analysis under many reasonable choices and show how the estimate moves (Steegen, Tuerlinckx, Gelman and Vanpaemel 2016, [doi:10.1177/1745691616658637](https://doi.org/10.1177/1745691616658637); Simonsohn, Simmons and Nelson 2020, [doi:10.1038/s41562-020-0912-z](https://doi.org/10.1038/s41562-020-0912-z); Young and Holsteen 2017, [doi:10.1177/0049124115610347](https://doi.org/10.1177/0049124115610347)). Those vary model choices and refit each one, without a design of strata and clusters or replicate weights, and without an estimated covariance across specifications; speccurvieR does take a column of weights and has a permutation-based joint test. Girardi et al. (2024, [arXiv:2210.02794](https://arxiv.org/abs/2210.02794)) add family-wise inference over a multiverse, for independent observations.

`boundaryrobust` varies something else: who is in the group. The model stays fixed. It reads the rows into totals and solves every definition from them without refitting, and it gives design-based joint inference for stratified, clustered or replicate-weighted surveys, and standard errors for the differences between definitions. To vary controls or functional form as well, use those tools, or run `boundary_check()` once per model.

## Limits

- 2^K definitions are 2^K tests. Report the whole range or the joint band, not the definition you prefer.
- Groups are the blocks you define. Splitting a block doubles the number of definitions; the limit is 20 groups, and the covariance across definitions stops at 12 (4,096 definitions).
- `fe` takes one fixed-effect dimension (several columns are interacted). Other fixed effects can enter `controls` as factors, but many levels slow the adjusted gaps.
- Linear models only.
- With controls, each gap is a regression coefficient, which weights groups by more than their population shares, and by default a group that is switched off joins the reference. `fixed_reference = TRUE` holds the reference still, and `group_gaps()` shows each group's own gap. See "What the gap averages" in `?boundary_check`.
