# Joint inference across definitions: simulated distributions of the largest
# |t| over all definitions, and over all differences from the official one.

joint_draws <- function(V, res, df = Inf) {
  ok <- which(!is.na(res$gap) & res$se > 0)
  if (length(ok) < 2) return(NULL)
  Vo <- V[ok, ok, drop = FALSE]
  if (!is.null(res$df)) df <- res$df[ok]
  df <- rep_len(df, length(ok))
  out <- list(max_t = sim_max_abs(stats::cov2cor(Vo), df = df))
  o <- match(which(res$official), ok)
  if (!is.na(o)) {
    L <- diag(length(ok))[-o, , drop = FALSE]
    L[, o] <- L[, o] - 1
    Vc <- L %*% Vo %*% t(L)
    sdc <- sqrt(pmax(diag(Vc), 0))
    keep <- sdc > 1e-8 * max(sdc)                  # drop definitions identical to the official one
    if (any(keep)) {
      dif <- as.vector(L %*% res$gap[ok])[keep]
      tc <- dif / sdc[keep]
      i <- which.max(abs(tc))
      draws <- sim_max_abs(stats::cov2cor(Vc[keep, keep, drop = FALSE]), df = pmin(df[-o], df[o])[keep])
      out$border <- list(stat = abs(tc[i]), diff = dif[i], se = sdc[keep][i],
                         code = res$code[ok[-o][keep][i]], p = (1 + sum(draws >= abs(tc[i]))) / (1 + length(draws)),
                         n = sum(keep))
      out$border_max <- draws
    }
  }
  out
}

# B draws of max_d |T_d|, T multivariate t with correlation R: Z ~ N(0, R)
# over sqrt(chi2_df / df), so normal when df = Inf. df can differ by row; the
# chi-squares then share one uniform draw, so each T_d is t with its own df
# and a draw with a small variance estimate is small for every row at once.
sim_max_abs <- function(R, B = 10000, df = Inf) {
  df <- rep_len(df, nrow(R))
  e <- eigen(R, symmetric = TRUE)
  keep <- e$values > 1e-10 * e$values[1]
  U <- e$vectors[, keep, drop = FALSE] * rep(sqrt(e$values[keep]), each = nrow(R))
  fin <- unique(df[is.finite(df)])
  with_seed(20261007, unlist(lapply(seq_len(ceiling(B / 1000)), function(b) {
    E <- matrix(stats::rnorm(ncol(U) * 1000), ncol(U))
    Tm <- abs(U %*% E)
    if (length(fin)) {
      u <- stats::runif(1000)
      for (v in fin) {
        i <- which(df == v)
        Tm[i, ] <- Tm[i, , drop = FALSE] / rep(sqrt(stats::qchisq(u, v) / v), each = length(i))
      }
    }
    apply(Tm, 2, max)
  }))[seq_len(B)])
}

# evaluate expr with a fixed seed, leaving the caller's random number stream as it was
with_seed <- function(seed, expr) {
  env <- globalenv()
  old <- if (exists(".Random.seed", envir = env, inherits = FALSE)) get(".Random.seed", envir = env)
  on.exit(if (is.null(old)) rm(".Random.seed", envir = env) else assign(".Random.seed", old, envir = env))
  set.seed(seed)
  expr
}

joint_crit <- function(x, level) {
  if (is.null(x$joint))
    stop("The joint band needs the covariance across definitions; rerun boundary_check() ",
         "with joint = TRUE. (keep_definitions() leaves no band when fewer than two definitions ",
         "can be estimated.)", call. = FALSE)
  crit_value(level)                                # checks `level`
  stats::quantile(x$joint$max_t, level, names = FALSE)
}

#' Confidence intervals for every definition, pointwise or joint
#'
#' With `joint = TRUE`, the intervals form a simultaneous band: with
#' probability `level`, every definition's interval covers its gap at once.
#' The critical value is the `level` quantile of the largest \eqn{|t|} across
#' definitions, simulated from their estimated correlation (the sup-t band of
#' Montiel Olea and Plagborg-Moller, 2019), so it is far below a Bonferroni
#' correction when the definitions overlap heavily.
#'
#' The band is not needed to claim that the gap has the same sign under every
#' definition. That claim holds, with no correction for the number of
#' definitions, when every definition's own test rejects with that sign (an
#' intersection-union test; Berger, 1982). The band is for statements about
#' the values themselves, such as a range that covers every definition's gap
#' at once.
#'
#' @param object A `boundary_check` object.
#' @param parm Definitions to return: a vector of codes, or of names from
#'   `named` and `"official"`; or a list, each element one definition as
#'   [contrast()] reads it (so `list(c("A", "B"))` is the definition that
#'   switches on groups A and B). All definitions by default.
#' @param level Confidence level.
#' @param joint If `TRUE` (the default when the covariance across definitions
#'   was estimated), a simultaneous band; if `FALSE`, pointwise intervals.
#' @param ... Not used.
#' @return A data frame with `code`, `name`, `gap`, `low`, and `high`, and the
#'   critical value as attribute `crit` (one per row for pointwise intervals
#'   when the definitions' degrees of freedom differ).
#' @references Berger, R. L. (1982). Multiparameter hypothesis testing and
#'   acceptance sampling. \emph{Technometrics}, 24(4), 295--300.
#'
#'   Montiel Olea, J. L., and Plagborg-Moller, M. (2019).
#'   Simultaneous confidence bands: Theory, implementation, and an application
#'   to SVARs. \emph{Journal of Applied Econometrics}, 34(1), 1--17.
#' @examples
#' d <- toy_survey
#' contested <- c("Delta", "Hills", "Islands", "Plains", "Steppe")
#' for (g in contested) d[[g]] <- in_any(d, c("origin1", "origin2"), g)
#' d$core <- in_any(d, c("origin1", "origin2"), "Coast")
#' res <- boundary_check(d, "logwage", contested, official = c("Delta", "Hills"),
#'                       reference = "white", core = "core", fe = "year",
#'                       weights = "weight", strata = "stratum",
#'                       cluster = "household", verbose = FALSE)
#' band <- confint(res)
#' attr(band, "crit")
#' head(band)
#' @export
confint.boundary_check <- function(object, parm, level = 0.95, joint = !is.null(object$joint), ...) {
  r <- object$results
  i <- if (missing(parm)) seq_len(nrow(r)) else if (is.list(parm)) {
    row_of(object, vapply(parm, function(d) def_index(object, d), numeric(1)))
  } else {
    if (is.character(parm)) {
      bad <- setdiff(parm, c("official", names(object$named)))
      if (length(bad))
        stop("Not a named definition: ", paste(bad, collapse = ", "), ". To give definitions by their ",
             "groups, use a list, one element per definition, such as list(c(\"A\", \"B\")).", call. = FALSE)
    }
    row_of(object, vapply(parm, function(d) def_index(object, d), numeric(1), USE.NAMES = FALSE))
  }
  crit <- if (joint) joint_crit(object, level) else crit_value(level, def_df(object)[i])
  # the stored name is NA for an unnamed definition; the official one shows as "official"
  nm <- ifelse(is.na(r$name) & r$official, "official", r$name)
  out <- data.frame(code = r$code[i], name = nm[i], gap = r$gap[i],
                    low = r$gap[i] - crit * r$se[i], high = r$gap[i] + crit * r$se[i],
                    stringsAsFactors = FALSE)
  attr(out, "crit") <- one_crit(crit)
  out
}

#' Covariance of the gaps across definitions
#'
#' @param object A `boundary_check` object estimated with `joint = TRUE`.
#' @param ... Not used.
#' @return A square matrix with one row and column per definition, named by
#'   code.
#' @export
vcov.boundary_check <- function(object, ...) {
  if (is.null(object$vcov))
    stop("The covariance across definitions was not estimated; rerun boundary_check() ",
         "with joint = TRUE.", call. = FALSE)
  object$vcov
}

#' The difference in the gap between two definitions
#'
#' Two definitions share most of their rows, so their gaps are strongly
#' correlated and the standard error of their difference is much smaller than
#' if they were independent. `contrast()` uses the estimated covariance.
#'
#' @param x A `boundary_check` object.
#' @param to,from Definitions. Each can be given in four ways:
#'   * a name from `named`, such as `"Wide"`;
#'   * `"official"`;
#'   * a code, the number in the `code` column of the results (a single number);
#'   * a character vector of the groups switched on, such as
#'     `c("Delta", "Hills")` (`character(0)` for the core alone).
#'
#'   `to` can be a list of several. A single string that names both a group and
#'   a named definition is read as the named definition.
#' @param level Confidence level for the interval.
#' @return A data frame with one row per pair: `from`, `to`, `diff` (gap of
#'   `to` minus gap of `from`), `se`, `t`, `p`, `low`, `high`, and `corr`, the
#'   correlation of the two gaps.
#' @details Any pair works when `boundary_check()` ran with `joint = TRUE`;
#'   otherwise both definitions must be the official one or in `named`.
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
#' contrast(res, to = list(contested, c("Delta", "Hills", "Islands")))
#'
#' # the four ways to name a definition
#' contrast(res, to = "Wide")                              # a name
#' contrast(res, to = "Wide", from = "official")           # "official"
#' contrast(res, to = 31, from = 3)                        # codes
#' contrast(res, to = contested, from = c("Delta", "Hills"))  # vectors of groups
#' @export
contrast <- function(x, to, from = "official", level = 0.95) {
  if (!inherits(x, "boundary_check")) stop("`x` must come from boundary_check().", call. = FALSE)
  if (!is.list(to)) to <- list(to)
  f <- def_index(x, from)
  r <- x$results
  rows <- lapply(to, function(d) {
    t_ <- def_index(x, d)
    cv <- pair_cov(x, f, t_)
    dif <- diff(r$gap[row_of(x, c(f, t_))])
    se <- sqrt(max(cv[1, 1] + cv[2, 2] - 2 * cv[1, 2], 0))
    dfc <- min(def_df(x)[row_of(x, c(f, t_))])
    data.frame(from = def_label(x, f), to = def_label(x, t_), diff = dif, se = se, t = dif / se,
               p = 2 * stats::pt(-abs(dif / se), dfc),
               low = dif - crit_value(level, dfc) * se,
               high = dif + crit_value(level, dfc) * se, corr = cv[1, 2] / sqrt(cv[1, 1] * cv[2, 2]),
               stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

pair_cov <- function(x, i, j) {
  if (!is.null(x$vcov)) {
    k <- row_of(x, c(i, j))
    return(x$vcov[k, k, drop = FALSE])
  }
  k <- match(c(i, j), as.numeric(rownames(x$vcov_key)))
  if (anyNA(k))
    stop("This pair needs the covariance across all definitions: rerun boundary_check() with ",
         "joint = TRUE, or add both definitions to `named`.", call. = FALSE)
  x$vcov_key[k, k, drop = FALSE]
}

# a definition given as a code, a name, "official", or the groups switched on -> its code
def_index <- function(x, d) {
  if (is.numeric(d) && length(d) == 1) {
    if (!(d %in% x$results$code)) stop("No definition has code ", d, ".", call. = FALSE)
    return(d)
  }
  if (!is.character(d) && length(d)) stop("A definition must be a code, a name, or groups.", call. = FALSE)
  if (length(d) == 1 && d == "official") return(def_code(x$official, x$groups))
  if (length(d) == 1 && d %in% names(x$named)) return(def_code(x$named[[d]], x$groups))
  bad <- setdiff(d, x$groups)
  if (length(bad))
    stop("Not a named definition or a group: ", paste(bad, collapse = ", "), call. = FALSE)
  code <- def_code(unique(d), x$groups)
  if (!(code %in% x$results$code))
    stop("The definition ", if (length(d)) paste(unique(d), collapse = " + ") else "with no group",
         " is not among those kept (see keep_definitions()).", call. = FALSE)
  code
}

def_label <- function(x, code) {
  r <- x$results[row_of(x, code), ]
  if (r$official) return(if (is.na(r$name)) "official" else paste0(r$name, " (official)"))
  if (!is.na(r$name)) return(r$name)
  on <- x$groups[unlist(r[x$groups]) == 1]
  paste(c(if (x$spec$has_core) "core", on), collapse = " + ")
}
