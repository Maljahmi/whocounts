#' Bands of a continuous variable, for a category defined by a cutoff
#'
#' When a category is defined by a cutoff, such as income below 100, 125, or
#' 150 percent of a poverty line, or age 55, 60, or 65 and over, cut the
#' variable at the candidate cutoffs. Each band between two cutoffs is then a
#' group that [boundary_check()] can switch in and out, and the first band,
#' the one every definition includes, can be the `core`.
#'
#' @param x A numeric variable.
#' @param breaks At least two cutoffs, in order from the core outward:
#'   increasing (`c(0, 1, 1.25, 1.5)` for "below a line") or decreasing
#'   (`c(Inf, 65, 60, 55)` for "this age and over"). Every band includes its
#'   lower end and excludes its upper end, whichever way the breaks run.
#' @param labels A distinct name for each band; by default
#'   `"from_<lower>_to_<upper>"`.
#' @return A data frame with one `TRUE`/`FALSE` column per interval between
#'   consecutive breaks, in the order of the breaks, to `cbind()` onto the
#'   data. A missing `x` is missing in every column.
#' @seealso [nested_definitions()], [keep_definitions()]
#' @examples
#' head(cut_groups(c(0.4, 1.1, 1.3, 2), c(0, 1, 1.25, 1.5)))
#' cut_groups(c(50, 57, 62, 70), c(Inf, 65, 60, 55))
#' @export
cut_groups <- function(x, breaks, labels = NULL) {
  if (!is.numeric(x)) stop("`x` must be a numeric variable.", call. = FALSE)
  if (!is.numeric(breaks) || length(breaks) < 2 || anyNA(breaks) ||
      !(all(diff(breaks) > 0) || all(diff(breaks) < 0)))
    stop("`breaks` must be at least two numbers, strictly increasing or strictly decreasing.",
         call. = FALSE)
  K <- length(breaks) - 1
  lo <- pmin(breaks[-1], breaks[-length(breaks)])
  hi <- pmax(breaks[-1], breaks[-length(breaks)])
  if (is.null(labels)) labels <- sprintf("from_%s_to_%s", as.character(lo), as.character(hi))
  if (!is.character(labels) || length(labels) != K || anyNA(labels) || any(labels == "") ||
      anyDuplicated(labels))
    stop("`labels` must give one distinct name for each of the ", K, " bands.", call. = FALSE)
  out <- lapply(seq_len(K), function(k) as.vector(x >= lo[k] & x < hi[k]))
  names(out) <- labels
  as.data.frame(out, optional = TRUE)
}

#' The nested definitions of ordered groups
#'
#' For groups in order from the core outward, such as the bands of
#' [cut_groups()], the definitions that respect the order: none of them, the
#' first, the first two, and so on.
#'
#' @param groups Group names, in order.
#' @return A list of `length(groups) + 1` character vectors, for
#'   [keep_definitions()].
#' @examples
#' nested_definitions(c("to125", "to150"))
#' @export
nested_definitions <- function(groups) {
  if (!is.character(groups) || !length(groups) || anyNA(groups) || anyDuplicated(groups))
    stop("`groups` must be a character vector of distinct group names.", call. = FALSE)
  lapply(0:length(groups), function(k) groups[seq_len(k)])
}

#' Restrict a boundary check to some of its definitions
#'
#' Not every combination of groups is always a sensible definition: with
#' cutoffs, a category that skips a band is not. `keep_definitions()` keeps
#' the definitions you give, and always the official one. Their gaps, standard
#' errors and degrees of freedom do not change. The joint critical value and
#' the test of whether the border matters are recomputed over the kept set
#' only, so they allow for searching that set and no more.
#'
#' Choose the set before looking at the gaps. A set picked because of its
#' results makes the joint band and the tests meaningless.
#'
#' On the result, [summary()][summary.boundary_check],
#' [plot()][plot.boundary_check], [confint()][confint.boundary_check],
#' [contrast()], [breakdown()], [breakdown_frontier()], [border_fragility()],
#' [range_ci()], [tidy_boundary()] and [definition_table()] refer to the kept
#' definitions, and [group_gaps()] is unchanged. [group_influence()] and
#' [average_gap()] stop, because both need every definition;
#' [decompose_change()] stops unless every definition between the two is
#' kept. Named definitions that are not kept are dropped.
#'
#' @param x A `boundary_check` object.
#' @param definitions A list with one element per definition, each a vector of
#'   groups, a name from `named`, `"official"`, or a code; or a vector of
#'   codes or of names.
#' @return A `boundary_check` object with the kept definitions, ordered by code.
#' @examples
#' set.seed(1)
#' d <- data.frame(ratio = rexp(2000, 0.5))
#' d$employed <- rbinom(2000, 1, ifelse(d$ratio < 1, 0.4, 0.7))
#' d <- cbind(d, cut_groups(d$ratio, c(0, 1, 1.25, 1.5), c("u100", "to125", "to150")))
#' res <- boundary_check(d, "employed", c("to125", "to150"), official = character(0),
#'                       core = "u100", verbose = FALSE)
#' keep_definitions(res, nested_definitions(c("to125", "to150")))
#' @export
keep_definitions <- function(x, definitions) {
  if (!inherits(x, "boundary_check")) stop("`x` must come from boundary_check().", call. = FALSE)
  if (!is.list(definitions)) definitions <- as.list(definitions)
  codes <- vapply(definitions, function(d) def_index(x, d), numeric(1), USE.NAMES = FALSE)
  codes <- sort(unique(c(def_code(x$official, x$groups), codes)))
  i <- row_of(x, codes)
  x$results <- x$results[i, , drop = FALSE]
  rownames(x$results) <- NULL
  x$named <- x$named[vapply(x$named, def_code, numeric(1), groups = x$groups) %in% codes]
  if (!is.null(x$vcov)) x$vcov <- x$vcov[i, i, drop = FALSE]
  key <- rownames(x$vcov_key)
  key <- key[as.numeric(key) %in% codes]
  x$vcov_key <- x$vcov_key[key, key, drop = FALSE]
  if (!is.null(x$replicates)) x$replicates <- x$replicates[, i, drop = FALSE]
  if (!is.null(x$check)) x$check <- x$check[x$check$code %in% codes, , drop = FALSE]
  if (!is.null(x$joint)) x$joint <- joint_draws(x$vcov, x$results, x$spec$df)
  x
}

# the row of the results that holds each code; rows are not code + 1 once restricted
row_of <- function(x, code) match(code, x$results$code)

# does the object still hold all 2^K definitions?
is_complete <- function(x) nrow(x$results) == 2^length(x$groups)

need_complete <- function(x, what) {
  if (!is_complete(x))
    stop(what, " needs every definition, and this object holds only ", nrow(x$results), " of ",
         2^length(x$groups), " (see keep_definitions()); use the full boundary_check() result.",
         call. = FALSE)
}
