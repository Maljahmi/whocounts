#' Does the answer depend on who counts, or on the controls?
#'
#' Runs [boundary_check()] once for each set of control variables you give, on
#' the same rows every time, and puts the results side by side. It answers
#' which choice moves the gap more: the definition of the group, or what you
#' adjust for.
#'
#' Rows with a missing value in any control of any set are left out of every
#' run, so a gap never moves because the sample did. The two spreads compare
#' estimates and are descriptions, not tests: each set's own joint band and
#' border test are in `models`. Adding controls changes the question as well as
#' the answer, so a large spread over controls is not by itself a sign that a
#' result is fragile. A control that is a consequence of group membership does
#' not belong in the model at all.
#'
#' @param data A data frame.
#' @param outcome,groups,official As in [boundary_check()].
#' @param controls A named list of control sets, each a one-sided formula, a
#'   character vector of terms, or `NULL` for none, for example
#'   `list(None = NULL, Age = ~ age, Full = ~ age + sex + educ)`.
#' @param subset As in [boundary_check()].
#' @param ... Passed to [boundary_check()]: `weights`, `repweights`, `strata`,
#'   `cluster`, `fixed_reference`, `fe`, `model` and so on. Not `design`; give
#'   its columns.
#' @return An object of class `control_check`: a list with `table` (one row per
#'   control set: the official gap with its standard error and interval, the
#'   lowest and highest gap over definitions, and the border test's p value),
#'   `gaps` (a matrix of gaps, definitions by control sets), `spread` (the range
#'   of the gap over definitions within each control set, averaged over sets, and
#'   the range over control sets within each definition, averaged over
#'   definitions), and `models` (the `boundary_check` results).
#' @seealso [boundary_check()], [border_report()]
#' @examples
#' three <- c("cognitive", "ambulatory", "independent")
#' cc <- compare_controls(acs_disability, "employed", groups = three, official = three,
#'                        controls = list(None = NULL, Age = ~ age + I(age^2),
#'                                        Full = ~ age + I(age^2) + sex + educ),
#'                        weights = "PWGTP", fixed_reference = TRUE)
#' cc
#' border_report(cc$models$Full, scale = 100)
#' @export
compare_controls <- function(data, outcome, groups, official, controls, subset = NULL, ...) {
  if (!is.data.frame(data)) stop("`data` must be a data frame.", call. = FALSE)
  if (!is.null(list(...)$design))
    stop("compare_controls() does not take `design`; give its columns (`weights`, `strata`, `cluster` ",
         "or `repweights`) instead.", call. = FALSE)
  nm <- names(controls)
  if (!is.list(controls) || length(controls) < 2 || is.null(nm) || anyNA(nm) || any(nm == "") || anyDuplicated(nm))
    stop("`controls` must be a list of two or more control sets with distinct names, for example ",
         "list(None = NULL, Age = ~ age).", call. = FALSE)
  controls <- lapply(controls, function(f) {
    if (is.character(f) && length(f)) f <- stats::reformulate(f)
    if (!is.null(f) && !(inherits(f, "formula") && length(f) == 2))
      stop("Each control set must be a one-sided formula, a character vector of terms, or NULL.", call. = FALSE)
    f
  })
  vars <- unique(unlist(lapply(controls, function(f) if (!is.null(f)) all.vars(f))))
  miss <- setdiff(vars, names(data))
  if (length(miss)) stop("Variables in `controls` not found in `data`: ", paste(miss, collapse = ", "), call. = FALSE)
  keep <- if (length(vars)) stats::complete.cases(data[vars]) else rep(TRUE, nrow(data))
  if (!is.null(subset)) {
    use <- if (is.character(subset) && length(subset) == 1) data[[subset]] else subset
    if (is.numeric(use) && all(use %in% c(0, 1, NA))) use <- use == 1
    if (!is.logical(use) || length(use) != nrow(data))
      stop("`subset` must be a logical vector with one value per row, or the name of a logical column.", call. = FALSE)
    keep <- keep & use %in% TRUE
  }
  args <- list(...)
  if (is.null(args$verbose)) args$verbose <- FALSE
  small <- NULL                                      # the same definitions every time: warn once
  models <- withCallingHandlers(lapply(controls, function(f)
    do.call(boundary_check, c(list(data = data, outcome = outcome, groups = groups, official = official,
                                   controls = f, subset = keep), args))),
    whocounts_small = function(w) {
      if (!is.null(small)) invokeRestart("muffleWarning")
      small <<- TRUE
    })
  gaps <- vapply(models, function(x) x$results$gap, numeric(nrow(models[[1]]$results)))
  rownames(gaps) <- term_labels(models[[1]], models[[1]]$results$code)
  table <- do.call(rbind, lapply(nm, function(s) {
    x <- models[[s]]
    r <- x$results
    o <- which(r$official)
    half <- crit_value(0.95, def_df(x)[o]) * r$se[o]
    g <- r$gap[!is.na(r$gap)]
    data.frame(controls = s, gap = r$gap[o], se = r$se[o], low = r$gap[o] - half, high = r$gap[o] + half,
               lowest = if (length(g)) min(g) else NA_real_, highest = if (length(g)) max(g) else NA_real_,
               border_p = if (is.null(x$joint$border)) NA_real_ else x$joint$border$p, stringsAsFactors = FALSE)
  }))
  ok <- rowSums(is.na(gaps)) == 0
  width <- function(M, side) mean(apply(M, side, function(v) diff(range(v))))
  spread <- c(definitions = if (any(ok)) width(gaps[ok, , drop = FALSE], 2) else NA_real_,
              controls = if (any(ok)) width(gaps[ok, , drop = FALSE], 1) else NA_real_)
  structure(list(table = table, gaps = gaps, spread = spread, models = models), class = "control_check")
}

#' @rdname compare_controls
#' @param x A `control_check` object.
#' @param scale Multiply gaps by this when printing, for example `100`.
#' @param digits Decimal places to print.
#' @export
print.control_check <- function(x, scale = 1, digits = 3, ...) {
  tab <- x$table
  num <- c("gap", "se", "low", "high", "lowest", "highest")
  tab[num] <- lapply(tab[num], function(v) round(scale * v, digits))
  tab$border_p <- ifelse(is.na(tab$border_p), NA, ifelse(tab$border_p < 1e-4, "< 0.0001", sprintf("%.4f", tab$border_p)))
  cat(sprintf("The official definition's gap, and the range over %s definitions, by control set:\n",
              fmt_int(sum(!is.na(x$gaps[, 1])))))
  print(tab, row.names = FALSE)
  meaning <- gap_meaning(x$models[[1]])
  if (!is.null(meaning)) cat(meaning, "\n", sep = "")
  f <- function(v) formatC(scale * v, format = "f", digits = digits)
  cat(sprintf("Changing who counts moves the gap by %s on average (lowest to highest); changing the controls moves it by %s.\n",
              f(x$spread[["definitions"]]), f(x$spread[["controls"]])))
  invisible(x)
}
