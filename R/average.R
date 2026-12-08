#' The gap averaged over definitions
#'
#' Instead of choosing one definition, weight each by how plausible it is.
#' `prob` gives each contested group's probability of belonging in the
#' category, taken as independent across groups, so the weight of a definition
#' is the product of `p` over the groups it switches on and `1 - p` over the
#' groups it switches off. With the default 0.5 every definition counts the
#' same. The core belongs to every definition.
#'
#' The standard error is `sqrt(w' V w)`, with `V` the covariance of the gaps
#' across definitions (`boundary_check(joint = TRUE)`), and the interval uses
#' a t distribution with the smallest degrees of freedom among the definitions
#' that carry weight. Definitions that cannot be estimated are left out, the
#' remaining weights are rescaled to add to 1, and `dropped` says how much
#' weight that was.
#'
#' The probabilities are yours: the data do not estimate them, and the
#' interval does not include any doubt about them. The average is a summary of
#' the definitions' gaps, not the gap of any one set of people.
#'
#' It stops on an object restricted by [keep_definitions()].
#'
#' @param x A `boundary_check` object.
#' @param prob One number between 0 and 1 for every group, or a vector named by
#'   group with one probability for each.
#' @param level Confidence level.
#' @return A data frame with one row: `gap`, `se`, `df`, `low`, `high`, and
#'   `dropped`. The attribute `weights` holds each definition's weight, named
#'   by code.
#' @examples
#' d <- toy_survey
#' contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
#' for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
#' d$core <- in_any(d, c("origin1", "origin2"), "Coast")
#' res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"),
#'                       reference = "white", core = "core", fe = "year",
#'                       weights = "weight", strata = "stratum",
#'                       cluster = "household", verbose = FALSE)
#' average_gap(res)
#' average_gap(res, c(Delta = 0.9, Hills = 0.9, Islands = 0.5, Plains = 0.2, Steppe = 0.1))
#' @export
average_gap <- function(x, prob = 0.5, level = 0.95) {
  if (!inherits(x, "boundary_check")) stop("`x` must come from boundary_check().", call. = FALSE)
  need_complete(x, "average_gap()")
  V <- vcov(x)                                     # stops without the joint covariance
  groups <- x$groups
  nm <- names(prob)
  ok <- is.numeric(prob) && !anyNA(prob) && all(prob >= 0 & prob <= 1) &&
    (if (is.null(nm)) length(prob) == 1 else length(prob) == length(groups) && setequal(nm, groups))
  if (!ok)
    stop("`prob` must be one number between 0 and 1, or a vector of such numbers named by the ",
         "groups, one for each: ", paste(groups, collapse = ", "), call. = FALSE)
  p <- if (is.null(nm)) rep(prob, length(groups)) else unname(prob[groups])
  r <- x$results
  w <- rep(1, nrow(r))
  for (k in seq_along(groups)) w <- w * ifelse(r[[groups[k]]] == 1, p[k], 1 - p[k])
  est <- !is.na(r$gap)
  dropped <- sum(w[!est])
  total <- sum(w[est])
  if (total <= 0)
    stop("No definition with positive weight can be estimated.", call. = FALSE)
  w[!est] <- 0
  w <- w / total
  i <- which(w > 0)
  if (length(i) == 1) {                            # one definition: its own numbers, to the last bit
    gap <- r$gap[i]
    se <- r$se[i]
  } else {
    gap <- sum(w[i] * r$gap[i])
    se <- sqrt(max(drop(crossprod(w[i], V[i, i, drop = FALSE] %*% w[i])), 0))
  }
  df <- min(def_df(x)[i])
  half <- crit_value(level, df) * se
  out <- data.frame(gap = gap, se = se, df = df, low = gap - half, high = gap + half, dropped = dropped)
  attr(out, "weights") <- stats::setNames(w, r$code)
  out
}
