# What each function does, next to the plain R code

Everything `whocounts` does can be written in ordinary R. This page
shows both versions of each step, with the question it answers and how
to read the result. Where the two should give the same number, the page
checks that they do.

## The question

How much lower is employment among people with a disability? It depends
on who counts as disabled. Here three kinds of difficulty can each be
counted or left out:

``` r

library(whocounts)
d <- acs_disability
d$senses   <- d$hearing == 1 | d$vision == 1
d$thinking <- d$cognitive == 1
d$body     <- d$ambulatory == 1 | d$selfcare == 1 | d$independent == 1
kinds <- c("senses", "thinking", "body")
```

Three yes/no choices give 2 x 2 x 2 = 8 definitions. One of them counts
nobody, which leaves 7. The official definition counts all three. The
comparison group is always the people with none of the three.

The data are one state (Maine) in one year. The gaps describe a
difference in employment, not what disability causes.

## The gap under every definition: `boundary_check()`

**Question:** what is the gap under each possible definition, and how
uncertain is it?

**Plain R.** List the definitions, fit one regression for each, and
repeat all of it for the 80 replicate weights that the Census Bureau
supplies for standard errors.

``` r

defs <- expand.grid(senses = c(FALSE, TRUE), thinking = c(FALSE, TRUE), body = c(FALSE, TRUE))
defs <- defs[rowSums(defs) > 0, ]
none <- !d$senses & !d$thinking & !d$body

one_gap <- function(on, w, data) {
  data$inside <- rowSums(data[kinds[on]]) > 0
  data$w <- w
  fit <- lm(employed ~ inside + age + I(age^2) + sex + educ, data = data[data$inside | none, ], weights = w)
  coef(fit)[["insideTRUE"]]
}
every_gap <- function(w, data) apply(as.matrix(defs), 1, one_gap, w = w, data = data)

design <- survey::svrepdesign(data = d, weights = ~PWGTP, repweights = d[paste0("PWGTP", 1:80)],
                              type = "successive-difference", combined.weights = TRUE, mse = TRUE)
old <- survey::withReplicates(design, every_gap)
old_gap <- as.vector(coef(old))
old_V <- matrix(vcov(old), length(old_gap))   # how the gaps vary together
old_se <- sqrt(diag(old_V))
```

**whocounts.**

``` r

res <- boundary_check(d, outcome = "employed", groups = kinds, official = kinds,
                      fixed_reference = TRUE, controls = ~ age + I(age^2) + sex + educ,
                      weights = "PWGTP", repweights = paste0("PWGTP", 1:80), rep_type = "sdr",
                      label = "disability", verbose = FALSE)
new <- tidy_boundary(res)
new <- new[!is.na(new$estimate), ]
data.frame(definition = new$term, old_gap, new_gap = new$estimate, old_se, new_se = new$std.error)
#>          definition old_gap new_gap  old_se  new_se
#> 1            senses -0.2610 -0.2610 0.04410 0.04410
#> 2          thinking -0.3467 -0.3467 0.03646 0.03646
#> 3 senses + thinking -0.3037 -0.3037 0.03020 0.03020
#> 4              body -0.5039 -0.5039 0.03648 0.03648
#> 5     senses + body -0.3921 -0.3921 0.03061 0.03061
#> 6   thinking + body -0.3787 -0.3787 0.03021 0.03021
#> 7          official -0.3305 -0.3305 0.02695 0.02695
stopifnot(all.equal(old_gap, new$estimate), all.equal(old_se, new$std.error))
```

**How to read it.** Each row is one definition. A gap of -0.33 means
employment is 33 percentage points lower in the group, after adjusting
for age, sex and education.

The main arguments:

| Argument | Meaning |
|:---|:---|
| `outcome` | the column you compare |
| `groups` | the columns whose membership is in dispute, each switched in and out |
| `official` | the groups counted by the definition you compare the others with |
| `core` | people who are in under every definition (none here) |
| `reference`, `fixed_reference` | who can be in the comparison group, and whether it stays the same people |
| `controls`, `fe` | what to adjust for |
| `weights`, `repweights`, `strata`, `cluster` | the survey design |

## A written summary: `border_report()`, `summary()` and `plot()`

**Question:** what do I write down?

**Plain R.** You pick the numbers out of the table and write the
sentences yourself:

``` r

range(old_gap)
#> [1] -0.5039 -0.2610
sum(abs(old_gap / old_se) > qt(0.975, 79))   # how many are significant
#> [1] 7
```

**whocounts.**

``` r

border_report(res, scale = 100, digits = 1, unit = "percentage points")
#> The official definition (senses + thinking + body) gives a gap of -33.0 percentage points (SE 2.7; 95% interval -38.4 to -27.7).
#> The gap was estimated under 7 of 8 possible definitions.
#> 1 could not be estimated (empty category or reference).
#> Over these definitions the largest gap (farthest below zero) is -50.4 (body) and the smallest (closest to zero) is -26.1 percentage points (senses).
#> Allowing for the search over definitions, the 95% interval for the lowest gap, whichever definition has it, is [-59.6, -41.2] and for the highest gap [-37.2, -15.0] percentage points.
#> 7 of 7 estimated definitions agree with the official definition on sign and significance at the 95% level, the official one included.
#> Border test: the largest difference from the official definition is -17.3 percentage points (SE 2.5) for body; joint p < 0.0001 over 6 definitions.
#> The smallest reclassification that moves the gap by more than sampling noise is drop senses, which moves 21.3% of the official category; the gap becomes -37.9 percentage points.
#> The reference group is the same people under every definition.
#> Standard errors use 80 replicate weights, with 79 degrees of freedom for the official definition.
#> 
#> | Definition | Gap | SE | 95% CI | People moved (%) |
#> |:--|--:|--:|--:|--:|
#> | official | -33.0 | 2.7 | [-38.4, -27.7] | 0.0 |
```

`scale = 100` turns proportions into percentage points. `summary(res)`
prints similar facts in the console, and
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws every gap
in order, with the groups each one counts below it:

``` r

plot(res, scale = 100, ylab = "Employment gap, points")
```

![](plain-r_files/figure-html/unnamed-chunk-7-1.png)

## Two definitions you already have: `compare_definitions()`

**Question:** I have two complete definitions. Do they give different
answers?

**Plain R.** Fit both models inside every replicate and take the
difference there. Subtracting two printed gaps gives the right
difference, but not its standard error, because the two groups share
people.

``` r

neither <- !d$senses & !d$body
two_gaps <- function(w, data) {
  data$w <- w
  gap <- function(v) {
    data$inside <- data[[v]]
    coef(lm(employed ~ inside, data = data[data$inside | neither, ], weights = w))[["insideTRUE"]]
  }
  gap("body") - gap("senses")
}
old_diff <- survey::withReplicates(design, two_gaps)
c(difference = as.vector(coef(old_diff)), se = sqrt(as.vector(vcov(old_diff))))
#> difference         se 
#>   -0.26114    0.05152
```

**whocounts.**

``` r

two <- compare_definitions(d, "employed", c(Senses = "senses", Body = "body"),
                           weights = "PWGTP", repweights = paste0("PWGTP", 1:80), rep_type = "sdr")
#> Overlap: 102 in both (Senses and Body), 412 in Body only, 204 in Senses only; 5,261 in none of them.
gap2 <- contrast(two, to = "Body", from = "Senses")
gap2
#>                from   to    diff      se      t         p     low    high
#> 1 Senses (official) Body -0.2611 0.05152 -5.069 2.576e-06 -0.3637 -0.1586
#>     corr
#> 1 0.1977
stopifnot(all.equal(as.vector(coef(old_diff)), gap2$diff),
          all.equal(sqrt(as.vector(vcov(old_diff))), gap2$se))
```

## The difference between any two: `contrast()`

**Question:** is one definition’s gap really different from another’s?

**Plain R.** Use how the two gaps vary together:

``` r

a <- which(defs$senses & !defs$thinking & !defs$body)   # senses only
b <- which(defs$senses & defs$thinking & defs$body)     # official
old_dif <- old_gap[a] - old_gap[b]
old_dif_se <- sqrt(old_V[a, a] + old_V[b, b] - 2 * old_V[a, b])
```

**whocounts.**

``` r

con <- contrast(res, to = "senses")
con
#>       from     to    diff      se     t       p        low   high   corr
#> 1 official senses 0.06941 0.03534 1.964 0.05304 -0.0009327 0.1398 0.5983
stopifnot(all.equal(c(old_dif, old_dif_se), c(con$diff, con$se)))
```

**How to read it.** `diff` is the first gap minus the official one. If
`low` and `high` are on the same side of zero, the two definitions
differ by more than sampling noise. This covers one comparison chosen in
advance, not a search for the biggest.

## Intervals for all definitions at once: `confint()` and `range_ci()`

**Question:** I looked at 7 gaps. How wide must the intervals be so that
all 7 are right at once?

**Plain R.** Simulate how large the largest error among the 7 usually
is, and use that in place of about 2 standard errors:

``` r

set.seed(1)
R <- chol(cov2cor(old_V))
z <- matrix(rnorm(10000 * 7), 10000) %*% R
z <- z / sqrt(rchisq(10000, 79) / 79)
old_crit <- quantile(apply(abs(z), 1, max), 0.95)
old_crit
#>   95% 
#> 2.513
```

**whocounts.**

``` r

band <- confint(res)
attr(band, "crit")
#> [1] 2.515
band
#>   code     name     gap     low    high
#> 1    0     <NA>      NA      NA      NA
#> 2    1     <NA> -0.2610 -0.3719 -0.1502
#> 3    2     <NA> -0.3467 -0.4384 -0.2550
#> 4    3     <NA> -0.3037 -0.3796 -0.2278
#> 5    4     <NA> -0.5039 -0.5956 -0.4121
#> 6    5     <NA> -0.3921 -0.4691 -0.3152
#> 7    6     <NA> -0.3787 -0.4546 -0.3027
#> 8    7 official -0.3305 -0.3982 -0.2627
range_ci(res)
#>   bound definition estimate     low    high
#> 1   min       body  -0.5039 -0.5956 -0.4121
#> 2   max     senses  -0.2610 -0.3719 -0.1502
```

**How to read it.** The two multipliers are close, not identical,
because both are simulated.
[`confint()`](https://rdrr.io/r/stats/confint.html) gives an interval
for every definition.
[`range_ci()`](https://maljahmi.github.io/whocounts/reference/range_ci.md)
gives intervals for the smallest and the largest gap. `vcov(res)`
returns the matrix called `old_V` above.

## How far must the border move: `border_fragility()`, `breakdown()`, `breakdown_frontier()`

**Question:** how many people would have to be counted differently
before the answer changes?

**Plain R.** For each definition, find the share of people who move,
test the difference from the official gap while allowing for the search,
and take the smallest share that passes:

``` r

official <- rowSums(d[kinds]) > 0
moved <- apply(as.matrix(defs), 1, function(on) {
  inside <- rowSums(d[kinds[on]]) > 0
  sum(d$PWGTP[inside != official]) / sum(d$PWGTP[official])
})
dif <- old_gap - old_gap[b]
dif_se <- sqrt(pmax(diag(old_V) + old_V[b, b] - 2 * old_V[, b], 0))
others <- setdiff(seq_along(dif), b)
L <- diag(7)[others, ]
L[, b] <- -1
set.seed(1)
e <- eigen(cov2cor(L %*% old_V %*% t(L)))
z <- matrix(rnorm(10000 * 6), 10000) %*% (t(e$vectors) * sqrt(pmax(e$values, 0)))
crit <- quantile(apply(abs(z / sqrt(rchisq(10000, 79) / 79)), 1, max), 0.95)
passes <- others[abs(dif[others]) > crit * dif_se[others]]
min(moved[passes])
#> [1] 0.2128
```

**whocounts.**

``` r

frag <- border_fragility(res)
frag
#>    moved n_changes      change     gap    diff diff_se max_moved
#> 1 0.2128         1 drop senses -0.3787 -0.0482 0.01424    0.6803
stopifnot(all.equal(min(moved[passes]), frag$moved))
```

**How to read it.** `moved` is that smallest share, as a fraction of the
official group: 0.1 means 10%. A small number means a small change in
who counts is enough to shift the gap. `Inf` means no definition you
listed does.

[`breakdown()`](https://maljahmi.github.io/whocounts/reference/breakdown.md)
gives the same answer with more detail, including the change that takes
the fewest decisions.
[`breakdown_frontier()`](https://maljahmi.github.io/whocounts/reference/breakdown_frontier.md)
asks how few people must move for the gap to reach a chosen size:

``` r

breakdown_frontier(res, ratios = c(0.75, 1.25))[, c("ratio", "reached", "change", "moved", "gap")]
#>   ratio reached                change  moved     gap
#> 1  0.75   FALSE                  <NA>     NA      NA
#> 2  1.25    TRUE drop senses, thinking 0.5087 -0.5039
```

A `ratio` of 0.75 means the gap shrinks to 75% of the official one.
`reached = FALSE` means no definition gets there.

## Which group matters: `group_gaps()`, `group_influence()`, `decompose_change()`

**Question:** which kind of difficulty drives the answer?

**Plain R.** Compare each group alone with the reference, then average
the gaps with and without each group:

``` r

alone <- old_gap[rowSums(defs) == 1]
effect <- sapply(kinds, function(k) mean(old_gap[defs[[k]]]) - mean(old_gap[!defs[[k]]]))
```

**whocounts.**

``` r

gg <- group_gaps(res)
gg[, c("group", "gap", "se", "n")]
#>      group     gap      se   n
#> 1   senses -0.2610 0.04410 306
#> 2 thinking -0.3467 0.03646 524
#> 3     body -0.5039 0.03648 514
gi <- group_influence(res)
gi
#>      group in_official at_official  average
#> 1   senses        TRUE     0.04820  0.08791
#> 2 thinking        TRUE     0.06166  0.04580
#> 3     body        TRUE    -0.02677 -0.09746
stopifnot(all.equal(alone, gg$gap), all.equal(unname(effect), gi$average))
```

**How to read them.**
[`group_gaps()`](https://maljahmi.github.io/whocounts/reference/group_gaps.md)
is each group’s own gap. In
[`group_influence()`](https://maljahmi.github.io/whocounts/reference/group_influence.md),
`average` is how much the gap changes, on average, when the group is
counted, and `at_official` is the change starting from the official
definition.

[`decompose_change()`](https://maljahmi.github.io/whocounts/reference/decompose_change.md)
explains a move from one definition to another. By hand you would add
the groups in every possible order and average each group’s effect:

``` r

decompose_change(res, to = "senses")
#> Change in the gap from official to senses: +0.069 (SE 0.035)
#>   (-0.330 to -0.261)
#> By group (Shapley shares, which add up to the change):
#>   thinking dropped -0.010 (SE 0.021)
#>   body     dropped +0.079 (SE 0.019)
#> By side (averaged over both orders):
#>   category  +0.069
#>   reference +0.000
```

The shares add up to the whole change.

## One number over all definitions: `average_gap()`

**Question:** what if I do not want to pick one definition?

**Plain R.**

``` r

w <- rep(1 / 7, 7)
old_avg <- c(sum(w * old_gap), sqrt(drop(t(w) %*% old_V %*% w)))
```

**whocounts.**

``` r

avg <- average_gap(res)
avg
#>       gap      se df     low    high dropped
#> 1 -0.3595 0.02808 79 -0.4154 -0.3036   0.125
stopifnot(all.equal(old_avg, c(avg$gap, avg$se)))
```

You can say how likely each group is to belong, for example
`average_gap(res, c(senses = 0.5, thinking = 0.8, body = 1))`. Those
probabilities are your judgment; the data do not supply them.

## A logit model: `model = "logit"`

**Question:** my outcome is yes or no and my field uses logit models.
What then?

**Plain R.** Fit a logit, predict everyone’s probability twice (as if in
the group and as if not), and average the difference. Then repeat it for
every definition and every replicate weight. For the official definition
alone:

``` r

d$inside <- official
d$w1 <- d$PWGTP / mean(d$PWGTP)
fit <- glm(employed ~ inside + age + sex, data = d, weights = w1, family = quasibinomial())
p_in  <- predict(fit, transform(d, inside = TRUE), type = "response")
p_out <- predict(fit, transform(d, inside = FALSE), type = "response")
old_logit <- weighted.mean(p_in - p_out, d$w1)
```

**whocounts.**

``` r

lg <- boundary_check(d, outcome = "employed", groups = kinds, official = kinds,
                     fixed_reference = TRUE, controls = ~ age + sex, weights = "PWGTP",
                     repweights = paste0("PWGTP", 1:80), rep_type = "sdr",
                     model = "logit", verbose = FALSE)
tidy_boundary(lg)[8, c("term", "estimate", "std.error")]
#>       term estimate std.error
#> 8 official  -0.3776   0.02762
stopifnot(all.equal(old_logit, lg$results$gap[8], tolerance = 1e-5))
```

**How to read it.** By default a gap is still a difference in
probability, on the same scale as before. For odds ratios, add
`effect = "log_odds"` and use `tidy_boundary(lg, exponentiate = TRUE)`.
Do not compare odds ratios across definitions: they also move for
reasons that have nothing to do with the group.

## Who counts, or what you adjust for: `compare_controls()`

**Question:** a reader doubts my control variables as well. Which choice
matters more?

**Plain R.** Put another loop around the loop, and keep the same rows in
every model.

**whocounts.**

``` r

cc <- compare_controls(d, "employed", groups = kinds, official = kinds,
                       controls = list(None = NULL, Age = ~ age, Full = ~ age + sex + educ),
                       weights = "PWGTP", fixed_reference = TRUE)
print(cc, scale = 100, digits = 1)
#> The official definition's gap, and the range over 7 definitions, by control set:
#>  controls   gap  se   low  high lowest highest border_p
#>      None -38.5 2.5 -43.4 -33.6  -56.8   -30.7 < 0.0001
#>       Age -38.0 2.5 -42.9 -33.1  -56.1   -29.9 < 0.0001
#>      Full -33.5 2.5 -38.3 -28.6  -50.9   -26.6 < 0.0001
#> Changing who counts moves the gap by 25.5 on average (lowest to highest); changing the controls moves it by 5.1.
```

**How to read it.** Each row is one set of controls. The last line
compares how far the gap moves when you change the definition with how
far it moves when you change the controls. `cc$models$Full` is an
ordinary result, so every function above works on it.

## Tables: `definition_table()`, `tidy_boundary()`, `glance_boundary()`

**Plain R.**
`data.frame(gap = round(100 * old_gap, 1), se = round(100 * old_se, 1))`,
then your own labels and formatting.

**whocounts.**

``` r

definition_table(res, which = "all", scale = 100, digits = 1)
#>          definition   gap  se   low  high moved_pct
#> 1         no groups    NA  NA    NA    NA     100.0
#> 2            senses -26.1 4.4 -34.9 -17.3      68.0
#> 3          thinking -34.7 3.6 -41.9 -27.4      42.8
#> 4 senses + thinking -30.4 3.0 -36.4 -24.4      18.3
#> 5              body -50.4 3.6 -57.6 -43.1      50.9
#> 6     senses + body -39.2 3.1 -45.3 -33.1      26.6
#> 7   thinking + body -37.9 3.0 -43.9 -31.9      21.3
#> 8          official -33.0 2.7 -38.4 -27.7       0.0
```

Add `format = "markdown"` or `format = "latex"` for a paper.
[`tidy_boundary()`](https://maljahmi.github.io/whocounts/reference/tidy_boundary.md)
returns unrounded numbers with one row per definition, and
[`glance_boundary()`](https://maljahmi.github.io/whocounts/reference/tidy_boundary.md)
puts the headline numbers in one row.

## Preparing the columns: `in_any()` and `cut_groups()`

**Question:** a person can report an origin in either of two columns.
Who reported “Delta”?

``` r

s <- toy_survey
old_delta <- (s$origin1 == "Delta" & !is.na(s$origin1)) | (s$origin2 == "Delta" & !is.na(s$origin2))
new_delta <- in_any(s, c("origin1", "origin2"), "Delta")
stopifnot(identical(old_delta, new_delta))
```

**Question:** the group is a cutoff, such as income below 1, 1.25 or 1.5
times the poverty line. Which people are in dispute?

``` r

ratio <- c(0.6, 1.1, 1.3, 2)
data.frame(ratio, from1 = ratio >= 1 & ratio < 1.25, from125 = ratio >= 1.25 & ratio < 1.5)
#>   ratio from1 from125
#> 1   0.6 FALSE   FALSE
#> 2   1.1  TRUE   FALSE
#> 3   1.3 FALSE    TRUE
#> 4   2.0 FALSE   FALSE
cut_groups(ratio, breaks = c(0, 1, 1.25, 1.5), labels = c("below1", "from1", "from125"))
#>   below1 from1 from125
#> 1   TRUE FALSE   FALSE
#> 2  FALSE  TRUE   FALSE
#> 3  FALSE FALSE    TRUE
#> 4  FALSE FALSE   FALSE
```

[`nested_definitions()`](https://maljahmi.github.io/whocounts/reference/nested_definitions.md)
lists the combinations that are real cutoffs, and
[`keep_definitions()`](https://maljahmi.github.io/whocounts/reference/keep_definitions.md)
drops the rest.
[`vignette("whocounts")`](https://maljahmi.github.io/whocounts/articles/whocounts.md)
has a full example.

## When plain R is the better choice

- You have one definition and no doubt about it. Use
  [`lm()`](https://rdrr.io/r/stats/lm.html) or
  [`survey::svyglm()`](https://rdrr.io/pkg/survey/man/svyglm.html).
  [`boundary_check()`](https://maljahmi.github.io/whocounts/reference/boundary_check.md)
  with a single group gives the same gap, but nothing more.
- Your model is neither linear nor a logit, such as a count or survival
  model.
- You doubt only the control variables or the model, not the group. A
  specification-curve package has more tools for that.

With two or three definitions, a loop is not hard. The package saves the
most when there are many definitions, or when you need the joint
intervals, because those need the covariance of all the gaps together.
