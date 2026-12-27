# Getting started with whocounts

A category such as “Middle Eastern or North African” has a contested
border. The 2024 federal standard defines it with a list of examples,
not a boundary, so researchers decide which origins count. A gap
measured between the category and a reference group depends on that
decision. `whocounts` takes the groups whose membership is contested,
switches each one in and out, and estimates the gap under every
resulting definition.

``` r

library(whocounts)
```

## The example data

`toy_survey` is a small simulated survey, and its numbers mean nothing.
It has people in households (the clusters), strata, survey weights, and
three survey years. An imaginary “Coastal” category has a core origin,
Coast, and five contested origins. Each person can report two origins.

``` r

head(toy_survey)
#>   year stratum household weight age female         educ origin1 origin2 white
#> 1 2019       1         1   79.5  55   TRUE some college    <NA>    <NA>  TRUE
#> 2 2019       1         2  126.0  43   TRUE           HS  Plains    <NA>  TRUE
#> 3 2019       1         2   70.0  35  FALSE          BA+  Plains    <NA>  TRUE
#> 4 2019       1         3  108.9  44   TRUE some college  Steppe   Hills FALSE
#> 5 2019       1         4   88.8  44  FALSE          BA+    <NA>    <NA> FALSE
#> 6 2019       1         4  124.3  29  FALSE          BA+    <NA>    <NA>  TRUE
#>    logwage
#> 1 10.84830
#> 2 10.57707
#> 3       NA
#> 4 11.68161
#> 5 11.67491
#> 6 10.94264
```

## Defining the groups

[`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
needs one TRUE/FALSE column per contested group, a column for the core
(people in the category under every definition), and a column for the
reference group.
[`in_any()`](https://maljahmi.github.io/whocounts/reference/in_any.md)
flags people who report an origin in any of several columns.

``` r

d <- toy_survey
contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
d$core <- in_any(d, c("origin1", "origin2"), "Coast")
```

Here the reference group is everyone who reports White race. People
switched out of the category join the reference only if they report
White race too, so the reference shrinks as the category grows. For a
fixed reference, mark only people outside every group and the core.

## Every definition at once

Five contested groups give 2^5 = 32 definitions. The official definition
here switches on Delta and Hills.

``` r

res <- boundary_check(d, outcome = "logwage", groups = contested,
                      official = c("Delta", "Hills"), reference = "white", core = "core",
                      controls = ~ age + I(age^2) + female + educ, fe = "year",
                      weights = "weight", strata = "stratum", cluster = "household",
                      describe = ~ female, named = list(Narrow = character(0), Wide = contested),
                      label = "Coastal")
#> Rows left out for missing values: 289 (outcome)
#> 5 contested groups, 32 definitions, 1,454 rows in 65 cells; estimating the covariance across definitions
res
#> Boundary check for Coastal: 32 definitions from 5 contested groups
#> Outcome logwage; controls ~age + I(age^2) + female + educ; fixed effects year; 1,454 rows; 1,200 clusters in 30 strata
#> Official definition (core + Delta + Hills): gap -0.045 (SE 0.032)
#> Every definition: -0.068 to 0.027; 28 of 32 agree with the official one on sign and significance (not significant)
#> Joint 95% band: critical value 2.77
```

Each gap is the coefficient on category membership in a weighted
regression with the controls and year fixed effects. The standard errors
account for the strata and clusters, using the same estimator as
[`survey::svyglm()`](https://rdrr.io/pkg/survey/man/svyglm.html).

A 0/1 outcome, such as being employed, is fitted the same way, and the
gap is then a linear probability difference: the difference in the share
with the outcome, adjusted linearly for any controls.

## Choosing the core, the official definition and the reference

**The core** is whoever is in the category under every definition. If
there is no natural core, leave `core = NULL`. The definition with every
group switched off then has an empty category, so it is reported as not
estimable.

**The official definition** is the one the others are compared with,
usually the one in the standard you follow or in earlier work.
`official` lists the groups it switches on.

**The groups** can be mutually exclusive, such as a single origin per
person, so that each person is in at most one group. They can also
overlap, such as several yes/no markers that one person can all answer
yes to. A person is then in the category if any marker that is switched
on applies, so switching one marker off moves only the people who have
no other marker that is still on. Here are four overlapping markers,
simulated:

``` r

set.seed(2)
n <- 3000
m <- data.frame(ancestry = runif(n) < 0.15)
m$language <- runif(n) < ifelse(m$ancestry, 0.50, 0.03)
m$birthplace <- runif(n) < ifelse(m$ancestry, 0.40, 0.02)
m$surname <- runif(n) < ifelse(m$ancestry, 0.60, 0.05)
m$employed <- as.numeric(runif(n) < 0.70 - 0.08 * m$ancestry - 0.05 * m$language)
markers <- c("ancestry", "language", "birthplace", "surname")

over <- boundary_check(m, outcome = "employed", groups = markers,
                       official = c("ancestry", "birthplace"), fixed_reference = TRUE,
                       label = "marked", verbose = FALSE)
over
#> Boundary check for marked: 16 definitions from 4 contested groups
#> Outcome employed; no controls; no fixed effects; 3,000 rows; 3,000 clusters in 1 strata
#> Official definition (ancestry + birthplace): gap -0.064 (SE 0.024)
#> Every definition: -0.093 to -0.040; 13 of 16 agree with the official one on sign and significance (significant, marked lower)
#> Joint 95% band: critical value 2.54
head(as.data.frame(over)[, c("code", markers, "gap", "se", "n_category", "n_reference")])
#>   code ancestry language birthplace surname         gap         se n_category
#> 1    0        0        0          0       0          NA         NA          0
#> 2    1        1        0          0       0 -0.07564644 0.02481273        452
#> 3    2        0        1          0       0 -0.09278859 0.03053807        286
#> 4    3        1        1          0       0 -0.07191674 0.02331809        522
#> 5    4        0        0          1       0 -0.06569069 0.03491217        208
#> 6    5        1        0          1       0 -0.06388657 0.02396148        485
#>   n_reference
#> 1        2331
#> 2        2331
#> 3        2331
#> 4        2331
#> 5        2331
#> 6        2331
```

There is no core, so the first row, with every marker off, has no gap.
The outcome is 0/1, so each gap is a difference in the employed share.

**The reference.** `reference` names a column that marks who can be in
the comparison group. Left at `NULL`, as here, it means everyone who is
not in the category, the same as a column that is `TRUE` on every row.
With `fixed_reference = FALSE` (the default), people who are switched
out of the category then join the reference, so the comparison group
changes with the definition. With `fixed_reference = TRUE`, anyone in
any contested group, or the core, is never in the reference. Here that
leaves the people with no marker, the same under every definition, and
someone whose only markers are switched off leaves the sample. Use a
fixed reference when you want differences between definitions to come
from the category alone.

## Reading the summary

``` r

summary(res, scale = 100)
#> Official definition: -4.49 (SE 3.18). Conclusion at the 95% level: not significant.
#> Definitions checked: 32. Gap ranges from -6.75 to +2.74.
#> The reference group changes with the definition: a group that is switched off joins it when its rows qualify.
#> 28 of 32 agree with the official definition on sign and significance.
#> No definition's gap differs from the official one by more than sampling noise.
#> Border fragility: none; no definition, moving up to 121.1% of the official category, differs by more than sampling noise.
#> Joint 95% band over all definitions: critical value 2.77 (pointwise 1.97); it excludes zero for 0 of 32.
#> Does the border matter? Largest difference from the official definition: +4.99 (SE 2.37) for core + Hills; joint p = 0.2799 over 31 definitions.
#> Named definitions:
#>   Narrow +2.74 (SE 4.23)
#>   Wide   -4.56 (SE 2.80)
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
#>   mean_female  0.455; 0.450 to 0.533
#> Every definition is a separate test: report the whole range, or the joint band, not the definition you prefer.
```

The summary answers four questions:

- **How far does the gap move?** The range over all definitions.
- **Does the result survive?** How many definitions agree with the
  official one on sign and significance, and the smallest change to the
  border that moves the gap by more than sampling noise, measured both
  in people moved and in border decisions. A definition can cross the
  significance line without its gap differing from the official one, so
  the summary counts the first and tests the second.
- **Is the movement more than noise?** The joint band and the test of
  whether any definition differs from the official one. Both account for
  testing every definition at once.
- **Which groups matter?** The average change in the gap from including
  each group.

The joint band is not needed to say the gap has the same sign under
every definition. If each definition’s own test rejects with that sign,
the claim holds with no correction for the number of definitions (an
intersection-union test). The band is for statements about the values
themselves, such as a range that holds for every definition at once.

## The specification curve

``` r

plot(res, scale = 100)
```

![](whocounts_files/figure-html/unnamed-chunk-8-1.png)

Every definition’s gap is sorted from lowest to highest. The dark bars
are pointwise 95% intervals; the light bars are the joint band, which
covers every definition at once with 95% probability. The squares below
mark which groups each definition switches on.

## Comparing definitions

Two definitions share most of their people, so their gaps are strongly
correlated. The standard error of their difference is much smaller than
if they were independent.

``` r

contrast(res, to = list("Wide", c("Delta", "Hills", "Islands")))
#>       from                             to          diff         se          t
#> 1 official                           Wide -0.0007219241 0.02003275 -0.0360372
#> 2 official core + Delta + Hills + Islands -0.0176925969 0.01081003 -1.6366834
#>           p         low        high      corr
#> 1 0.9712745 -0.04012992 0.038686072 0.7824088
#> 2 0.1026499 -0.03895786 0.003572664 0.9405897
```

[`confint()`](https://rdrr.io/r/stats/confint.html) returns the joint
band for every definition, and
[`vcov()`](https://rdrr.io/r/stats/vcov.html) the full covariance.

``` r

head(confint(res))
#>   code     name          gap         low       high
#> 1    0   Narrow  0.027362050 -0.08986168 0.14458578
#> 2    1     <NA> -0.042558301 -0.14000996 0.05489336
#> 3    2     <NA>  0.005010162 -0.09365374 0.10367407
#> 4    3 official -0.044852517 -0.13280044 0.04309541
#> 5    4     <NA> -0.028234686 -0.12115216 0.06468278
#> 6    5     <NA> -0.067507188 -0.15259387 0.01757949
```

## Why the gap moves

[`decompose_change()`](https://maljahmi.github.io/whocounts/reference/decompose_change.md)
splits the change between two definitions by group (each group’s Shapley
share, which add up to the change) and by side (redrawing the category
versus redrawing the reference).

``` r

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

## The pieces behind every definition

With controls, a definition’s gap is a regression coefficient, which
blends the gaps of the groups it includes with weights that are not
their population shares.
[`group_gaps()`](https://maljahmi.github.io/whocounts/reference/group_gaps.md)
shows the pieces: each group’s own gap against the same reference, the
reference rows that belong to no group.

``` r

group_gaps(res)
#>     group          gap         se          t  df        low        high   n
#> 1    core  0.007721369 0.04360423  0.1770784 140 -0.1092797  0.12472246 184
#> 2   Delta -0.115420643 0.05250053 -2.1984663 113 -0.2562927  0.02545143 154
#> 3   Hills -0.052580060 0.05465814 -0.9619805  83 -0.1992415  0.09408142 114
#> 4 Islands -0.138044048 0.04594607 -3.0044799  91 -0.2613289 -0.01475922 117
#> 5  Plains -0.018760847 0.04774459 -0.3929418  83 -0.1468716  0.10934986 111
#> 6  Steppe -0.006899520 0.05599842 -0.1232092  89 -0.1571573  0.14335829 117
#>       pop in_official
#> 1 20683.8        TRUE
#> 2 16286.1        TRUE
#> 3 13227.4        TRUE
#> 4 12358.9       FALSE
#> 5 11825.6       FALSE
#> 6 13092.1       FALSE
```

## How far the border must move

[`breakdown()`](https://maljahmi.github.io/whocounts/reference/breakdown.md)
reports the smallest change to the border that moves the gap by more
than sampling noise, allowing for having searched every definition. It
returns `NULL`, with a message, when no definition does.
`breakdown(criterion = "significance")` instead reports the smallest
change that flips significance, which can turn on a t statistic moving
from 1.97 to 1.95.
[`breakdown_frontier()`](https://maljahmi.github.io/whocounts/reference/breakdown_frontier.md)
asks a question that does not depend on a threshold: how few people must
be reclassified to shrink the gap to a given share of its official size,
or to grow it to a given multiple?

``` r

breakdown_frontier(res, ratios = c(0, 0.5, 1.5, 2))
#>   ratio      target reached code                  change n_changes     moved
#> 1   0.0  0.00000000    TRUE    2              drop Delta         1 0.3211093
#> 2   0.5 -0.02242626    TRUE    2              drop Delta         1 0.3211093
#> 3   1.5 -0.06727878    TRUE    5 add Islands; drop Hills         2 0.4820554
#> 4   2.0 -0.08970503   FALSE   NA                    <NA>        NA        NA
#>            gap         se        diff    diff_se
#> 1  0.005010162 0.03564381  0.04986268 0.02374638
#> 2  0.005010162 0.03564381  0.04986268 0.02374638
#> 3 -0.067507188 0.03073883 -0.02265467 0.02213686
#> 4           NA         NA          NA         NA
breakdown(res)
#> No definition's gap differs from the official one by more than sampling noise.
```

## Size and makeup

The results table also records the weighted size of the category under
every definition, and the means of the variables in `describe`.

``` r

head(res$results[, c("code", "change", "pop_category", "mean_female")])
#>   code                         change pop_category mean_female
#> 1    0              drop Delta, Hills      20683.8   0.4784469
#> 2    1                     drop Hills      36969.9   0.4536907
#> 3    2                     drop Delta      33911.2   0.4710862
#> 4    3            official definition      49950.9   0.4554553
#> 5    4 add Islands; drop Delta, Hills      33042.7   0.4646261
#> 6    5        add Islands; drop Hills      49138.2   0.4503258
```

## Tables for a paper

[`definition_table()`](https://maljahmi.github.io/whocounts/reference/definition_table.md)
gives the official and named definitions, or every one with
`which = "all"`, with the gap, its standard error, the pointwise 95%
interval, and the people moved as a percentage of the official category.

``` r

definition_table(res, scale = 100)
#>   definition   gap   se    low  high moved_pct
#> 1   official -4.49 3.18 -10.74  1.76       0.0
#> 2     Narrow  2.74 4.23  -5.64 11.11      58.6
#> 3       Wide -4.56 2.80 -10.06  0.94      66.9
cat(definition_table(res, scale = 100, format = "markdown"), sep = "\n")
#> | Definition | Gap | SE | 95% CI | People moved (%) |
#> |:--|--:|--:|--:|--:|
#> | official | -4.49 | 3.18 | [-10.74, 1.76] | 0.0 |
#> | Narrow | 2.74 | 4.23 | [-5.64, 11.11] | 58.6 |
#> | Wide | -4.56 | 2.80 | [-10.06, 0.94] | 66.9 |
```

`format = "latex"` gives a `tabular` environment in the same way.

[`tidy_boundary()`](https://maljahmi.github.io/whocounts/reference/tidy_boundary.md)
returns one row per definition under the column names the ‘broom’
package uses, and
[`glance_boundary()`](https://maljahmi.github.io/whocounts/reference/tidy_boundary.md)
the headline numbers in one row. With ‘generics’ or ‘broom’ loaded,
`tidy()` and `glance()` do the same.

``` r

head(tidy_boundary(res))
#>                     term code     estimate  std.error  statistic  df    p.value
#> 1                 Narrow    0  0.027362050 0.04234882  0.6461112 140 0.51926501
#> 2           core + Delta    1 -0.042558301 0.03520587 -1.2088411 251 0.22786140
#> 3           core + Hills    2  0.005010162 0.03564381  0.1405619 222 0.88834348
#> 4               official    3 -0.044852517 0.03177250 -1.4116773 330 0.15898717
#> 5         core + Islands    4 -0.028234686 0.03356782 -0.8411235 229 0.40115617
#> 6 core + Delta + Islands    5 -0.067507188 0.03073883 -2.1961532 337 0.02876188
#>      conf.low    conf.high
#> 1 -0.05636385  0.111087948
#> 2 -0.11189486  0.026778255
#> 3 -0.06523335  0.075253676
#> 4 -0.10735470  0.017649666
#> 5 -0.09437596  0.037906589
#> 6 -0.12797134 -0.007043033
glance_boundary(res)
#>   n.definitions     gap.min    gap.max official.estimate official.std.error
#> 1            32 -0.06750719 0.02736205       -0.04485252          0.0317725
#>   joint.crit border.p.value fragility
#> 1   2.768052       0.279872       Inf
```

## A category defined by a cutoff

Some categories are a line on a continuous variable: income below 100,
125 or 150 percent of a poverty line, or age 55, 60 or 65 and over. Here
is a simulated ratio of income to the poverty line, with an employment
indicator that rises with it.

``` r

set.seed(12)
n <- 4000
households <- data.frame(ratio = rexp(n, 0.5))
households$employed <- rbinom(n, 1, plogis(-0.2 + 0.8 * pmin(households$ratio, 3)))
bands <- cut_groups(households$ratio, breaks = c(0, 1, 1.25, 1.5), labels = c("below100", "from100", "from125"))
households <- cbind(households, bands)
colSums(bands)
#> below100  from100  from125 
#>     1572      291      219
```

[`cut_groups()`](https://maljahmi.github.io/whocounts/reference/cut_groups.md)
makes one column per band, from the core outward; every band includes
its lower end and not its upper one. The first band is in the category
under all three cutoffs, so it is the core. The other two are the
contested groups.

``` r

all4 <- boundary_check(households, "employed", groups = c("from100", "from125"), official = character(0),
                       core = "below100", label = "poor", verbose = FALSE)
cutoffs <- keep_definitions(all4, nested_definitions(c("from100", "from125")))
summary(cutoffs, scale = 100)
#> Official definition: -28.96 (SE 1.48). Conclusion at the 95% level: significant, poor lower.
#> Definitions checked: 3. Gap ranges from -28.96 to -28.01.
#> Restricted to 3 of 4 definitions (keep_definitions()); the band and tests cover these only.
#> The reference group changes with the definition: a group that is switched off joins it when its rows qualify.
#> 3 of 3 agree with the official definition on sign and significance.
#> No definition's gap differs from the official one by more than sampling noise.
#> Border fragility: none; no definition, moving up to 32.4% of the official category, differs by more than sampling noise.
#> Joint 95% band over all definitions: critical value 2.23 (pointwise 1.96); it excludes zero for 3 of 3.
#> Does the border matter? Largest difference from the official definition: +0.95 (SE 0.78) for core + from100; joint p = 0.3231 over 2 definitions.
#> Group influence is not shown: it needs every definition.
#> Each group's own gap against the fixed reference (rows in no group):
#>   core    -32.31 (SE 1.50)
#>   from100 -15.57 (SE 2.82)
#>   from125 -16.49 (SE 3.24)
#> Size and makeup of the category (official; lowest to highest over definitions):
#>   pop_category 1,572; 1,572 to 2,082
#> Every definition is a separate test: report the whole range, or the joint band, not the definition you prefer.
definition_table(cutoffs, "all", scale = 100, digits = 1)
#>                 definition   gap  se   low  high moved_pct
#> 1                 official -29.0 1.5 -31.9 -26.0       0.0
#> 2           core + from100 -28.0 1.4 -30.8 -25.2      18.5
#> 3 core + from100 + from125 -28.3 1.4 -31.0 -25.6      32.4
```

Two contested bands give four combinations, but one of them, “below 100
percent, plus 125 to 150”, is not a cutoff.
[`nested_definitions()`](https://maljahmi.github.io/whocounts/reference/nested_definitions.md)
lists the three that are, and
[`keep_definitions()`](https://maljahmi.github.io/whocounts/reference/keep_definitions.md)
keeps those: the joint band and the border test now allow for searching
three definitions. The reference is everyone above the cutoff, so people
in a band that is switched off join it.

What needs every combination stops on the restricted result:
[`group_influence()`](https://maljahmi.github.io/whocounts/reference/group_influence.md)
and
[`average_gap()`](https://maljahmi.github.io/whocounts/reference/average_gap.md),
and
[`decompose_change()`](https://maljahmi.github.io/whocounts/reference/decompose_change.md)
when a definition in between was left out. Choose the cutoffs before
looking at the gaps.

## Replicate weights

Surveys such as the American Community Survey publish replicate weights.
Pass their column names to `repweights` instead of `strata` and
`cluster`. Here the `survey` package makes bootstrap replicate weights
for the toy survey.

``` r

des <- survey::svydesign(ids = ~household, strata = ~stratum, weights = ~weight, data = d)
set.seed(1)
rd <- survey::as.svrepdesign(des, type = "bootstrap", replicates = 50)
rw <- weights(rd, "analysis")
for (j in seq_len(ncol(rw))) d[[paste0("rw", j)]] <- rw[, j]

rep_res <- boundary_check(d, outcome = "logwage", groups = contested,
                          official = c("Delta", "Hills"), reference = "white", core = "core",
                          controls = ~ age + I(age^2) + female + educ, fe = "year",
                          weights = "weight", repweights = paste0("rw", 1:50),
                          rep_type = "bootstrap", rep_mse = FALSE, label = "Coastal",
                          verbose = FALSE)
rep_res
#> Boundary check for Coastal: 32 definitions from 5 contested groups
#> Outcome logwage; controls ~age + I(age^2) + female + educ; fixed effects year; 1,454 rows; 50 replicate weights
#> Official definition (core + Delta + Hills): gap -0.045 (SE 0.027)
#> Every definition: -0.068 to 0.027; 26 of 32 agree with the official one on sign and significance (not significant)
#> Joint 95% band: critical value 2.94
```

For the ACS’s 80 successive-difference weights, use `rep_type = "sdr"`.

## Speed

The rows are read once into totals by cell, and each definition’s
regression is solved from those totals. One more pass over the rows
gives every standard error and the covariance across definitions. On an
ACS extract with 702,015 rows and 1.2 million clusters, all 512
definitions of a nine-group border, with seven controls and year fixed
effects, run in about two minutes on a laptop, including the covariance
across all 512 definitions.

## Cautions

- 2^K definitions are 2^K tests. Report the whole range or the joint
  band, not the definition you prefer.
- The groups are blocks you define. Splitting a block doubles the number
  of definitions.
- A gap between categories describes a difference; it is not by itself
  evidence of discrimination.
