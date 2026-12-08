#' Why the gap moves between two definitions
#'
#' Splits the change in the gap from one definition to another two ways.
#'
#' **By group.** Each group that differs between the two definitions gets
#' its Shapley share of the change: its effect on the gap when it is switched,
#' averaged over every order in which the differing groups could be switched.
#' The shares add up to the change exactly, and every intermediate definition
#' is already estimated, so nothing is refit. Standard errors need the
#' covariance across definitions (`joint = TRUE` in [boundary_check()]).
#'
#' **By side.** Moving the border changes two things: who is in the category,
#' and who is in the reference (people switched out of the category can join
#' the reference). The category part is the change from redrawing the category
#' with the reference held fixed; the reference part is the change from
#' redrawing the reference with the category held fixed; each is averaged over
#' the two orders, so they add up to the change. While one side is held fixed,
#' a person can sit on both sides and is counted once on each. This part
#' refits two counterfactual regressions from the cell totals that
#' `boundary_check()` keeps, so it has no standard errors.
#'
#' @param x A `boundary_check` object.
#' @param to,from Definitions: a code, a name from `named`, `"official"`, or a
#'   character vector of the groups switched on.
#' @return An object of class `boundary_decomposition`: a list with `total`
#'   (the two gaps and the change), `groups` (each differing group, whether it
#'   is added or dropped, its share, and its standard error), and `sides` (the
#'   category and reference parts, under each order and averaged).
#' @examples
#' d <- toy_survey
#' contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
#' for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
#' d$core <- in_any(d, c("origin1", "origin2"), "Coast")
#' res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"),
#'                       reference = "white", core = "core", fe = "year",
#'                       weights = "weight", strata = "stratum",
#'                       cluster = "household", verbose = FALSE)
#' decompose_change(res, to = contested)
#' @export
decompose_change <- function(x, to, from = "official") {
  if (!inherits(x, "boundary_check")) stop("`x` must come from boundary_check().", call. = FALSE)
  f <- def_index(x, from)
  t_ <- def_index(x, to)
  r <- x$results
  at <- row_of(x, c(f, t_))
  zf <- unlist(r[at[1], x$groups])
  zt <- unlist(r[at[2], x$groups])
  G <- which(zf != zt)
  nG <- length(G)
  if (nG > 16) stop("At most 16 groups can differ between the two definitions.", call. = FALSE)
  cv <- tryCatch(pair_cov(x, f, t_), error = function(e) NULL)
  g0 <- r$gap[at[1]]
  g1 <- r$gap[at[2]]
  change <- g1 - g0
  total <- data.frame(from = def_label(x, f), to = def_label(x, t_), gap_from = g0,
                      gap_to = g1, change = change,
                      se = if (is.null(cv)) NA_real_ else sqrt(max(cv[1, 1] + cv[2, 2] - 2 * cv[1, 2], 0)),
                      stringsAsFactors = FALSE)

  groups <- data.frame(group = character(0), change = character(0), share = numeric(0), se = numeric(0))
  if (nG) {
    sub <- seq_len(2^nG) - 1
    bits <- matrix(vapply(seq_len(nG), function(j) (sub %/% 2^(j - 1)) %% 2, numeric(2^nG)), 2^nG, nG)
    codes <- bitwXor(as.integer(f), as.integer(bits %*% 2^(G - 1)))
    size <- rowSums(bits)
    C <- matrix(0, nG, 2^nG)
    for (j in seq_len(nG)) {
      without <- which(bits[, j] == 0)
      w <- factorial(size[without]) * factorial(nG - size[without] - 1) / factorial(nG)
      C[j, without + 2^(j - 1)] <- C[j, without + 2^(j - 1)] + w
      C[j, without] <- C[j, without] - w
    }
    on_way <- row_of(x, codes)
    if (anyNA(on_way))
      stop("The by-group shares need every definition in between the two, and keep_definitions() ",
           "left some out; use the full boundary_check() result.", call. = FALSE)
    gS <- r$gap[on_way]
    if (anyNA(gS)) warning("Some definitions on the way could not be estimated.", call. = FALSE)
    se <- if (!is.null(x$vcov)) {
      VS <- x$vcov[on_way, on_way, drop = FALSE]
      sqrt(pmax(rowSums((C %*% VS) * C), 0))
    } else rep(NA_real_, nG)
    groups <- data.frame(group = x$groups[G], change = ifelse(zt[G] == 1, "added", "dropped"),
                         share = as.vector(C %*% gS), se = se, stringsAsFactors = FALSE)
  }

  sides <- NULL
  if (!is.null(x$store) && nG) {
    cells <- x$store$cells
    mf <- def_membership(cells, matrix(zf, 1L))
    mt <- def_membership(cells, matrix(zt, 1L))
    cf <- solve_defs(cells, x$store$mom, rbind(mt$a, mf$a), rbind(mf$b, mt$b))$beta
    # cf[1]: new category against the old reference; cf[2]: old category against the new reference
    sides <- data.frame(side = c("category", "reference"),
                        category_first = c(cf[1] - g0, g1 - cf[1]),
                        reference_first = c(g1 - cf[2], cf[2] - g0), stringsAsFactors = FALSE)
    sides$average <- (sides$category_first + sides$reference_first) / 2
  }
  structure(list(total = total, groups = groups, sides = sides), class = "boundary_decomposition")
}

#' @rdname decompose_change
#' @param scale Multiply gaps by this when printing, for example `100` for log
#'   points.
#' @param digits Decimal places to print.
#' @param ... Not used.
#' @export
print.boundary_decomposition <- function(x, scale = 1, digits = 3, ...) {
  f <- function(v) formatC(scale * v, digits = digits, format = "f", flag = "+")
  fs <- function(v) ifelse(is.na(v), "", sprintf(" (SE %s)", formatC(scale * v, digits = digits, format = "f")))
  tt <- x$total
  cat(sprintf("Change in the gap from %s to %s: %s%s\n", tt$from, tt$to, f(tt$change), fs(tt$se)))
  cat(sprintf("  (%s to %s)\n", f(tt$gap_from), f(tt$gap_to)))
  if (nrow(x$groups)) {
    g <- x$groups
    cat("By group (Shapley shares, which add up to the change):\n")
    cat(sprintf("  %-*s %-7s %s%s\n", max(nchar(g$group)), g$group, g$change, f(g$share), fs(g$se)), sep = "")
  }
  if (!is.null(x$sides)) {
    s <- x$sides
    cat("By side (averaged over both orders):\n")
    cat(sprintf("  %-9s %s\n", s$side, f(s$average)), sep = "")
  }
  invisible(x)
}
