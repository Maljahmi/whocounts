#' A plain report of one result, in one call
#'
#' Collects the facts a reader needs from a [boundary_check()] result into a
#' few sentences and a table, so they can be pasted into a paper or a note. It
#' computes nothing new: every number comes from [glance_boundary()],
#' [range_ci()], [border_fragility()], [definition_table()] or the border test
#' stored in `x`.
#'
#' The text states facts only: the official gap with its standard error and
#' interval, how many definitions were estimated, the lowest and highest gap
#' with intervals that allow for the search ([range_ci()]), how many
#' definitions agree with the official one on sign and significance, the border
#' test, the border fragility, the rule for the reference group, and how the
#' standard errors were computed. If no definition moves the gap by more than
#' sampling noise, it says how far the search went. It makes no causal claims.
#'
#' What cannot be computed is left out and named in one sentence: without the
#' covariance across definitions (`joint = FALSE`) there is no joint band,
#' interval for the extremes, border test or fragility. On a result restricted
#' by [keep_definitions()] the counts, band and test cover the kept definitions
#' only, and the text says so. It does not write anything unless `file` is
#' given.
#'
#' @param x A `boundary_check` object.
#' @param scale Multiply gaps, standard errors, and intervals by this, for
#'   example `100` for a 0/1 outcome read in percentage points.
#' @param digits Decimal places.
#' @param unit A unit appended to gaps, for example `"percentage points"`.
#' @param group_labels Display labels for the groups, a character vector named
#'   by group, used in the text and the table.
#' @param file A path ending in `.md`. If given, the text and the markdown
#'   table are written there and a message says so. Any other extension is an
#'   error.
#' @param min_change As in [border_fragility()]: ignore differences from the
#'   official gap smaller than this, in units of the outcome (before `scale`).
#' @return An object of class `border_report`: a list with `text` (a character
#'   vector of sentences), `table` (the data frame from [definition_table()]),
#'   `x` (the result), and the arguments `scale`, `digits`, `unit` and
#'   `group_labels`. `print()` shows the text and the table, and `plot()` draws
#'   [plot.boundary_check()] with the report's `scale` and `group_labels`.
#' @examples
#' d <- toy_survey
#' contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
#' for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
#' d$core <- in_any(d, c("origin1", "origin2"), "Coast")
#' res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"),
#'                       reference = "white", core = "core", fe = "year",
#'                       weights = "weight", strata = "stratum",
#'                       cluster = "household", verbose = FALSE)
#' border_report(res, scale = 100, unit = "log points x 100")
#' @export
border_report <- function(x, scale = 1, digits = 2, unit = NULL, group_labels = NULL, file = NULL,
                          min_change = 0) {
  if (!inherits(x, "boundary_check")) stop("`x` must come from boundary_check().", call. = FALSE)
  if (!is.numeric(scale) || length(scale) != 1 || is.na(scale))
    stop("`scale` must be a single number.", call. = FALSE)
  if (!is.numeric(digits) || length(digits) != 1 || is.na(digits) || digits < 0 || digits != round(digits))
    stop("`digits` must be a whole number, zero or more.", call. = FALSE)
  if (!is.null(unit) && !(is.character(unit) && length(unit) == 1 && !is.na(unit)))
    stop("`unit` must be a single string or NULL.", call. = FALSE)
  if (!is.null(group_labels) && (!is.character(group_labels) || is.null(names(group_labels))))
    stop("`group_labels` must be a character vector named by group.", call. = FALSE)
  if (!is.null(file)) {
    if (!is.character(file) || length(file) != 1 || is.na(file))
      stop("`file` must be a single path ending in .md.", call. = FALSE)
    if (!grepl("\\.md$", file, ignore.case = TRUE))
      stop("`file` must end in .md; other formats are not written.", call. = FALSE)
    if (!dir.exists(dirname(file))) stop("The folder for `file` does not exist.", call. = FALSE)
  }

  if (is.null(group_labels) && !is.null(x$compare)) group_labels <- x$compare$labels
  level <- 0.95
  r <- x$results
  o <- which(r$official)
  est <- !is.na(r$gap) & !is.na(r$se)
  n_est <- sum(est)
  n_poss <- 2^length(x$groups)
  restricted <- nrow(r) < n_poss
  fmt <- function(v) formatC(scale * v, format = "f", digits = digits)
  u <- if (is.null(unit)) "" else paste0(" ", unit)
  relabel <- function(s) relabel_groups(s, group_labels)
  def_name <- function(code) relabel(term_labels(x, code))

  tab <- definition_table(x, scale = scale, digits = digits)
  tab$definition <- relabel(tab$definition)
  md <- definition_table(x, scale = scale, digits = digits, format = "markdown")
  if (length(md) > 2) md[-(1:2)] <- relabel(md[-(1:2)])

  text <- character(0)
  add <- function(...) text <<- c(text, paste0(...))
  fmt_p <- function(p) if (p < 1e-4) "p < 0.0001" else sprintf("p = %.4f", p)

  if (est[o]) {
    off <- c(if (isTRUE(x$spec$has_core)) "core", x$official)
    off_text <- if (!is.null(x$compare)) names(x$compare$definitions)[1] else
      if (length(off)) relabel(paste(off, collapse = " + ")) else "no groups"
    add("The official definition (", off_text, ") gives a gap of ",
        fmt(r$gap[o]), u, " (SE ", fmt(r$se[o]), "; ", 100 * level, "% interval ",
        formatC(tab$low[1], format = "f", digits = digits), " to ",
        formatC(tab$high[1], format = "f", digits = digits), ").")
  } else {
    add("The official definition could not be estimated (empty or very small category or reference).")
  }
  if (!is.null(x$compare)) {
    add("The ", length(x$compare$definitions), " definitions you supplied were compared (",
        paste(names(x$compare$definitions), collapse = ", "), "); the band and the test cover these only.")
  } else add("The gap was estimated under ", fmt_int(n_est), " of ", fmt_int(n_poss), " possible definitions.")
  if (restricted && is.null(x$compare))
    add("The result is restricted to ", fmt_int(nrow(r)), " of them by keep_definitions(); counts, the band and the test cover these only.")
  if (nrow(r) > n_est)
    add(fmt_int(nrow(r) - n_est), " could not be estimated (empty category or reference",
        if (isTRUE(x$spec$n_small > 0)) paste0(", or fewer than ", x$spec$min_n, " people in one"), ").")

  if (n_est < 2) {
    if (n_est == 1)
      add("Only one definition could be estimated, so there is no range, joint band or border test.")
  } else {
    lo <- which(est)[which.min(r$gap[est])]
    hi <- which(est)[which.max(r$gap[est])]
    gl <- r$gap[lo]; gh <- r$gap[hi]
    nl <- paste0(fmt(gl), " (", def_name(r$code[lo]), ")")
    nh <- paste0(fmt(gh), u, " (", def_name(r$code[hi]), ")")
    if (gh < 0) {
      add("Over these definitions the largest gap (farthest below zero) is ", nl,
          " and the smallest (closest to zero) is ", nh, ".")
    } else if (gl > 0) {
      add("Over these definitions the smallest gap (closest to zero) is ", nl,
          " and the largest is ", nh, ".")
    } else {
      add("Over these definitions the gap runs from ", nl, " to ", nh,
          ", so its sign depends on the definition.")
    }
    if (!is.null(x$joint)) {
      rg <- range_ci(x, level)
      add("Allowing for the search over definitions, the ", 100 * level, "% interval for the lowest gap, ",
          "whichever definition has it, is [", fmt(rg$low[1]), ", ", fmt(rg$high[1]), "] and for the highest gap [",
          fmt(rg$low[2]), ", ", fmt(rg$high[2]), "]", u, ".")
    }
    if (est[o]) {
      cc <- conclusion(r$gap, r$se, crit_value(level, def_df(x)), "x")
      add(fmt_int(sum(cc[est] == cc[o])), " of ", fmt_int(n_est),
          " estimated definitions agree with the official definition on sign and significance at the ",
          100 * level, "% level, the official one included.")
    }
    b <- x$joint$border
    if (!is.null(b))
      add("Border test: the largest difference from the official definition is ", fmt(b$diff), u,
          " (SE ", fmt(b$se), ") for ", def_name(b$code), "; joint ", fmt_p(b$p), " over ",
          fmt_int(b$n), if (b$n == 1) " definition." else " definitions.")
    if (!is.null(x$vcov) && est[o]) {
      fr <- border_fragility(x, level, min_change)
      least <- if (min_change > 0) paste0(" and by at least ", fmt(min_change), u) else ""
      if (is.finite(fr$moved)) {
        add("The smallest reclassification that moves the gap by more than sampling noise", least, " is ",
            relabel(fr$change), ", which moves ", sprintf("%.1f%%", 100 * fr$moved),
            " of the official category; the gap becomes ", fmt(fr$gap), u, ".")
      } else if (is.finite(fr$max_moved)) {
        add("No definition examined moved the gap by more than sampling noise", least, ", up to ",
            sprintf("%.1f%%", 100 * fr$max_moved), " of the category. In a small sample this can mean only that ",
            "the data cannot tell.")
      } else {
        add("No other definition could be compared with the official one.")
      }
    }
    missing_parts <- c(if (is.null(x$joint)) c("the joint band", "intervals for the lowest and highest gap"),
                       if (is.null(x$joint$border)) "the border test",
                       if (is.null(x$vcov)) "border fragility")
    if (length(missing_parts))
      add("Not computed: ", paste(missing_parts, collapse = ", "),
          "; they need the covariance across definitions, which this result does not have ",
          "(joint = FALSE, or fewer than two estimable definitions).")
  }

  if (!is.null(gap_meaning(x))) {
    add(gap_meaning(x))
    if (identical(x$spec$effect, "log_odds") && est[o]) {
      or <- exp(r$gap[o] + c(0, -1, 1) * crit_value(level, def_df(x)[o]) * r$se[o])
      add(sprintf("Under the official definition the odds ratio is %.2f (%g%% interval %.2f to %.2f).",
                  or[1], 100 * level, or[2], or[3]))
    }
  }
  add(if (isTRUE(x$spec$fixed_reference))
        "The reference group is the same people under every definition." else
        "The reference group changes with the definition: a group that is switched off joins it when its rows qualify.")
  df <- def_df(x)[o]
  df_text <- if (length(df) && is.finite(df)) paste0(", with ", round(df), " degrees of freedom for the official definition") else ""
  if (identical(x$spec$variance, "replicate weights")) {
    add("Standard errors use ", fmt_int(x$spec$n_replicates), " replicate weights", df_text, ".")
  } else {
    n_s <- x$spec$n_strata
    n_c <- x$spec$n_clusters
    has_s <- !is.null(x$spec$strata)
    has_c <- !is.null(x$spec$cluster)
    ok <- is.numeric(n_s) && is.numeric(n_c) && length(n_s) == 1 && length(n_c) == 1
    what <- if (has_s && has_c) {
      paste0("the stratified, clustered design", if (ok) paste0(" (", fmt_int(n_s), " strata, ", fmt_int(n_c), " clusters)"))
    } else if (has_c) {
      paste0("a design with clusters but no strata", if (ok) paste0(" (", fmt_int(n_c), " clusters)"))
    } else if (has_s) {
      paste0("a design with strata but no clusters (each row is its own cluster)", if (ok) paste0(" (", fmt_int(n_s), " strata)"))
    } else "a design with no strata or clusters (each row is its own cluster)"
    add("Standard errors use Taylor linearization for ", what, df_text, ".")
  }

  out <- list(text = text, table = tab, x = x, scale = scale, digits = digits, unit = unit,
              group_labels = group_labels, markdown = md)
  class(out) <- "border_report"
  if (!is.null(file)) {
    writeLines(c(text, "", md), file, useBytes = TRUE)
    message("Report written to ", file, ".")
  }
  out
}

#' @rdname border_report
#' @param ... For `print()`, ignored. For `plot()`, passed to
#'   [plot.boundary_check()], which overrides the report's `scale` and
#'   `group_labels`.
#' @export
print.border_report <- function(x, ...) {
  cat(x$text, sep = "\n")
  cat("\n")
  cat(x$markdown, sep = "\n")
  invisible(x)
}

#' @rdname border_report
#' @export
plot.border_report <- function(x, ...) {
  dots <- list(...)
  if (is.null(dots$scale)) dots$scale <- x$scale
  if (is.null(dots$group_labels) && !is.null(x$group_labels)) dots$group_labels <- x$group_labels
  invisible(do.call(plot, c(list(x$x), dots)))
}

# swap group names for display labels in one pass, matching whole names only
relabel_groups <- function(s, labels) {
  if (is.null(labels) || !length(s)) return(s)
  nm <- names(labels)
  nm <- nm[order(-nchar(nm))]
  for (i in seq_along(nm)) {
    pat <- paste0("(?<![[:alnum:]_.])", gsub("([][{}()+*^$|\\\\?.])", "\\\\\\1", nm[i]), "(?![[:alnum:]_.])")
    s <- gsub(pat, paste0("\001", i, "\002"), s, perl = TRUE)
  }
  for (i in seq_along(nm))
    s <- gsub(paste0("\001", i, "\002"), unname(labels[nm[i]]), s, fixed = TRUE)
  s
}
