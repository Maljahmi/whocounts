# Simulated survey data, and the slow way to get every number boundary_check()
# computes: explicit fixed-effect dummies, lm.wfit(), and the stratified
# cluster variance summed cluster by cluster.

sim <- function(seed, lonely = TRUE) {
  set.seed(seed)
  hh <- data.frame(hh = 1:300, st = sample(1:12, 300, TRUE), size = sample(1:3, 300, TRUE))
  if (lonely) hh$st[1] <- 13                       # a stratum with a single cluster
  d <- hh[rep(seq_len(nrow(hh)), hh$size), ]
  n <- nrow(d)
  d$year <- sample(2001:2003, n, TRUE)
  d$w <- runif(n, 0.5, 3)
  d$age <- sample(25:64, n, TRUE)
  d$educ <- factor(sample(c("a", "b", "c"), n, TRUE))
  g <- sample(c("none", "core", "A", "B", "C", "D"), n, TRUE, prob = c(.45, .15, .1, .1, .1, .1))
  d$core <- g == "core"
  for (k in c("A", "B", "C", "D")) d[[k]] <- g == k | runif(n) < 0.04   # some rows are in two groups
  d$ref <- runif(n) < ifelse(g == "none", 0.8, 0.5)
  d$y <- 1 + 0.02 * d$age + 0.3 * (d$educ == "c") + 0.2 * d$core - 0.3 * d$A + 0.1 * d$B + rnorm(n)
  d$y[sample(n, 20)] <- NA                         # out of estimation, still in the design
  rownames(d) <- NULL
  d
}

G <- c("A", "B", "C", "D")

# One definition the slow way: the gap and each row's linearized influence on it
# (zero outside the sample). `incat` and `inref` can overlap: such rows enter twice.
brute <- function(d, on, controls = NULL, fe = NULL, w = d$w, core = "core", subset = NULL,
                  incat = NULL, inref = NULL) {
  n <- nrow(d)
  if (is.null(incat)) {
    incat <- if (is.null(core)) rep(FALSE, n) else d[[core]]
    for (g in on) incat <- incat | d[[g]]
  }
  if (is.null(inref)) inref <- d$ref & !incat
  use <- !is.na(d$y)
  if (!is.null(subset)) use <- use & subset
  if (!is.null(controls)) use <- use & stats::complete.cases(d[all.vars(controls)])
  i1 <- which(incat & use)
  i0 <- which(inref & use)
  if (!length(i1) || !length(i0)) return(list(gap = NA_real_, z = rep(NA_real_, n)))
  rows <- c(i1, i0)
  s <- d[rows, ]
  s$D <- rep(c(1, 0), c(length(i1), length(i0)))
  ws <- w[rows]
  rhs <- c("D", if (!is.null(controls)) attr(stats::terms(controls), "term.labels"),
           if (!is.null(fe)) paste0("factor(", fe, ")"))
  X <- stats::model.matrix(stats::reformulate(rhs), s)
  X <- X[, !is.na(stats::lm.wfit(X, s$y, ws)$coefficients), drop = FALSE]
  A <- solve(crossprod(X, X * ws))
  b <- A %*% crossprod(X, ws * s$y)
  e <- s$y - X %*% b
  z <- numeric(n)
  zr <- ws * e * (X %*% A[, "D"])
  z <- z + as.vector(rowsum(c(zr, rep(0, n)), c(rows, seq_len(n)))[as.character(seq_len(n)), 1])
  list(gap = as.numeric(b["D", 1]), z = z)
}

# design covariance of the columns of Zm (row influences), clusters nested in
# strata, a stratum with one cluster centered at the grand mean
brute_cov <- function(d, Zm, strata = "st", cluster = "hh") {
  Zm <- as.matrix(Zm)
  n <- nrow(d)
  stv <- if (is.null(strata)) rep(1, n) else d[[strata]]
  clv <- if (is.null(cluster)) seq_len(n) else paste(stv, d[[cluster]])
  tot <- rowsum(Zm, clv)
  cst <- tapply(stv, clv, function(v) v[1])[rownames(tot)]
  V <- matrix(0, ncol(Zm), ncol(Zm))
  for (h in unique(cst)) {
    zt <- tot[cst == h, , drop = FALSE]
    nh <- nrow(zt)
    if (nh > 1) {
      dev <- sweep(zt, 2, colMeans(zt))
      V <- V + nh / (nh - 1) * crossprod(dev)
    } else {
      dev <- sweep(zt, 2, colMeans(tot))
      V <- V + crossprod(dev)
    }
  }
  V
}

# every definition of a boundary_check result, the slow way
brute_all <- function(res, d, ...) {
  fits <- lapply(seq_len(nrow(res$results)), function(i) {
    brute(d, res$groups[unlist(res$results[i, res$groups]) == 1], ...)
  })
  list(gap = vapply(fits, `[[`, numeric(1), "gap"),
       Z = vapply(fits, `[[`, numeric(nrow(d)), "z"))
}
