#' Estimate a gap under every way of drawing a category's border
#'
#' `boundary_check()` switches each contested group in and out of a category
#' and estimates the gap between the category and a reference group under
#' every resulting definition: \eqn{2^K} definitions for \eqn{K} contested
#' groups. Each gap is the coefficient on category membership in a weighted
#' least-squares regression of `outcome` (or, for a 0/1 outcome, comes from a
#' logit model if you ask for one), with optional controls and fixed
#' effects, and has a design-based standard error for stratified, clustered
#' samples or for replicate weights.
#'
#' @section Who is in the category and the reference:
#' A row is in the category under a definition if it is in the core or
#' belongs to any group the definition switches on. A row can belong to
#' several groups, for example through a first and a second ancestry. A row
#' outside the category is in the reference group if `reference` is `TRUE`
#' for it, and otherwise leaves the sample (with `reference = NULL`, every row
#' outside the category is in the reference). People switched out of the
#' category therefore join the reference only when they qualify for it (for
#' example, when they also report White race), so the reference shrinks as
#' the category grows. For a fixed reference, set `reference` to `TRUE` only
#' for rows that are in no contested group and not in the core.
#'
#' With `fixed_reference = TRUE`, rows that belong to any contested group are
#' never in the reference: a group that is switched off leaves the sample, so
#' every definition is compared with the same people.
#'
#' @section What the gap averages:
#' With controls, a regression coefficient on category membership is not the
#' population-share average of the groups' own gaps. Least squares gives more
#' weight to groups whose membership the controls predict poorly (Angrist,
#' 1998; Aronow and Samii, 2016; Sloczynski, 2022), and with the default
#' reference a group that is switched off moves into the comparison group. A
#' gap can therefore move between definitions for three reasons: who joined
#' the category, who joined or left the reference, and how the regression
#' reweights everyone. [decompose_change()] separates the first two;
#' `fixed_reference = TRUE` removes the second; and [group_gaps()] reports
#' each group's own gap against the fixed reference, which no definition
#' changes.
#'
#' @section Standard errors:
#' With `strata` and `cluster` (or neither), the standard errors use Taylor
#' linearization for a stratified, clustered design, the estimator
#' `survey::svyglm()` uses: clusters are nested in strata, there is no finite
#' population correction, and a stratum with a single cluster is centered at
#' the grand mean (`options(survey.lonely.psu = "adjust")`). Confidence
#' intervals and tests use a t distribution; see Degrees of freedom. The
#' design is
#' built from every row of `data`; rows outside a definition's sample
#' contribute zero, which is how `survey::subset()` treats a subpopulation.
#'
#' With `repweights`, every definition is re-estimated with each replicate
#' weight and the variance is `rep_scale * sum(rep_rscales * (replicate -
#' center)^2)`, centered at the full-sample estimate when `rep_mse = TRUE`
#' (the Census Bureau's practice for the ACS) and at the mean of the
#' replicates otherwise. The defaults for `rep_scale` follow `rep_type`:
#' `4 / R` for successive-difference weights (`"sdr"`, the ACS and CPS),
#' `(R - 1) / R` for `"jk1"`, `1 / R` for `"brr"`, `1 / (R (1 - rho)^2)` for
#' `"fay"` (balanced repeated replication with Fay's coefficient `rep_rho`),
#' and `1 / (R - 1)` for `"bootstrap"`, with `R` replicates. The standard
#' errors match `survey::svrepdesign()` with the same settings. If you give
#' replicate weights and neither `rep_type` nor `rep_scale`, `"sdr"` is
#' assumed, with a message: the wrong type gives standard errors that are off
#' by a constant factor. For a stratified jackknife (JKn), use
#' `rep_type = "other"` with `rep_scale` and `rep_rscales`, and set `df` to
#' clusters minus strata. Negative replicate weights,
#' which the ACS has, are used as they are, with their sign, as the Census
#' Bureau directs; `survey::svyglm()` instead leaves those rows out of the
#' replicate, so its standard errors differ slightly. If the main weights were
#' rescaled (for example, a subsample's weights multiplied up), rescale the
#' replicate weights the same way.
#'
#' @section Logit models:
#' With `model = "logit"`, each definition gets its own weighted logistic
#' regression of the 0/1 outcome on membership, the controls and the fixed
#' effects (as indicators, at most 50 levels). With `effect = "difference"`
#' the gap is the average, over the people in that definition's sample, of the
#' predicted probability if in the category minus the predicted probability if
#' not, holding their controls as they are. This is on the same scale as the
#' linear model's gap. With `effect = "log_odds"` it is the coefficient;
#' `tidy_boundary(exponentiate = TRUE)` gives odds ratios.
#'
#' Prefer the difference when you compare definitions. With controls, an odds
#' ratio also moves with how much outcome variation is left unexplained, so two
#' definitions can have different odds ratios although the probabilities differ
#' by the same amount (Mood, 2010).
#'
#' Standard errors use the same design as the linear model. For the difference
#' they include the sampling of the people averaged over, so they can be a
#' little different from software that treats those people as fixed. A
#' definition in which everyone, or no one, on one side has the outcome has no
#' finite odds ratio and is reported as not estimable. Every definition is
#' fitted separately, so this is slower than the linear model, most of all with
#' many replicate weights and controls that take many values. The by-side part of
#' [decompose_change()] is not available.
#'
#' @section Survey design objects:
#' `design` takes a design from `survey::svydesign()` or a replicate design
#' from `survey::svrepdesign()` or `survey::as.svrepdesign()`. The data are
#' the design's own, unless `data` is also given, which must have the same
#' rows in the same order (for example, with group columns added).
#'
#' From a `svydesign()` design come the weights and the first stage's strata
#' and clusters; later stages are not used, and a message says so. A design
#' with a finite population correction, a two-phase design, a calibrated,
#' post-stratified, or raked design, and a subset that has lost sampled
#' clusters are errors. To estimate on part of the sample, give the full
#' design and use `subset`.
#'
#' From a replicate design come the full-sample and replicate weights,
#' `scale`, `rscales`, and `mse`. A replicate design calibrated after the
#' replicates were made is accepted, since its replicate weights carry the
#' calibration. The degrees of freedom are computed from the replicate
#' weights as with `repweights`; see Degrees of freedom. A `degf` set by hand
#' on the design is not read; pass it as `df`.
#'
#' @section Degrees of freedom:
#' The design degrees of freedom are clusters minus strata. A gap for a
#' category that sits in a few clusters has fewer: clusters with no one from
#' the category add nothing to what is known about it, and intervals built on
#' the full design degrees of freedom are then too narrow. So with
#' linearization each definition gets its own degrees of freedom. Count, in
#' each stratum, the clusters that hold someone from the category, but at
#' most the stratum's clusters minus one, and add over strata; do the same
#' for the reference; and take the smaller of the two, never below 1. When
#' every cluster holds both sides this is clusters minus strata. It is a
#' counting rule, not an estimate, in the spirit of the usual advice for
#' subpopulations (Korn and Graubard, 1999). The column `df` of the results
#' shows it, [group_gaps()] uses the same rule for each group, a difference
#' between two definitions uses the smaller of their two, and the joint band
#' scales each definition by its own. With replicate weights the degrees of
#' freedom are the same for every definition, because the clusters are not
#' known: the numerical rank of the replicate-weight matrix minus 1, at most
#' replicates minus one, as `survey::degf()` counts them. With bootstrap or
#' balanced repeated replicates of few clusters the rank, and so the degrees
#' of freedom, is far below the number of replicates. (Before 0.6.0 it was
#' always replicates minus one.) Setting `df` uses that number everywhere.
#'
#' @section Small groups:
#' The standard error of a gap for a group of one is too small, because one
#' person shows no variation, and with a handful of people it is still too
#' small. In simulations with no true gap, a group of one was "significant" at
#' the 5% level in most samples, and it carried the joint tests with it. So
#' definitions with fewer than `min_n` people on either side are left out: their
#' gaps are `NA`, and the band and tests skip them. The default of 10 removes the
#' worst cases, not every distortion; with 10 to 30 people read the result with
#' care. `min_n = 1` estimates everything, as versions before 0.8.0 did.
#'
#' @section Joint inference:
#' The \eqn{2^K} gaps come from the same data, so they are correlated. With
#' `joint = TRUE`, `boundary_check()` also estimates their covariance, which
#' gives a simultaneous confidence band over every definition (see
#' [confint()][confint.boundary_check]), standard errors for the difference
#' between any two definitions ([contrast()]), and a test of whether the gap
#' differs across definitions by more than sampling noise
#' ([summary()][summary.boundary_check]). With linearization this costs one
#' more product per block of rows, roughly the number of clusters times
#' \eqn{4^K} operations, so the default (`joint = NULL`) turns it on for up
#' to 512 definitions. With replicate weights it is nearly free and is on for
#' up to 4,096. The covariance among the official and named definitions is
#' always estimated.
#'
#' @section How it is fast:
#' The rows are read once into totals by cell (a fixed-effect level crossed
#' with a combination of groups). Each definition's regression is solved from
#' those totals, with the fixed effects partialled out, so nothing is refit
#' from scratch. One more pass over the rows gives every definition's
#' standard error at once.
#'
#' @section Multiple testing:
#' \eqn{2^K} definitions are \eqn{2^K} tests. Report the whole range, or use
#' the joint band; do not pick the definition that gives the answer you want.
#'
#' @param data A data frame with one row per person or unit. May be left out
#'   when `design` is given.
#' @param outcome Name of the outcome column, numeric or TRUE/FALSE.
#' @param groups Names of logical (or 0/1) columns, one per contested group:
#'   `TRUE` if the row belongs to that group. The column names become the
#'   group names. At most 20 groups.
#' @param official Which of `groups` the official (baseline) definition
#'   switches on. Use `character(0)` if the official definition is the core
#'   alone.
#' @param reference Name of a logical column: rows that are in the reference
#'   group whenever they are outside the category. `NULL` (the default) means
#'   everyone who is not in the category, the same as a column that is `TRUE`
#'   on every row. With `fixed_reference = TRUE`, it means everyone who is in
#'   no contested group and not in the core.
#' @param core Name of a logical column: rows that are in the category under
#'   every definition. `NULL` (the default) means no core.
#' @param controls Control variables, as a one-sided formula such as
#'   `~ age + I(age^2) + factor(educ)` or a character vector of terms. `NULL`
#'   (the default) gives raw gaps.
#' @param fe Name of a column (or several, which are interacted) defining
#'   fixed effects, such as survey year. The gap then compares the category
#'   and the reference within fixed-effect cells.
#' @param weights Name of the weight column. `NULL` gives every row weight 1
#'   (an unweighted analysis). `strata` and `cluster` still apply with
#'   `weights = NULL`, as in a survey whose published design variables are
#'   used without weights; see the last example.
#' @param strata,cluster Names of the stratum and cluster (primary sampling
#'   unit) columns. `NULL` means a single stratum, or each row its own
#'   cluster.
#' @param repweights Names of replicate weight columns, for example
#'   `paste0("REPWTP", 1:80)`. Use either these or `strata` and `cluster`.
#' @param rep_type Kind of replicate weights, which sets the default
#'   `rep_scale`: `"sdr"`, `"jk1"`, `"brr"`, `"fay"`, `"bootstrap"`, or
#'   `"other"`. Say which; see Standard errors.
#' @param rep_rho Fay's coefficient, for `rep_type = "fay"`.
#' @param rep_scale,rep_rscales Overall and per-replicate multipliers in the
#'   replicate variance. `rep_rscales` defaults to 1 for every replicate.
#' @param rep_mse If `TRUE` (the default), center the replicate variance at
#'   the full-sample estimate; if `FALSE`, at the mean of the replicates.
#' @param subset Rows to estimate on: a logical vector with one value per row,
#'   or the name of a logical column. Rows outside it still count toward the
#'   survey design.
#' @param describe Variables to summarize in the category under every
#'   definition, as a character vector or a one-sided formula such as
#'   `~ foreign + educ`. Numeric and logical variables give a weighted mean;
#'   factors and character variables give the share in each level. Missing
#'   values are left out variable by variable.
#' @param named Definitions to label in the output: a named list, each element
#'   a character vector of the groups that definition switches on.
#' @param joint Estimate the covariance across all definitions, for the
#'   simultaneous band and [contrast()] between any two definitions. `NULL`
#'   (the default) decides by the number of definitions; see Joint inference.
#' @param fixed_reference If `TRUE`, the reference is only the `reference`
#'   rows that belong to no contested group, so it is the same under every
#'   definition. The default, `FALSE`, lets a group that is switched off join
#'   the reference when its rows qualify.
#' @param df Degrees of freedom for confidence intervals and tests. `NULL`
#'   (the default) gives each definition its own, at most clusters minus
#'   strata, or, with replicate weights, the rank of those weights minus 1
#'   for all; see Degrees of freedom. Use
#'   `Inf` for normal critical values.
#' @param label What to call the category in printed output.
#' @param check If `TRUE` (the default), refit the official definition and the
#'   definition with every group switched on directly, row by row, and warn if
#'   the fast algebra disagrees.
#' @param verbose If `TRUE`, report dropped rows and progress.
#' @param design A survey design from the 'survey' package, in place of
#'   `weights`, `strata`, `cluster`, and the replicate arguments; see Survey
#'   design objects.
#' @param model `"linear"` (the default) or, for a 0/1 outcome, `"logit"`; see
#'   Logit models.
#' @param effect With `model = "logit"`, what each gap is: `"difference"` (the
#'   default), the average difference in predicted probability, or
#'   `"log_odds"`, the coefficient, whose exponential is the odds ratio.
#' @param min_n Smallest number of people (rows with positive weight) the
#'   category and the reference must each have. A definition below it is not
#'   estimated, with a warning; see Small groups.
#'
#' @return An object of class `boundary_check`: a list whose `results` element
#'   is a data frame with one row per definition, ordered by `code` (the sum of
#'   \eqn{2^{k-1}} over the groups \eqn{k} the definition switches on). Its
#'   columns are `code`; one 0/1 column per group; `gap`, `se`, and `t`;
#'   `df` (its degrees of freedom); `n_category` and `n_reference` (rows);
#'   `pop_category` and
#'   `pop_reference` (sums of weights); one `mean_` column per described
#'   variable or level; `n_changes` (border decisions that differ from the
#'   official definition); `moved` (weighted people moved into or out of the
#'   category, as a share of the official category); `official`; `name` (from
#'   `named`); and `change` (the definition in words, relative to the official
#'   one). The list also holds `group_gaps` (see [group_gaps()]), the
#'   covariances, the replicate estimates if
#'   any, the direct refits (`check`), and the settings used. See
#'   [summary()][summary.boundary_check], [plot()][plot.boundary_check],
#'   [confint()][confint.boundary_check], [contrast()], [decompose_change()],
#'   [breakdown()], [breakdown_frontier()], [group_gaps()], and
#'   [group_influence()].
#' @references Korn, E. L., and Graubard, B. I. (1999). \emph{Analysis of
#'   Health Surveys}. Wiley.
#'
#'   Angrist, J. D. (1998). Estimating the labor market impact of
#'   voluntary military service using Social Security data on military
#'   applicants. \emph{Econometrica}, 66(2), 249--288.
#'
#'   Aronow, P. M., and Samii, C. (2016). Does regression produce
#'   representative estimates of causal effects? \emph{American Journal of
#'   Political Science}, 60(1), 250--267.
#'
#'   Mood, C. (2010). Logistic regression: Why we cannot do what we think we
#'   can do, and what we can do about it. \emph{European Sociological Review},
#'   26(1), 67--82.
#'
#'   Sloczynski, T. (2022). Interpreting OLS estimands when treatment effects
#'   are heterogeneous: Smaller groups get larger weights. \emph{Review of
#'   Economics and Statistics}, 104(3), 501--509.
#'
#' @examples
#' d <- toy_survey
#' contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
#' for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
#' d$core <- in_any(d, c("origin1", "origin2"), "Coast")
#'
#' res <- boundary_check(d, outcome = "logwage", groups = contested,
#'                       official = c("Delta", "Hills"), reference = "white",
#'                       core = "core", controls = ~ age + I(age^2) + female + educ,
#'                       fe = "year", weights = "weight", strata = "stratum",
#'                       cluster = "household", describe = ~ female + educ,
#'                       named = list(Wide = contested), label = "Coastal")
#' res
#' summary(res)
#'
#' # Unweighted, but with the design: strata and clusters work with weights = NULL
#' boundary_check(d, outcome = "logwage", groups = contested,
#'                official = c("Delta", "Hills"), reference = "white",
#'                core = "core", strata = "stratum", cluster = "household",
#'                verbose = FALSE)
#'
#' # A 0/1 outcome with a logit model: gaps are differences in probability
#' six <- c("hearing", "vision", "cognitive", "ambulatory", "selfcare", "independent")
#' boundary_check(acs_disability, "employed", groups = six[1:3], official = six[1:3],
#'                fixed_reference = TRUE, controls = ~ age + sex, weights = "PWGTP",
#'                model = "logit", verbose = FALSE)
#' @export
boundary_check <- function(data = NULL, outcome, groups, official, reference = NULL, core = NULL,
                           controls = NULL, fe = NULL, weights = NULL,
                           strata = NULL, cluster = NULL, repweights = NULL,
                           rep_type = c("sdr", "jk1", "brr", "fay", "bootstrap", "other"),
                           rep_scale = NULL, rep_rscales = NULL, rep_mse = TRUE, rep_rho = NULL,
                           subset = NULL, describe = NULL, named = NULL, joint = NULL,
                           fixed_reference = FALSE, df = NULL,
                           label = "category", check = TRUE, verbose = TRUE, design = NULL,
                           model = c("linear", "logit"), effect = c("difference", "log_odds"),
                           min_n = 10) {
  model <- match.arg(model)
  if (model == "linear" && !missing(effect) && !identical(effect[1], "difference"))
    stop("`effect = \"log_odds\"` needs `model = \"logit\"`.", call. = FALSE)
  effect <- match.arg(effect)
  if (!is.numeric(min_n) || length(min_n) != 1 || is.na(min_n) || min_n < 1)
    stop("`min_n` must be one number, at least 1.", call. = FALSE)
  call <- match.call()
  t0 <- Sys.time()
  if (!is.character(label) || length(label) != 1 || is.na(label))
    stop("`label` must be a single string.", call. = FALSE)
  if (!is.null(design)) {
    given <- c(weights = !is.null(weights), strata = !is.null(strata), cluster = !is.null(cluster),
               repweights = !is.null(repweights), rep_type = !missing(rep_type),
               rep_scale = !is.null(rep_scale), rep_rscales = !is.null(rep_rscales),
               rep_mse = !missing(rep_mse), rep_rho = !is.null(rep_rho))
    if (any(given))
      stop("`design` already describes the survey design; do not also give: ",
           paste(names(given)[given], collapse = ", "), call. = FALSE)
    from <- design_columns(design, data)
    data <- from$data
    weights <- from$weights
    strata <- from$strata
    cluster <- from$cluster
    repweights <- from$repweights
    rep_scale <- from$rep_scale
    rep_rscales <- from$rep_rscales
    rep_mse <- from$rep_mse
    if (!is.null(from$rep_type)) rep_type <- from$rep_type
  }
  if (!is.null(repweights) && missing(rep_type) && is.null(rep_scale))
    message("Assuming successive-difference replicate weights (rep_type = \"sdr\", variance scale 4/R), ",
            "as in the ACS and CPS. Set `rep_type` if yours are another kind.")
  rep_type <- match.arg(rep_type)
  p <- prepare_inputs(data, outcome, groups, official, reference, core, controls, fe,
                      weights, strata, cluster, repweights, rep_type, rep_scale, rep_rscales,
                      rep_mse, subset, describe, named, verbose, fixed_reference, rep_rho)
  p$model <- model
  p$effect <- effect
  if (model == "logit") {
    if (!all(p$y %in% c(0, 1)))
      stop("`model = \"logit\"` needs an outcome of 0 and 1.", call. = FALSE)
    if (max(p$fe) > MAX_LOGIT_FE)
      stop(sprintf("`model = \"logit\"` takes at most %d fixed-effect levels; this has %s.", MAX_LOGIT_FE,
                   fmt_int(max(p$fe))), call. = FALSE)
  }
  df_given <- !is.null(df)
  if (!df_given) {
    df <- if (is.null(p$rep)) p$des$n_clusters - p$des$n_strata else p$rep_df
    if (df < 1)
      stop(if (is.null(p$rep))
        sprintf("The design has no degrees of freedom: %s clusters in %s strata. ",
                fmt_int(p$des$n_clusters), fmt_int(p$des$n_strata)) else
        "The design has no degrees of freedom: the replicate weights are all multiples of one another. ",
        "Check `strata` and `cluster`, or set `df` yourself.", call. = FALSE)
  }
  if (!is.numeric(df) || length(df) != 1 || is.na(df) || df < 1)
    stop("`df` must be one number, at least 1; use Inf for normal critical values.", call. = FALSE)
  cells <- make_cells(p)
  mom <- cell_moments(p, cells, p$w)
  Z <- all_definitions(p$groups)
  joint <- resolve_joint(joint, nrow(Z), !is.null(p$rep))
  key <- unique(c(def_code(p$official, p$groups),
                  vapply(p$named, def_code, numeric(1), groups = p$groups)))
  say(verbose, "%d contested groups, %s definitions, %s rows in %s cells%s", ncol(Z),
      fmt_int(nrow(Z)), fmt_int(length(p$y)), fmt_int(cells$nc),
      if (joint) "; estimating the covariance across definitions" else "")
  est <- estimate_all(p, cells, mom, Z, joint, key, verbose)
  chk <- if (isTRUE(check)) check_direct(p, cells, Z, est)
  small <- few_people(p, cells, Z, min_n) & !is.na(est$gap)
  est <- blank_estimates(est, small, key)
  res <- results_table(cells, mom, Z, est, p)
  dfp <- if (!df_given && is.null(p$rep)) df_prepare(p, cells)
  at <- seq_len(match("t", names(res)))
  res <- cbind(res[at], df = if (is.null(dfp)) rep(df, nrow(res)) else pmin(df, df_definitions(dfp, Z)),
               res[-at])
  if (any(small)) warn_small(sum(small), nrow(res), min_n)
  lost <- is.na(res$gap) & !small & res$n_category > 0 & res$n_reference > 0
  if (model == "logit" && any(lost))
    warning(sprintf("%s of %s definitions have no logit estimate: ", fmt_int(sum(lost)), fmt_int(nrow(res))),
            "everyone, or no one, on one side has the outcome, or membership cannot be told apart from the controls.",
            call. = FALSE)
  if (is.na(res$gap[res$official]))
    warning("The official definition's gap cannot be estimated: its category or ",
            "reference is empty or below `min_n`, or they never share a fixed-effect cell.", call. = FALSE)
  jt <- if (joint) joint_draws(est$V, res, df)
  gg <- group_gaps_est(p, cells, mom, dfp, df, min_n)
  store <- if (model == "linear" && cells$nc * max(1, ncol(p$X))^2 <= 5e6)
    list(cells = cells[c("info", "nc", "L", "lev", "bits", "n")], mom = mom)
  out <- list(results = res, groups = p$groups, official = p$official, named = p$named,
              label = label, call = call,
              spec = list(outcome = outcome, controls = p$controls, fe = fe,
                          weights = weights, strata = strata, cluster = cluster,
                          variance = if (is.null(p$rep)) "linearization" else "replicate weights",
                          n_replicates = if (!is.null(p$rep)) ncol(p$rep),
                          has_core = !is.null(core), n = length(p$y),
                          n_strata = p$des$n_strata, n_clusters = p$des$n_clusters,
                          dropped = p$dropped, aliased = p$aliased, joint = joint,
                          fixed_reference = fixed_reference, df = df,
                          model = model, effect = effect, min_n = min_n, n_small = sum(small)),
              group_gaps = gg$table, group_vcov = gg$V, vcov = est$V, vcov_key = est$Vkey, joint = jt, replicates = est$TH,
              store = store, check = chk,
              seconds = as.numeric(difftime(Sys.time(), t0, units = "secs")))
  class(out) <- "boundary_check"
  out
}

# definitions with fewer than min_n people of positive weight on either side
few_people <- function(p, cells, Z, min_n) {
  n <- tabulate(cells$cell[p$w > 0], cells$nc)
  out <- logical(nrow(Z))
  for (ch in chunks(nrow(Z), chunk_size(nrow(Z), cells$nc))) {
    m <- def_membership(cells, Z[ch, , drop = FALSE])
    out[ch] <- pmin(m$a %*% n, m$b %*% n) < min_n
  }
  out
}

# a gap that rests on a few people has a standard error that misses most of its
# noise, so it is withheld everywhere, the joint band and the tests included
blank_estimates <- function(est, small, key) {
  if (!any(small)) return(est)
  est$gap[small] <- est$se[small] <- NA
  if (!is.null(est$V)) est$V[small, ] <- est$V[, small] <- NA
  k <- small[key + 1]
  est$Vkey[k, ] <- est$Vkey[, k] <- NA
  if (!is.null(est$TH)) est$TH[, small] <- NA
  est
}

warn_small <- function(n, of, min_n) {
  w <- simpleWarning(sprintf(paste0("%s of %s definitions have fewer than %g people in the category or the ",
                                    "reference and are not estimated: their standard errors would be too small. ",
                                    "See `min_n`."), fmt_int(n), fmt_int(of), min_n))
  class(w) <- c("whocounts_small", class(w))
  warning(w)
}

resolve_joint <- function(joint, D, replicate) {
  if (is.null(joint)) joint <- D <= if (replicate) 4096 else 512
  if (!is.logical(joint) || length(joint) != 1 || is.na(joint))
    stop("`joint` must be TRUE, FALSE, or NULL.", call. = FALSE)
  if (joint && D > 4096)
    stop("The covariance across definitions is limited to 4,096 definitions (12 groups); ",
         "use joint = FALSE.", call. = FALSE)
  joint
}

# Validate the arguments and reduce the data to the rows that can enter some
# definition's sample. The survey design is built from every row.
prepare_inputs <- function(data, outcome, groups, official, reference, core, controls, fe,
                           weights, strata, cluster, repweights, rep_type, rep_scale,
                           rep_rscales, rep_mse, subset, describe, named, verbose,
                           fixed_reference = FALSE, rep_rho = NULL) {
  if (!is.logical(fixed_reference) || length(fixed_reference) != 1 || is.na(fixed_reference))
    stop("`fixed_reference` must be TRUE or FALSE.", call. = FALSE)
  if (!is.data.frame(data)) stop("`data` must be a data frame.", call. = FALSE)
  n <- nrow(data)
  if (n == 0) stop("`data` has no rows.", call. = FALSE)
  one_name <- function(x, arg, null_ok = FALSE) {
    if (null_ok && is.null(x)) return(invisible())
    if (!is.character(x) || length(x) != 1 || is.na(x) || x == "")
      stop(sprintf("`%s` must be the name of one column.", arg), call. = FALSE)
  }
  one_name(outcome, "outcome")
  one_name(reference, "reference", TRUE)
  one_name(core, "core", TRUE)
  one_name(weights, "weights", TRUE)
  one_name(strata, "strata", TRUE)
  one_name(cluster, "cluster", TRUE)
  if (!is.character(groups) || !length(groups) || anyNA(groups) || anyDuplicated(groups))
    stop("`groups` must be a character vector of distinct column names.", call. = FALSE)
  if (length(groups) > 20) stop("At most 20 contested groups (2^20 definitions).", call. = FALSE)
  clash <- intersect(groups, RESERVED)
  if (length(clash))
    stop("The results table uses these names, so rename the group columns: ",
         paste(clash, collapse = ", "), call. = FALSE)
  if (!is.null(fe) && (!is.character(fe) || !length(fe) || anyNA(fe)))
    stop("`fe` must be one or more column names.", call. = FALSE)
  if (!is.null(repweights)) {
    if (!is.character(repweights) || !length(repweights) || anyNA(repweights))
      stop("`repweights` must be a character vector of column names.", call. = FALSE)
    if (!is.null(strata) || !is.null(cluster))
      stop("Give either replicate weights or `strata` and `cluster`, not both.", call. = FALSE)
    if (anyDuplicated(repweights))
      stop("`repweights` lists these columns more than once: ",
           paste(unique(repweights[duplicated(repweights)]), collapse = ", "), call. = FALSE)
  }
  twice <- intersect(groups, c(reference, core))
  if (length(twice))
    stop("A contested group cannot also be the `reference` or `core` column: ",
         paste(twice, collapse = ", "), call. = FALSE)
  if (!is.null(core) && identical(core, reference))
    stop("`core` cannot also be the `reference` column.", call. = FALSE)
  if (is.character(describe) && !length(describe)) describe <- NULL
  if (inherits(describe, "formula")) describe <- all.vars(describe)
  if (!is.null(describe) && (!is.character(describe) || anyNA(describe)))
    stop("`describe` must be a character vector of column names or a one-sided formula.",
         call. = FALSE)
  sub_col <- if (is.character(subset) && length(subset) == 1) subset
  cols <- unique(c(outcome, groups, reference, core, fe, weights, strata, cluster, repweights,
                   describe, sub_col))
  miss <- setdiff(cols, names(data))
  if (length(miss)) stop("Not found in `data`: ", paste(miss, collapse = ", "), call. = FALSE)
  dup <- intersect(cols, names(data)[duplicated(names(data))])
  if (length(dup))
    stop("`data` has more than one column named: ", paste(dup, collapse = ", "), call. = FALSE)
  if (!is.character(official) || anyNA(official))
    stop("`official` must be a character vector of groups; use character(0) for the core alone.",
         call. = FALSE)
  bad <- setdiff(official, groups)
  if (length(bad))
    stop("`official` names groups that are not in `groups`: ", paste(bad, collapse = ", "),
         call. = FALSE)
  named <- check_named(named, groups)

  flag <- function(col) {
    v <- data[[col]]
    if (is.numeric(v) && all(v %in% c(0, 1, NA))) v <- v == 1
    if (!is.logical(v)) stop(sprintf("Column `%s` must be logical (TRUE/FALSE) or 0/1.", col), call. = FALSE)
    if (anyNA(v)) stop(sprintf("Column `%s` has missing values; set them to TRUE or FALSE first.", col),
                       call. = FALSE)
    v
  }
  member <- matrix(FALSE, n, length(groups), dimnames = list(NULL, groups))
  for (k in seq_along(groups)) member[, k] <- flag(groups[k])
  ref <- if (is.null(reference)) rep(TRUE, n) else flag(reference)
  if (fixed_reference) ref <- ref & rowSums(member) == 0
  in_core <- if (is.null(core)) logical(n) else flag(core)

  y <- data[[outcome]]
  if (!is.numeric(y) && !is.logical(y)) stop("`outcome` must be a numeric or TRUE/FALSE column.", call. = FALSE)
  y <- as.numeric(y)                               # integer columns overflow in the weighted sums
  if (is.null(weights) && !is.null(repweights))
    stop("Replicate weights need the full-sample weight too; set `weights`.", call. = FALSE)
  w <- if (is.null(weights)) rep(1, n) else data[[weights]]
  if (!is.numeric(w)) stop("`weights` must be a numeric column.", call. = FALSE)
  if (any(w < 0, na.rm = TRUE)) stop("`weights` has negative values.", call. = FALSE)
  w <- as.numeric(w)
  st <- if (!is.null(strata)) data[[strata]]
  cl <- if (!is.null(cluster)) data[[cluster]]
  if (anyNA(st)) stop("`strata` has missing values.", call. = FALSE)
  if (anyNA(cl)) stop("`cluster` has missing values.", call. = FALSE)
  des <- make_design(st, cl, n)

  use <- if (is.null(subset)) rep(TRUE, n) else if (!is.null(sub_col)) data[[sub_col]] else subset
  if (is.numeric(use) && all(use %in% c(0, 1, NA))) use <- use == 1
  if (!is.logical(use) || length(use) != n)
    stop("`subset` must be a logical vector with one value per row, or the name of a logical column.",
         call. = FALSE)
  use[is.na(use)] <- FALSE

  # rows that can be in some definition's sample; the rest matter only for the design
  est <- use & (in_core | ref | rowSums(member) > 0)
  dropped <- c(outcome = sum(est & !is.finite(y)))
  est <- est & is.finite(y)
  dropped["weights"] <- sum(est & !is.finite(w))
  est <- est & is.finite(w)
  if (length(fe)) {
    fe_na <- Reduce(`|`, lapply(fe, function(f) is.na(data[[f]])))
    dropped["fixed effects"] <- sum(est & fe_na)
    est <- est & !fe_na
  }
  if (!is.null(controls)) {
    if (is.character(controls)) controls <- stats::reformulate(controls)
    if (!inherits(controls, "formula") || length(controls) != 2)
      stop("`controls` must be a one-sided formula such as ~ age + factor(educ), ",
           "or a character vector of terms.", call. = FALSE)
    vars <- all.vars(controls)
    miss <- setdiff(vars, names(data))
    if (length(miss))
      stop("Variables in `controls` not found in `data`: ", paste(miss, collapse = ", "), call. = FALSE)
    cdat <- lapply(stats::setNames(vars, vars), function(v) data[[v]])
    ok <- if (length(vars)) do.call(stats::complete.cases, unname(cdat)) else rep(TRUE, n)
    dropped["controls"] <- sum(est & !ok)
    est <- est & ok
  }
  if (!is.null(repweights)) {
    for (v in repweights) if (!is.numeric(data[[v]]))
      stop(sprintf("Replicate weight `%s` must be numeric.", v), call. = FALSE)
    rep_na <- Reduce(`|`, lapply(repweights, function(v) !is.finite(data[[v]])))
    dropped["replicate weights"] <- sum(est & rep_na)
    est <- est & !rep_na
  }
  if (any(dropped > 0))
    say(verbose, "Rows left out for missing values: %s",
        paste(sprintf("%s (%s)", fmt_int(dropped[dropped > 0]), names(dropped)[dropped > 0]),
              collapse = ", "))
  idx <- which(est)
  if (!length(idx)) stop("No rows left to estimate on.", call. = FALSE)

  X <- matrix(0, length(idx), 0)
  if (!is.null(controls)) {
    mf <- suppressWarnings(stats::model.frame(controls, lapply(cdat, `[`, idx),
                                              na.action = stats::na.pass))   # NaN is caught below
    X <- stats::model.matrix(controls, mf)
    X <- standardize(X[, colnames(X) != "(Intercept)", drop = FALSE])
    bad <- !is.finite(X)
    if (any(bad))
      stop(sprintf("`controls` gives non-finite values (NaN or Inf) in %s rows, in: %s. ",
                   fmt_int(sum(rowSums(bad) > 0)),
                   paste(colnames(X)[colSums(bad) > 0], collapse = ", ")),
           "Check transformations such as log() of zero or negative values.", call. = FALSE)
  }
  fe_id <- rep(1L, length(idx))
  if (length(fe)) {
    key <- if (length(fe) == 1) data[[fe]][idx] else
      do.call(paste, c(lapply(fe, function(f) data[[f]][idx]), sep = "\r"))
    fe_id <- match(key, unique(key))
  }
  aliased <- character(0)
  if (ncol(X)) {
    keep <- non_aliased(X, w[idx], fe_id)
    aliased <- colnames(X)[setdiff(seq_len(ncol(X)), keep)]
    if (length(aliased)) {
      say(verbose, "Controls left out (no variation within fixed effects, or collinear): %s",
          paste(aliased, collapse = ", "))
      X <- X[, keep, drop = FALSE]
    }
  }

  rep <- NULL
  rep_df <- NULL
  if (!is.null(repweights)) {
    R <- length(repweights)
    rep_df <- replicate_df(data, repweights)
    rep <- vapply(repweights, function(v) as.numeric(data[[v]][idx]), numeric(length(idx)))
    rep <- matrix(rep, length(idx), R)
    if (is.null(rep_scale)) {
      if (rep_type == "other") stop("`rep_type = \"other\"` needs `rep_scale`.", call. = FALSE)
      if (rep_type == "fay" && (!is.numeric(rep_rho) || length(rep_rho) != 1 || is.na(rep_rho) ||
                                rep_rho < 0 || rep_rho >= 1))
        stop("`rep_type = \"fay\"` needs `rep_rho`, Fay's coefficient, at least 0 and below 1.", call. = FALSE)
      rep_scale <- switch(rep_type, sdr = 4 / R, jk1 = (R - 1) / R, brr = 1 / R,
                          fay = 1 / (R * (1 - rep_rho)^2), bootstrap = 1 / (R - 1))
    }
    if (is.null(rep_rscales)) rep_rscales <- rep(1, R)
    if (!is.numeric(rep_scale) || length(rep_scale) != 1 || !is.finite(rep_scale) ||
        !is.numeric(rep_rscales) || length(rep_rscales) != R || anyNA(rep_rscales))
      stop("`rep_scale` must be one number and `rep_rscales` one number per replicate.", call. = FALSE)
    if (!is.logical(rep_mse) || length(rep_mse) != 1 || is.na(rep_mse))
      stop("`rep_mse` must be TRUE or FALSE.", call. = FALSE)
  }

  dx <- NULL
  if (!is.null(describe)) {
    out <- list()
    for (v in describe) {
      x <- data[[v]][idx]
      if (is.numeric(x) || is.logical(x)) {
        out[[paste0("mean_", v)]] <- as.numeric(x)
      } else {
        f <- factor(x)
        for (lv in levels(f)) out[[paste0("mean_", v, "=", lv)]] <- ifelse(is.na(f), NA, as.numeric(f == lv))
      }
    }
    dx <- do.call(cbind, out)
  }
  clash <- intersect(groups, colnames(dx))
  if (length(clash))
    stop("The results table uses these names for `describe`, so rename the group columns: ",
         paste(clash, collapse = ", "), call. = FALSE)

  list(y = y[idx], w = w[idx], X = X, member = member[idx, , drop = FALSE],
       core = in_core[idx], ref = ref[idx] & !in_core[idx], fe = fe_id,
       row_cluster = des$cluster[idx], des = des, rep = rep, rep_scale = rep_scale,
       rep_rscales = rep_rscales, rep_mse = rep_mse, rep_df = rep_df, describe = dx, groups = groups,
       official = unique(official), named = named, controls = controls,
       dropped = dropped, aliased = aliased)
}

# Degrees of freedom of replicate weights, as survey::degf() counts them: the
# numerical rank of the n x R weight matrix, minus 1. The rank is taken from an
# R x R matrix M with M'M = W'W, built block by block, so the n x R matrix is
# never copied whole; qr() on M with survey's tolerance sees the same column
# norms and dependencies as on W. Every row of data counts, as in a design.
replicate_df <- function(data, repweights) {
  R <- length(repweights)
  n <- nrow(data)
  A <- matrix(0, R, R)
  for (rows in chunks(n, chunk_size(n, R))) {
    W <- vapply(repweights, function(v) as.numeric(data[[v]][rows]), numeric(length(rows)))
    W <- matrix(W, length(rows), R)
    A <- A + crossprod(W[is.finite(rowSums(W)), , drop = FALSE])
  }
  e <- eigen(A, symmetric = TRUE)
  M <- t(e$vectors) * sqrt(pmax(e$values, 0))
  min(qr(M, tol = 1e-05)$rank - 1, R - 1)
}

check_named <- function(named, groups) {
  if (is.null(named)) return(list())
  if (!is.list(named) || is.null(names(named)) || any(names(named) == "") ||
      anyDuplicated(names(named)))
    stop("`named` must be a list with a distinct name for each definition.", call. = FALSE)
  if ("official" %in% names(named))
    stop("`named` cannot use the name \"official\"; it refers to `official` already.", call. = FALSE)
  for (nm in names(named)) {
    d <- named[[nm]]
    if (length(d) && (!is.character(d) || anyNA(d)))
      stop(sprintf("`named$%s` must be a character vector of groups.", nm), call. = FALSE)
    bad <- setdiff(d, groups)
    if (length(bad))
      stop(sprintf("`named$%s` names groups that are not in `groups`: %s", nm,
                   paste(bad, collapse = ", ")), call. = FALSE)
  }
  lapply(named, function(d) unique(as.character(d)))
}

# Center and scale the controls. No gap depends on it, and without it a control
# far from zero, such as a timestamp, looks constant next to its own size.
standardize <- function(X) {
  for (j in seq_len(ncol(X))) {
    x <- X[, j]
    if (!all(is.finite(x))) next                     # reported by the caller
    size <- max(abs(x))
    x <- x - mean(x)
    s <- sqrt(mean(x * x))
    X[, j] <- if (s > 1e-12 * size) x / s else 0
  }
  X
}

# Columns of X that survive within the fixed effects and are not collinear,
# judged on every estimation row (as lm() would on the pooled sample).
non_aliased <- function(X, w, fe) {
  Wl <- as.vector(rowsum(w, fe, reorder = TRUE))
  Ml <- rowsum(X * w, fe, reorder = TRUE)
  XX <- crossprod(X, X * w) - crossprod(Ml * ifelse(Wl > 0, 1 / Wl, 0), Ml)
  d <- diag(XX)
  keep <- which(d > 1e-9 * colSums(X * X * w))
  if (length(keep) > 1) {
    s <- sqrt(d[keep])
    q <- qr(XX[keep, keep] / outer(s, s), tol = 1e-9)
    keep <- keep[sort(q$pivot[seq_len(q$rank)])]
  }
  keep
}
