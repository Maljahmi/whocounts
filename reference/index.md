# Package index

## Estimate every definition

- [`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
  : Estimate a gap under every way of drawing a category's border
- [`compare_definitions()`](https://maljahmi.github.io/whocounts/reference/compare_definitions.md)
  : Compare two or three whole definitions of a group
- [`compare_controls()`](https://maljahmi.github.io/whocounts/reference/compare_controls.md)
  [`print(`*`<control_check>`*`)`](https://maljahmi.github.io/whocounts/reference/compare_controls.md)
  : Does the answer depend on who counts, or on the controls?
- [`in_any()`](https://maljahmi.github.io/whocounts/reference/in_any.md)
  : Flag rows where any of several columns takes one of the given values

## Report the results

- [`border_report()`](https://maljahmi.github.io/whocounts/reference/border_report.md)
  [`print(`*`<border_report>`*`)`](https://maljahmi.github.io/whocounts/reference/border_report.md)
  [`plot(`*`<border_report>`*`)`](https://maljahmi.github.io/whocounts/reference/border_report.md)
  : A plain report of one result, in one call
- [`summary(`*`<boundary_check>`*`)`](https://maljahmi.github.io/whocounts/reference/summary.boundary_check.md)
  [`print(`*`<summary.boundary_check>`*`)`](https://maljahmi.github.io/whocounts/reference/summary.boundary_check.md)
  [`print(`*`<boundary_check>`*`)`](https://maljahmi.github.io/whocounts/reference/summary.boundary_check.md)
  [`as.data.frame(`*`<boundary_check>`*`)`](https://maljahmi.github.io/whocounts/reference/summary.boundary_check.md)
  [`coef(`*`<boundary_check>`*`)`](https://maljahmi.github.io/whocounts/reference/summary.boundary_check.md)
  : Summarize, print, or extract a boundary check
- [`plot(`*`<boundary_check>`*`)`](https://maljahmi.github.io/whocounts/reference/plot.boundary_check.md)
  : Plot every definition's gap
- [`definition_table()`](https://maljahmi.github.io/whocounts/reference/definition_table.md)
  : A table of definitions for a paper
- [`tidy_boundary()`](https://maljahmi.github.io/whocounts/reference/tidy_boundary.md)
  [`glance_boundary()`](https://maljahmi.github.io/whocounts/reference/tidy_boundary.md)
  [`tidy(`*`<boundary_check>`*`)`](https://maljahmi.github.io/whocounts/reference/tidy_boundary.md)
  [`glance(`*`<boundary_check>`*`)`](https://maljahmi.github.io/whocounts/reference/tidy_boundary.md)
  : One row per definition, in the broom style
- [`confint(`*`<boundary_check>`*`)`](https://maljahmi.github.io/whocounts/reference/confint.boundary_check.md)
  : Confidence intervals for every definition, pointwise or joint
- [`vcov(`*`<boundary_check>`*`)`](https://maljahmi.github.io/whocounts/reference/vcov.boundary_check.md)
  : Covariance of the gaps across definitions

## Compare definitions

- [`contrast()`](https://maljahmi.github.io/whocounts/reference/contrast.md)
  : The difference in the gap between two definitions
- [`decompose_change()`](https://maljahmi.github.io/whocounts/reference/decompose_change.md)
  [`print(`*`<boundary_decomposition>`*`)`](https://maljahmi.github.io/whocounts/reference/decompose_change.md)
  : Why the gap moves between two definitions
- [`group_gaps()`](https://maljahmi.github.io/whocounts/reference/group_gaps.md)
  : Each group's own gap against a fixed reference
- [`group_influence()`](https://maljahmi.github.io/whocounts/reference/group_influence.md)
  : How much each group moves the gap

## How far must the border move

- [`breakdown()`](https://maljahmi.github.io/whocounts/reference/breakdown.md)
  : The smallest change to the border that alters the conclusion
- [`breakdown_frontier()`](https://maljahmi.github.io/whocounts/reference/breakdown_frontier.md)
  : How far the border must move to change the gap by a given amount
- [`border_fragility()`](https://maljahmi.github.io/whocounts/reference/border_fragility.md)
  : How little reclassification moves the gap by more than sampling
  noise

## Summaries over all definitions

- [`average_gap()`](https://maljahmi.github.io/whocounts/reference/average_gap.md)
  : The gap averaged over definitions
- [`range_ci()`](https://maljahmi.github.io/whocounts/reference/range_ci.md)
  : Intervals for the smallest and the largest gap over all definitions

## Categories defined by a cutoff

- [`cut_groups()`](https://maljahmi.github.io/whocounts/reference/cut_groups.md)
  : Bands of a continuous variable, for a category defined by a cutoff
- [`nested_definitions()`](https://maljahmi.github.io/whocounts/reference/nested_definitions.md)
  : The nested definitions of ordered groups
- [`keep_definitions()`](https://maljahmi.github.io/whocounts/reference/keep_definitions.md)
  : Restrict a boundary check to some of its definitions

## Data

- [`toy_survey`](https://maljahmi.github.io/whocounts/reference/toy_survey.md)
  : A small simulated survey for the examples
- [`acs_disability`](https://maljahmi.github.io/whocounts/reference/acs_disability.md)
  : Disability and employment in Maine, from the 2024 American Community
  Survey

## Package

- [`whocounts`](https://maljahmi.github.io/whocounts/reference/whocounts-package.md)
  [`whocounts-package`](https://maljahmi.github.io/whocounts/reference/whocounts-package.md)
  : whocounts: Test Whether a Finding Depends on Who Counts in a Group
