# Field guides: where the border is contested

Each section below takes one contested border, says how the data were
set up, shows the call, and gives the result from the package’s own
check on U.S. government data (`validation/cross_field.md`; the long
COVID entry is from `validation/replications.md`). The data are not
shipped with the package, so the code is shown and not run here; the
scripts that ran it are in `validation/` in the source repository. Only
the disability data ships
([`vignette("disability")`](https://maljahmi.github.io/whocounts/articles/disability.md)).

Every result describes one state, one survey cycle or one month (the
long COVID entry pools eight survey periods). A gap is a difference
between groups, adjusted for the listed controls. It is not the effect
of anything. Each call uses `fixed_reference = TRUE`, so every
definition is compared with the same reference people.

## Health

### Which markers count as diabetes?

**The border question.** A person can be counted as having diabetes
because a doctor said so, because of a blood test (HbA1c 6.5% or
higher), because of medicine, because of a “borderline” answer, or
because of a test in the 5.7 to 6.4% range. Which of these count?

**Setup.** NHANES, August 2021 to August 2023, ages 20 and over, not
pregnant, examined. Five overlapping markers and no core: `told` (told
by a doctor), `a1c65` (HbA1c 6.5% or higher), `medicine` (insulin or
diabetic pills), `borderline` (“borderline” answer), `a1c57` (HbA1c 5.7
to 6.4%). Official: told or `a1c65`. Reference: none of the five.
Outcome: waist circumference in cm, chosen from the documentation before
running anything. Controls: age, age squared, sex, race and Hispanic
origin. Weight `WTPH2YR`, the one the laboratory documentation gives for
blood measures; strata `SDMVSTRA` and PSU `SDMVPSU` (15 strata of 2
PSUs).

``` r

groups <- c("told", "a1c65", "medicine", "borderline", "a1c57")
res <- boundary_check(d, outcome = "BMXWAIST", groups = groups, official = c("told", "a1c65"),
                      fixed_reference = TRUE, controls = ~ age + I(age^2) + sex + race,
                      weights = "WTPH2YR", strata = "SDMVSTRA", cluster = "SDMVPSU",
                      subset = "insample", label = "diabetes")
border_fragility(res)
```

**Result.** 5,470 rows, 31 of 32 definitions estimable. The official gap
is 13.47 cm (SE 0.74). Over all definitions the gap runs from 6.90 cm
\[4.65, 8.59\] (HbA1c 5.7 to 6.4 alone) to 13.70 cm \[11.82, 17.06\]
(HbA1c 6.5 or higher alone); intervals are from
[`range_ci()`](https://maljahmi.github.io/whocounts/reference/range_ci.md).
Border fragility is 163.6%: adding `a1c57` to the official definition
moves the gap by more than sampling noise. The border test has p \<
0.0001. The average over definitions, each group with probability 0.5,
is 10.82 cm \[9.83, 11.80\].

**Caveat.** An earlier version of this row used systolic blood pressure,
where no definition differed beyond noise (official gap 1.37 mmHg, SE
0.96). Waist circumference was then chosen from the documentation and
run once. The outcome changes what the border appears to matter for.

### Where is the BMI cutoff for obesity?

**The border question.** Obesity starts at a BMI of 30 by the usual
rule. Would 35, 27.5 or 25 change the picture?

**Setup.** The same NHANES sample, with exam weight `WTMEC2YR` (no
variable here comes from blood). Bands of BMI cut with
[`cut_groups()`](https://maljahmi.github.io/whocounts/reference/cut_groups.md):
core 40 and over, groups 35 to 40, 30 to 35, 27.5 to 30, 25 to 27.5.
Official: 30 (the core and the 35 and 30 bands). Only the five nested
definitions are kept with
[`keep_definitions()`](https://maljahmi.github.io/whocounts/reference/keep_definitions.md).
Reference: BMI under 25, fixed. Outcome: systolic blood pressure in
mmHg. Controls as above.

``` r

bands <- cut_groups(d$BMXBMI, c(Inf, 40, 35, 30, 27.5, 25),
                    labels = c("bmi40", "bmi35", "bmi30", "bmi27.5", "bmi25"))
bands[is.na(bands)] <- FALSE
d <- cbind(d, bands)
d$under25 <- !is.na(d$BMXBMI) & d$BMXBMI < 25
groups <- c("bmi35", "bmi30", "bmi27.5", "bmi25")
full <- boundary_check(d, outcome = "sbp", groups = groups, official = c("bmi35", "bmi30"),
                       core = "bmi40", reference = "under25", fixed_reference = TRUE,
                       controls = ~ age + I(age^2) + sex + race, weights = "WTMEC2YR",
                       strata = "SDMVSTRA", cluster = "SDMVPSU", subset = "insample")
res <- keep_definitions(full, nested_definitions(groups))
```

**Result.** 5,766 rows, 5 definitions. The official gap is 2.06 mmHg (SE
0.53). The adjusted gap is 2.9 mmHg at a cutoff of 40, 2.1 at 30 and 1.2
at 25; the lowest and highest are 1.24 mmHg \[-0.22, 2.70\] and 2.90
mmHg \[0.91, 5.17\]. Border fragility is 80.4%, by adding `bmi27.5` and
`bmi25`: only lowering the cutoff all the way to 25 moves the gap from
the official figure by more than sampling noise. The border test has p =
0.029. The average over definitions is not computed, because only nested
definitions are kept.

**Caveat.** The groups here are nested bands, so the 2^K definitions are
replaced by five. Blood pressure is one outcome among many that a BMI
cutoff could be checked against.

### Who counts as having long COVID?

**The border question.** Surveys ask whether symptoms lasted three
months or longer, and whether they are present now. A study can count
anyone who ever reported long symptoms, only those who report them now,
or only those whose symptoms limit daily activities a lot. Does the
score of people in the category differ from people who never had COVID
by much depending on which?

**Setup.** Census Household Pulse Survey, weeks 46 to 53 (June 2022 to
January 2023), 397,676 respondents with complete answers (267,449 when
people with short COVID are left out). The outcome is a four-item
negative-affect score from 4 to 16 (anxious, worried, little interest,
down). Definitions that are inside one another: `current` (long symptoms
now) inside `ever` (now or not now), and, in weeks 49 to 53 only,
`limiting` inside `current`. Reference: people who never had COVID.
People who had COVID without long symptoms are either left out (`main`)
or in the reference; both are shown, because the package cannot say
which is right. Controls: male, in paid work, age band, education, race,
state and week. The `limiting` definition is added the same way and is
not in the code shown. Replicate weights, `rep_type = "sdr"`, as the
Census Bureau’s Source and Accuracy statement describes.

``` r

d$use <- d$cc & d$status != "short"   # main; use d$cc to keep short COVID in the reference
d$ever <- d$status %in% c("long_not_now", "long_now")
d$current <- d$status == "long_now"
res <- compare_definitions(d, "affect", c(Current = "current", Ever = "ever"),
                           controls = ~ male + work + ageband + educ + race + state + week,
                           weights = "PWEIGHT", repweights = paste0("PWEIGHT", 1:80),
                           rep_type = "sdr", subset = "use")
contrast(res, "Ever", "Current")
```

**Result.** With people who had COVID but no long symptoms left out of
the reference, the adjusted score is 1.75 points higher (SE 0.05) for
long COVID now than for never having had COVID, and 1.14 points higher
(SE 0.04) for long COVID now or not now; the difference is -0.61 (SE
0.03). With those people in the reference, the figures are 2.00 (SE
0.05) and 1.39 (SE 0.04), and the difference is again -0.61. In weeks 49
to 53, counting only those whose symptoms limit activity a lot gives 3.5
points (SE 0.13) against 1.8 for long COVID now. Moving people with
short COVID into the reference changes each gap by about 0.25 points,
which is not small next to the differences between definitions.
Unweighted, the gap for long COVID now in the paper’s own regression is
1.6261 and ours is 1.6256 on 570 fewer rows
(`validation/replications.md`, section C).

**Caveat.** These are differences in a survey score between groups of
respondents, adjusted for the listed controls; they say nothing about
what caused the difference, and people with and without long symptoms
may differ in ways the controls do not capture. The Household Pulse unit
response rate was 4.7% in week 49. The paper’s regression puts all three
COVID groups in one model; this comparison fits each definition against
the reference separately, so its numbers are not the paper’s.

## Economics

### Where is the poverty line?

**The border question.** The official line is 100% of the poverty
threshold. Is the line at 125% or 150% a different story?

**Setup.** ACS 2024 1-year public-use file, Oklahoma, ages 25 to 61,
civilians outside institutions. `POVPIP` is the income-to-poverty ratio
in percent. Cut with
[`cut_groups()`](https://maljahmi.github.io/whocounts/reference/cut_groups.md)
at 50, 100, 125, 150 and 200: core below 50, groups 50 to 100, 100 to
125, 125 to 150 and 150 to 200. Official: the band 50 to 100 added to
the core, a cutoff of 100. Reference: 200 and over, fixed. Nested
definitions kept with
[`keep_definitions()`](https://maljahmi.github.io/whocounts/reference/keep_definitions.md).
Outcome: employed. Controls: age, age squared, sex. The 80 replicate
weights, successive-difference, `rep_type = "sdr"`.

``` r

bands <- cut_groups(d$POVPIP, c(0, 50, 100, 125, 150, 200),
                    labels = c("under50", "p50_100", "p100_125", "p125_150", "p150_200"))
d <- cbind(d, bands)
d$over200 <- d$POVPIP >= 200
groups <- c("p50_100", "p100_125", "p125_150", "p150_200")
full <- boundary_check(d, outcome = "employed", groups = groups, official = "p50_100",
                       core = "under50", reference = "over200", fixed_reference = TRUE,
                       controls = ~ age + I(age^2) + sex, weights = "PWGTP",
                       repweights = paste0("PWGTP", 1:80), rep_type = "sdr")
res <- keep_definitions(full, nested_definitions(groups))
```

**Result.** 16,243 rows, 5 definitions. The official gap is -48.8 points
(SE 1.4). The adjusted employment rate is 59 points lower below 50
percent, 49 points lower below the official line of 100, and 32 points
lower below 200. The lowest and highest gaps are -59.4 \[-63.9, -54.9\]
and -31.8 \[-34.3, -29.3\]. Border fragility is 27.0%: adding `p100_125`
moves the gap by more than sampling noise. The border test has p \<
0.0001. The average over definitions is not computed.

**Caveat.** One state and one year. The reference is fixed at 200
percent and over, so the gaps are against better-off people, not against
everyone else.

### Who counts as unemployed?

**The border question.** The headline unemployment rate counts people
without work who looked for it (U-3). Broader measures add discouraged
workers (U-4), other marginally attached workers (U-5) and people
working part time for economic reasons (U-6).

**Setup.** Current Population Survey basic monthly file, October 2026,
ages 25 to 61. Core: unemployed (U-3). Groups: `discouraged`,
`other_marginal`, `part_time_economic`. Reference, fixed: employed and
not part time for economic reasons. Nested definitions kept, U-3 to U-6.
Outcome: bachelor’s degree or higher, a variable that is not part of any
definition. Controls: age, age squared, sex. Weight `PWCMPWGT`. The
public file has no replicate weights or design variables, so state
stands in for the stratum and household for the cluster.

``` r

groups <- c("discouraged", "other_marginal", "part_time_economic")
full <- boundary_check(d, outcome = "bachelors", groups = groups, official = character(0),
                       core = "unemployed", reference = "other_employed", fixed_reference = TRUE,
                       controls = ~ age + I(age^2) + sex, weights = "w",
                       strata = "state", cluster = "hh", subset = "insample")
res <- keep_definitions(full, nested_definitions(groups))
```

**Result.** 33,549 rows, 4 definitions. The official gap is -12.2 points
(SE 1.8): the share with a bachelor’s degree or higher is 12 points
below that of employed people not working part time for economic
reasons, and 16 points below when the U-6 groups are added. The lowest
and highest gaps are -15.6 \[-18.6, -12.6\] and -12.2 \[-16.2, -8.1\].
Border fragility is 19.7%: adding `discouraged` and `other_marginal`
(U-5) moves the gap by more than sampling noise. The border test has p =
0.012. The average over definitions is not computed. The weighted rates
from the same file, ages 16 and over, not seasonally adjusted, are U-3
3.93, U-4 4.19, U-5 4.83 and U-6 7.46 percent, against the published
figures of 3.9, 4.2, 4.8 and 7.5 (Bureau of Labor Statistics, table
A-15, not seasonally adjusted).

**Caveat. The standard errors are approximate.** The public file does
not identify the sample’s primary sampling units, so the intervals are
likely too narrow. One month only.

## Demography and political science

### Who counts as American Indian and Alaska Native?

**The border question.** Is the category people who report AIAN alone,
or also those who report it with another race, or who are also Hispanic?

**Setup.** ACS 2024 1-year file, Oklahoma, ages 25 to 61. Core: AIAN
alone, not Hispanic. Groups: `alone_hispanic` (AIAN alone and Hispanic),
`and_white` (AIAN and White only), `and_black` (AIAN and Black only),
`other_combination`. Official: AIAN alone, Hispanic or not (the core
plus `alone_hispanic`). Reference, fixed: White alone, not Hispanic.
Outcome: employed. Controls: age, age squared, sex. Replicate weights as
above.

``` r

groups <- c("alone_hispanic", "and_white", "and_black", "other_combination")
res <- boundary_check(d, outcome = "employed", groups = groups, official = "alone_hispanic",
                      core = "core", reference = "nh_white", fixed_reference = TRUE,
                      controls = ~ age + I(age^2) + sex, weights = "PWGTP",
                      repweights = paste0("PWGTP", 1:80), rep_type = "sdr")
```

**Result.** 13,364 rows, 16 definitions. The official gap is -6.5 points
(SE 1.6). The employment rate is 5 to 7 points lower than the reference
under all 16 definitions; the lowest and highest gaps are -6.9 \[-10.7,
-3.3\] and -5.0 \[-8.0, -2.0\]. Border fragility is “robust up to 95%”:
no definition searched moves the gap by more than sampling noise. The
border test has p = 0.425. The average over definitions, each group with
probability 0.5, is -5.9 \[-8.4, -3.4\].

**Caveat.** The combinations include Hispanic and non-Hispanic people.
One state, one year.

### Which origins count as Hispanic?

**The border question.** The Census definition counts every Hispanic
origin. Would Mexican origin alone give a different gap?

**Setup.** ACS 2024 1-year file, New Mexico, ages 25 to 61. Core:
Mexican origin, the largest group. Groups: Spaniard, all other Spanish,
Hispanic or Latino origins, Puerto Rican, Cuban, Central American, and
Dominican or South American. Official: every origin on, the Census
definition. Reference, fixed: White alone, not Hispanic. Outcome:
employed. Controls: age, age squared, sex. Replicate weights as above.

``` r

groups <- c("spaniard", "all_other", "puerto_rican", "cuban",
            "central_american", "dominican_or_south_american")
res <- boundary_check(d, outcome = "employed", groups = groups, official = groups,
                      core = "core", reference = "nh_white", fixed_reference = TRUE,
                      controls = ~ age + I(age^2) + sex, weights = "PWGTP",
                      repweights = paste0("PWGTP", 1:80), rep_type = "sdr")
```

**Result.** 6,414 rows, 64 definitions. The adjusted employment gap goes
from 3.7 points lower with every origin counted (the Census definition;
SE 1.4) to 1.7 points lower with Mexican origin alone. The lowest and
highest gaps are -3.7 \[-7.0, -0.3\] and -1.7 \[-5.2, 1.9\]. Border
fragility is “robust up to 32%”. The border test has p = 0.116, so no
definition differs from the official one by more than sampling noise.
The average over definitions, each group with probability 0.5, is -2.8
\[-5.6, 0.0\].

**Caveat.** Four of the six groups have fewer than 70 records. New
Mexico was used because Oklahoma has 38 “Spaniard” and 76 “all other”
records at ages 25 to 61.

### White working class (an idea, not run)

This one has not been tried. People who study the white working class
draw the border in different places: no bachelor’s degree, a low income,
a manual or service occupation, or a mix. A check would take one
definition as official, name the others as contested groups, and use a
political outcome from a survey with a documented design. No data have
been chosen, no code has been run, and there is no result. Treat it as a
question the package could be pointed at, not a finding.
