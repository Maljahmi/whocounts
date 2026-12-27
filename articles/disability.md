# Disability and employment: which difficulties count?

``` r

library(whocounts)
```

The American Community Survey (ACS) asks about six kinds of difficulty:
hearing, vision, cognitive, ambulatory, self-care, and independent
living. The Census Bureau’s standard definition counts a person as
having a disability if any answer is yes. Other work counts only some of
them. How much does the employment gap depend on that choice?

`acs_disability` holds civilians aged 25 to 61, not in institutions,
from the ACS 2024 1-year public-use file for Maine. **It is one state
and one year, for illustration.** A gap here is a description of a
difference in employment, not an estimate of what disability causes.

``` r

head(acs_disability[, 1:11])
#>   hearing vision cognitive ambulatory selfcare independent employed age    sex
#> 1   FALSE  FALSE     FALSE      FALSE    FALSE       FALSE        1  61   male
#> 2   FALSE  FALSE     FALSE      FALSE    FALSE       FALSE        1  32   male
#> 3   FALSE  FALSE     FALSE      FALSE    FALSE       FALSE        1  35 female
#> 4   FALSE  FALSE      TRUE       TRUE    FALSE        TRUE        0  32 female
#> 5   FALSE  FALSE      TRUE      FALSE    FALSE        TRUE        0  31 female
#> 6   FALSE  FALSE     FALSE      FALSE    FALSE       FALSE        1  51   male
#>                        educ PWGTP
#> 1        high school or GED     1
#> 2 some college or associate    35
#> 3      bachelor's or higher    55
#> 4        high school or GED     7
#> 5 some college or associate    12
#> 6     less than high school     3
six <- c("hearing", "vision", "cognitive", "ambulatory", "selfcare", "independent")
colSums(acs_disability[six])
#>     hearing      vision   cognitive  ambulatory    selfcare independent 
#>         177         152         524         299         120         359
table(difficulties = rowSums(acs_disability[six]))
#> difficulties
#>    0    1    2    3    4    5    6 
#> 5061  491  239  112   57   16    3
```

## Every definition

The six questions give 64 definitions. There is no core: no one counts
as having a disability under every definition. The official definition
switches all six on. The reference is fixed at people with no difficulty
of any kind, so every definition is compared with the same people, and a
person whose only difficulties are switched off leaves the sample. The
models adjust for age, sex, and education, and the standard errors use
the 80 replicate weights.

``` r

res <- boundary_check(acs_disability, outcome = "employed", groups = six, official = six,
                      fixed_reference = TRUE, controls = ~ age + I(age^2) + sex + educ,
                      weights = "PWGTP", repweights = paste0("PWGTP", 1:80), rep_type = "sdr",
                      named = list(Sensory = c("hearing", "vision"),
                                   Physical = c("ambulatory", "selfcare"),
                                   Cognitive = "cognitive",
                                   `No hearing` = setdiff(six, "hearing")),
                      label = "disability", verbose = FALSE)
summary(res, scale = 100)
#> Official definition: -33.05 (SE 2.69). Conclusion at the 95% level: significant, disability lower.
#> Definitions checked: 64. Gap ranges from -68.76 to -19.38.
#> The reference group is the same rows under every definition.
#> 63 of 64 agree with the official definition on sign and significance.
#> 1 could not be estimated (empty or very small category or reference).
#> Smallest change that moves the gap by more than sampling noise (fewest people moved and fewest decisions): drop hearing. 1 decision, 14% of the official category moved; gap -36.74, gap below the official one.
#> Border fragility: 13.7% of the official category (see border_fragility()).
#> Joint 95% band over all definitions: critical value 2.88 (pointwise 1.99); it excludes zero for 63 of 64.
#> Does the border matter? Largest difference from the official definition: -23.19 (SE 2.80) for selfcare + independent; joint p < 0.0001 over 62 definitions.
#> Named definitions:
#>   Sensory    -26.10 (SE 4.41)
#>   Cognitive  -34.67 (SE 3.65)
#>   Physical   -53.19 (SE 4.48)
#>   No hearing -36.74 (SE 2.81)
#> Average change in the gap from including each group, over all definitions:
#>   hearing     +8.77
#>   cognitive   +8.62
#>   independent -3.33
#>   selfcare    -2.46
#>   vision      +2.19
#>   ambulatory  -0.88
#> Each group's own gap against the fixed reference (rows in no group):
#>   hearing     -19.38 (SE 5.30)
#>   vision      -36.01 (SE 4.93)
#>   cognitive   -34.67 (SE 3.65)
#>   ambulatory  -51.81 (SE 4.85)
#>   selfcare    -68.76 (SE 4.49)
#>   independent -55.98 (SE 3.69)
#> Size and makeup of the category (official; lowest to highest over definitions):
#>   pop_category 87,425; 0 to 87,425
#> Every definition is a separate test: report the whole range, or the joint band, not the definition you prefer.
```

The outcome is 0/1, so each gap is a linear probability difference. With
`scale = 100` it reads in percentage points. The definition with every
question off has an empty category and is not estimable.

## The curve

``` r

labels <- c(hearing = "Hearing", vision = "Vision", cognitive = "Cognitive",
            ambulatory = "Ambulatory", selfcare = "Self-care", independent = "Independent living")
plot(res, scale = 100, ylab = "Employment gap, percentage points", group_labels = labels)
```

![](disability_files/figure-html/unnamed-chunk-5-1.png)

## Named definitions

The official definition is the ACS standard.

``` r

definition_table(res, scale = 100, digits = 1)
#>   definition   gap  se   low  high moved_pct
#> 1   official -33.0 2.7 -38.4 -27.7       0.0
#> 2    Sensory -26.1 4.4 -34.9 -17.3      68.0
#> 3   Physical -53.2 4.5 -62.1 -44.3      69.2
#> 4  Cognitive -34.7 3.6 -41.9 -27.4      42.8
#> 5 No hearing -36.7 2.8 -42.3 -31.2      13.7
```

## Each difficulty on its own

Each row is everyone with that difficulty, whatever else they report,
against people with none. People with two difficulties count in both
rows.

``` r

group_gaps(res)
#>         group        gap         se          t df        low        high   n
#> 1     hearing -0.1937649 0.05299510  -3.656280 79 -0.3351585 -0.05237132 177
#> 2      vision -0.3600774 0.04927434  -7.307605 79 -0.4915438 -0.22861100 152
#> 3   cognitive -0.3466994 0.03646401  -9.507988 79 -0.4439872 -0.24941157 524
#> 4  ambulatory -0.5181343 0.04845845 -10.692342 79 -0.6474239 -0.38884473 299
#> 5    selfcare -0.6876437 0.04486160 -15.328114 79 -0.8073368 -0.56795073 120
#> 6 independent -0.5597883 0.03688974 -15.174631 79 -0.6582120 -0.46136457 359
#>     pop in_official
#> 1 18297        TRUE
#> 2 12360        TRUE
#> 3 50002        TRUE
#> 4 24826        TRUE
#> 5  7948        TRUE
#> 6 30061        TRUE
```

## How far the definition must move

``` r

breakdown_frontier(res, ratios = c(0.5, 0.75, 1.25, 1.5))
#>   ratio     target reached code
#> 1  0.50 -0.1652305   FALSE   NA
#> 2  0.75 -0.2478457    TRUE    1
#> 3  1.25 -0.4130762    TRUE   58
#> 4  1.50 -0.4956914    TRUE   56
#>                                                      change n_changes     moved
#> 1                                                      <NA>        NA        NA
#> 2 drop vision, cognitive, ambulatory, selfcare, independent         5 0.7907120
#> 3                                   drop hearing, cognitive         2 0.4155333
#> 4                           drop hearing, vision, cognitive         3 0.5087446
#>          gap         se       diff    diff_se
#> 1         NA         NA         NA         NA
#> 2 -0.1937649 0.05299510  0.1366960 0.04485219
#> 3 -0.4620709 0.03119823 -0.1316099 0.01897912
#> 4 -0.5038561 0.03647665 -0.1733952 0.02530159
breakdown(res)
#>   code hearing vision cognitive ambulatory selfcare independent        gap
#> 1   62       0      1         1          1        1           1 -0.3673589
#>           se         t df n_category n_reference pop_category pop_reference
#> 1 0.02806176 -13.09109 79        808        5061        75423        557471
#>   n_changes     moved official       name       change        diff   diff_se
#> 1         1 0.1372834    FALSE No hearing drop hearing -0.03689798 0.0108119
#>                                         by                 conclusion
#> 1 fewest people moved and fewest decisions gap below the official one
```

[`breakdown()`](https://maljahmi.github.io/whocounts/reference/breakdown.md)
returns the smallest change from the official definition whose gap
differs by more than sampling noise, allowing for having searched all
the definitions.

Three summaries of the same search:

``` r

frag <- border_fragility(res)
frag
#>       moved n_changes       change        gap        diff   diff_se max_moved
#> 1 0.1372834         1 drop hearing -0.3673589 -0.03689798 0.0108119 0.9090878
avg <- average_gap(res)          # every definition weighted equally
avg
#>          gap         se df        low       high  dropped
#> 1 -0.3876678 0.02727525 79 -0.4419578 -0.3333777 0.015625
ends <- range_ci(res)
ends
#>   bound definition   estimate        low        high
#> 1   min   selfcare -0.6876437 -0.8168283 -0.55845916
#> 2   max    hearing -0.1937649 -0.3463709 -0.04115891
```

[`border_fragility()`](https://maljahmi.github.io/whocounts/reference/border_fragility.md)
is the smallest reclassification, as a share of the official category,
that moves the gap by more than sampling noise; it depends on the six
questions offered.
[`average_gap()`](https://maljahmi.github.io/whocounts/reference/average_gap.md)
weights each definition by the chance that each difficulty counts, here
one half each; the probabilities are the reader’s, not estimated.
[`range_ci()`](https://maljahmi.github.io/whocounts/reference/range_ci.md)
gives intervals for the smallest and the largest gap that allow for
having searched for them. These three are on the 0/1 scale: multiply by
100.

## What a paper would report

> Among civilians aged 25 to 61 in Maine in 2024, outside institutions,
> the employment rate of people with any of the six ACS difficulties
> differs from that of people with none by -33.0 percentage points,
> adjusting for age, sex, and education (95% interval -38.4 to -27.7).
> Across the 63 definitions that can be estimated, the gap ranges from
> -68.8 to -19.4 points, and the joint 95% band lies below zero for 63
> of them. The test of whether any definition differs from the ACS
> standard gives p \< 0.001. The comparison group is people with no
> reported difficulty under every definition.

A paper would report the whole range, or the joint band, next to the
standard definition, and say why that definition was chosen. It would
not read these gaps as the effect of disability on work: health, work
history, and the reasons people report a difficulty are not held fixed,
and the answers are self-reported.

## For your methods section

A methods section needs these facts. Fill in each from your own
[`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
result; the checklist is not template prose. `border_report(res)` states
most of them in plain sentences, with the numbers.

- **Official definition and its source.** Which groups the official
  definition switches on, and the agency or paper that sets it. Here:
  all six questions, the Census Bureau’s standard.
- **Contested groups and why those.** The groups you switched in and
  out, and the reason each is contested. Here: the six difficulty
  questions, which other work counts in part.
- **Reference group.** Who the category is compared with, and whether it
  is fixed (`fixed_reference = TRUE`) or changes with the definition.
  Here: people with no difficulty, fixed.
- **Number of definitions.** How many were estimated and how many could
  not be (`2^K`, minus empty ones). Here: 64, of which 63 can be
  estimated.
- **Joint band or range.** The range of the gap over all definitions,
  and the joint band or
  [`range_ci()`](https://maljahmi.github.io/whocounts/reference/range_ci.md)
  intervals that allow for the search. Report the official gap beside
  them, and the border test’s p value.
- **Fragility.** The smallest share of the official category whose
  reclassification moves the gap by more than sampling noise
  ([`border_fragility()`](https://maljahmi.github.io/whocounts/reference/border_fragility.md)),
  and which change it is.
- **Design and controls.** The weights, strata and clusters, or
  replicate weights, and the controls. Here: 80 successive-difference
  replicate weights; age, age squared, sex and education.
