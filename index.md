# whocounts

Many findings compare one group with everyone else: people with a
disability, people in poverty, the unemployed, Hispanic Americans.
Someone had to decide who counts as being in the group. `whocounts`
tests whether a finding depends on that decision: it measures the gap
under every version of it that you list and shows how far the answer
moves.

Four words used below. The *gap* is the difference between the group and
everyone it is compared with. The *official* definition is the one your
field already uses. The *border* is the line between who is in and who
is out, and people are *moved* when a different definition counts them
differently.

## Two definitions you already have

If you have two or three complete definitions, each a TRUE/FALSE column,
[`compare_definitions()`](https://maljahmi.github.io/whocounts/reference/compare_definitions.md)
gives the gap under each and the difference between them. It builds the
overlapping cells for you.

``` r

library(whocounts)
acs <- transform(acs_disability, sensory = hearing + vision > 0, physical = ambulatory + selfcare + independent > 0)
res <- compare_definitions(acs, "employed", c(Sensory = "sensory", Physical = "physical"), weights = "PWGTP", repweights = paste0("PWGTP", 1:80))
border_report(res, scale = 100, digits = 1, unit = "percentage points")
#> Overlap: 102 in both (Sensory and Physical), 412 in Physical only, 204 in Sensory only; 5,261 in none of them.
#> The official definition (Sensory) gives a gap of -29.9 percentage points (SE 4.5; 95% interval -39.0 to -20.9).
#> The 2 definitions you supplied were compared (Sensory, Physical); the band and the test cover these only.
#> Over these definitions the largest gap (farthest below zero) is -56.0 (Physical) and the smallest (closest to zero) is -29.9 percentage points (Sensory (official)).
#> ...
```

`contrast(res, "Physical", "Sensory")` gives the difference, -26.1
points (SE 5.2): the gap is larger under the physical definition. The
reference is the same people (those in neither) under both.

For many contested groups at once, where every combination is a
definition, use
[`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md),
as below.

## An example: who counts as disabled?

The American Community Survey asks about six kinds of difficulty
(hearing, vision, cognitive, ambulatory, self-care, independent living).
The Census Bureau counts a person as having a disability if any answer
is yes. Other work counts only some. `acs_disability`, shipped with the
package, is Maine in 2024, ages 25 to 61. Six yes/no questions give 64
definitions.

``` r

six <- c("hearing", "vision", "cognitive", "ambulatory", "selfcare", "independent")
res <- boundary_check(acs_disability, outcome = "employed", groups = six, official = six,
                      fixed_reference = TRUE, controls = ~ age + I(age^2) + sex + educ,
                      weights = "PWGTP", repweights = paste0("PWGTP", 1:80), rep_type = "sdr",
                      label = "disability")
```

``` r

border_report(res, scale = 100, digits = 1, unit = "percentage points")
#> The official definition (hearing + vision + cognitive + ambulatory + selfcare + independent) gives a gap of -33.0 percentage points (SE 2.7; 95% interval -38.4 to -27.7).
#> The gap was estimated under 63 of 64 possible definitions.
#> 1 could not be estimated (empty category or reference).
#> Over these definitions the largest gap (farthest below zero) is -68.8 (selfcare) and the smallest (closest to zero) is -19.4 percentage points (hearing).
#> Allowing for the search over definitions, the 95% interval for the lowest gap, whichever definition has it, is [-81.7, -55.8] and for the highest gap [-34.7, -4.1] percentage points.
#> 63 of 63 estimated definitions agree with the official definition on sign and significance at the 95% level, the official one included.
#> Border test: the largest difference from the official definition is -23.2 percentage points (SE 2.8) for selfcare + independent; joint p < 0.0001 over 62 definitions.
#> The smallest reclassification that moves the gap by more than sampling noise is drop hearing, which moves 13.7% of the official category; the gap becomes -36.7 percentage points.
#> The reference group is the same people under every definition.
#> Standard errors use 80 replicate weights, with 79 degrees of freedom for the official definition.
#>
#> | Definition | Gap | SE | 95% CI | People moved (%) |
#> |:--|--:|--:|--:|--:|
#> | official | -33.0 | 2.7 | [-38.4, -27.7] | 0.0 |
```

``` r

plot(res, scale = 100, ylab = "Employment gap, percentage points",
     group_labels = c(hearing = "Hearing", vision = "Vision", cognitive = "Cognitive",
                      ambulatory = "Ambulatory", selfcare = "Self-care",
                      independent = "Independent living"))
```

![The employment gap under each of the 64 definitions of disability,
sorted, with pointwise intervals and the joint band, above a grid of the
difficulties each definition
counts](reference/figures/README-disability.png)

The employment gap under each of the 64 definitions of disability,
sorted, with pointwise intervals and the joint band, above a grid of the
difficulties each definition counts

Under the Census definition (all six difficulties) the adjusted
employment rate is 33.0 percentage points lower than for people with
none. Over the 63 definitions that can be estimated, the gap runs from
19.4 to 68.8 points lower, and dropping hearing alone moves it by more
than sampling noise. `border_report(res, file = "report.md")` writes the
sentences and table to a file. This describes one state and one year; it
is not the effect of disability on work.

## Is this for you?

If your finding compares a group with everyone else and the group’s
border is a choice, yes. Each field has a guide,
[`vignette("by-field")`](https://maljahmi.github.io/whocounts/articles/by-field.md),
with the calls and the checked results
([vignettes/by-field.Rmd](https://maljahmi.github.io/whocounts/vignettes/by-field.Rmd)).

- **Health:** which markers count as diabetes? Where is the BMI cutoff
  for obesity?
- **Economics:** where is the poverty line? Which workers count as
  unemployed (U-3 or U-6)?
- **Demography:** which combinations of race and origin count as
  American Indian and Alaska Native?
- **Political science:** which origins count as Hispanic, or as Middle
  Eastern and North African?

Not for you if:

- your model is neither linear nor a logit (counts, survival,
  multilevel);
- you doubt only the controls, not the group (use a specification-curve
  tool; if you doubt both,
  [`compare_controls()`](https://maljahmi.github.io/whocounts/reference/compare_controls.md)
  shows which moves the answer more);
- you have more than 12 contested groups and want the joint band (the
  limit is 20 groups, without the band).

The package was built for a study of how the border of the Middle
Eastern and North African category changes earnings gaps in the American
Community Survey, where nine groups give 512 definitions.

## Installation

``` r

# install.packages("remotes")
remotes::install_github("Maljahmi/whocounts")
```

## How to read the output

- **Gap:** the difference in the outcome between the group and the
  reference, after any controls.
- **Official definition:** the definition your field or agency uses.
  Every other definition is compared with it.
- **Joint band:** a confidence band that covers the gap under every
  definition at once. It is wider than each definition’s own interval,
  because it allows for having looked at all of them.
- **Border test:** asks whether any definition’s gap differs from the
  official one by more than sampling noise.
- **Fragility:** the smallest share of the official group that would
  have to be reclassified to move the gap by more than sampling noise.
  “Robust up to 32%” means no definition searched moves it by that much,
  up to 32%. In a small sample that can mean only that the data cannot
  tell. Set `min_change` to ignore differences too small to matter.

## Functions

| Function | What it gives |
|:---|:---|
| [`compare_definitions()`](https://maljahmi.github.io/whocounts/reference/compare_definitions.md) | Two or three whole definitions you already have: each gap and the difference between them |
| [`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md) | The gap and standard error under every definition, with the covariance across them |
| [`compare_controls()`](https://maljahmi.github.io/whocounts/reference/compare_controls.md) | The same check under several sets of controls: does the definition or the adjustment move the answer more? |
| [`border_report()`](https://maljahmi.github.io/whocounts/reference/border_report.md) | One call: the main results as plain sentences and a table, optionally written to a `.md` file |
| [`summary()`](https://rdrr.io/r/base/summary.html), [`plot()`](https://rdrr.io/r/graphics/plot.default.html) | The range, the joint band, the border test; a specification curve |
| [`border_fragility()`](https://maljahmi.github.io/whocounts/reference/border_fragility.md) | The smallest reclassification that moves the gap by more than sampling noise |
| [`average_gap()`](https://maljahmi.github.io/whocounts/reference/average_gap.md), [`range_ci()`](https://maljahmi.github.io/whocounts/reference/range_ci.md) | The gap averaged over definitions; intervals for the smallest and largest gap |
| [`contrast()`](https://maljahmi.github.io/whocounts/reference/contrast.md), [`decompose_change()`](https://maljahmi.github.io/whocounts/reference/decompose_change.md) | The difference between two definitions; why the gap moves between them |
| [`breakdown()`](https://maljahmi.github.io/whocounts/reference/breakdown.md), [`breakdown_frontier()`](https://maljahmi.github.io/whocounts/reference/breakdown_frontier.md), [`group_influence()`](https://maljahmi.github.io/whocounts/reference/group_influence.md), [`group_gaps()`](https://maljahmi.github.io/whocounts/reference/group_gaps.md) | Which groups matter and how far the border must move |
| [`definition_table()`](https://maljahmi.github.io/whocounts/reference/definition_table.md), [`tidy_boundary()`](https://maljahmi.github.io/whocounts/reference/tidy_boundary.md), [`glance_boundary()`](https://maljahmi.github.io/whocounts/reference/tidy_boundary.md), [`confint()`](https://rdrr.io/r/stats/confint.html), [`vcov()`](https://rdrr.io/r/stats/vcov.html) | Tables and intervals for a paper |
| [`cut_groups()`](https://maljahmi.github.io/whocounts/reference/cut_groups.md), [`nested_definitions()`](https://maljahmi.github.io/whocounts/reference/nested_definitions.md), [`keep_definitions()`](https://maljahmi.github.io/whocounts/reference/keep_definitions.md) | Categories defined by a cutoff (a poverty line, a BMI cutoff) |
| [`in_any()`](https://maljahmi.github.io/whocounts/reference/in_any.md) | Membership when a person can qualify through several variables |

The guides are on the [help
site](https://maljahmi.github.io/whocounts/articles/index.html); to have
them in R as well, install with `build_vignettes = TRUE`.
[`vignette("plain-r")`](https://maljahmi.github.io/whocounts/articles/plain-r.md)
explains each function next to the ordinary R code it replaces.
[`vignette("whocounts")`](https://maljahmi.github.io/whocounts/articles/whocounts.md)
walks through every function on simulated data.
[`vignette("overlapping-markers")`](https://maljahmi.github.io/whocounts/articles/overlapping-markers.md)
is a worked example with a 0/1 outcome and replicate weights.
[`vignette("disability")`](https://maljahmi.github.io/whocounts/articles/disability.md)
is the example above in full, with a checklist for a methods section.

## Using it with an AI assistant

The help site has a plain-text index for AI tools at
<https://maljahmi.github.io/whocounts/llms.txt>. The package also ships
a skill file that tells an assistant when to use it, which function to
call and what not to claim. This prints its location, so you can copy
the folder to where your assistant keeps skills:

``` r

system.file("skills", "whocounts", package = "whocounts")
```

## Limits

- A definition with fewer than 10 people in the group or the comparison
  group is not estimated (`min_n`), because its standard error would be
  far too small.
- 2^K definitions are 2^K tests. Report the whole range or the joint
  band, not the definition you prefer.
- Up to 20 groups; the covariance across definitions, and so the joint
  band, stops at 12 (4,096 definitions). Splitting a group doubles the
  number of definitions.
- Linear models, and logit models for a 0/1 outcome (`model = "logit"`,
  slower). `fe` takes one fixed-effect dimension.
- Few clusters are a problem. A category that sits in few clusters gets
  wider intervals, from its own degrees of freedom (clusters minus
  strata for every definition, as before 0.3.2, covered the true gap
  only 88.9% of the time in one simulation). With 20 clusters the joint
  band covered as little as 90.4%.
- With controls, a gap is a regression coefficient, which weights groups
  by more than their population shares. `fixed_reference = TRUE` holds
  the reference still. See “What the gap averages” in
  [`?boundary_check`](https://maljahmi.github.io/whocounts/reference/boundary_check.md).
- Public files without a sample design, such as the CPS basic monthly
  file, give only approximate standard errors.

What the package estimates, how it was checked (against
[`survey::svyglm()`](https://rdrr.io/pkg/survey/man/svyglm.html) and
simulations, including 88.9% under-coverage and the approximate CPS
standard errors), speed, and related work are in
[validation/README.md](https://maljahmi.github.io/whocounts/validation/README.md).
The check on seven borders in U.S. government data is in
[validation/cross_field.md](https://maljahmi.github.io/whocounts/validation/cross_field.md).

## Citation

``` r

citation("whocounts")
```
