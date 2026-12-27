# The machinery behind boundary_check(). A definition switches a subset of the
# K contested groups on. A "cell" is a set of rows that share a fixed-effect
# level, a combination of groups, and the core and reference flags, so every
# definition treats all rows of a cell alike: in the category, in the
# reference, or out of the sample.

## ---- survey design -----------------------------------------------------------

# strata and clusters for every row of the data; clusters are nested in strata
make_design <- function(strata, cluster, n) {
  st <- if (is.null(strata)) rep(1L, n) else match(strata, unique(strata))
  if (is.null(cluster)) {
    cl <- seq_len(n)
  } else {
    cl <- match(cluster, unique(cluster))
    key <- as.numeric(st - 1L) * max(cl) + cl
    cl <- match(key, unique(key))
  }
  first <- !duplicated(cl)
  cl_strata <- integer(max(cl))
  cl_strata[cl[first]] <- st[first]
  list(cluster = cl, cl_strata = cl_strata, n_h = tabulate(cl_strata, max(st)),
       n_clusters = max(cl), n_strata = max(st))
}

# Design variance of each column of zc, the cluster totals of a linearized
# influence, computed the plain two-pass way. zc holds the clusters in ucl;
# every other cluster's total is 0. Strata with one cluster are centered at the
# grand mean (survey's "adjust"). The direct refits use this to check the fast
# pass in taylor_var().
design_var <- function(zc, ucl, des) {
  zc <- as.matrix(zc)
  H <- des$n_strata
  nh <- des$n_h
  st <- des$cl_strata[ucl]
  hs <- sort(unique(st))
  Th <- matrix(0, H, ncol(zc))
  Th[hs, ] <- rowsum(zc, st, reorder = TRUE)
  zbar <- Th / nh
  dev <- zc - zbar[st, , drop = FALSE]
  ss <- matrix(0, H, ncol(zc))
  ss[hs, ] <- rowsum(dev * dev, st, reorder = TRUE)
  ss <- ss + (nh - tabulate(st, H)) * zbar * zbar        # clusters outside the sample sit at 0
  multi <- nh > 1
  v <- colSums(nh[multi] / (nh[multi] - 1) * ss[multi, , drop = FALSE])
  if (!all(multi)) {
    g <- colSums(zc) / des$n_clusters
    v <- v + colSums((Th[!multi, , drop = FALSE] - rep(g, each = sum(!multi)))^2)
  }
  v
}

## ---- degrees of freedom by definition ------------------------------------------------

# A side of a gap (the category or the reference) that sits in few clusters has
# few degrees of freedom. The count for a side: over strata, the clusters that
# hold a row of it, at most the stratum's clusters minus one. Whether a row is
# on a side depends only on its class (groups, core, reference), so clusters
# are reduced to types, the set of classes they hold, counted by stratum.
df_prepare <- function(p, cells) {
  info <- cells$info
  ckey <- info$sig * 4 + 2 * info$core + info$ref
  cls <- match(ckey, unique(ckey))
  ncl <- max(cls)
  rep_cell <- match(seq_len(ncl), cls)
  seen <- p$w > 0                                    # a row of weight 0 tells nothing about its side
  uk <- sort(unique(((p$row_cluster - 1) * ncl + cls[cells$cell])[seen]))
  pc <- as.integer((uk - 1) %/% ncl + 1)
  sets <- split(as.integer((uk - 1) %% ncl + 1), pc)
  tkey <- vapply(sets, paste, "", collapse = ",")
  type <- match(tkey, unique(tkey))
  nT <- max(type)
  tsets <- unname(sets[match(seq_len(nT), type)])
  hk <- (p$des$cl_strata[as.integer(names(sets))] - 1) * nT + type
  uhk <- unique(hk)
  inc <- matrix(0, nT, ncl)
  inc[cbind(rep(seq_len(nT), lengths(tsets)), unlist(tsets))] <- 1
  list(ncl = ncl, rep_cell = rep_cell, inc = inc, th = (uhk - 1) %/% nT + 1, tt = (uhk - 1) %% nT + 1,
       cnt = tabulate(match(hk, uhk), length(uhk)), cap = p$des$n_h - 1,
       cells = list(bits = cells$bits[rep_cell, , drop = FALSE], info = info[rep_cell, , drop = FALSE]))
}

# A and B: one row per estimate, one column per class, positive where the class
# is in the category (A) or the reference (B)
df_sides <- function(d, A, B) {
  cap <- d$cap[sort(unique(d$th))]
  one <- function(M) {
    pres <- (((M > 0) + 0) %*% t(d$inc)) > 0
    out <- numeric(nrow(M))
    for (ch in chunks(nrow(M), chunk_size(nrow(M), length(d$th)))) {
      mh <- rowsum(t(pres[ch, d$tt, drop = FALSE]) * d$cnt, d$th, reorder = TRUE)
      out[ch] <- colSums(pmin(mh, cap))
    }
    out
  }
  pmax(1, pmin(one(A), one(B)))
}

df_definitions <- function(d, Z) {
  out <- numeric(nrow(Z))
  for (ch in chunks(nrow(Z), chunk_size(nrow(Z), d$ncl, nrow(d$inc)))) {
    m <- def_membership(d$cells, Z[ch, , drop = FALSE])
    out[ch] <- df_sides(d, m$a, m$b)
  }
  out
}

## ---- cells, moments, definitions -------------------------------------------------

make_cells <- function(p) {
  K <- ncol(p$member)
  sig <- as.vector(p$member %*% 2^(seq_len(K) - 1))   # which groups a row belongs to
  sig[p$core] <- 0                                     # groups do not matter for the core
  key <- ((p$fe - 1) * 2^K + sig) * 4 + 2 * p$core + p$ref
  cell <- match(key, unique(key))                      # numbered in order of first appearance
  first <- which(!duplicated(cell))                    # so first[j] is the first row of cell j
  info <- data.frame(fe = p$fe[first], sig = sig[first], core = p$core[first], ref = p$ref[first])
  nc <- length(first)
  bits <- matrix(vapply(seq_len(K), function(k) (info$sig %/% 2^(k - 1)) %% 2, numeric(nc)), nc, K)
  list(info = info, cell = cell, nc = nc, L = max(p$fe), lev = info$fe, bits = bits,
       n = tabulate(cell, nc), rows = split(seq_along(cell), cell))
}

# weighted totals by cell: sum of w and w*y, and of w*x, w*x*y and w*x*x' for the controls
cell_moments <- function(p, cells, w) {
  k <- ncol(p$X)
  nc <- cells$nc
  out <- list(W = as.vector(rowsum(w, cells$cell, reorder = TRUE)),
              S = as.vector(rowsum(w * p$y, cells$cell, reorder = TRUE)),
              M = matrix(0, nc, k), Q = matrix(0, nc, k), Cf = matrix(0, nc, k * k))
  if (k) {
    out$M <- rowsum(p$X * w, cells$cell, reorder = TRUE)
    out$Q <- rowsum(p$X * (w * p$y), cells$cell, reorder = TRUE)
    for (j in seq_len(nc)) {
      i <- cells$rows[[j]]
      Xi <- p$X[i, , drop = FALSE]
      out$Cf[j, ] <- crossprod(Xi, Xi * w[i])
    }
  }
  out
}

# every in/out combination: 2^K rows, row r is definition code r - 1
all_definitions <- function(groups) {
  K <- length(groups)
  i <- seq_len(2^K) - 1
  matrix(vapply(seq_len(K), function(k) (i %/% 2^(k - 1)) %% 2, numeric(2^K)), 2^K, K,
         dimnames = list(NULL, groups))
}

def_code <- function(on, groups) sum(2^(match(on, groups) - 1))

# cells in the category (a) and in the reference (b) under each row of Z
def_membership <- function(cells, Z) {
  a <- (Z %*% t(cells$bits)) > 0
  a[, cells$info$core] <- TRUE
  b <- !a
  b[, !cells$info$ref] <- FALSE
  list(a = a + 0, b = b + 0)
}

chunks <- function(nd, size) split(seq_len(nd), ceiling(seq_len(nd) / size))

# definitions per chunk, so the largest working matrix has about 4 million entries
chunk_size <- function(nd, ...) max(1L, min(nd, floor(4e6 / max(..., 1))))

## ---- solving -----------------------------------------------------------------------

# For each definition (row j of A and B, the cells in its category and its
# reference), solve the weighted least-squares regression of y on the
# controls and category membership, with the fixed effects partialled out
# level by level, from cell totals alone. A cell in both A and B counts twice,
# once on each side. Returns what the influence function needs: the gap beta,
# the control coefficients b, g and gD (the membership column of the inverse
# of the within-level cross-product matrix), and per level the intercept alpha
# and h, the level mean of the regressors times g.
solve_defs <- function(cells, mom, A, B) {
  m <- nrow(A)
  k <- ncol(mom$M)
  L <- cells$L
  lev <- cells$lev
  by_lev <- function(Mt, v) t(rowsum(t(Mt) * v, lev, reorder = TRUE))   # definitions x levels
  WF <- by_lev(A, mom$W)
  SF <- by_lev(A, mom$S)
  WR <- by_lev(B, mom$W)
  SR <- by_lev(B, mom$S)
  Wl <- WF + WR
  Sl <- SF + SR
  iW <- ifelse(Wl > 0, 1 / Wl, 0)
  dd <- rowSums(WF * WR * iW)                     # within-level weighted variance of membership
  DD <- as.vector(A %*% mom$W)
  out <- list(beta = rep(NA_real_, m), gD = rep(NA_real_, m), b = matrix(0, k, m),
              g = matrix(0, k, m), alpha = matrix(0, L, m), h = matrix(0, L, m))
  if (k == 0) {
    ok <- dd > 1e-12 * DD
    beta <- rowSums((WR * SF - WF * SR) * iW) / dd
    beta[!ok] <- NA
    gD <- ifelse(ok, 1 / dd, NA)
    out$beta <- beta
    out$gD <- gD
    out$alpha <- t((Sl - WF * beta) * iW)
    out$h <- t(WF * iW * gD)
    return(out)
  }
  S <- A + B
  XX <- S %*% mom$Cf
  XD <- A %*% mom$M
  Xy <- S %*% mom$Q
  Dy <- as.vector(A %*% mom$S)
  dpos <- (seq_len(k) - 1) * k + seq_len(k)
  Ml_all <- array(0, c(m, k, L))                  # level totals of w*x for every definition
  for (l in seq_len(L)) {
    cl <- which(lev == l)
    Ml_all[, , l] <- S[, cl, drop = FALSE] %*% mom$M[cl, , drop = FALSE]
  }
  for (j in seq_len(m)) {
    Ml <- t(matrix(Ml_all[j, , ], k, L))
    ok <- Wl[j, ] > 0
    iw <- 1 / Wl[j, ok]
    V <- cbind(Ml, WF[j, ])[ok, , drop = FALSE]
    UU <- rbind(cbind(matrix(XX[j, ], k, k), XD[j, ]), c(XD[j, ], DD[j])) - crossprod(V * iw, V)
    UU[k + 1, k + 1] <- dd[j]
    Uy <- c(Xy[j, ], Dy[j]) - as.vector(crossprod(V, Sl[j, ok] * iw))
    sol <- solve_gap(UU, Uy, c(XX[j, dpos], DD[j]))
    if (is.null(sol)) next
    out$b[, j] <- sol$theta[seq_len(k)]
    out$beta[j] <- sol$theta[k + 1]
    out$g[, j] <- sol$g[seq_len(k)]
    out$gD[j] <- sol$g[k + 1]
    out$alpha[ok, j] <- (Sl[j, ok] - as.vector(Ml[ok, , drop = FALSE] %*% out$b[, j]) -
                           WF[j, ok] * out$beta[j]) * iw
    out$h[ok, j] <- (as.vector(Ml[ok, , drop = FALSE] %*% out$g[, j]) + WF[j, ok] * out$gD[j]) * iw
  }
  out
}

# Solve the within-fixed-effect normal equations UU theta = Uy and return theta
# and g, the membership column of UU's inverse. Controls with no variation in
# this definition's sample are set aside; NULL if membership has none.
solve_gap <- function(UU, Uy, raw) {
  k1 <- length(Uy)
  keep <- diag(UU) > 1e-9 * raw
  if (!keep[k1]) return(NULL)
  ch <- tryCatch(chol(UU[keep, keep, drop = FALSE]), error = function(e) NULL)
  if (is.null(ch)) return(NULL)
  e <- numeric(sum(keep))
  e[length(e)] <- 1
  theta <- g <- numeric(k1)
  theta[keep] <- backsolve(ch, forwardsolve(t(ch), Uy[keep]))
  g[keep] <- backsolve(ch, forwardsolve(t(ch), e))
  list(theta = theta, g = g)
}

## ---- Taylor-linearization variance ------------------------------------------------

# Rows ordered by stratum and cluster, cut into blocks that never split a
# cluster; span lists the strata that a block boundary cuts through.
make_blocks <- function(p, m) {
  st <- p$des$cl_strata[p$row_cluster]
  ord <- order(st, p$row_cluster)
  cl <- p$row_cluster[ord]
  n <- length(ord)
  first <- c(TRUE, cl[-1] != cl[-n])
  start <- cummax(ifelse(first, seq_len(n), 0L))
  size <- getOption("whocounts.block_rows", max(1000L, floor(2.5e6 / max(m, 1))))
  blk <- (start - 1L) %/% size
  ss <- st[ord]
  cut <- which(blk[-1] != blk[-n] & ss[-1] == ss[-n])
  list(rows = unname(split(ord, blk)), span = unique(ss[cut]))
}

# One pass over the rows, all definitions in A and B at once. Each row's
# linearized influence on each gap is summed by cluster; the design variance
# is then sum over strata of n_h/(n_h - 1) * sum over clusters of
# (z - stratum mean)^2, accumulated as sums of squares minus the stratum
# totals' share, so a stratum can span blocks. With cov = TRUE it also returns
# the covariance of every pair of definitions. `influence`, a function of row
# numbers, replaces the least-squares influence (see logit.R).
taylor_var <- function(p, cells, par, A, B, cov = FALSE, verbose = FALSE, influence = NULL) {
  m <- nrow(A)
  k <- ncol(p$X)
  des <- p$des
  ok <- !is.na(par$beta)
  beta <- ifelse(ok, par$beta, 0)
  gD <- ifelse(ok, par$gD, 0)
  alpha <- par$alpha
  h <- par$h
  alpha[, !ok] <- 0
  h[, !ok] <- 0
  At <- t(A)
  Bt <- t(B)
  At[, !ok] <- 0
  Bt[, !ok] <- 0
  nh <- des$n_h
  multi <- nh > 1
  cfac <- ifelse(multi, nh / (nh - 1), 0)
  ffac <- ifelse(multi, 1 / (nh - 1), 0)
  blocks <- make_blocks(p, m)
  span <- blocks$span
  Q <- corr <- total <- lsum <- lsq <- numeric(m)
  C <- Ccorr <- lcp <- if (cov) matrix(0, m, m)
  Tspan <- matrix(0, length(span), m)
  add_strata <- function(Tm, hs) {
    f <- ffac[hs]
    corr <<- corr + colSums(f * Tm * Tm)
    if (cov) Ccorr <<- Ccorr + crossprod(Tm * sqrt(f))
    lone <- nh[hs] == 1
    if (any(lone)) {
      TL <- Tm[lone, , drop = FALSE]
      lsum <<- lsum + colSums(TL)
      lsq <<- lsq + colSums(TL * TL)
      if (cov) lcp <<- lcp + crossprod(TL)
    }
  }
  nb <- length(blocks$rows)
  t0 <- Sys.time()
  shown <- 0
  for (bi in seq_len(nb)) {
    r <- blocks$rows[[bi]]
    nr <- length(r)
    if (is.null(influence)) {
      cr <- cells$cell[r]
      lr <- cells$lev[cr]
      qb <- -h[lr, , drop = FALSE]
      eb <- p$y[r] - alpha[lr, , drop = FALSE]
      if (k) {
        Xr <- p$X[r, , drop = FALSE]
        qb <- qb + Xr %*% par$g
        eb <- eb - Xr %*% par$b
      }
      z <- p$w[r] * (At[cr, , drop = FALSE] * (qb + rep(gD, each = nr)) * (eb - rep(beta, each = nr)) +
                       Bt[cr, , drop = FALSE] * qb * eb)
    } else z <- influence(r)
    cl <- p$row_cluster[r]
    zc <- rowsum(z, cl, reorder = TRUE)
    stc <- des$cl_strata[sort(unique(cl))]
    cc <- cfac[stc]
    Q <- Q + colSums(cc * zc * zc)
    if (cov) C <- C + crossprod(zc * sqrt(cc))
    Tb <- rowsum(zc, stc, reorder = TRUE)
    hs <- sort(unique(stc))
    total <- total + colSums(Tb)
    sp <- hs %in% span
    if (any(sp)) {
      i <- match(hs[sp], span)
      Tspan[i, ] <- Tspan[i, ] + Tb[sp, , drop = FALSE]
    }
    if (any(!sp)) add_strata(Tb[!sp, , drop = FALSE], hs[!sp])
    if (verbose && nb >= 8 && floor(4 * bi / nb) > shown) {
      shown <- floor(4 * bi / nb)
      say(TRUE, "  standard errors: %d%% of rows, %.0f s", 25 * shown,
          as.numeric(difftime(Sys.time(), t0, units = "secs")))
    }
  }
  if (length(span)) add_strata(Tspan, span)
  g <- total / des$n_clusters
  nl <- sum(!multi)
  v <- Q - corr + lsq - 2 * g * lsum + nl * g * g
  v[!ok] <- NA
  out <- list(var = pmax(v, 0))
  if (cov) {
    Cm <- C - Ccorr + lcp - outer(g, lsum) - outer(lsum, g) + nl * outer(g, g)
    Cm[!ok, ] <- NA
    Cm[, !ok] <- NA
    out$cov <- Cm
  }
  out
}

## ---- estimation driver --------------------------------------------------------------

# Gaps for every definition, their standard errors, and covariances: across all
# definitions when joint is TRUE, and always among the key definitions
# (official and named). With replicate weights, every definition is re-solved
# with each replicate's cell totals, which needs no further pass over rows.
estimate_all <- function(p, cells, mom, Z, joint, key, verbose) {
  D <- nrow(Z)
  en <- make_engine(p, cells)
  if (identical(p$model, "logit")) mom <- en$moments(p$w)
  gap <- se <- rep(NA_real_, D)
  V <- Vkey <- TH <- NULL
  m <- if (joint) D else min(D, getOption("whocounts.chunk_defs", max(16L, floor(2e6 / cells$nc))))
  chs <- chunks(D, m)
  one <- if (length(chs) == 1) def_membership(cells, Z)
  member_of <- function(ch) if (!is.null(one)) one else def_membership(cells, Z[ch, , drop = FALSE])
  if (is.null(p$rep)) {
    for (ch in chs) {
      mem <- member_of(ch)
      par <- en$solve(mom, mem$a, mem$b)
      v <- en$var(par, mem$a, mem$b, cov = joint, verbose = verbose)
      gap[ch] <- par$beta
      se[ch] <- sqrt(v$var)
      if (joint) V <- v$cov
    }
    if (joint) {
      Vkey <- V[key + 1, key + 1, drop = FALSE]
    } else {
      mem <- def_membership(cells, Z[key + 1, , drop = FALSE])
      Vkey <- en$var(en$solve(mom, mem$a, mem$b), mem$a, mem$b, cov = TRUE)$cov
    }
  } else {
    full <- vector("list", length(chs))              # starting values for a logit's replicates
    for (ci in seq_along(chs)) {
      mem <- member_of(chs[[ci]])
      full[[ci]] <- en$solve(mom, mem$a, mem$b)
      gap[chs[[ci]]] <- full[[ci]]$beta
    }
    R <- ncol(p$rep)
    TH <- matrix(NA_real_, R, D)
    t0 <- Sys.time()
    for (r in seq_len(R)) {
      mom_r <- en$moments(p$rep[, r])
      for (ci in seq_along(chs)) {
        mem <- member_of(chs[[ci]])
        TH[r, chs[[ci]]] <- en$solve(mom_r, mem$a, mem$b, full[[ci]])$beta
      }
      if (verbose && R >= 20 && (r %% 20 == 0 || r == R))
        say(TRUE, "  replicate %d of %d, %.0f s", r, R, as.numeric(difftime(Sys.time(), t0, units = "secs")))
    }
    lost <- !is.na(gap) & colSums(is.na(TH)) > 0
    if (any(lost))
      warning(sprintf("%s of %s definitions could not be solved under at least one replicate weight; ",
                      fmt_int(sum(lost)), fmt_int(D)),
              "their standard errors are NA.", call. = FALSE)
    center <- if (p$rep_mse) gap else colMeans(TH)
    dev <- TH - rep(center, each = R)
    wts <- p$rep_scale * p$rep_rscales
    se <- sqrt(pmax(colSums(wts * dev * dev), 0))
    if (joint) V <- crossprod(dev * wts, dev)
    Vkey <- crossprod(dev[, key + 1, drop = FALSE] * wts, dev[, key + 1, drop = FALSE])
  }
  se[is.na(gap)] <- NA
  if (!is.null(V)) dimnames(V) <- list(seq_len(D) - 1, seq_len(D) - 1)
  dimnames(Vkey) <- list(key, key)
  list(gap = gap, se = se, V = V, Vkey = Vkey, TH = TH)
}

## ---- results -------------------------------------------------------------------

results_table <- function(cells, mom, Z, est, p) {
  groups <- colnames(Z)
  nd <- nrow(Z)
  oz <- as.numeric(groups %in% p$official)
  a_off <- def_membership(cells, matrix(oz, 1L))$a[1, ]
  W_off <- sum(a_off * mom$W)
  n_cat <- n_ref <- pop_cat <- pop_ref <- moved <- numeric(nd)
  dm <- NULL
  if (!is.null(p$describe)) {
    Dx <- p$describe
    Td <- rowsum(ifelse(is.na(Dx), 0, Dx) * p$w, cells$cell, reorder = TRUE)
    Nd <- rowsum((!is.na(Dx)) * p$w, cells$cell, reorder = TRUE)
    dm <- matrix(NA_real_, nd, ncol(Dx), dimnames = list(NULL, colnames(Dx)))
  }
  for (ch in chunks(nd, chunk_size(nd, cells$nc))) {
    m <- def_membership(cells, Z[ch, , drop = FALSE])
    n_cat[ch] <- m$a %*% cells$n
    n_ref[ch] <- m$b %*% cells$n
    pop_cat[ch] <- m$a %*% mom$W
    pop_ref[ch] <- m$b %*% mom$W
    moved[ch] <- abs(m$a - rep(a_off, each = length(ch))) %*% mom$W / W_off
    if (!is.null(dm)) dm[ch, ] <- (m$a %*% Td) / (m$a %*% Nd)
  }
  if (!(W_off > 0)) moved[] <- NA
  name <- rep(NA_character_, nd)
  for (nm in names(p$named)) {
    i <- def_code(p$named[[nm]], groups) + 1
    name[i] <- if (is.na(name[i])) nm else paste(name[i], nm, sep = ", ")
  }
  sw <- stats::setNames(as.data.frame(matrix(as.integer(Z), nd, length(groups))), groups)
  res <- data.frame(code = seq_len(nd) - 1, gap = est$gap, se = est$se, t = est$gap / est$se,
                    n_category = n_cat, n_reference = n_ref, pop_category = pop_cat,
                    pop_reference = pop_ref, stringsAsFactors = FALSE)
  tail <- data.frame(n_changes = as.integer(rowSums(abs(Z - rep(oz, each = nd)))), moved = moved,
                     official = seq_len(nd) - 1 == def_code(p$official, groups), name = name,
                     change = describe_changes(Z, oz, groups), stringsAsFactors = FALSE)
  out <- cbind(res[1], sw, res[-1])
  if (!is.null(dm)) out <- cbind(out, as.data.frame(dm, optional = TRUE))
  cbind(out, tail)
}

describe_changes <- function(Z, oz, groups) {
  vapply(seq_len(nrow(Z)), function(i) {
    add <- groups[Z[i, ] == 1 & oz == 0]
    drop <- groups[Z[i, ] == 0 & oz == 1]
    parts <- c(if (length(add)) paste("add", paste(add, collapse = ", ")),
               if (length(drop)) paste("drop", paste(drop, collapse = ", ")))
    if (length(parts)) paste(parts, collapse = "; ") else "official definition"
  }, character(1))
}

## ---- direct refits, for the built-in check -----------------------------------------

# One definition refit row by row with weights w: fixed effects swept out of
# each column, lm.wfit() on the result. Returns the gap and what the influence
# needs.
direct_fit <- function(p, cells, z, w) {
  m <- def_membership(cells, matrix(z, 1L))
  r <- which(m$a[1, cells$cell] + m$b[1, cells$cell] == 1)
  if (!length(r)) return(NULL)
  w <- w[r]
  fe <- p$fe[r]
  fl <- match(fe, sort(unique(fe)))
  U <- cbind(p$X[r, , drop = FALSE], D = m$a[1, cells$cell[r]])
  Wl <- as.vector(rowsum(w, fe, reorder = TRUE))
  iw <- ifelse(Wl > 0, 1 / Wl, 0)
  Ut <- U - (rowsum(U * w, fe, reorder = TRUE) * iw)[fl, , drop = FALSE]
  # membership must vary within fixed effects: rounding can leave a swept
  # all-ones column that lm.wfit() takes for a regressor
  if (!(abs(sum(w * Ut[, "D"]^2)) > 1e-12 * abs(sum(w * U[, "D"])))) return(NULL)
  yt <- p$y[r] - (as.vector(rowsum(w * p$y[r], fe, reorder = TRUE)) * iw)[fl]
  if (any(w < 0)) {
    # signed replicate weights: lm.wfit() refuses them, so solve the normal equations
    q <- qr(crossprod(Ut, Ut * w))
    piv <- q$pivot[seq_len(q$rank)]
    if (is.na(match(ncol(U), piv))) return(NULL)
    cf <- qr.coef(q, crossprod(Ut, yt * w))
    return(list(gap = unname(cf[ncol(U)]), r = r, w = w))
  }
  fit <- stats::lm.wfit(Ut, yt, w)
  piv <- fit$qr$pivot[seq_len(fit$rank)]
  if (is.na(match(ncol(U), piv))) return(NULL)
  list(gap = unname(fit$coefficients[ncol(U)]), fit = fit, Ut = Ut, piv = piv, r = r, w = w)
}

direct_taylor <- function(p, cells, z) {
  f <- direct_fit(p, cells, z, p$w)
  if (is.null(f)) return(c(gap = NA_real_, se = NA_real_))
  rk <- f$fit$rank
  Ainv <- chol2inv(f$fit$qr$qr[seq_len(rk), seq_len(rk), drop = FALSE])
  jD <- match(ncol(f$Ut), f$piv)
  infl <- f$w * f$fit$residuals * as.vector(f$Ut[, f$piv, drop = FALSE] %*% Ainv[, jD])
  zc <- rowsum(infl, p$row_cluster[f$r], reorder = TRUE)
  c(gap = f$gap, se = sqrt(design_var(zc, sort(unique(p$row_cluster[f$r])), p$des)))
}

check_direct <- function(p, cells, Z, est) {
  if (identical(p$model, "logit")) return(check_logit(p, cells, Z, est))
  codes <- unique(c(def_code(p$official, colnames(Z)), nrow(Z) - 1))
  out <- do.call(rbind, lapply(codes, function(cd) {
    z <- Z[cd + 1, ]
    if (is.null(p$rep)) {
      d <- direct_taylor(p, cells, z)
      diff <- max(abs(est$gap[cd + 1] - d[["gap"]]), abs(est$se[cd + 1] - d[["se"]]))
      data.frame(code = cd, gap = est$gap[cd + 1], gap_direct = d[["gap"]],
                 se = est$se[cd + 1], se_direct = d[["se"]], rel_diff = diff / est$se[cd + 1])
    } else {
      # the full-sample gap and the first few replicate gaps, refit directly
      rr <- seq_len(min(5, ncol(p$rep)))
      g <- vapply(c(list(p$w), lapply(rr, function(r) p$rep[, r])), function(w) {
        f <- direct_fit(p, cells, z, w)
        if (is.null(f)) NA_real_ else f$gap
      }, numeric(1))
      fast <- c(est$gap[cd + 1], est$TH[rr, cd + 1])
      data.frame(code = cd, gap = est$gap[cd + 1], gap_direct = g[1], se = est$se[cd + 1],
                 se_direct = NA_real_, rel_diff = max(abs(fast - g)) / est$se[cd + 1])
    }
  }))
  if (any(out$rel_diff > 1e-6, na.rm = TRUE) || any(is.na(out$gap) != is.na(out$gap_direct)))
    warning(sprintf("The fast estimates differ from a direct refit by up to %.2g standard errors. ",
                    max(out$rel_diff, na.rm = TRUE)),
            "Please report this with an example.", call. = FALSE)
  out
}
