#' Summarize, print, or extract a boundary check
#'
#' `summary()` gives the official definition's gap, the range over every
#' definition, how many agree with it on sign and significance, the smallest
#' change to the border that moves the gap by more than sampling noise (the
#' same answer as [breakdown()], which falls back to changes in sign or
#' significance when the covariance across definitions was not estimated),
#' the [border_fragility()] share (with the covariance),
#' the joint band and whether the gap differs across definitions by
#' more than sampling noise (when the covariance across definitions was
#' estimated), any named definitions, the average change in the gap from
#' including each group, and the size and makeup of the category.
#'
#' @param object,x A `boundary_check` object, or its summary.
#' @param level Confidence level that decides whether a gap is significant.
#' @param scale Multiply gaps and standard errors by this when printing, for
#'   example `100` for log points.
#' @param digits Decimal places to print.
#' @param row.names,optional Not used.
#' @param ... Not used.
#' @return `summary()` returns an object of class `summary.boundary_check`.
#'   `as.data.frame()` returns the results table, one row per definition, and
#'   `coef()` the gaps, named by definition code.
#' @examples
#' d <- toy_survey
#' contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
#' for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
#' d$core <- in_any(d, c("origin1", "origin2"), "Coast")
#' res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"),
#'                       reference = "white", core = "core", fe = "year",
#'                       weights = "weight", strata = "stratum",
#'                       cluster = "household", verbose = FALSE)
#' summary(res, scale = 100)
#' head(as.data.frame(res))
#' @export
summary.boundary_check <- function(object, level = 0.95, scale = 1, digits = 2, ...) {
  r <- object$results
  cc <- conclusion(r$gap, r$se, crit_value(level, def_df(object)), object$label)
  o <- which(r$official)
  est <- !is.na(r$gap)
  criterion <- if (!is.null(object$vcov)) "difference" else "significance"   # as breakdown() chooses
  bd <- if (est[o]) suppressMessages(breakdown(object, level, criterion = criterion))
  closest <- NULL
  if (is.null(bd) && est[o] && criterion == "significance") {
    same <- est & cc == cc[o]
    i <- if (startsWith(cc[o], "significant")) which.min(ifelse(same, abs(r$t), Inf)) else
      which.max(ifelse(same, abs(r$t), -Inf))
    closest <- r[i, ]
  }
  fragility <- if (!is.null(object$vcov) && est[o]) border_fragility(object, level)
  joint <- NULL
  if (!is.null(object$joint)) {
    crit <- joint_crit(object, level)
    b <- object$joint$border
    joint <- list(crit = crit, excludes_zero = sum(est & abs(r$t) > crit), border = b,
                  border_label = if (!is.null(b)) def_label(object, b$code))
  }
  mk <- c("pop_category", grep("^mean_", names(r), value = TRUE))
  makeup <- data.frame(variable = mk,
                       official = vapply(mk, function(v) r[[v]][o], numeric(1)),
                       low = vapply(mk, function(v) min(r[[v]], na.rm = TRUE), numeric(1)),
                       high = vapply(mk, function(v) max(r[[v]], na.rm = TRUE), numeric(1)),
                       row.names = NULL, stringsAsFactors = FALSE)
  out <- list(label = object$label, n_definitions = nrow(r), level = level, scale = scale,
              df = def_df(object)[o], criterion = criterion,
              fixed_reference = isTRUE(object$spec$fixed_reference), group_gaps = object$group_gaps,
              digits = digits, official = r[o, ], official_conclusion = cc[o],
              range = if (any(est)) range(r$gap[est]) else c(NA_real_, NA_real_),
              same = sum(cc == cc[o]), not_estimable = sum(!est), breakdown = bd,
              closest = closest, fragility = fragility, joint = joint, named = r[!is.na(r$name), , drop = FALSE],
              influence = if (is_complete(object)) group_influence(object), makeup = makeup,
              n_possible = 2^length(object$groups), meaning = gap_meaning(object))
  class(out) <- "summary.boundary_check"
  out
}

#' @rdname summary.boundary_check
#' @export
print.summary.boundary_check <- function(x, ...) {
  f <- function(v) formatC(x$scale * v, digits = x$digits, format = "f", flag = "+")
  fs <- function(v) formatC(x$scale * v, digits = x$digits, format = "f")
  pct <- 100 * x$level
  o <- x$official
  if (!is.null(x$meaning)) cat(x$meaning, "\n", sep = "")
  cat(sprintf("Official definition: %s (SE %s). Conclusion at the %g%% level: %s.\n",
              f(o$gap), fs(o$se), pct, x$official_conclusion))
  cat(sprintf("Definitions checked: %s. Gap ranges from %s to %s.\n",
              fmt_int(x$n_definitions), f(x$range[1]), f(x$range[2])))
  partial <- x$n_definitions < x$n_possible
  if (partial)
    cat(sprintf("Restricted to %s of %s definitions (keep_definitions()); the band and tests cover these only.\n",
                fmt_int(x$n_definitions), fmt_int(x$n_possible)))
  cat(sprintf("The reference group %s.\n",
              if (isTRUE(x$fixed_reference)) "is the same rows under every definition" else
                "changes with the definition: a group that is switched off joins it when its rows qualify"))
  if (is.na(o$gap)) cat("The official definition could not be estimated, so nothing is compared with it.\n") else
    cat(sprintf("%s of %s agree with the official definition on sign and significance.\n",
                fmt_int(x$same), fmt_int(x$n_definitions)))
  if (x$not_estimable)
    cat(sprintf("%s could not be estimated (empty or very small category or reference).\n", fmt_int(x$not_estimable)))
  by_diff <- identical(x$criterion, "difference")
  if (!is.null(x$breakdown)) {
    b <- x$breakdown
    lead <- if (by_diff) "Smallest change that moves the gap by more than sampling noise" else
      "Smallest change that alters sign or significance"
    for (i in seq_len(nrow(b)))
      cat(sprintf("%s (%s): %s. %d %s, %.0f%% of the official category moved; gap %s, %s.\n",
                  lead, b$by[i], b$change[i], b$n_changes[i], ifelse(b$n_changes[i] == 1, "decision", "decisions"),
                  100 * b$moved[i], f(b$gap[i]), b$conclusion[i]))
    if (!by_diff)
      cat("  (A change in significance is not a significant change; rerun with joint = TRUE to test differences.)\n")
  } else if (by_diff && !is.na(o$gap) && isTRUE(is.finite(x$fragility$max_moved))) {
    cat("No definition's gap differs from the official one by more than sampling noise.\n")
  } else if (!is.null(x$closest)) {
    cat(sprintf("No definition alters sign or significance. Closest: %s (%s, t = %.2f).\n",
                x$closest$change, f(x$closest$gap), x$closest$t))
  }
  fr <- x$fragility
  if (!is.null(fr) && is.finite(fr$max_moved))
    cat(if (is.finite(fr$moved))
      sprintf("Border fragility: %.1f%% of the official category (see border_fragility()).
", 100 * fr$moved) else
      sprintf("Border fragility: none; no definition, moving up to %.1f%% of the official category, differs by more than sampling noise.
",
              100 * fr$max_moved))
  if (!is.null(x$joint)) {
    j <- x$joint
    cat(sprintf("Joint %g%% band over all definitions: critical value %.2f (pointwise %.2f); it excludes zero for %s of %s.\n",
                pct, j$crit, crit_value(x$level, x$df), fmt_int(j$excludes_zero), fmt_int(x$n_definitions)))
    if (!is.null(j$border))
      cat(sprintf("Does the border matter? Largest difference from the official definition: %s (SE %s) for %s; %s over %s definitions.\n",
                  f(j$border$diff), fs(j$border$se), j$border_label,
                  if (j$border$p < 1e-4) "joint p < 0.0001" else sprintf("joint p = %.4f", j$border$p),
                  fmt_int(j$border$n)))
  }
  if (nrow(x$named)) {
    cat("Named definitions:\n")
    cat(sprintf("  %-*s %s (SE %s)\n", max(nchar(x$named$name)), x$named$name,
                f(x$named$gap), fs(x$named$se)), sep = "")
  }
  if (partial) {
    cat("Group influence is not shown: it needs every definition.\n")
  } else {
    gi <- x$influence[order(-abs(x$influence$average)), ]
    cat("Average change in the gap from including each group, over all definitions:\n")
    cat(sprintf("  %-*s %s\n", max(nchar(gi$group)), gi$group, f(gi$average)), sep = "")
  }
  gg <- x$group_gaps
  if (!is.null(gg)) {
    cat("Each group's own gap against the fixed reference (rows in no group):\n")
    cat(sprintf("  %-*s %s (SE %s)\n", max(nchar(gg$group)), gg$group, f(gg$gap), fs(gg$se)), sep = "")
  }
  m <- x$makeup
  cat("Size and makeup of the category (official; lowest to highest over definitions):\n")
  big <- pmax(abs(m$official), abs(m$low), abs(m$high), na.rm = TRUE) >= 10
  num <- function(v) ifelse(big, formatC(v, digits = 0, format = "f", big.mark = ","),
                            formatC(v, digits = 3, format = "f"))
  cat(sprintf("  %-*s %s; %s to %s\n", max(nchar(m$variable)), m$variable,
              num(m$official), num(m$low), num(m$high)), sep = "")
  cat("Every definition is a separate test: report the whole range, or the joint band, not the definition you prefer.\n")
  invisible(x)
}

#' @rdname summary.boundary_check
#' @export
print.boundary_check <- function(x, digits = 3, ...) {
  r <- x$results
  o <- r[r$official, ]
  f <- function(v) formatC(v, digits = digits, format = "f")
  s <- x$spec
  count <- if (is_complete(x)) fmt_int(nrow(r)) else
    paste(fmt_int(nrow(r)), "of", fmt_int(2^length(x$groups)))
  cat(sprintf("Boundary check for %s: %s definitions from %d contested groups\n",
              x$label, count, length(x$groups)))
  design <- if (s$variance == "replicate weights") sprintf("%d replicate weights", s$n_replicates) else
    sprintf("%s clusters in %s strata", fmt_int(s$n_clusters), fmt_int(s$n_strata))
  cat(sprintf("Outcome %s; %s; %s; %s rows; %s\n", s$outcome,
              if (is.null(s$controls)) "no controls" else paste("controls", deparse1(s$controls)),
              if (length(s$fe)) paste("fixed effects", paste(s$fe, collapse = " x ")) else "no fixed effects",
              fmt_int(s$n), design))
  if (!is.null(gap_meaning(x))) cat(gap_meaning(x), "\n", sep = "")
  cat(sprintf("Official definition (%s): gap %s (SE %s)\n",
              paste(c(if (s$has_core) "core", x$official), collapse = " + "), f(o$gap), f(o$se)))
  if (any(!is.na(r$gap))) {
    cc <- conclusion(r$gap, r$se, crit_value(0.95, def_df(x)), x$label)
    cat(sprintf("%s: %s to %s; %s of %s agree with the official one on sign and significance (%s)\n",
                if (is_complete(x)) "Every definition" else "Kept definitions",
                f(min(r$gap, na.rm = TRUE)), f(max(r$gap, na.rm = TRUE)),
                fmt_int(sum(cc == cc[r$official])), fmt_int(nrow(r)), cc[r$official]))
  }
  if (!is.null(x$joint))
    cat(sprintf("Joint 95%% band: critical value %.2f\n", joint_crit(x, 0.95)))
  invisible(x)
}

#' @rdname summary.boundary_check
#' @export
as.data.frame.boundary_check <- function(x, row.names = NULL, optional = FALSE, ...) {
  x$results
}

#' Plot every definition's gap
#'
#' `type = "curve"` (the default) draws a specification curve: every
#' definition's gap with its confidence interval, sorted from lowest to
#' highest, above a grid that marks which groups each definition switches on.
#' When the covariance across definitions was estimated, the joint band is
#' drawn behind the pointwise intervals. `type = "scatter"` plots each gap
#' against the size of the category, the share of people moved, or the number
#' of border decisions changed. The official definition and any named
#' definitions are highlighted.
#'
#' @param x A `boundary_check` object.
#' @param type `"curve"` or `"scatter"`.
#' @param level Confidence level for the intervals.
#' @param scale Multiply gaps by this, for example `100` for log points.
#' @param joint Draw the joint band (curve only).
#' @param xvar For `type = "scatter"`: rows in the category (`"n_category"`),
#'   people moved in or out as a share of the official category (`"moved"`),
#'   or border decisions changed from the official definition (`"n_changes"`).
#' @param main,xlab,ylab Title and axis labels; `NULL` for the defaults.
#' @param group_labels Display labels for the groups in the grid (curve only):
#'   a named character vector such as `c(NorthAfrica = "North African")`, with
#'   the names of group columns. Groups not named keep their column names.
#' @param caption If `TRUE` (the default), the curve says under its title what
#'   the bars are; `FALSE` drops that line, for a figure with its own caption.
#' @param ... Passed to [plot()].
#' @return `x`, invisibly.
#' @examples
#' d <- toy_survey
#' contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
#' for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
#' d$core <- in_any(d, c("origin1", "origin2"), "Coast")
#' res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"),
#'                       reference = "white", core = "core", fe = "year",
#'                       weights = "weight", strata = "stratum",
#'                       cluster = "household", verbose = FALSE)
#' plot(res, scale = 100)
#' plot(res, type = "scatter", scale = 100)
#' @export
plot.boundary_check <- function(x, type = c("curve", "scatter"), level = 0.95, scale = 1,
                                joint = !is.null(x$joint),
                                xvar = c("n_category", "moved", "n_changes"),
                                main = NULL, xlab = NULL, ylab = NULL,
                                group_labels = NULL, caption = TRUE, ...) {
  type <- match.arg(type)
  xvar <- match.arg(xvar)
  labs <- grid_labels(x$groups, group_labels)
  if (!isTRUE(caption) && !isFALSE(caption)) stop("`caption` must be TRUE or FALSE.", call. = FALSE)
  r <- x$results
  crit <- crit_value(level, def_df(x))
  navy <- "#2F5DA8"
  rust <- "#C84E00"
  if (is.null(main)) main <- sprintf("%s definitions of %s", fmt_int(nrow(r)), x$label)
  if (is.null(ylab)) ylab <- if (scale == 1) "Gap" else sprintf("Gap (x %g)", scale)
  label_of <- function(i) ifelse(is.na(r$name[i]), "official",
                                 ifelse(r$official[i], paste(r$name[i], "(official)"), r$name[i]))

  if (type == "scatter") {
    xv <- r[[xvar]]
    gap <- scale * r$gap
    half <- scale * crit * r$se
    hl <- which(r$official | !is.na(r$name))
    if (is.null(xlab)) xlab <- c(n_category = "Rows in the category",
                                 moved = "People moved in or out (share of the official category)",
                                 n_changes = "Border decisions changed from the official definition")[[xvar]]
    ylim <- range(c(gap, gap[hl] - half[hl], gap[hl] + half[hl], 0), na.rm = TRUE, finite = TRUE)
    graphics::plot(xv, gap, pch = 16, col = grDevices::adjustcolor(navy, 0.4),
                   xlab = xlab, ylab = ylab, main = main, ylim = ylim, ...)
    graphics::abline(h = 0, lty = 2, col = "grey50")
    graphics::segments(xv[hl], gap[hl] - half[hl], xv[hl], gap[hl] + half[hl], col = rust, lwd = 2)
    graphics::points(xv[hl], gap[hl], pch = 16, col = rust, cex = 1.2)
    graphics::text(xv[hl], gap[hl] + half[hl], labels = label_of(hl), pos = 3, cex = 0.8, xpd = NA)
    return(invisible(x))
  }

  ok <- which(!is.na(r$gap))
  o <- ok[order(r$gap[ok])]
  n <- length(o)
  xs <- seq_len(n)
  gap <- scale * r$gap[o]
  se <- scale * r$se[o]
  crit <- crit[o]
  critj <- if (joint) joint_crit(x, level)
  hl <- which(r$official[o] | !is.na(r$name[o]))
  K <- length(x$groups)
  lwd <- max(0.5, min(2.5, 250 / n))
  op <- graphics::par(no.readonly = TRUE)
  on.exit(graphics::par(op))
  graphics::layout(matrix(1:2, 2), heights = c(3, 0.6 + 0.22 * K))
  left <- max(4.1, 0.5 * max(nchar(labs)) + 1.5)
  graphics::par(mar = c(0.5, left, 3.2, 1))
  wide <- rep_len(if (joint) pmax(critj, crit) else crit, n)
  ylim <- range(c(gap - wide * se, gap + wide * se, 0), finite = TRUE)
  graphics::plot(xs, gap, type = "n", xaxt = "n", xlab = "", ylab = ylab, main = main,
                 ylim = ylim, xlim = c(0.5, n + 0.5), xaxs = "i", ...)
  if (joint) graphics::segments(xs, gap - critj * se, xs, gap + critj * se, col = "#D5DDEC", lwd = lwd)
  graphics::segments(xs, gap - crit * se, xs, gap + crit * se, col = "#8E9FC4", lwd = lwd)
  graphics::abline(h = 0, lty = 2, col = "grey40")
  graphics::points(xs, gap, pch = 16, col = navy, cex = if (n > 200) 0.35 else 0.7)
  graphics::points(xs[hl], gap[hl], pch = 16, col = rust, cex = 1.1)
  for (k in 1:2) {                                 # stagger labels so neighbors do not collide
    j <- hl[seq_along(hl) %% 2 == k %% 2]
    if (length(j)) graphics::text(xs[j], gap[j] + wide[j] * se[j], labels = label_of(o[j]), pos = 3,
                                  offset = if (k == 1) 0.3 else 1.1, cex = 0.75, col = rust, xpd = NA)
  }
  if (caption) graphics::mtext(sprintf("Bars: %g%% confidence intervals%s", 100 * level,
                          if (joint) sprintf(" (dark) and the joint %g%% band (light)", 100 * level) else ""),
                  side = 3, line = 0.2, cex = 0.7, col = "grey30")
  graphics::par(mar = c(2.2, left, 0.3, 1))
  graphics::plot(NA, xlim = c(0.5, n + 0.5), ylim = c(0.5, K + 0.5), xaxt = "n", yaxt = "n",
                 xlab = "", ylab = "", bty = "n", xaxs = "i")
  graphics::abline(v = xs[hl], col = "#F3D9CC", lwd = max(lwd, 1.5))
  for (k in seq_len(K)) {
    on <- r[[x$groups[k]]][o] == 1
    graphics::points(xs[on], rep(K - k + 1, sum(on)), pch = 15, col = navy,
                     cex = max(0.3, min(1.1, 30 / n + 0.25)))
  }
  graphics::axis(2, at = K:1, labels = labs, las = 1, tick = FALSE, cex.axis = 0.8)
  graphics::mtext(if (is.null(xlab)) "Definitions, sorted by gap; squares mark the groups switched on" else xlab,
                  side = 1, line = 0.8, cex = 0.75)
  invisible(x)
}

# the grid's label for each group: the column name unless group_labels gives one
grid_labels <- function(groups, group_labels) {
  if (is.null(group_labels)) return(groups)
  nm <- names(group_labels)
  if (!is.character(group_labels) || anyNA(group_labels) || is.null(nm) || anyNA(nm) ||
      any(nm == "") || anyDuplicated(nm))
    stop("`group_labels` must be a named character vector, one distinct group name per label.",
         call. = FALSE)
  bad <- setdiff(nm, groups)
  if (length(bad))
    stop("`group_labels` has names that are not in the groups: ", paste(bad, collapse = ", "),
         call. = FALSE)
  groups[match(nm, groups)] <- group_labels
  unname(groups)
}

#' The smallest change to the border that alters the conclusion
#'
#' Among the definitions that qualify, returns the one that moves the fewest
#' people and, among those that change the fewest border decisions, the one
#' that moves the fewest people.
#'
#' By default, `criterion` is `"difference"` when the covariance across
#' definitions was estimated (`boundary_check(joint = TRUE)`, the default up
#' to 512 definitions, or 4,096 with replicate weights), and `"significance"`
#' otherwise, with a message.
#'
#' With `criterion = "significance"`, a definition qualifies
#' when its conclusion differs from the official one: significant versus not,
#' or the sign of a significant gap. This is easy to state but fragile: a gap
#' whose t statistic moves from 1.97 to 1.95 counts, although the two gaps are
#' not distinguishable (Gelman and Stern, 2006).
#'
#' With `criterion = "difference"`, a definition qualifies when its gap
#' differs from the official gap by more than sampling noise, and by at least
#' `min_change`. The difference is tested with the covariance across
#' definitions, against the simulated distribution of the largest difference
#' over all definitions, so the test allows for having searched every
#' definition. It needs `boundary_check(joint = TRUE)`. See also
#' [breakdown_frontier()].
#'
#' @param x A `boundary_check` object.
#' @param level Confidence level that decides whether a gap, or a difference,
#'   is significant.
#' @param criterion `"difference"` or `"significance"`; see above. `NULL`
#'   (the default) picks `"difference"` when it can.
#' @param min_change For `criterion = "difference"`: the smallest absolute
#'   difference from the official gap that counts, in units of the outcome.
#' @return Rows of the results table with columns `by` and `conclusion`
#'   added (one row if the same definition does both), plus `diff` and
#'   `diff_se` for `criterion = "difference"`; or `NULL`, with a message, if no
#'   definition qualifies.
#' @references Gelman, A., and Stern, H. (2006). The difference between
#'   "significant" and "not significant" is not itself statistically
#'   significant. \emph{The American Statistician}, 60(4), 328--331.
#' @examples
#' d <- toy_survey
#' contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
#' for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
#' d$core <- in_any(d, c("origin1", "origin2"), "Coast")
#' res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"),
#'                       reference = "white", core = "core", fe = "year",
#'                       weights = "weight", strata = "stratum",
#'                       cluster = "household", verbose = FALSE)
#' breakdown(res)
#' @export
breakdown <- function(x, level = 0.95, criterion = NULL, min_change = 0) {
  if (!inherits(x, "boundary_check")) stop("`x` must come from boundary_check().", call. = FALSE)
  if (is.null(criterion)) {
    criterion <- if (!is.null(x$vcov)) "difference" else "significance"
    if (criterion == "significance")
      message("Using criterion = \"significance\": testing differences needs ",
              "boundary_check(joint = TRUE).")
  }
  criterion <- match.arg(criterion, c("difference", "significance"))
  r <- x$results
  cc <- conclusion(r$gap, r$se, crit_value(level, def_df(x)), x$label)
  o <- which(r$official)
  if (is.na(r$gap[o])) stop("The official definition's gap could not be estimated.", call. = FALSE)
  if (criterion == "difference") {
    d <- diff_from_official(x)
    crit <- if (!is.null(x$joint$border_max)) stats::quantile(x$joint$border_max, level, names = FALSE) else
      crit_value(level, design_df(x))
    flip <- !is.na(d$diff) & d$se > 0 & abs(d$diff) > crit * d$se & abs(d$diff) >= min_change
    r$diff <- d$diff
    r$diff_se <- d$se
    cc <- ifelse(d$diff < 0, "gap below the official one", "gap above the official one")
  } else {
    flip <- !is.na(r$gap) & cc != cc[o]
  }
  if (!any(flip)) {
    message(if (criterion == "difference")
      "No definition's gap differs from the official one by more than sampling noise" else
      "No definition alters the official definition's sign or significance",
      if (criterion == "difference" && min_change > 0) sprintf(" and by at least %g", min_change), ".")
    return(invisible(NULL))
  }
  hit <- r[flip, , drop = FALSE]
  fewest <- hit[hit$n_changes == min(hit$n_changes), , drop = FALSE]
  out <- rbind(hit[which.min(hit$moved), ], fewest[which.min(fewest$moved), ])
  out$by <- c("fewest people moved", "fewest decisions")
  if (out$code[1] == out$code[2]) {
    out <- out[1, ]
    out$by <- "fewest people moved and fewest decisions"
  }
  out$conclusion <- cc[row_of(x, out$code)]
  rownames(out) <- NULL
  out
}

#' How little reclassification moves the gap by more than sampling noise
#'
#' The definition that moves the fewest people among those whose gap differs
#' from the official gap by more than sampling noise: the "fewest people
#' moved" row of `breakdown(criterion = "difference")`, in one row of fixed
#' shape. The test allows for having searched every definition.
#'
#' It is a statement about the definitions built from the groups you offered.
#' A different list of groups, or splitting a group in two, can give a smaller
#' or larger number; it says nothing about reclassifications that no
#' combination of the groups produces. `moved = Inf` does not show that the
#' border cannot matter: it says that no definition examined, up to
#' `max_moved`, differs by more than this sample can detect. A small sample
#' detects little, so `Inf` is common there and is weak evidence of robustness. It needs
#' `boundary_check(joint = TRUE)`.
#'
#' @param x A `boundary_check` object.
#' @param level Confidence level that decides whether a difference is more
#'   than sampling noise.
#' @param min_change The smallest difference from the official gap that matters
#'   to you, in units of the outcome (0.02 for two percentage points). A very
#'   large sample can tell trivial differences from zero; this ignores them.
#' @return A data frame with one row: `moved` (weighted people entering or
#'   leaving, as a share of the official category), `n_changes` (border
#'   decisions), `change` (in words), `gap`, `diff` (that gap minus the
#'   official one), `diff_se`, and `max_moved`, the largest share moved by any
#'   definition examined. When no definition qualifies, `moved` is `Inf` and
#'   the columns between it and `max_moved` are `NA`.
#' @examples
#' d <- toy_survey
#' contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
#' for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
#' d$core <- in_any(d, c("origin1", "origin2"), "Coast")
#' res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"),
#'                       reference = "white", core = "core", fe = "year",
#'                       weights = "weight", strata = "stratum",
#'                       cluster = "household", verbose = FALSE)
#' border_fragility(res)
#' @export
border_fragility <- function(x, level = 0.95, min_change = 0) {
  if (!inherits(x, "boundary_check")) stop("`x` must come from boundary_check().", call. = FALSE)
  d <- diff_from_official(x)                       # stops without the joint covariance
  b <- suppressMessages(breakdown(x, level, criterion = "difference", min_change = min_change))
  r <- x$results
  looked <- !r$official & !is.na(d$diff) & d$se > 0
  most <- if (any(looked)) max(r$moved[looked]) else NA_real_
  if (is.null(b))
    return(data.frame(moved = Inf, n_changes = NA_integer_, change = NA_character_, gap = NA_real_,
                      diff = NA_real_, diff_se = NA_real_, max_moved = most, stringsAsFactors = FALSE))
  out <- b[1, c("moved", "n_changes", "change", "gap", "diff", "diff_se")]
  out$max_moved <- most
  out
}

#' How much each group moves the gap
#'
#' It averages over all \eqn{2^K} definitions, so it stops on an object
#' restricted by [keep_definitions()].
#'
#' @param x A `boundary_check` object.
#' @return A data frame with one row per group: `in_official`, `at_official`
#'   (the change in the gap from switching the group on, starting from the
#'   official definition without it) and `average` (the mean gap over
#'   definitions that include the group minus the mean over those that do not).
#' @examples
#' d <- toy_survey
#' contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
#' for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
#' d$core <- in_any(d, c("origin1", "origin2"), "Coast")
#' res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"),
#'                       reference = "white", core = "core", fe = "year",
#'                       weights = "weight", strata = "stratum",
#'                       cluster = "household", verbose = FALSE)
#' group_influence(res)
#' @export
group_influence <- function(x) {
  if (!inherits(x, "boundary_check")) stop("`x` must come from boundary_check().", call. = FALSE)
  need_complete(x, "group_influence()")
  r <- x$results
  groups <- x$groups
  Z <- as.matrix(r[groups])
  oz <- as.numeric(groups %in% x$official)
  oc <- sum(oz * 2^(seq_along(groups) - 1))
  at_official <- vapply(seq_along(groups), function(k) {
    off <- oc - oz[k] * 2^(k - 1)
    r$gap[off + 2^(k - 1) + 1] - r$gap[off + 1]
  }, numeric(1))
  average <- vapply(seq_along(groups), function(k)
    mean(r$gap[Z[, k] == 1], na.rm = TRUE) - mean(r$gap[Z[, k] == 0], na.rm = TRUE), numeric(1))
  data.frame(group = groups, in_official = oz == 1, at_official = at_official,
             average = average, stringsAsFactors = FALSE)
}

# every definition's gap minus the official gap, with its standard error
diff_from_official <- function(x) {
  V <- x$vcov
  if (is.null(V))
    stop("This needs the covariance across definitions; rerun boundary_check() with joint = TRUE.",
         call. = FALSE)
  r <- x$results
  o <- which(r$official)
  v <- diag(V) + V[o, o] - 2 * V[, o]
  list(diff = r$gap - r$gap[o], se = sqrt(pmax(v, 0)))
}

conclusion <- function(gap, se, crit, label) {
  t <- gap / se
  out <- ifelse(abs(t) < crit, "not significant",
                ifelse(gap < 0, paste0("significant, ", label, " lower"),
                       paste0("significant, ", label, " higher")))
  out[is.na(t)] <- "not estimable"
  out
}

crit_value <- function(level, df = Inf) {
  if (!is.numeric(level) || length(level) != 1 || !(level > 0 && level < 1))
    stop("`level` must be a number between 0 and 1.", call. = FALSE)
  stats::qt(1 - (1 - level) / 2, df)
}

# design degrees of freedom; Inf (normal critical values) for objects without them
design_df <- function(x) {
  d <- x$spec$df
  if (is.null(d) || is.na(d) || d < 1) Inf else d
}

# each definition's degrees of freedom; the design's for objects from before 0.3.2
def_df <- function(x) {
  d <- x$results$df
  if (is.null(d)) rep(design_df(x), nrow(x$results)) else d
}

# critical values as one number when they are all the same
one_crit <- function(crit) if (length(unique(crit)) == 1) crit[[1]] else crit

#' @rdname summary.boundary_check
#' @export
coef.boundary_check <- function(object, ...) {
  stats::setNames(object$results$gap, object$results$code)
}
