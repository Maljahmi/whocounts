# FILE: validation/crossfield_common.R
# Shared by validation/crossfield_<name>.R: reading from CROSSFIELD_DATA, logging
# filters, checking the official definition against survey::svyglm(), and writing
# one row of headline numbers. Run every script from the package root after
# installing the package. No microdata is written.
library(boundaryrobust)
suppressMessages(library(survey))
options(survey.lonely.psu = "adjust")

data_file <- function(...) {
  root <- Sys.getenv("CROSSFIELD_DATA")
  if (!nzchar(root)) stop("Set CROSSFIELD_DATA to the folder that holds the downloaded files.")
  f <- file.path(root, ...)
  if (!file.exists(f)) stop("Not found: ", f)
  f
}

# Count one filter: how many of the rows still kept it removes.
filter_step <- function(keep, ok, what) {
  new <- keep & !is.na(ok) & ok
  cat(sprintf("  dropped %6d (%s); %d left\n", sum(keep) - sum(new), what, sum(new)))
  new
}

# Official gap and standard error against svyglm() on the matching design. `design`
# holds the same rows as `d`; the sample is the official category and the reference.
check_svyglm <- function(res, design, d, controls, outcome, category, reference, keep = rep(TRUE, nrow(d))) {
  design$variables$.cat <- as.numeric(category)
  sub <- design[which(keep & (category | reference)), ]
  f <- stats::reformulate(c(".cat", attr(stats::terms(controls), "term.labels")), outcome)
  fit <- svyglm(f, design = sub)
  r <- res$results[res$results$official, ]
  out <- c(svyglm_gap = unname(coef(fit)[".cat"]), svyglm_se = unname(SE(fit)[".cat"]))
  cat(sprintf("Official gap: package %.10g (SE %.10g); svyglm %.10g (SE %.10g)\n",
              r$gap, r$se, out[1], out[2]))
  if (abs(r$gap - out[1]) > 1e-6 * max(1, abs(r$gap)) || abs(r$se / out[2] - 1) > 1e-6)
    stop("The package and svyglm() disagree beyond rounding.")
  out
}

# One row of the cross-field table, written to validation/crossfield_<name>.csv.
save_row <- function(name, res, svy, data_year, rows, scale = 1, average = TRUE) {
  r <- res$results
  est <- r[!is.na(r$gap), ]
  off <- r[r$official, ]
  ci <- range_ci(res)
  fr <- border_fragility(res)
  out <- data.frame(
    border = name, data = data_year, rows = rows, unit_scale = scale,
    definitions = nrow(est), definitions_all = nrow(r),
    official_gap = off$gap * scale, official_se = off$se * scale,
    svyglm_gap = svy[[1]] * scale, svyglm_se = svy[[2]] * scale,
    low_estimate = ci$estimate[1] * scale, low_low = ci$low[1] * scale, low_high = ci$high[1] * scale,
    low_definition = ci$definition[1],
    high_estimate = ci$estimate[2] * scale, high_low = ci$low[2] * scale, high_high = ci$high[2] * scale,
    high_definition = ci$definition[2],
    fragility_moved = fr$moved, fragility_max_moved = fr$max_moved, fragility_change = fr$change,
    fragility_diff = fr$diff * scale, fragility_diff_se = fr$diff_se * scale,
    border_p = res$joint$border$p,
    average_gap = NA, average_se = NA, average_low = NA, average_high = NA, average_dropped = NA,
    df_min = min(est$df), df_max = max(est$df), df_official = off$df,
    package_version = as.character(utils::packageVersion("boundaryrobust")),
    run_date = format(Sys.Date()))
  if (average) {
    a <- average_gap(res, 0.5)
    out[c("average_gap", "average_se", "average_low", "average_high")] <- c(a$gap, a$se, a$low, a$high) * scale
    out$average_dropped <- a$dropped
  }
  utils::write.csv(out, sprintf("validation/crossfield_%s.csv", name), row.names = FALSE)
  print(t(out), quote = FALSE)
  invisible(out)
}
