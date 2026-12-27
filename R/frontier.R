#' How far the border must move to change the gap by a given amount
#'
#' For each target, a multiple of the official gap, finds the definition that
#' reaches it while moving the fewest people. A target below 1 asks how little
#' reclassification shrinks the gap to that share of its official size (0
#' erases it, and a negative target reverses it); a target above 1 asks how
#' little makes it that many times larger. Unlike `breakdown()`, the answer
#' does not depend on a significance threshold.
#'
#' The frontier describes the estimates. A definition that reaches a target
#' moved the estimated gap that far; whether the difference from the official
#' gap exceeds sampling noise is in `diff_se`, and
#' `breakdown(criterion = "difference")` tests it.
#'
#' @param x A `boundary_check` object.
#' @param ratios Targets, as multiples of the official gap. 1 is the official
#'   gap itself and is not allowed.
#' @return A data frame with one row per target: `ratio`, `target` (the gap to
#'   reach), `reached`, and for the definition that reaches it with the fewest
#'   people moved, `code`, `change`, `n_changes`, `moved`, `gap`, `se`, `diff`
#'   (its gap minus the official gap) and `diff_se` (`NA` unless the
#'   covariance across definitions was estimated).
#' @examples
#' d <- toy_survey
#' contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
#' for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
#' d$core <- in_any(d, c("origin1", "origin2"), "Coast")
#' res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"),
#'                       reference = "white", core = "core", fe = "year",
#'                       weights = "weight", strata = "stratum",
#'                       cluster = "household", verbose = FALSE)
#' breakdown_frontier(res)
#' @export
breakdown_frontier <- function(x, ratios = c(0, 0.25, 0.5, 0.75, 1.25, 1.5, 2, 3)) {
  if (!inherits(x, "boundary_check")) stop("`x` must come from boundary_check().", call. = FALSE)
  if (!is.numeric(ratios) || !length(ratios) || anyNA(ratios) || any(ratios == 1))
    stop("`ratios` must be numbers other than 1.", call. = FALSE)
  r <- x$results
  o <- which(r$official)
  g0 <- r$gap[o]
  if (is.na(g0) || g0 == 0) stop("The official definition's gap is zero or could not be estimated.", call. = FALSE)
  d <- if (!is.null(x$vcov)) diff_from_official(x) else list(diff = r$gap - g0, se = rep(NA_real_, nrow(r)))
  rel <- r$gap / g0
  rows <- lapply(ratios, function(q) {
    ok <- which(!is.na(rel) & !r$official & (if (q < 1) rel <= q else rel >= q))
    out <- data.frame(ratio = q, target = q * g0, reached = length(ok) > 0, code = NA_real_,
                      change = NA_character_, n_changes = NA_integer_, moved = NA_real_,
                      gap = NA_real_, se = NA_real_, diff = NA_real_, diff_se = NA_real_,
                      stringsAsFactors = FALSE)
    if (!length(ok)) return(out)
    i <- ok[which.min(r$moved[ok])]
    out[c("code", "change", "n_changes", "moved", "gap", "se")] <-
      list(r$code[i], r$change[i], r$n_changes[i], r$moved[i], r$gap[i], r$se[i])
    out$diff <- d$diff[i]
    out$diff_se <- d$se[i]
    out
  })
  do.call(rbind, rows)
}

#' Each group's own gap against a fixed reference
#'
#' Every definition's gap blends the gaps of the groups it includes. This
#' reports the pieces: the gap for the core and for each contested group,
#' each estimated against the same reference, the `reference` rows that belong
#' to no contested group and not to the core. The model, controls, fixed
#' effects, and standard errors are those of `boundary_check()`. No border
#' decision changes these numbers, so they show directly which groups pull the
#' category's gap up or down.
#'
#' @param x A `boundary_check` object.
#' @param level Confidence level.
#' @param joint If `TRUE` (the default), `low` and `high` form a simultaneous
#'   band over the groups; if `FALSE`, pointwise intervals.
#' @return A data frame with one row for the core (if any) and one per group:
#'   `group`, `gap`, `se`, `t`, `df`, `low`, `high`, `n` (rows), `pop` (sum of
#'   weights), and `in_official`. The critical value is attribute `crit`. A
#'   row is in a group's estimate if it belongs to that group and not to the
#'   core, so a row in two groups counts in both.
#' @examples
#' d <- toy_survey
#' contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
#' for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
#' d$core <- in_any(d, c("origin1", "origin2"), "Coast")
#' res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"),
#'                       reference = "white", core = "core", fe = "year",
#'                       weights = "weight", strata = "stratum",
#'                       cluster = "household", verbose = FALSE)
#' group_gaps(res)
#' @export
group_gaps <- function(x, level = 0.95, joint = TRUE) {
  if (!inherits(x, "boundary_check")) stop("`x` must come from boundary_check().", call. = FALSE)
  g <- x$group_gaps
  if (is.null(g)) stop("This object has no group gaps; rerun boundary_check().", call. = FALSE)
  dfg <- if (is.null(g$df)) rep(design_df(x), nrow(g)) else g$df
  crit <- crit_value(level, dfg)
  ok <- which(!is.na(g$gap) & g$se > 0)
  if (joint && length(ok) > 1)
    crit <- stats::quantile(sim_max_abs(stats::cov2cor(x$group_vcov[ok, ok, drop = FALSE]),
                                        df = dfg[ok]), level, names = FALSE)
  out <- data.frame(group = g$group, gap = g$gap, se = g$se, t = g$gap / g$se, df = dfg,
                    low = g$gap - crit * g$se, high = g$gap + crit * g$se, n = g$n, pop = g$pop,
                    in_official = g$group %in% c("core", x$official), stringsAsFactors = FALSE)
  attr(out, "crit") <- one_crit(crit)
  out
}

# gaps for the core and each group against the fixed reference (rows in no group)
group_gaps_est <- function(p, cells, mom, dfp = NULL, df = Inf, min_n = 1) {
  info <- cells$info
  A <- t(cells$bits)                                   # core cells have no bits set
  rownames(A) <- p$groups
  if (any(info$core)) A <- rbind(core = as.numeric(info$core), A)
  B <- matrix(as.numeric(info$ref & info$sig == 0), nrow(A), cells$nc, byrow = TRUE)
  en <- make_engine(p, cells)
  if (identical(p$model, "logit")) mom_fit <- en$moments(p$w) else mom_fit <- mom
  par <- en$solve(mom_fit, A, B)
  gap <- par$beta
  n_pos <- tabulate(cells$cell[p$w > 0], cells$nc)
  gap[pmin(A %*% n_pos, B %*% n_pos) < min_n] <- NA
  if (is.null(p$rep)) {
    V <- en$var(par, A, B, cov = TRUE)$cov
  } else {
    R <- ncol(p$rep)
    TH <- t(vapply(seq_len(R), function(r)
      en$solve(en$moments(p$rep[, r]), A, B, par)$beta, numeric(nrow(A))))
    if (nrow(A) == 1) TH <- matrix(TH, R, 1)
    dev <- TH - rep(if (p$rep_mse) gap else colMeans(TH), each = R)
    V <- crossprod(dev * (p$rep_scale * p$rep_rscales), dev)
  }
  V[is.na(gap), ] <- V[, is.na(gap)] <- NA
  dimnames(V) <- list(rownames(A), rownames(A))
  se <- sqrt(pmax(diag(V), 0))
  se[is.na(gap)] <- NA
  dfg <- if (is.null(dfp)) rep(df, nrow(A)) else
    pmin(df, df_sides(dfp, A[, dfp$rep_cell, drop = FALSE], B[, dfp$rep_cell, drop = FALSE]))
  list(table = data.frame(group = rownames(A), gap = gap, se = se, df = dfg, n = as.vector(A %*% cells$n),
                          pop = as.vector(A %*% mom$W), stringsAsFactors = FALSE, row.names = NULL),
       V = V)
}
