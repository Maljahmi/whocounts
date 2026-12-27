---
name: whocounts
description: Use the R package whocounts to test whether a group difference (a gap in an outcome between a group and everyone else) depends on how the group is defined. Use when the definition of a group, category, diagnosis, threshold or identity is disputed or has several versions, for example disability, poverty line, race or ethnicity coding, obesity cutoff, unemployment (U-3 or U-6), long COVID, religion, or when someone asks for a robustness check on who is counted, with or without survey weights.
---

# whocounts

Install: `remotes::install_github("Maljahmi/whocounts")`. Full docs as text: https://maljahmi.github.io/whocounts/llms.txt

## Is it the right tool?

Yes, if an outcome is compared between a group and a reference, and who is in the group is a choice.

No, if:

- there is one undisputed definition: use `lm()` or `survey::svyglm()`;
- the model is not linear or logit (counts, survival, multilevel);
- only the choice of controls or model is in doubt: use a specification-curve package. If both the group and the controls are in doubt, use `compare_controls()`.

## Which function

| Situation | Call |
|:--|:--|
| Two or three complete definitions, each a TRUE/FALSE column | `compare_definitions()` |
| Several parts that can each be counted or not | `boundary_check()` |
| A cutoff on a number | `cut_groups()`, `boundary_check()`, then `keep_definitions(res, nested_definitions(...))` |
| Definitions and control sets both in doubt | `compare_controls()` |
| 0/1 outcome, logit wanted | add `model = "logit"` |

## Steps

1. Make one TRUE/FALSE column per contested part. No missing values: decide how to treat them and tell the user.
2. Ask the user, if it is not clear, which definition is the official one and who the reference group is. Do not guess these silently.
3. Run it:

```r
library(whocounts)
parts <- c("hearing", "vision", "cognitive", "ambulatory", "selfcare", "independent")
res <- boundary_check(acs_disability, outcome = "employed", groups = parts, official = parts,
                      fixed_reference = TRUE, controls = ~ age + sex + educ,
                      weights = "PWGTP", repweights = paste0("PWGTP", 1:80), rep_type = "sdr")
border_report(res, scale = 100, unit = "percentage points")
```

4. Follow up with `contrast()` for one pair, `group_gaps()` for each part, `border_fragility()` for how little change matters, and `plot()`.

## Rules

- Use the survey design. Give `weights`, plus either `repweights` with the right `rep_type`, or `strata` and `cluster`. The wrong `rep_type` gives wrong standard errors. Never drop rows before the call to take a subgroup; use `subset`.
- Report the whole range or the joint band. Never report only the definition with the preferred answer.
- `fixed_reference = TRUE` keeps the comparison group the same people. With the default `FALSE`, people switched out of the group can join the reference.
- A gap is a difference, not a causal effect.
- With a logit, compare definitions on the default probability scale, not on odds ratios.
- "Not significant" for a difference between definitions does not show that the definitions agree.
- Definitions with fewer than 10 people on a side are left out (`min_n`). Do not lower it to get a result.
- At most 20 parts, and 12 with the joint band.
