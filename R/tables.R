#' One row per definition, in the broom style
#'
#' `tidy_boundary()` returns every definition's gap with its test and interval,
#' and `glance_boundary()` the headline numbers in one row. When the 'generics'
#' or 'broom' package is loaded, `tidy()` and `glance()` on a `boundary_check`
#' object do the same. Neither package is needed to call these functions.
#'
#' `p.value` is each definition's own two-sided test of a zero gap, from a t
#' distribution with its degrees of freedom; it is not adjusted for the number
#' of definitions. `joint = TRUE` changes `conf.low` and `conf.high` only.
#'
#' @param x A `boundary_check` object.
#' @param conf.level Confidence level for `conf.low` and `conf.high`.
#' @param joint If `TRUE`, the intervals are the joint band of
#'   [confint()][confint.boundary_check] rather than pointwise intervals. It
#'   needs `boundary_check(joint = TRUE)`.
#' @param exponentiate If `TRUE`, return odds ratios: `estimate`, `conf.low`
#'   and `conf.high` are exponentials, and `std.error` stays on the log odds
#'   scale, as in 'broom'. Only for `boundary_check(model = "logit", effect =
#'   "log_odds")`.
#' @param ... Not used.
#' @return `tidy_boundary()` returns a data frame with one row per definition,
#'   ordered by code: `term` (the definition in words; `"no groups"` for the
#'   empty definition when there is no core), `code`, `estimate`, `std.error`,
#'   `statistic`, `df`, `p.value`, `conf.low`, and `conf.high`.
#'   `glance_boundary()` returns one row: `n.definitions`; `gap.min` and
#'   `gap.max` over the definitions that could be estimated;
#'   `official.estimate` and `official.std.error`; `joint.crit`, the critical
#'   value of the joint 95% band; `border.p.value`, the joint test of
#'   whether any definition differs from the official one; and `fragility`,
#'   the `moved` of [border_fragility()] (`Inf` when no definition differs).
#'   The last three are `NA` when the covariance across definitions was not
#'   estimated.
#' @examples
#' d <- toy_survey
#' contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
#' for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
#' d$core <- in_any(d, c("origin1", "origin2"), "Coast")
#' res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"),
#'                       reference = "white", core = "core", fe = "year",
#'                       weights = "weight", strata = "stratum",
#'                       cluster = "household", verbose = FALSE)
#' head(tidy_boundary(res))
#' glance_boundary(res)
#' @export
tidy_boundary <- function(x, conf.level = 0.95, joint = FALSE, exponentiate = FALSE) {
  if (!inherits(x, "boundary_check")) stop("`x` must come from boundary_check().", call. = FALSE)
  if (isTRUE(exponentiate) && !identical(x$spec$effect, "log_odds"))
    stop("`exponentiate = TRUE` needs a result from model = \"logit\", effect = \"log_odds\".", call. = FALSE)
  to <- if (isTRUE(exponentiate)) exp else identity
  r <- x$results
  ci <- confint(x, level = conf.level, joint = joint)
  df <- def_df(x)
  data.frame(term = term_labels(x, r$code), code = r$code, estimate = to(r$gap), std.error = r$se,
             statistic = r$t, df = df, p.value = 2 * stats::pt(-abs(r$t), df),
             conf.low = to(ci$low), conf.high = to(ci$high), stringsAsFactors = FALSE)
}

#' @rdname tidy_boundary
#' @export
glance_boundary <- function(x) {
  if (!inherits(x, "boundary_check")) stop("`x` must come from boundary_check().", call. = FALSE)
  r <- x$results
  o <- which(r$official)
  gaps <- r$gap[!is.na(r$gap)]
  data.frame(n.definitions = nrow(r),
             gap.min = if (length(gaps)) min(gaps) else NA_real_,
             gap.max = if (length(gaps)) max(gaps) else NA_real_,
             official.estimate = r$gap[o], official.std.error = r$se[o],
             joint.crit = if (is.null(x$joint)) NA_real_ else joint_crit(x, 0.95),
             border.p.value = if (is.null(x$joint$border)) NA_real_ else x$joint$border$p,
             fragility = if (is.null(x$vcov) || is.na(r$gap[o])) NA_real_ else border_fragility(x)$moved)
}

#' @rdname tidy_boundary
#' @exportS3Method generics::tidy
tidy.boundary_check <- function(x, conf.level = 0.95, joint = FALSE, exponentiate = FALSE, ...) {
  tidy_boundary(x, conf.level = conf.level, joint = joint, exponentiate = exponentiate)
}

#' @rdname tidy_boundary
#' @exportS3Method generics::glance
glance.boundary_check <- function(x, ...) {
  glance_boundary(x)
}

#' A table of definitions for a paper
#'
#' The official definition and the named ones, or every definition, with each
#' gap, its standard error, its pointwise 95% interval, and the people moved:
#' the weighted number who enter or leave the category relative to the
#' official definition, as a percentage of the official category.
#'
#' The intervals are pointwise. For the joint band use
#' [confint()][confint.boundary_check] or `tidy_boundary(joint = TRUE)`.
#'
#' @param x A `boundary_check` object.
#' @param which `"named"` (the default) for the official definition followed
#'   by those in `named`, or `"all"` for every definition, ordered by code.
#' @param scale Multiply gaps, standard errors, and intervals by this, for
#'   example `100` for log points.
#' @param digits Decimal places. `Inf` or `NULL` returns the numbers unrounded
#'   (`moved_pct` too); the markdown and LaTeX tables then print 15 significant
#'   digits.
#' @param format `"data.frame"`, `"markdown"`, or `"latex"`.
#' @return For `"data.frame"`, a data frame with `definition`, `gap`, `se`,
#'   `low`, `high`, and `moved_pct` (one decimal place). For `"markdown"` and
#'   `"latex"`, a character vector of lines; print it with
#'   `cat(sep = "\n")`. A value that cannot be estimated shows as `--`. The
#'   LaTeX table is a `tabular` environment that needs no extra packages.
#' @examples
#' d <- toy_survey
#' contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
#' for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
#' d$core <- in_any(d, c("origin1", "origin2"), "Coast")
#' res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"),
#'                       reference = "white", core = "core", fe = "year",
#'                       weights = "weight", strata = "stratum",
#'                       cluster = "household", named = list(Wide = contested),
#'                       verbose = FALSE)
#' definition_table(res, scale = 100)
#' cat(definition_table(res, scale = 100, format = "markdown"), sep = "\n")
#' cat(definition_table(res, scale = 100, format = "latex"), sep = "\n")
#' @export
definition_table <- function(x, which = c("named", "all"), scale = 1, digits = 2,
                             format = c("data.frame", "markdown", "latex")) {
  if (!inherits(x, "boundary_check")) stop("`x` must come from boundary_check().", call. = FALSE)
  which <- match.arg(which)
  format <- match.arg(format)
  if (is.null(digits)) digits <- Inf
  if (!is.numeric(digits) || length(digits) != 1 || is.na(digits) || digits < 0)
    stop("`digits` must be a non-negative number, Inf or NULL.", call. = FALSE)
  r <- x$results
  codes <- if (which == "all") r$code else
    unique(c(def_code(x$official, x$groups), vapply(x$named, def_code, numeric(1), groups = x$groups)))
  i <- row_of(x, codes)
  crit <- crit_value(0.95, def_df(x)[i])
  out <- data.frame(definition = term_labels(x, codes),
                    gap = round(scale * r$gap[i], digits), se = round(scale * r$se[i], digits),
                    low = round(scale * (r$gap[i] - crit * r$se[i]), digits),
                    high = round(scale * (r$gap[i] + crit * r$se[i]), digits),
                    moved_pct = round(100 * r$moved[i], min(1, digits)), stringsAsFactors = FALSE)
  if (format == "data.frame") return(out)

  num <- function(v, d = digits)
    ifelse(is.na(v), "--", if (is.finite(d)) formatC(v, digits = d, format = "f") else
      vapply(v, base::format, "", digits = 15))
  ci <- ifelse(is.na(out$low), "--", sprintf("[%s, %s]", num(out$low), num(out$high)))
  cells <- cbind(out$definition, num(out$gap), num(out$se), ci, num(out$moved_pct, 1))
  head <- c("Definition", "Gap", "SE", "95% CI", "People moved (%)")
  if (format == "markdown") {
    cells[, 1] <- gsub("|", "\\|", cells[, 1], fixed = TRUE)
    line <- function(v) paste0("| ", paste(v, collapse = " | "), " |")
    return(c(line(head), "|:--|--:|--:|--:|--:|", apply(cells, 1, line)))
  }
  cells[, 1] <- latex_text(cells[, 1])
  line <- function(v) paste0(paste(v, collapse = " & "), " \\\\")
  c("\\begin{tabular}{lrrrr}", "\\hline", line(latex_text(head)), "\\hline",
    unname(apply(cells, 1, line)), "\\hline", "\\end{tabular}")
}

# def_label() for several codes; the empty definition without a core has no words
term_labels <- function(x, codes) {
  out <- vapply(codes, function(code) def_label(x, code), character(1))
  out[out == ""] <- "no groups"
  out
}

# escape the characters LaTeX reads as commands
latex_text <- function(s) {
  s <- gsub("\\", "\001", s, fixed = TRUE)
  s <- gsub("([&%$#_{}])", "\\\\\\1", s)
  s <- gsub("~", "\\textasciitilde{}", s, fixed = TRUE)
  s <- gsub("^", "\\textasciicircum{}", s, fixed = TRUE)
  gsub("\001", "\\textbackslash{}", s, fixed = TRUE)
}
