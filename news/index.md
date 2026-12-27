# Changelog

## whocounts 0.8.0

Fixes, found in an independent review of the code:

- Definitions with fewer than `min_n = 10` people in the category or the
  reference are no longer estimated. Their standard errors were far too
  small: with no true gap, a one-person group came out significant in
  most simulated samples, and the border test rejected far too often.
  `min_n = 1` gives the old behavior.
- [`border_report()`](https://maljahmi.github.io/whocounts/reference/border_report.md)
  described the
  [`range_ci()`](https://maljahmi.github.io/whocounts/reference/range_ci.md)
  intervals as intervals for two named definitions. They are for the
  lowest and the highest gap, whichever definition has it, and the
  sentence now says so. For one definition’s own joint interval use
  [`confint()`](https://rdrr.io/r/stats/confint.html).
- A control far from zero relative to its spread, such as a timestamp,
  was treated as constant and dropped, which changed the gaps. Controls
  are now centered and scaled first.
- With linearization, rows of zero weight no longer count toward a
  definition’s degrees of freedom.
- [`compare_definitions()`](https://maljahmi.github.io/whocounts/reference/compare_definitions.md)
  says how many rows it left out for missing values, and accepts a 0/1
  `subset` column.
- The border test’s p value counts the observed statistic among the
  draws, so it is never exactly 0.
- [`summary()`](https://rdrr.io/r/base/summary.html) no longer compares
  definitions with an official one that could not be estimated.

Other gaps and standard errors of existing calls are unchanged, up to
rounding. The simulated critical value of the joint band can move by
about 0.1%.

- [`border_fragility()`](https://maljahmi.github.io/whocounts/reference/border_fragility.md)
  and
  [`border_report()`](https://maljahmi.github.io/whocounts/reference/border_report.md)
  take `min_change`, the smallest difference that matters to you.
- A TRUE/FALSE outcome is accepted.
- New `model = "logit"` in
  [`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
  (and so in
  [`compare_definitions()`](https://maljahmi.github.io/whocounts/reference/compare_definitions.md))
  for a 0/1 outcome. The gap is the average difference in predicted
  probability, or with `effect = "log_odds"` the coefficient;
  `tidy_boundary(exponentiate = TRUE)` gives odds ratios. The joint
  band, border test,
  [`contrast()`](https://maljahmi.github.io/whocounts/reference/contrast.md),
  fragility and the other functions work as before, except the by-side
  part of
  [`decompose_change()`](https://maljahmi.github.io/whocounts/reference/decompose_change.md).
  Checked against
  [`survey::svyglm()`](https://rdrr.io/pkg/survey/man/svyglm.html)
  (coefficients and standard errors),
  [`glm()`](https://rdrr.io/r/stats/glm.html) under all 80 replicate
  weights, and a jackknife.
- New
  [`compare_controls()`](https://maljahmi.github.io/whocounts/reference/compare_controls.md):
  the same check under several sets of controls, on the same rows, with
  a comparison of how far the gap moves with the definition and with the
  controls.
- New
  [`vignette("plain-r")`](https://maljahmi.github.io/whocounts/articles/plain-r.md):
  every function next to the ordinary R code it replaces, with checks
  that the two agree.
- New skill file for AI assistants, in
  `system.file("skills", "whocounts", package = "whocounts")`.

## whocounts 0.7.0

Estimates, standard errors and degrees of freedom of existing calls are
unchanged.

- New
  `compare_definitions(data, outcome, definitions, reference = NULL, ...)`:
  for two or three whole definitions you already have (TRUE/FALSE
  columns, the first official). It builds the cells they cut the sample
  into (in both, in the first only, in the second only; with three
  definitions, seven cells), runs
  [`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
  with those as the groups and a fixed reference of people in none of
  them (a `reference` you give is not held fixed unless you set
  `fixed_reference = TRUE`), and returns the result restricted to the
  supplied definitions, so
  [`contrast()`](https://maljahmi.github.io/whocounts/reference/contrast.md),
  [`border_report()`](https://maljahmi.github.io/whocounts/reference/border_report.md),
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) and
  [`definition_table()`](https://maljahmi.github.io/whocounts/reference/definition_table.md)
  work on it. It prints one line with the size of every cell; empty
  cells (one definition inside another) are left out; identical
  definitions, a missing value in a definition column (error with the
  count, except in rows left out by `subset`), or a definition with no
  rows are errors. On the NHIS and GSS replications in
  `validation/replications.md` it gives the same difference and standard
  error as the hand-built groups (-0.068362, SE 0.008303; 0.2784093, SE
  0.0662175).
- [`border_report()`](https://maljahmi.github.io/whocounts/reference/border_report.md)
  on a
  [`compare_definitions()`](https://maljahmi.github.io/whocounts/reference/compare_definitions.md)
  result names the supplied definitions, not the cells.
- [`?boundary_check`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
  says that `strata` and `cluster` work with `weights = NULL`, with an
  example.
  [`?contrast`](https://maljahmi.github.io/whocounts/reference/contrast.md)
  lists the four ways to give a definition (a name, `"official"`, a
  code, a vector of groups), with an example of each.
- [`confint()`](https://rdrr.io/r/stats/confint.html) (and so
  [`tidy_boundary()`](https://maljahmi.github.io/whocounts/reference/tidy_boundary.md)’s
  intervals) shows the official definition as `"official"` in its `name`
  column when it has no name. The stored `results$name` is still `NA`
  for an unnamed definition, so code that tests it is not affected.
- `definition_table(digits = Inf)` or `digits = NULL` returns the
  numbers unrounded.
- The README leads with a short section for the case of two definitions
  you already have.
- [`border_report()`](https://maljahmi.github.io/whocounts/reference/border_report.md)
  says “over 1 definition” (not “1 definitions”) when the border test
  covers one definition.
- `validation/replications.md` has a third replication, long COVID and a
  negative-affect score in the Household Pulse Survey (Blanchflower and
  Bryson 2023; verdict approximate), with
  `validation/replicate_longcovid_pulse.R`. `validation/README.md` gives
  timings with and without replicate weights on about 400,000 rows.
  [`vignette("by-field")`](https://maljahmi.github.io/whocounts/articles/by-field.md)
  has a long COVID entry.

## whocounts 0.6.0

- The package was called boundaryrobust before this version. Only the
  package name changed (library calls,
  [`vignette("whocounts")`](https://maljahmi.github.io/whocounts/articles/whocounts.md),
  `citation("whocounts")`, and the options `whocounts.block_rows` and
  `whocounts.chunk_defs`); all function and class names are as before.
  Earlier entries below keep the old name.
- [`border_report()`](https://maljahmi.github.io/whocounts/reference/border_report.md)
  states the range as the largest and smallest gap when both are on the
  same side of zero (for example “largest gap (farthest below zero)”),
  and names the definition for each interval.
- [`border_report()`](https://maljahmi.github.io/whocounts/reference/border_report.md)
  says which design features the standard errors used: strata and
  clusters, clusters only, strata only, or neither.
- New DESCRIPTION title: “Test Whether a Finding Depends on Who Counts
  in a Group”.
- The Related work section describes specr, multiverse, speccurvieR and
  fitting one model per definition by hand more fully, and the README no
  longer calls definitions “reasonable”.
- With replicate weights the default degrees of freedom are now the rank
  of the replicate-weight matrix minus 1, as in
  [`survey::degf()`](https://rdrr.io/pkg/survey/man/svychisq.html), not
  replicates minus 1. This widens intervals for bootstrap and similar
  replicates built from few clusters; nothing changes when the rank
  equals the number of replicates (the 80 weights of `acs_disability`
  give 79, as before). Estimates and standard errors do not change. `df`
  still overrides. In the simulation’s 20-cluster bootstrap designs,
  joint coverage rose from 88.0-92.0% to 91.8-94.0% and the border
  test’s size fell from 7.2-12.8% to 3.4-7.2%.
- New
  [`border_report()`](https://maljahmi.github.io/whocounts/reference/border_report.md):
  one call that turns a result into plain sentences (official gap, range
  with
  [`range_ci()`](https://maljahmi.github.io/whocounts/reference/range_ci.md)
  intervals, agreement, border test, fragility, reference rule,
  standard-error method) and a table;
  [`print()`](https://rdrr.io/r/base/print.html) shows them,
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws the
  curve, and `file = "report.md"` writes them. It computes nothing new,
  and says in one sentence what it leaves out when there is no joint
  covariance. Existing results are unchanged.
- New
  [`border_fragility()`](https://maljahmi.github.io/whocounts/reference/border_fragility.md):
  the smallest share of the official category whose reclassification
  moves the gap by more than sampling noise.
  [`glance_boundary()`](https://maljahmi.github.io/whocounts/reference/tidy_boundary.md)
  gains a `fragility` column and
  [`summary()`](https://rdrr.io/r/base/summary.html) a line.
- New
  [`average_gap()`](https://maljahmi.github.io/whocounts/reference/average_gap.md):
  the gap averaged over definitions, weighted by each group’s
  probability of belonging, with its standard error from the joint
  covariance.
- New
  [`range_ci()`](https://maljahmi.github.io/whocounts/reference/range_ci.md):
  intervals for the smallest and largest gap over all definitions, from
  the joint band; valid whenever the band covers, and conservative.
- For categories defined by a cutoff:
  [`cut_groups()`](https://maljahmi.github.io/whocounts/reference/cut_groups.md)
  cuts a continuous variable into bands,
  [`nested_definitions()`](https://maljahmi.github.io/whocounts/reference/nested_definitions.md)
  lists the nested definitions, and
  [`keep_definitions()`](https://maljahmi.github.io/whocounts/reference/keep_definitions.md)
  restricts a result to chosen definitions, recomputing the joint band
  and border test. On a restricted result
  [`group_influence()`](https://maljahmi.github.io/whocounts/reference/group_influence.md)
  and
  [`average_gap()`](https://maljahmi.github.io/whocounts/reference/average_gap.md)
  stop, and
  [`decompose_change()`](https://maljahmi.github.io/whocounts/reference/decompose_change.md)
  stops unless every definition in between is kept. The main vignette
  has a worked section.
- New `validation/cross_field.md` and an “On real data” section in the
  README: the check on seven borders (disability, diabetes, obesity
  cutoff, poverty line, unemployment definitions, American Indian and
  Alaska Native, Hispanic origin) in public-domain Census and CDC data.
  The unemployment row’s standard errors are approximate.
- New `validation/replications.md`, `replicate_evangelical_gss.R` and
  `replicate_disability_nhis.R`: two published results rebuilt from
  public files. The GSS 2016 party-identification difference between the
  two evangelical definitions is 0.28 against the corrigendum’s 0.26
  (approximate); the NHIS disability sample could not be rebuilt exactly
  (0.3% over the report), and the package version is run on that close
  rebuild and labeled as not matched.
- New GitHub workflows (R CMD check, pkgdown), `_pkgdown.yml`,
  `CONTRIBUTING.md` and a bug report template. None is part of the built
  package.
- Documentation: the README is rewritten for readers outside the
  author’s field (about 750 words besides code and tables) and opens
  with the disability example; the long checks, speed, estimator and
  related-work sections moved to `validation/README.md`. New vignette
  [`vignette("by-field")`](https://maljahmi.github.io/whocounts/articles/by-field.md)
  with a guide per field (health, economics, demography and political
  science), and a checklist “For your methods section” in
  [`vignette("disability")`](https://maljahmi.github.io/whocounts/articles/disability.md).
  No code changed.
