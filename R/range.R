#' Intervals for the smallest and the largest gap over all definitions
#'
#' The lowest and highest estimated gaps are picked after looking at every
#' definition, so their own intervals are too narrow for them. These intervals
#' allow for the search. They come from the joint band of
#' [confint()][confint.boundary_check]: the interval for the smallest gap runs
#' from the lowest of the band's lower limits to the lowest of its upper
#' limits, and the interval for the largest gap from the highest lower limit
#' to the highest upper limit.
#'
#' Whenever the joint band covers every definition's gap, both intervals cover
#' the true smallest and largest gap, so both do at once with probability at
#' least `level`, as far as the band holds that level. The reverse does not
#' hold, so the intervals are conservative: usually they cover more often than
#' `level`. The estimated extremes themselves lean outward (the smallest of
#' many estimates tends to be too small), so an estimate need not sit in the
#' middle of its interval. It needs `boundary_check(joint = TRUE)`.
#'
#' @param x A `boundary_check` object.
#' @param level Confidence level of the joint band used.
#' @return A data frame with two rows: `bound` (`"min"` or `"max"`),
#'   `definition` (the one with the lowest or highest estimate), `estimate`,
#'   `low`, and `high`. The definition with the extreme estimate need not be
#'   the one with the extreme true gap.
#' @examples
#' d <- toy_survey
#' contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
#' for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
#' d$core <- in_any(d, c("origin1", "origin2"), "Coast")
#' res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"),
#'                       reference = "white", core = "core", fe = "year",
#'                       weights = "weight", strata = "stratum",
#'                       cluster = "household", verbose = FALSE)
#' range_ci(res)
#' @export
range_ci <- function(x, level = 0.95) {
  if (!inherits(x, "boundary_check")) stop("`x` must come from boundary_check().", call. = FALSE)
  crit <- joint_crit(x, level)                     # stops without the joint covariance
  r <- x$results
  r <- r[!is.na(r$gap) & !is.na(r$se), ]
  low <- r$gap - crit * r$se
  high <- r$gap + crit * r$se
  at <- c(which.min(r$gap), which.max(r$gap))
  data.frame(bound = c("min", "max"), definition = term_labels(x, r$code[at]), estimate = r$gap[at],
             low = c(min(low), max(low)), high = c(min(high), max(high)), stringsAsFactors = FALSE)
}
