# whocounts 0.8.0

Fixes, found in an independent review of the code:

- Definitions with fewer than `min_n = 10` people in the category or the reference are no longer estimated. Their standard errors were far too small: with no true gap, a one-person group came out significant in most simulated samples, and the border test rejected far too often. `min_n = 1` gives the old behavior.
- `border_report()` described the `range_ci()` intervals as intervals for two named definitions. They are for the lowest and the highest gap, whichever definition has it, and the sentence now says so. For one definition's own joint interval use `confint()`.
- A control far from zero relative to its spread, such as a timestamp, was treated as constant and dropped, which changed the gaps. Controls are now centered and scaled first.
- With linearization, rows of zero weight no longer count toward a definition's degrees of freedom.
- `compare_definitions()` says how many rows it left out for missing values, and accepts a 0/1 `subset` column.
- The border test's p value counts the observed statistic among the draws, so it is never exactly 0.
- `summary()` no longer compares definitions with an official one that could not be estimated.

Other gaps and standard errors of existing calls are unchanged, up to rounding. The simulated critical value of the joint band can move by about 0.1%.

- `border_fragility()` and `border_report()` take `min_change`, the smallest difference that matters to you.
- A TRUE/FALSE outcome is accepted.
- New `model = "logit"` in `boundary_check()` (and so in `compare_definitions()`) for a 0/1 outcome. The gap is the average difference in predicted probability, or with `effect = "log_odds"` the coefficient; `tidy_boundary(exponentiate = TRUE)` gives odds ratios. The joint band, border test, `contrast()`, fragility and the other functions work as before, except the by-side part of `decompose_change()`. Checked against `survey::svyglm()` (coefficients and standard errors), `glm()` under all 80 replicate weights, and a jackknife.
- New `compare_controls()`: the same check under several sets of controls, on the same rows, with a comparison of how far the gap moves with the definition and with the controls.
- New `vignette("plain-r")`: every function next to the ordinary R code it replaces, with checks that the two agree.
- New skill file for AI assistants, in `system.file("skills", "whocounts", package = "whocounts")`.

# whocounts 0.7.0

Estimates, standard errors and degrees of freedom of existing calls are unchanged.

- New `compare_definitions(data, outcome, definitions, reference = NULL, ...)`: for two or three whole definitions you already have (TRUE/FALSE columns, the first official). It builds the cells they cut the sample into (in both, in the first only, in the second only; with three definitions, seven cells), runs `boundary_check()` with those as the groups and a fixed reference of people in none of them (a `reference` you give is not held fixed unless you set `fixed_reference = TRUE`), and returns the result restricted to the supplied definitions, so `contrast()`, `border_report()`, `plot()` and `definition_table()` work on it. It prints one line with the size of every cell; empty cells (one definition inside another) are left out; identical definitions, a missing value in a definition column (error with the count, except in rows left out by `subset`), or a definition with no rows are errors. On the NHIS and GSS replications in `validation/replications.md` it gives the same difference and standard error as the hand-built groups (-0.068362, SE 0.008303; 0.2784093, SE 0.0662175).
- `border_report()` on a `compare_definitions()` result names the supplied definitions, not the cells.
- `?boundary_check` says that `strata` and `cluster` work with `weights = NULL`, with an example. `?contrast` lists the four ways to give a definition (a name, `"official"`, a code, a vector of groups), with an example of each.
- `confint()` (and so `tidy_boundary()`'s intervals) shows the official definition as `"official"` in its `name` column when it has no name. The stored `results$name` is still `NA` for an unnamed definition, so code that tests it is not affected.
- `definition_table(digits = Inf)` or `digits = NULL` returns the numbers unrounded.
- The README leads with a short section for the case of two definitions you already have.
- `border_report()` says "over 1 definition" (not "1 definitions") when the border test covers one definition.
- `validation/replications.md` has a third replication, long COVID and a negative-affect score in the Household Pulse Survey (Blanchflower and Bryson 2023; verdict approximate), with `validation/replicate_longcovid_pulse.R`. `validation/README.md` gives timings with and without replicate weights on about 400,000 rows. `vignette("by-field")` has a long COVID entry.

# whocounts 0.6.0

- The package was called boundaryrobust before this version. Only the package name changed (library calls, `vignette("whocounts")`, `citation("whocounts")`, and the options `whocounts.block_rows` and `whocounts.chunk_defs`); all function and class names are as before. Earlier entries below keep the old name.
- `border_report()` states the range as the largest and smallest gap when both are on the same side of zero (for example "largest gap (farthest below zero)"), and names the definition for each interval.
- `border_report()` says which design features the standard errors used: strata and clusters, clusters only, strata only, or neither.
- New DESCRIPTION title: "Test Whether a Finding Depends on Who Counts in a Group".
- The Related work section describes specr, multiverse, speccurvieR and fitting one model per definition by hand more fully, and the README no longer calls definitions "reasonable".
- With replicate weights the default degrees of freedom are now the rank of the replicate-weight matrix minus 1, as in `survey::degf()`, not replicates minus 1. This widens intervals for bootstrap and similar replicates built from few clusters; nothing changes when the rank equals the number of replicates (the 80 weights of `acs_disability` give 79, as before). Estimates and standard errors do not change. `df` still overrides. In the simulation's 20-cluster bootstrap designs, joint coverage rose from 88.0-92.0% to 91.8-94.0% and the border test's size fell from 7.2-12.8% to 3.4-7.2%.
- New `border_report()`: one call that turns a result into plain sentences (official gap, range with `range_ci()` intervals, agreement, border test, fragility, reference rule, standard-error method) and a table; `print()` shows them, `plot()` draws the curve, and `file = "report.md"` writes them. It computes nothing new, and says in one sentence what it leaves out when there is no joint covariance. Existing results are unchanged.
- New `border_fragility()`: the smallest share of the official category whose reclassification moves the gap by more than sampling noise. `glance_boundary()` gains a `fragility` column and `summary()` a line.
- New `average_gap()`: the gap averaged over definitions, weighted by each group's probability of belonging, with its standard error from the joint covariance.
- New `range_ci()`: intervals for the smallest and largest gap over all definitions, from the joint band; valid whenever the band covers, and conservative.
- For categories defined by a cutoff: `cut_groups()` cuts a continuous variable into bands, `nested_definitions()` lists the nested definitions, and `keep_definitions()` restricts a result to chosen definitions, recomputing the joint band and border test. On a restricted result `group_influence()` and `average_gap()` stop, and `decompose_change()` stops unless every definition in between is kept. The main vignette has a worked section.
- New `validation/cross_field.md` and an "On real data" section in the README: the check on seven borders (disability, diabetes, obesity cutoff, poverty line, unemployment definitions, American Indian and Alaska Native, Hispanic origin) in public-domain Census and CDC data. The unemployment row's standard errors are approximate.
- New `validation/replications.md`, `replicate_evangelical_gss.R` and `replicate_disability_nhis.R`: two published results rebuilt from public files. The GSS 2016 party-identification difference between the two evangelical definitions is 0.28 against the corrigendum's 0.26 (approximate); the NHIS disability sample could not be rebuilt exactly (0.3% over the report), and the package version is run on that close rebuild and labeled as not matched.
- New GitHub workflows (R CMD check, pkgdown), `_pkgdown.yml`, `CONTRIBUTING.md` and a bug report template. None is part of the built package.
- Documentation: the README is rewritten for readers outside the author's field (about 750 words besides code and tables) and opens with the disability example; the long checks, speed, estimator and related-work sections moved to `validation/README.md`. New vignette `vignette("by-field")` with a guide per field (health, economics, demography and political science), and a checklist "For your methods section" in `vignette("disability")`. No code changed.

# boundaryrobust 0.5.0

No estimate, standard error, degrees of freedom, or joint band changed for existing calls.

- New argument `design` in `boundary_check()`: a design from `survey::svydesign()`, `survey::svrepdesign()`, or `survey::as.svrepdesign()`, in place of the weight, strata, cluster, and replicate arguments. `data` may then be left out. Finite population corrections, two-phase designs, calibrated linearization designs, and subsets that lost sampled clusters are errors. Only the first stage of a multistage design is used, with a message.
- New vignette, `vignette("overlapping-markers")`: a worked example with overlapping yes/no markers, no core, a 0/1 outcome, a fixed reference, and replicate weights.
- New simulation study over 48 designs (`validation/simulate_study.R`, `validation/simulation_study.md`).
- The README's "Related work" section names speccurvieR.
- New dataset `acs_disability` (ACS 2024 1-year public-use microdata, Maine, civilians aged 25 to 61, with all 80 replicate weights) and vignette `vignette("disability")`: the employment gap under all 64 definitions of disability from the six ACS questions. Built and checked by `data-raw/acs_disability.R`.
- The overlapping-markers vignette is shorter and points to the disability one.

# boundaryrobust 0.4.0

Usability and positioning. No estimator, standard error, degrees of freedom, or joint band changed.

- `reference` now defaults to `NULL`: everyone who is not in the category, the same as a column that is `TRUE` on every row.
- New functions `tidy_boundary()` and `glance_boundary()`: one row per definition, and one row of headline numbers. `tidy()` and `glance()` from 'generics' or 'broom' work on `boundary_check` objects. 'generics' is suggested, not required.
- New function `definition_table()`: the official and named definitions, or all, as a data frame, markdown, or LaTeX.
- `plot()` gains `group_labels`, display labels for the groups in the grid, and `caption`, which can drop the line under the title.
- The vignette says how to choose the core, the official definition, the groups, and the reference, and shows the tables.
- The README has a "Related work" section and a timing against a loop of `survey::svyglm()` (`validation/benchmark_svyglm.R`).
- New `citation("boundaryrobust")` entry.
- The README figure was redrawn with the current `plot()`.

# boundaryrobust 0.3.2

Fixes from a second review.

- Degrees of freedom now depend on where the category sits. Before, every definition used clusters minus strata, so a category found in a few clusters got intervals that were too narrow (about 89% coverage for a nominal 95% in `validation/simulate_concentrated.R`, 94% now). With linearization each definition has its own degrees of freedom, in the new `df` column: the clusters that hold the category, or the reference if fewer, counted by stratum. `confint()`, `contrast()`, `group_gaps()`, the joint band, and the border test use them. Setting `df` still fixes one number for everything. See "Degrees of freedom" in `?boundary_check`.
- A definition given as groups with a group repeated, such as `contrast(res, to = c("A", "A"))`, resolved to a different definition. Repeats are now ignored.
- `confint(parm = c("A", "B"))` read a vector of group names as two one-group definitions, while `contrast()` read it as one definition. `confint()` now takes definitions by their groups only in a list, `list(c("A", "B"))`, and stops on bare group names.
- Integer outcome and weight columns overflowed in the weighted sums and gave missing gaps. They are converted to doubles.
- Replicate weights given with neither `rep_type` nor `rep_scale` still default to `"sdr"`, now with a message, because the wrong type gives wrong standard errors. New `rep_type = "fay"` with `rep_rho`.
- `summary()` and `breakdown()` now use the same criterion. `summary()` reports the smallest change that moves the gap by more than sampling noise, and separately how many definitions agree with the official one on sign and significance. It also says whether the reference group is fixed. `breakdown()` gives a message when it returns `NULL`.
- A design with no degrees of freedom (every stratum one cluster) stops with an error that says so. Duplicated `repweights`, duplicated column names in `data`, and a group column that is also the `reference` or `core` column are errors.
- A group that holds every row no longer sets off the "fast estimates differ from a direct refit" warning.
- New `coef()` method: the gaps, named by definition code.
- The validation scripts take their data paths from `CES_PATH` and `MENA_ACS_PATH`.

# boundaryrobust 0.3.1

- The joint band, the test of whether the border matters, and the joint band in `group_gaps()` now use the design degrees of freedom (a multivariate t). Before, they used the normal distribution, so with few clusters the joint band could be narrower than a pointwise interval. With `df = Inf` nothing changes.
- `boundary_check()` stops when replicate weights are given without `weights`. Before, the full-sample gap was unweighted while the replicates were weighted.
- `boundary_check()` stops when `controls` gives NaN or Inf, for example `log()` of zero. Before, such a control could be dropped silently or the gap could fail.
- `breakdown()` now tests differences from the official gap by default (`criterion = "difference"`) when the covariance across definitions was estimated, and falls back to `"significance"` with a message otherwise. `summary()` still reports the significance version, next to the test of whether the border matters.

# boundaryrobust 0.3.0

- `boundary_check()` no longer stops on negative replicate weights, which the ACS has. The built-in direct refit now solves the normal equations when a replicate weight is negative. Negative replicate weights are used with their sign.
- `boundary_check()` warns when a definition cannot be solved under some replicate weight, instead of returning a missing standard error silently.
- New argument `fixed_reference`: the reference is the same rows under every definition.
- New argument `df`: confidence intervals and tests use a t distribution with the design degrees of freedom (clusters minus strata, or replicates minus one). Use `df = Inf` for the normal critical values of 0.2.0.
- New function `group_gaps()`: each group's own gap against the fixed reference, with a joint band. `summary()` prints these gaps.
- New function `breakdown_frontier()`: the least reclassification that moves the gap to a given multiple of its official size.
- `breakdown()` gains `criterion = "difference"`, which tests each definition's difference from the official gap, allowing for the search over definitions. The default is unchanged.
- The documentation says what the gap averages when there are controls.
- `validation/simulate_coverage.R` checks the coverage of the intervals and the size of the border test by simulation.

# boundaryrobust 0.2.0

- First version used for the ACS study: all definitions, design-based standard errors, the joint band, `contrast()`, `decompose_change()`, `breakdown()`, and `group_influence()`.
