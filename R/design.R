# Read a 'survey' design object into the column arguments boundary_check()
# already has. The design's weights, first-stage strata and clusters, or
# replicate weights are added to the data as columns. Anything the column
# arguments cannot reproduce is an error, not an approximation.
design_columns <- function(design, data) {
  no <- function(...) stop(..., call. = FALSE)
  if (inherits(design, c("twophase", "twophase2")))
    no("`design` is a two-phase design, which is not supported.")
  replicate <- inherits(design, "svyrep.design")
  if (!replicate && !inherits(design, "survey.design2"))
    no("`design` must come from survey::svydesign(), survey::svrepdesign(), or survey::as.svrepdesign().")
  if (!requireNamespace("survey", quietly = TRUE))
    no("Using `design` needs the 'survey' package.")
  vars <- design$variables
  if (!is.data.frame(vars))
    no("`design` does not hold its data as a data frame (database-backed designs are not supported).")
  if (is.null(data)) data <- vars
  if (!is.data.frame(data) || !identical(row.names(data), row.names(vars)))
    no("`data` must have the same rows, in the same order, as the data in `design`. ",
       "To estimate on some rows, use `subset`.")
  put <- function(name, value) {
    if (name %in% names(data)) no("`data` already has a column named ", name, ".")
    data[[name]] <<- value
    name
  }

  if (replicate) {
    rscales <- design$rscales
    mse <- isTRUE(design$mse)
    if (!mse && any(rscales == 0))
      no("`design` has rscales equal to zero and centers the variance at the replicate mean; ",
         "survey leaves those replicates out of the mean, which boundary_check() cannot do. ",
         "Make the design with mse = TRUE.")
    rw <- stats::weights(design, "analysis")
    full <- put(".design_weight", as.numeric(stats::weights(design, "sampling")))
    reps <- vapply(seq_len(ncol(rw)), function(j) put(paste0(".design_rep", j), as.numeric(rw[, j])),
                   character(1))
    return(list(data = data, weights = full, strata = NULL, cluster = NULL, repweights = reps,
                rep_type = "other", rep_scale = design$scale,
                rep_rscales = rep_len(rscales, length(reps)), rep_mse = mse))
  }

  if (!is.null(design$fpc$popsize) || !isFALSE(design$pps))
    no("`design` has a finite population correction (or sampling without replacement), ",
       "which boundary_check() does not apply. Make the design without `fpc`.")
  if (!is.null(design$postStrata))
    no("`design` is calibrated, post-stratified, or raked; linearized standard errors for it are ",
       "not supported. Convert it to replicate weights with survey::as.svrepdesign() before ",
       "calibrating.")
  st <- design$strata[[1]]
  cl <- design$cluster[[1]]
  # a subset that dropped whole clusters no longer says how many the sample had
  found <- tapply(as.character(cl), as.character(st), function(v) length(unique(v)))
  sampled <- tapply(design$fpc$sampsize[, 1], as.character(st), function(v) v[1])
  if (any(found < sampled[names(found)]))
    no("`design` is a subset that has lost sampled clusters, so its rows no longer match the ",
       "design. Give the full design and use the `subset` argument (or subset the data before ",
       "making the design).")
  if (ncol(design$cluster) > 1)
    message("`design` has ", ncol(design$cluster), " stages; only the first stage's strata and ",
            "clusters are used.")
  w <- put(".design_weight", as.numeric(stats::weights(design)))
  strata <- if (isTRUE(design$has.strata)) put(".design_stratum", st)
  cluster <- put(".design_cluster", cl)                  # `data` now holds the added columns
  list(data = data, weights = w, strata = strata, cluster = cluster, repweights = NULL,
       rep_type = NULL, rep_scale = NULL, rep_rscales = NULL, rep_mse = TRUE)
}
