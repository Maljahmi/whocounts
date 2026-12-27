#' Compare two or three whole definitions of a group
#'
#' For the common case where you already have two or three complete
#' definitions of who is in the group, each a TRUE/FALSE column (for example
#' disabled under the American Community Survey questions and disabled under
#' the Washington Group questions), `compare_definitions()` estimates the gap
#' under each and the difference between them, with the standard error of the
#' difference.
#'
#' It builds the cells the definitions cut the sample into (with two
#' definitions: in both, in the first only, in the second only; with three:
#' seven cells), runs [boundary_check()] with those cells as the groups and
#' the cell in every definition as the core, and keeps the supplied
#' definitions. A cell with no rows is left out, so one definition nested in
#' the other works. The reference is people in none of the definitions and is
#' the same people under every definition (`fixed_reference = TRUE`), unless
#' you give `reference`. One line says how many rows are in each cell.
#'
#' The result is a [boundary_check()] object restricted with
#' [keep_definitions()] to the supplied definitions, so [contrast()],
#' [border_report()], [plot()][plot.boundary_check], [definition_table()] and
#' [summary()][summary.boundary_check] work on it. The first definition is the
#' official one. The joint band and the border test cover the supplied
#' definitions only, so they allow for choosing among those and no more.
#'
#' @param data A data frame, or `NULL` when `design` is given.
#' @param outcome Name of the outcome column.
#' @param definitions A named list or named character vector of two or three
#'   column names. Each column is TRUE/FALSE (or 0/1) for whether the row is in
#'   the group under that definition. The names label the definitions; the
#'   first is the official one. Missing values are an error (with the count),
#'   except in rows left out by `subset`.
#' @param reference Name of a TRUE/FALSE column for the reference group. By
#'   default the reference is everyone in none of the definitions, and is the
#'   same people under every definition. When you give one, rows that a
#'   definition leaves out join the reference only if they qualify, as in
#'   [boundary_check()] with `fixed_reference = FALSE`; give
#'   `fixed_reference = TRUE` to hold it fixed.
#' @param ... Passed to [boundary_check()]: `weights`, `strata`, `cluster`,
#'   `repweights` and the other replicate-weight arguments, `design`,
#'   `controls`, `fe`, `subset`, `describe`, `joint` and so on. Not `groups`,
#'   `official`, `core` or `named`, which this function sets.
#' @param label Label for the category, as in [boundary_check()].
#' @param verbose Print the line that gives the size of the overlap.
#' @return A `boundary_check` object with the supplied definitions. Its
#'   `compare` element holds the row counts of the cells.
#' @seealso [boundary_check()] for contested groups that are not whole
#'   definitions; [contrast()] for the difference between two definitions.
#' @examples
#' a <- acs_disability
#' a$any_six <- rowSums(a[c("hearing", "vision", "cognitive", "ambulatory",
#'                          "selfcare", "independent")]) > 0
#' a$mobility <- a$ambulatory == 1 | a$selfcare == 1 | a$independent == 1
#' res <- compare_definitions(a, "employed", c(Census = "any_six", Mobility = "mobility"),
#'                            weights = "PWGTP", repweights = paste0("PWGTP", 1:80))
#' contrast(res, "Mobility", "Census")
#' @export
compare_definitions <- function(data = NULL, outcome, definitions, reference = NULL, ...,
                                label = "category", verbose = TRUE) {
  dots <- list(...)
  clash <- intersect(names(dots), c("groups", "official", "core", "named"))
  if (length(clash))
    stop("compare_definitions() sets ", paste0("`", clash, "`", collapse = ", "), " itself.", call. = FALSE)
  definitions <- as.list(definitions)
  nm <- names(definitions)
  if (length(definitions) < 2 || length(definitions) > 3)
    stop("`definitions` must hold two or three definitions (the first is the official one).", call. = FALSE)
  if (is.null(nm) || anyNA(nm) || any(nm == ""))
    stop("`definitions` must be named, for example c(ACS = \"disabled_acs\", WG = \"disabled_wg\").", call. = FALSE)
  if (anyDuplicated(nm)) stop("The names of `definitions` must be distinct.", call. = FALSE)
  cols <- vapply(definitions, function(x) if (is.character(x) && length(x) == 1 && !is.na(x)) x else NA_character_,
                 character(1))
  if (anyNA(cols)) stop("Each definition must be the name of one column.", call. = FALSE)
  if (anyDuplicated(cols))
    stop("Two definitions use the same column, so they are identical.", call. = FALSE)
  design <- dots$design
  if (is.null(data)) {
    if (is.null(design)) stop("Give `data`, or a `design` that holds it.", call. = FALSE)
    data <- design$variables
  }
  if (!is.data.frame(data)) stop("`data` must be a data frame.", call. = FALSE)
  miss <- setdiff(cols, names(data))
  if (length(miss)) stop("Not found in `data`: ", paste(miss, collapse = ", "), call. = FALSE)

  # rows that count: those the subset keeps
  n <- nrow(data)
  sub <- dots$subset
  keep <- rep(TRUE, n)
  if (!is.null(sub)) {
    keep <- if (is.character(sub) && length(sub) == 1) data[[sub]] else sub
    if (is.numeric(keep) && all(keep %in% c(0, 1, NA))) keep <- keep == 1
    if (!is.logical(keep) || length(keep) != n)
      stop("`subset` must be a logical column name or a logical vector.", call. = FALSE)
    keep <- keep %in% TRUE
  }
  K <- length(cols)
  bits <- matrix(FALSE, n, K, dimnames = list(NULL, nm))
  for (j in seq_len(K)) {
    v <- data[[cols[j]]]
    if (is.numeric(v) && all(v %in% c(0, 1, NA))) v <- v == 1
    if (!is.logical(v))
      stop("Definition column `", cols[j], "` must be logical (or 0/1).", call. = FALSE)
    bad <- sum(is.na(v) & keep)
    if (bad)
      stop("Definition `", nm[j], "` (column `", cols[j], "`) has ", format(bad, big.mark = ","),
           " missing value", if (bad > 1) "s", ". Decide how to treat them (drop the rows with `subset`, ",
           "or recode them) before comparing.", call. = FALSE)
    v[is.na(v)] <- FALSE
    bits[, j] <- v
  }
  pattern <- as.vector(bits %*% 2^(seq_len(K) - 1))       # 0 = in none, 2^K - 1 = in all
  count <- tabulate(pattern[keep] + 1L, 2^K)
  if (any(colSums(bits & keep) == 0))
    stop("Definition `", nm[colSums(bits & keep) == 0][1], "` has no rows in the sample.", call. = FALSE)

  # cell names: the definitions a cell is in
  cell_name <- function(p) {
    inn <- nm[bitwAnd(p, 2^(seq_len(K) - 1)) > 0]
    if (length(inn) == 1) paste0(inn, "_only") else if (p == 2^K - 1) paste(inn, collapse = "_and_") else
      paste0(paste(inn, collapse = "_and_"), "_only")
  }
  all_p <- 1:(2^K - 1)
  core_p <- 2^K - 1
  group_p <- all_p[all_p != core_p & count[all_p + 1] > 0]
  has_core <- count[core_p + 1] > 0
  cname <- vapply(all_p, cell_name, character(1)); names(cname) <- all_p
  none_name <- "in_none_of_them"
  new_cols <- c(cname[as.character(c(group_p, if (has_core) core_p))], if (is.null(reference)) none_name)
  taken <- intersect(new_cols, names(data))
  if (length(taken))
    stop("`data` already has a column named ", paste(taken, collapse = ", "),
         "; rename it or the definitions.", call. = FALSE)
  for (p in c(group_p, if (has_core) core_p)) data[[cname[[as.character(p)]]]] <- pattern == p
  if (is.null(reference)) data[[none_name]] <- pattern == 0

  in_def <- function(j) bitwAnd(c(group_p, if (has_core) core_p), 2^(j - 1)) > 0
  cells_of <- lapply(seq_len(K), function(j) {
    pj <- c(group_p, if (has_core) core_p)[in_def(j)]
    pj[pj != core_p]
  })
  sets <- vapply(cells_of, function(x) paste(sort(x), collapse = ","), character(1))
  if (anyDuplicated(sets))
    stop("Definitions `", paste(nm[duplicated(sets) | duplicated(sets, fromLast = TRUE)], collapse = "` and `"),
         "` are identical on the rows used.", call. = FALSE)
  groups <- unname(cname[as.character(group_p)])
  named <- lapply(cells_of, function(pj) unname(cname[as.character(pj)]))
  names(named) <- nm
  if (!length(groups))
    stop("The definitions do not differ, so there is nothing to compare.", call. = FALSE)

  if (isTRUE(verbose)) {
    f <- function(x) format(x, big.mark = ",")
    parts <- vapply(all_p, function(p) {
      inn <- nm[bitwAnd(p, 2^(seq_len(K) - 1)) > 0]
      what <- if (p == core_p) paste0("in ", if (K == 2) "both" else "all three", " (", paste(inn, collapse = " and "), ")")
              else paste0("in ", paste(inn, collapse = " and "), " only")
      paste(f(count[p + 1]), what)
    }, character(1))
    message("Overlap: ", paste(parts[rev(seq_along(parts))], collapse = ", "), "; ",
            f(count[1]), " in none of them",
            if (!is.null(reference)) " (the reference is the column you gave)", ".")
  }
  ref_col <- if (is.null(reference)) none_name else reference
  args <- c(list(data = data, outcome = outcome, groups = groups, official = named[[1]],
                 core = if (has_core) cname[[as.character(core_p)]], reference = ref_col,
                 named = named, label = label, verbose = FALSE), dots)
  if (is.null(reference) && is.null(args$fixed_reference)) args$fixed_reference <- TRUE
  if (is.null(args$joint)) args$joint <- TRUE
  # small in-between definitions are dropped anyway; warn only about the supplied ones
  res <- withCallingHandlers(do.call(boundary_check, args),
                             whocounts_small = function(w) invokeRestart("muffleWarning"))
  lost <- res$spec$dropped[res$spec$dropped > 0]
  if (isTRUE(verbose) && length(lost))
    message("Of these, rows left out for missing values: ",
            paste(sprintf("%s (%s)", fmt_int(lost), names(lost)), collapse = ", "), ".")
  res <- keep_definitions(res, as.list(nm))
  tiny <- is.na(res$results$gap) & pmin(res$results$n_category, res$results$n_reference) < res$spec$min_n
  if (any(tiny)) warn_small(sum(tiny), nrow(res$results), res$spec$min_n)
  res$compare <- list(definitions = cols, labels = stats::setNames(gsub("_", " ", c(groups, if (has_core) cname[[as.character(core_p)]])),
                                                                  c(groups, if (has_core) cname[[as.character(core_p)]])),
                      cells = stats::setNames(count[all_p + 1], cname[as.character(all_p)]),
                      neither = count[1])
  res
}
