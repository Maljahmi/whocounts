# Estimate a gap under every way of drawing a category's border

`boundary_check()` switches each contested group in and out of a
category and estimates the gap between the category and a reference
group under every resulting definition: \\2^K\\ definitions for \\K\\
contested groups. Each gap is the coefficient on category membership in
a weighted least-squares regression of `outcome` (or, for a 0/1 outcome,
comes from a logit model if you ask for one), with optional controls and
fixed effects, and has a design-based standard error for stratified,
clustered samples or for replicate weights.

## Usage

``` r
boundary_check(
  data = NULL,
  outcome,
  groups,
  official,
  reference = NULL,
  core = NULL,
  controls = NULL,
  fe = NULL,
  weights = NULL,
  strata = NULL,
  cluster = NULL,
  repweights = NULL,
  rep_type = c("sdr", "jk1", "brr", "fay", "bootstrap", "other"),
  rep_scale = NULL,
  rep_rscales = NULL,
  rep_mse = TRUE,
  rep_rho = NULL,
  subset = NULL,
  describe = NULL,
  named = NULL,
  joint = NULL,
  fixed_reference = FALSE,
  df = NULL,
  label = "category",
  check = TRUE,
  verbose = TRUE,
  design = NULL,
  model = c("linear", "logit"),
  effect = c("difference", "log_odds"),
  min_n = 10
)
```

## Arguments

- data:

  A data frame with one row per person or unit. May be left out when
  `design` is given.

- outcome:

  Name of the outcome column, numeric or TRUE/FALSE.

- groups:

  Names of logical (or 0/1) columns, one per contested group: `TRUE` if
  the row belongs to that group. The column names become the group
  names. At most 20 groups.

- official:

  Which of `groups` the official (baseline) definition switches on. Use
  `character(0)` if the official definition is the core alone.

- reference:

  Name of a logical column: rows that are in the reference group
  whenever they are outside the category. `NULL` (the default) means
  everyone who is not in the category, the same as a column that is
  `TRUE` on every row. With `fixed_reference = TRUE`, it means everyone
  who is in no contested group and not in the core.

- core:

  Name of a logical column: rows that are in the category under every
  definition. `NULL` (the default) means no core.

- controls:

  Control variables, as a one-sided formula such as
  `~ age + I(age^2) + factor(educ)` or a character vector of terms.
  `NULL` (the default) gives raw gaps.

- fe:

  Name of a column (or several, which are interacted) defining fixed
  effects, such as survey year. The gap then compares the category and
  the reference within fixed-effect cells.

- weights:

  Name of the weight column. `NULL` gives every row weight 1 (an
  unweighted analysis). `strata` and `cluster` still apply with
  `weights = NULL`, as in a survey whose published design variables are
  used without weights; see the last example.

- strata, cluster:

  Names of the stratum and cluster (primary sampling unit) columns.
  `NULL` means a single stratum, or each row its own cluster.

- repweights:

  Names of replicate weight columns, for example
  `paste0("REPWTP", 1:80)`. Use either these or `strata` and `cluster`.

- rep_type:

  Kind of replicate weights, which sets the default `rep_scale`:
  `"sdr"`, `"jk1"`, `"brr"`, `"fay"`, `"bootstrap"`, or `"other"`. Say
  which; see Standard errors.

- rep_scale, rep_rscales:

  Overall and per-replicate multipliers in the replicate variance.
  `rep_rscales` defaults to 1 for every replicate.

- rep_mse:

  If `TRUE` (the default), center the replicate variance at the
  full-sample estimate; if `FALSE`, at the mean of the replicates.

- rep_rho:

  Fay's coefficient, for `rep_type = "fay"`.

- subset:

  Rows to estimate on: a logical vector with one value per row, or the
  name of a logical column. Rows outside it still count toward the
  survey design.

- describe:

  Variables to summarize in the category under every definition, as a
  character vector or a one-sided formula such as `~ foreign + educ`.
  Numeric and logical variables give a weighted mean; factors and
  character variables give the share in each level. Missing values are
  left out variable by variable.

- named:

  Definitions to label in the output: a named list, each element a
  character vector of the groups that definition switches on.

- joint:

  Estimate the covariance across all definitions, for the simultaneous
  band and
  [`contrast()`](https://maljahmi.github.io/whocounts/reference/contrast.md)
  between any two definitions. `NULL` (the default) decides by the
  number of definitions; see Joint inference.

- fixed_reference:

  If `TRUE`, the reference is only the `reference` rows that belong to
  no contested group, so it is the same under every definition. The
  default, `FALSE`, lets a group that is switched off join the reference
  when its rows qualify.

- df:

  Degrees of freedom for confidence intervals and tests. `NULL` (the
  default) gives each definition its own, at most clusters minus strata,
  or, with replicate weights, the rank of those weights minus 1 for all;
  see Degrees of freedom. Use `Inf` for normal critical values.

- label:

  What to call the category in printed output.

- check:

  If `TRUE` (the default), refit the official definition and the
  definition with every group switched on directly, row by row, and warn
  if the fast algebra disagrees.

- verbose:

  If `TRUE`, report dropped rows and progress.

- design:

  A survey design from the 'survey' package, in place of `weights`,
  `strata`, `cluster`, and the replicate arguments; see Survey design
  objects.

- model:

  `"linear"` (the default) or, for a 0/1 outcome, `"logit"`; see Logit
  models.

- effect:

  With `model = "logit"`, what each gap is: `"difference"` (the
  default), the average difference in predicted probability, or
  `"log_odds"`, the coefficient, whose exponential is the odds ratio.

- min_n:

  Smallest number of people (rows with positive weight) the category and
  the reference must each have. A definition below it is not estimated,
  with a warning; see Small groups.

## Value

An object of class `boundary_check`: a list whose `results` element is a
data frame with one row per definition, ordered by `code` (the sum of
\\2^{k-1}\\ over the groups \\k\\ the definition switches on). Its
columns are `code`; one 0/1 column per group; `gap`, `se`, and `t`; `df`
(its degrees of freedom); `n_category` and `n_reference` (rows);
`pop_category` and `pop_reference` (sums of weights); one `mean_` column
per described variable or level; `n_changes` (border decisions that
differ from the official definition); `moved` (weighted people moved
into or out of the category, as a share of the official category);
`official`; `name` (from `named`); and `change` (the definition in
words, relative to the official one). The list also holds `group_gaps`
(see
[`group_gaps()`](https://maljahmi.github.io/whocounts/reference/group_gaps.md)),
the covariances, the replicate estimates if any, the direct refits
(`check`), and the settings used. See
[summary()](https://maljahmi.github.io/whocounts/reference/summary.boundary_check.md),
[plot()](https://maljahmi.github.io/whocounts/reference/plot.boundary_check.md),
[confint()](https://maljahmi.github.io/whocounts/reference/confint.boundary_check.md),
[`contrast()`](https://maljahmi.github.io/whocounts/reference/contrast.md),
[`decompose_change()`](https://maljahmi.github.io/whocounts/reference/decompose_change.md),
[`breakdown()`](https://maljahmi.github.io/whocounts/reference/breakdown.md),
[`breakdown_frontier()`](https://maljahmi.github.io/whocounts/reference/breakdown_frontier.md),
[`group_gaps()`](https://maljahmi.github.io/whocounts/reference/group_gaps.md),
and
[`group_influence()`](https://maljahmi.github.io/whocounts/reference/group_influence.md).

## Who is in the category and the reference

A row is in the category under a definition if it is in the core or
belongs to any group the definition switches on. A row can belong to
several groups, for example through a first and a second ancestry. A row
outside the category is in the reference group if `reference` is `TRUE`
for it, and otherwise leaves the sample (with `reference = NULL`, every
row outside the category is in the reference). People switched out of
the category therefore join the reference only when they qualify for it
(for example, when they also report White race), so the reference
shrinks as the category grows. For a fixed reference, set `reference` to
`TRUE` only for rows that are in no contested group and not in the core.

With `fixed_reference = TRUE`, rows that belong to any contested group
are never in the reference: a group that is switched off leaves the
sample, so every definition is compared with the same people.

## What the gap averages

With controls, a regression coefficient on category membership is not
the population-share average of the groups' own gaps. Least squares
gives more weight to groups whose membership the controls predict poorly
(Angrist, 1998; Aronow and Samii, 2016; Sloczynski, 2022), and with the
default reference a group that is switched off moves into the comparison
group. A gap can therefore move between definitions for three reasons:
who joined the category, who joined or left the reference, and how the
regression reweights everyone.
[`decompose_change()`](https://maljahmi.github.io/whocounts/reference/decompose_change.md)
separates the first two; `fixed_reference = TRUE` removes the second;
and
[`group_gaps()`](https://maljahmi.github.io/whocounts/reference/group_gaps.md)
reports each group's own gap against the fixed reference, which no
definition changes.

## Standard errors

With `strata` and `cluster` (or neither), the standard errors use Taylor
linearization for a stratified, clustered design, the estimator
[`survey::svyglm()`](https://rdrr.io/pkg/survey/man/svyglm.html) uses:
clusters are nested in strata, there is no finite population correction,
and a stratum with a single cluster is centered at the grand mean
(`options(survey.lonely.psu = "adjust")`). Confidence intervals and
tests use a t distribution; see Degrees of freedom. The design is built
from every row of `data`; rows outside a definition's sample contribute
zero, which is how `survey::subset()` treats a subpopulation.

With `repweights`, every definition is re-estimated with each replicate
weight and the variance is
`rep_scale * sum(rep_rscales * (replicate - center)^2)`, centered at the
full-sample estimate when `rep_mse = TRUE` (the Census Bureau's practice
for the ACS) and at the mean of the replicates otherwise. The defaults
for `rep_scale` follow `rep_type`: `4 / R` for successive-difference
weights (`"sdr"`, the ACS and CPS), `(R - 1) / R` for `"jk1"`, `1 / R`
for `"brr"`, `1 / (R (1 - rho)^2)` for `"fay"` (balanced repeated
replication with Fay's coefficient `rep_rho`), and `1 / (R - 1)` for
`"bootstrap"`, with `R` replicates. The standard errors match
[`survey::svrepdesign()`](https://rdrr.io/pkg/survey/man/svrepdesign.html)
with the same settings. If you give replicate weights and neither
`rep_type` nor `rep_scale`, `"sdr"` is assumed, with a message: the
wrong type gives standard errors that are off by a constant factor. For
a stratified jackknife (JKn), use `rep_type = "other"` with `rep_scale`
and `rep_rscales`, and set `df` to clusters minus strata. Negative
replicate weights, which the ACS has, are used as they are, with their
sign, as the Census Bureau directs;
[`survey::svyglm()`](https://rdrr.io/pkg/survey/man/svyglm.html) instead
leaves those rows out of the replicate, so its standard errors differ
slightly. If the main weights were rescaled (for example, a subsample's
weights multiplied up), rescale the replicate weights the same way.

## Logit models

With `model = "logit"`, each definition gets its own weighted logistic
regression of the 0/1 outcome on membership, the controls and the fixed
effects (as indicators, at most 50 levels). With `effect = "difference"`
the gap is the average, over the people in that definition's sample, of
the predicted probability if in the category minus the predicted
probability if not, holding their controls as they are. This is on the
same scale as the linear model's gap. With `effect = "log_odds"` it is
the coefficient; `tidy_boundary(exponentiate = TRUE)` gives odds ratios.

Prefer the difference when you compare definitions. With controls, an
odds ratio also moves with how much outcome variation is left
unexplained, so two definitions can have different odds ratios although
the probabilities differ by the same amount (Mood, 2010).

Standard errors use the same design as the linear model. For the
difference they include the sampling of the people averaged over, so
they can be a little different from software that treats those people as
fixed. A definition in which everyone, or no one, on one side has the
outcome has no finite odds ratio and is reported as not estimable. Every
definition is fitted separately, so this is slower than the linear
model, most of all with many replicate weights and controls that take
many values. The by-side part of
[`decompose_change()`](https://maljahmi.github.io/whocounts/reference/decompose_change.md)
is not available.

## Survey design objects

`design` takes a design from
[`survey::svydesign()`](https://rdrr.io/pkg/survey/man/svydesign.html)
or a replicate design from
[`survey::svrepdesign()`](https://rdrr.io/pkg/survey/man/svrepdesign.html)
or
[`survey::as.svrepdesign()`](https://rdrr.io/pkg/survey/man/as.svrepdesign.html).
The data are the design's own, unless `data` is also given, which must
have the same rows in the same order (for example, with group columns
added).

From a `svydesign()` design come the weights and the first stage's
strata and clusters; later stages are not used, and a message says so. A
design with a finite population correction, a two-phase design, a
calibrated, post-stratified, or raked design, and a subset that has lost
sampled clusters are errors. To estimate on part of the sample, give the
full design and use `subset`.

From a replicate design come the full-sample and replicate weights,
`scale`, `rscales`, and `mse`. A replicate design calibrated after the
replicates were made is accepted, since its replicate weights carry the
calibration. The degrees of freedom are computed from the replicate
weights as with `repweights`; see Degrees of freedom. A `degf` set by
hand on the design is not read; pass it as `df`.

## Degrees of freedom

The design degrees of freedom are clusters minus strata. A gap for a
category that sits in a few clusters has fewer: clusters with no one
from the category add nothing to what is known about it, and intervals
built on the full design degrees of freedom are then too narrow. So with
linearization each definition gets its own degrees of freedom. Count, in
each stratum, the clusters that hold someone from the category, but at
most the stratum's clusters minus one, and add over strata; do the same
for the reference; and take the smaller of the two, never below 1. When
every cluster holds both sides this is clusters minus strata. It is a
counting rule, not an estimate, in the spirit of the usual advice for
subpopulations (Korn and Graubard, 1999). The column `df` of the results
shows it,
[`group_gaps()`](https://maljahmi.github.io/whocounts/reference/group_gaps.md)
uses the same rule for each group, a difference between two definitions
uses the smaller of their two, and the joint band scales each definition
by its own. With replicate weights the degrees of freedom are the same
for every definition, because the clusters are not known: the numerical
rank of the replicate-weight matrix minus 1, at most replicates minus
one, as [`survey::degf()`](https://rdrr.io/pkg/survey/man/svychisq.html)
counts them. With bootstrap or balanced repeated replicates of few
clusters the rank, and so the degrees of freedom, is far below the
number of replicates. (Before 0.6.0 it was always replicates minus one.)
Setting `df` uses that number everywhere.

## Small groups

The standard error of a gap for a group of one is too small, because one
person shows no variation, and with a handful of people it is still too
small. In simulations with no true gap, a group of one was "significant"
at the 5% level in most samples, and it carried the joint tests with it.
So definitions with fewer than `min_n` people on either side are left
out: their gaps are `NA`, and the band and tests skip them. The default
of 10 removes the worst cases, not every distortion; with 10 to 30
people read the result with care. `min_n = 1` estimates everything, as
versions before 0.8.0 did.

## Joint inference

The \\2^K\\ gaps come from the same data, so they are correlated. With
`joint = TRUE`, `boundary_check()` also estimates their covariance,
which gives a simultaneous confidence band over every definition (see
[confint()](https://maljahmi.github.io/whocounts/reference/confint.boundary_check.md)),
standard errors for the difference between any two definitions
([`contrast()`](https://maljahmi.github.io/whocounts/reference/contrast.md)),
and a test of whether the gap differs across definitions by more than
sampling noise
([summary()](https://maljahmi.github.io/whocounts/reference/summary.boundary_check.md)).
With linearization this costs one more product per block of rows,
roughly the number of clusters times \\4^K\\ operations, so the default
(`joint = NULL`) turns it on for up to 512 definitions. With replicate
weights it is nearly free and is on for up to 4,096. The covariance
among the official and named definitions is always estimated.

## How it is fast

The rows are read once into totals by cell (a fixed-effect level crossed
with a combination of groups). Each definition's regression is solved
from those totals, with the fixed effects partialled out, so nothing is
refit from scratch. One more pass over the rows gives every definition's
standard error at once.

## Multiple testing

\\2^K\\ definitions are \\2^K\\ tests. Report the whole range, or use
the joint band; do not pick the definition that gives the answer you
want.

## References

Korn, E. L., and Graubard, B. I. (1999). *Analysis of Health Surveys*.
Wiley.

Angrist, J. D. (1998). Estimating the labor market impact of voluntary
military service using Social Security data on military applicants.
*Econometrica*, 66(2), 249–288.

Aronow, P. M., and Samii, C. (2016). Does regression produce
representative estimates of causal effects? *American Journal of
Political Science*, 60(1), 250–267.

Mood, C. (2010). Logistic regression: Why we cannot do what we think we
can do, and what we can do about it. *European Sociological Review*,
26(1), 67–82.

Sloczynski, T. (2022). Interpreting OLS estimands when treatment effects
are heterogeneous: Smaller groups get larger weights. *Review of
Economics and Statistics*, 104(3), 501–509.

## Examples

``` r
d <- toy_survey
contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
d$core <- in_any(d, c("origin1", "origin2"), "Coast")

res <- boundary_check(d, outcome = "logwage", groups = contested,
                      official = c("Delta", "Hills"), reference = "white",
                      core = "core", controls = ~ age + I(age^2) + female + educ,
                      fe = "year", weights = "weight", strata = "stratum",
                      cluster = "household", describe = ~ female + educ,
                      named = list(Wide = contested), label = "Coastal")
#> Rows left out for missing values: 289 (outcome)
#> 5 contested groups, 32 definitions, 1,454 rows in 65 cells; estimating the covariance across definitions
res
#> Boundary check for Coastal: 32 definitions from 5 contested groups
#> Outcome logwage; controls ~age + I(age^2) + female + educ; fixed effects year; 1,454 rows; 1,200 clusters in 30 strata
#> Official definition (core + Delta + Hills): gap -0.045 (SE 0.032)
#> Every definition: -0.068 to 0.027; 28 of 32 agree with the official one on sign and significance (not significant)
#> Joint 95% band: critical value 2.77
summary(res)
#> Official definition: -0.04 (SE 0.03). Conclusion at the 95% level: not significant.
#> Definitions checked: 32. Gap ranges from -0.07 to +0.03.
#> The reference group changes with the definition: a group that is switched off joins it when its rows qualify.
#> 28 of 32 agree with the official definition on sign and significance.
#> No definition's gap differs from the official one by more than sampling noise.
#> Border fragility: none; no definition, moving up to 121.1% of the official category, differs by more than sampling noise.
#> Joint 95% band over all definitions: critical value 2.77 (pointwise 1.97); it excludes zero for 0 of 32.
#> Does the border matter? Largest difference from the official definition: +0.05 (SE 0.02) for core + Hills; joint p = 0.2799 over 31 definitions.
#> Named definitions:
#>   Wide -0.05 (SE 0.03)
#> Average change in the gap from including each group, over all definitions:
#>   Delta   -0.04
#>   Islands -0.03
#>   Steppe  +0.01
#>   Plains  +0.00
#>   Hills   -0.00
#> Each group's own gap against the fixed reference (rows in no group):
#>   core    +0.01 (SE 0.04)
#>   Delta   -0.12 (SE 0.05)
#>   Hills   -0.05 (SE 0.05)
#>   Islands -0.14 (SE 0.05)
#>   Plains  -0.02 (SE 0.05)
#>   Steppe  -0.01 (SE 0.06)
#> Size and makeup of the category (official; lowest to highest over definitions):
#>   pop_category           49,951; 20,684 to 83,385
#>   mean_female            0.455; 0.450 to 0.533
#>   mean_educ=less than HS 0.078; 0.067 to 0.106
#>   mean_educ=HS           0.348; 0.300 to 0.376
#>   mean_educ=some college 0.275; 0.263 to 0.295
#>   mean_educ=BA+          0.299; 0.269 to 0.313
#> Every definition is a separate test: report the whole range, or the joint band, not the definition you prefer.

# Unweighted, but with the design: strata and clusters work with weights = NULL
boundary_check(d, outcome = "logwage", groups = contested,
               official = c("Delta", "Hills"), reference = "white",
               core = "core", strata = "stratum", cluster = "household",
               verbose = FALSE)
#> Boundary check for category: 32 definitions from 5 contested groups
#> Outcome logwage; no controls; no fixed effects; 1,454 rows; 1,200 clusters in 30 strata
#> Official definition (core + Delta + Hills): gap -0.029 (SE 0.033)
#> Every definition: -0.053 to 0.048; 32 of 32 agree with the official one on sign and significance (not significant)
#> Joint 95% band: critical value 2.78

# A 0/1 outcome with a logit model: gaps are differences in probability
six <- c("hearing", "vision", "cognitive", "ambulatory", "selfcare", "independent")
boundary_check(acs_disability, "employed", groups = six[1:3], official = six[1:3],
               fixed_reference = TRUE, controls = ~ age + sex, weights = "PWGTP",
               model = "logit", verbose = FALSE)
#> Boundary check for category: 8 definitions from 3 contested groups
#> Outcome employed; controls ~age + sex; no fixed effects; 5,979 rows; 5,979 clusters in 1 strata
#> Gaps are average differences in predicted probability from a logit model for each definition.
#> Official definition (hearing + vision + cognitive): gap -0.336 (SE 0.028)
#> Every definition: -0.386 to -0.210; 7 of 8 agree with the official one on sign and significance (significant, category lower)
#> Joint 95% band: critical value 2.52
```
