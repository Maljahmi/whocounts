# Logit models. The linear path solves every definition from cell totals; a
# logit has no such shortcut, so each definition is fitted by Newton's method
# on the distinct combinations of outcome, controls and cell ("patterns"), with
# their summed weights. Everything after the estimates (the design, the
# covariance across definitions, the joint band, the tests) is shared.

MAX_LOGIT_FE <- 50

# The three steps that differ by model: weighted totals, estimates for a set of
# definitions, and their linearization variance.
make_engine <- function(p, cells) {
  if (!identical(p$model, "logit"))
    return(list(moments = function(w) cell_moments(p, cells, w),
                solve = function(mom, A, B, start = NULL) solve_defs(cells, mom, A, B),
                var = function(par, A, B, ...) taylor_var(p, cells, par, A, B, ...)))
  Fr <- if (cells$L > 1) outer(p$fe, seq_len(cells$L), "==") + 0 else matrix(1, length(p$y), 1)
  Fr <- cbind(Fr, p$X)
  id <- pattern_id(cbind(p$y, p$X), cells$cell)
  first <- which(!duplicated(id))
  pat <- list(id = id, F = Fr[first, , drop = FALSE], y = p$y[first], cell = cells$cell[first])
  list(moments = function(w) as.vector(rowsum(w, id, reorder = TRUE)),
       solve = function(mom, A, B, start = NULL) logit_solve(pat, mom, A, B, p$effect, start),
       var = function(par, A, B, ...)
         taylor_var(p, cells, par, A, B, ..., influence = logit_influence(p, cells, par, A, B, Fr)))
}

# number the distinct rows of M within the classes `id`, in order of appearance
pattern_id <- function(M, id) {
  for (j in seq_len(ncol(M))) {
    v <- match(M[, j], unique(M[, j]))
    key <- (as.numeric(id) - 1) * max(v) + v
    id <- match(key, unique(key))
  }
  id
}

logit_solve <- function(pat, w, A, B, effect, start = NULL) {
  m <- nrow(A)
  k <- ncol(pat$F)
  L0 <- matrix(0, 0, m)
  out <- list(beta = rep(NA_real_, m), theta = matrix(0, k + 1, m), g = matrix(0, k + 1, m),
              ame = rep(NA_real_, m), W = rep(NA_real_, m), keep = vector("list", m), alpha = L0, h = L0, gD = rep(0, m))
  for (j in seq_len(m)) {
    a <- A[j, pat$cell] > 0
    i <- which((a | B[j, pat$cell] > 0) & w != 0)
    a <- a[i]
    if (!any(a) || all(a)) next
    y <- pat$y[i]
    # no finite odds ratio when a side has only one outcome
    if (length(unique(y[a])) < 2 || length(unique(y[!a])) < 2) next
    X <- cbind(pat$F[i, , drop = FALSE], a + 0)
    f <- newton_logit(X, y, w[i], if (!is.null(start)) start$theta[, j], if (!is.null(start)) start$keep[[j]])
    if (is.null(f)) next
    d <- f$theta[k + 1]
    eta0 <- as.vector(X[, seq_len(k), drop = FALSE] %*% f$theta[seq_len(k)])
    p1 <- stats::plogis(eta0 + d)
    p0 <- stats::plogis(eta0)
    W <- sum(w[i])
    ame <- sum(w[i] * (p1 - p0)) / W
    if (effect == "log_odds") {
      grad <- c(numeric(k), 1)
    } else {
      grad <- c(colSums(X[, seq_len(k), drop = FALSE] * (w[i] * (p1 * (1 - p1) - p0 * (1 - p0)))),
                sum(w[i] * p1 * (1 - p1))) / W
    }
    out$theta[, j] <- f$theta
    out$keep[[j]] <- f$keep
    out$g[f$keep, j] <- scaled_solve(f$H, grad[f$keep])
    out$ame[j] <- ame
    out$W[j] <- W
    out$beta[j] <- if (effect == "log_odds") d else ame
  }
  out
}

# Weighted logistic regression by Newton's method with step halving. The last
# column of X is membership; NULL if it is collinear with the rest, or the fit
# does not settle.
newton_logit <- function(X, y, w, start = NULL, keep = NULL) {
  q <- ncol(X)
  if (is.null(keep)) {                               # replicates reuse the full sample's columns
    G <- crossprod(X, X * abs(w))
    s <- sqrt(diag(G))
    live <- which(s > 0)
    Q <- qr(G[live, live, drop = FALSE] / outer(s[live], s[live]), tol = 1e-9)
    keep <- live[sort(Q$pivot[seq_len(Q$rank)])]
  }
  if (!(q %in% keep)) return(NULL)
  Xk <- X[, keep, drop = FALSE]
  deviance <- function(eta) -2 * sum(w * (y * eta - pmax(eta, 0) - log1p(exp(-abs(eta)))))
  th <- if (is.null(start)) numeric(length(keep)) else start[keep]
  eta <- as.vector(Xk %*% th)
  dev <- deviance(eta)
  settled <- FALSE
  for (it in 1:60) {
    mu <- stats::plogis(eta)
    H <- crossprod(Xk, Xk * (w * mu * (1 - mu)))
    if (settled) break
    step <- scaled_solve(H, crossprod(Xk, w * (y - mu)))
    if (is.null(step)) return(NULL)
    for (half in 0:20) {
      th1 <- th + step / 2^half
      eta1 <- as.vector(Xk %*% th1)
      dev1 <- deviance(eta1)
      if (is.finite(dev1) && dev1 <= dev + 1e-9 * (abs(dev) + 1)) break
    }
    settled <- abs(dev1 - dev) < 1e-10 * (abs(dev1) + 0.1)
    th <- th1
    eta <- eta1
    dev <- dev1
  }
  if (!settled || is.null(scaled_solve(H, numeric(length(keep))))) return(NULL)
  theta <- numeric(q)
  theta[keep] <- th
  if (abs(theta[q]) > 15) return(NULL)                 # membership separates the outcome
  list(theta = theta, H = H, keep = keep)
}

scaled_solve <- function(H, b) {
  s <- sqrt(abs(diag(H)))
  if (any(!is.finite(s)) || any(s == 0)) return(NULL)
  z <- tryCatch(solve(H / outer(s, s), as.vector(b) / s), error = function(e) NULL)
  if (is.null(z)) NULL else z / s
}

# Each row's linearized influence on each definition's estimate: through the
# coefficients and, for the probability difference, through which people the
# average is taken over.
logit_influence <- function(p, cells, par, A, B, Fr) {
  k <- ncol(Fr)
  At <- t(A)
  Bt <- t(B)
  d <- par$theta[k + 1, ]
  diff <- p$effect == "difference"
  bad <- is.na(par$beta)
  function(r) {
    nr <- length(r)
    a <- At[cells$cell[r], , drop = FALSE]
    s <- a + Bt[cells$cell[r], , drop = FALSE]
    Xr <- Fr[r, , drop = FALSE]
    eta0 <- Xr %*% par$theta[seq_len(k), , drop = FALSE]
    D <- rep(d, each = nr)
    z <- (Xr %*% par$g[seq_len(k), , drop = FALSE] + a * rep(par$g[k + 1, ], each = nr)) *
      (p$y[r] - stats::plogis(eta0 + a * D))
    if (diff) z <- z + (stats::plogis(eta0 + D) - stats::plogis(eta0) - rep(par$ame, each = nr)) *
      rep(1 / par$W, each = nr)
    z <- p$w[r] * s * z
    z[, bad] <- 0
    z
  }
}

# the official definition and the widest one, refitted with stats::glm.fit()
check_logit <- function(p, cells, Z, est) {
  codes <- unique(c(def_code(p$official, colnames(Z)), nrow(Z) - 1))
  out <- do.call(rbind, lapply(codes, function(cd) {
    g <- NA_real_
    if (!is.na(est$gap[cd + 1])) {
      m <- def_membership(cells, matrix(Z[cd + 1, ], 1L))
      r <- which(m$a[1, cells$cell] + m$b[1, cells$cell] == 1 & p$w > 0)
      a <- m$a[1, cells$cell[r]]
      X0 <- cbind(if (cells$L > 1) outer(p$fe[r], seq_len(cells$L), "==") + 0 else 1, p$X[r, , drop = FALSE])
      f <- suppressWarnings(stats::glm.fit(cbind(X0, a), p$y[r], p$w[r] / mean(p$w[r]), family = stats::quasibinomial(),
                                           control = list(epsilon = 1e-12, maxit = 60)))
      b <- f$coefficients
      b[is.na(b)] <- 0
      k <- ncol(X0)
      e0 <- as.vector(X0 %*% b[seq_len(k)])
      g <- if (p$effect == "log_odds") b[[k + 1]] else
        stats::weighted.mean(stats::plogis(e0 + b[[k + 1]]) - stats::plogis(e0), p$w[r])
    }
    data.frame(code = cd, gap = est$gap[cd + 1], gap_direct = g, se = est$se[cd + 1], se_direct = NA_real_,
               rel_diff = abs(est$gap[cd + 1] - g) / est$se[cd + 1])
  }))
  if (any(out$rel_diff > 1e-4, na.rm = TRUE))
    warning(sprintf("The logit estimates differ from stats::glm() by up to %.2g standard errors. ",
                    max(out$rel_diff, na.rm = TRUE)), "Please report this with an example.", call. = FALSE)
  out
}

# one sentence on what a gap is, for print(), summary() and border_report()
gap_meaning <- function(x) {
  if (!identical(x$spec$model, "logit")) return(NULL)
  if (identical(x$spec$effect, "log_odds"))
    "Gaps are log odds ratios from a logit model for each definition." else
      "Gaps are average differences in predicted probability from a logit model for each definition."
}
