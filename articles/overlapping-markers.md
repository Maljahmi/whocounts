# A worked example: overlapping markers

``` r

library(whocounts)
```

Everything here is simulated. The data describe no real survey and no
real people, and the numbers mean nothing. For the same steps on real
data, see
[`vignette("disability", package = "whocounts")`](https://maljahmi.github.io/whocounts/articles/disability.md).

## The question

A survey asks four yes/no questions that could each mark someone as
belonging to a group: ancestry, language spoken at home, place of birth,
and surname. A person can answer yes to several. Is the employment rate
of the marked group different from that of people with no marker, and
does the answer depend on which questions count?

## The data

The code draws 2,000 households in 20 strata. The markers go together:
someone with the ancestry marker is more likely to have the others.

``` r

set.seed(41)
n_households <- 2000
household <- rep(seq_len(n_households), sample(1:4, n_households, replace = TRUE))
n <- length(household)
stratum <- (household - 1) %/% 100 + 1

d <- data.frame(weight = runif(n, 50, 150))
d$ancestry <- runif(n) < 0.12
d$language <- runif(n) < ifelse(d$ancestry, 0.55, 0.03)
d$birthplace <- runif(n) < ifelse(d$ancestry, 0.40, 0.03)
d$surname <- runif(n) < ifelse(d$ancestry, 0.60, 0.04)
shared <- rnorm(n_households, 0, 0.08)[household]          # households resemble each other
chance <- 0.72 - 0.03 * d$ancestry - 0.12 * d$language - 0.04 * d$birthplace + shared
d$employed <- as.numeric(runif(n) < chance)
markers <- c("ancestry", "language", "birthplace", "surname")
colSums(d[markers])
#>   ancestry   language birthplace    surname 
#>        600        449        376        544
table(markers_per_person = rowSums(d[markers]))
#> markers_per_person
#>    0    1    2    3    4 
#> 4030  483  225  236   82
```

## Replicate weights

Many public surveys give replicate weights instead of strata and
clusters. Here they are made by resampling households within strata (a
stratified bootstrap), 200 times. With a real survey, use the weights it
publishes and the matching `rep_type`.

``` r

R <- 200
times_drawn <- replicate(R, unlist(lapply(1:20, function(h) tabulate(sample.int(100, 99, TRUE), 100) * 100 / 99)))
for (r in seq_len(R)) d[[paste0("rep", r)]] <- d$weight * times_drawn[household, r]
```

If you already have a design object from the ‘survey’ package, pass it
as `design =` instead of naming the weight columns.

## The call

There is no core: no one is in the group under every definition. The
official definition here counts ancestry or birthplace. The reference is
fixed at people with no marker, so every definition is compared with the
same people. A person whose only markers are switched off leaves the
sample.

``` r

res <- boundary_check(d, outcome = "employed", groups = markers,
                      official = c("ancestry", "birthplace"), fixed_reference = TRUE,
                      weights = "weight", repweights = paste0("rep", 1:R), rep_type = "bootstrap",
                      named = list(`Any marker` = markers, `Ancestry only` = "ancestry",
                                   `Language only` = "language"),
                      label = "marked", verbose = FALSE)
res
#> Boundary check for marked: 16 definitions from 4 contested groups
#> Outcome employed; no controls; no fixed effects; 5,056 rows; 200 replicate weights
#> Official definition (ancestry + birthplace): gap -0.098 (SE 0.022)
#> Every definition: -0.132 to -0.072; 15 of 16 agree with the official one on sign and significance (significant, marked lower)
#> Joint 95% band: critical value 2.52
```

The outcome is 0/1, so each gap is a difference in the employed share.
Multiplying by 100 gives percentage points.

## Summary

``` r

summary(res, scale = 100)
#> Official definition: -9.82 (SE 2.21). Conclusion at the 95% level: significant, marked lower.
#> Definitions checked: 16. Gap ranges from -13.19 to -7.20.
#> The reference group is the same rows under every definition.
#> 15 of 16 agree with the official definition on sign and significance.
#> 1 could not be estimated (empty or very small category or reference).
#> No definition's gap differs from the official one by more than sampling noise.
#> Border fragility: none; no definition, moving up to 75.0% of the official category, differs by more than sampling noise.
#> Joint 95% band over all definitions: critical value 2.52 (pointwise 1.97); it excludes zero for 15 of 16.
#> Does the border matter? Largest difference from the official definition: +2.18 (SE 0.98) for Any marker; joint p = 0.1771 over 14 definitions.
#> Named definitions:
#>   Ancestry only -10.16 (SE 2.45)
#>   Language only -13.19 (SE 2.72)
#>   Any marker    -7.64 (SE 1.84)
#> Average change in the gap from including each group, over all definitions:
#>   surname    +2.66
#>   language   -0.48
#>   ancestry   +0.41
#>   birthplace +0.35
#> Each group's own gap against the fixed reference (rows in no group):
#>   ancestry   -10.16 (SE 2.45)
#>   language   -13.19 (SE 2.72)
#>   birthplace -10.33 (SE 2.79)
#>   surname    -7.33 (SE 2.24)
#> Size and makeup of the category (official; lowest to highest over definitions):
#>   pop_category 74,849; 0 to 102,887
#> Every definition is a separate test: report the whole range, or the joint band, not the definition you prefer.
```

With no core, the definition with every marker off has an empty
category. It is listed as not estimable.

## The curve

``` r

plot(res, scale = 100, ylab = "Gap in percentage points",
     group_labels = c(ancestry = "Ancestry", language = "Language at home",
                      birthplace = "Born abroad", surname = "Surname"))
```

![](overlapping-markers_files/figure-html/unnamed-chunk-7-1.png)

## The table

``` r

definition_table(res, scale = 100, digits = 1)
#>      definition   gap  se   low high moved_pct
#> 1      official  -9.8 2.2 -14.2 -5.5       0.0
#> 2    Any marker  -7.6 1.8 -11.3 -4.0      37.5
#> 3 Ancestry only -10.2 2.4 -15.0 -5.3      19.0
#> 4 Language only -13.2 2.7 -18.5 -7.8      69.9
```

For a paper, add `format = "latex"` or `format = "markdown"`.

## More

For
[`group_gaps()`](https://maljahmi.github.io/whocounts/reference/group_gaps.md),
[`breakdown_frontier()`](https://maljahmi.github.io/whocounts/reference/breakdown_frontier.md)
and what a paper would report, worked through on real survey data with
the same structure (no core, a 0/1 outcome, a fixed reference and
replicate weights), see
[`vignette("disability", package = "whocounts")`](https://maljahmi.github.io/whocounts/articles/disability.md).

Report the whole range or the joint band, not the definition that gives
the answer you prefer. A gap describes a difference between two sets of
people; it does not say why they differ.
