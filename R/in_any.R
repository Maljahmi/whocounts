#' Flag rows where any of several columns takes one of the given values
#'
#' Builds a group membership column for [boundary_check()] when a person can
#' qualify through more than one variable, such as a first ancestry, a second
#' ancestry, and a birthplace.
#'
#' @param data A data frame.
#' @param columns Names of the columns to look in.
#' @param values The values that count. Missing values never match.
#' @return A logical vector with one value per row of `data`.
#' @examples
#' in_any(toy_survey, c("origin1", "origin2"), "Delta")[1:10]
#' @export
in_any <- function(data, columns, values) {
  miss <- setdiff(columns, names(data))
  if (length(miss)) stop("Not found in `data`: ", paste(miss, collapse = ", "), call. = FALSE)
  out <- logical(nrow(data))
  for (cn in columns) {
    v <- data[[cn]]
    out <- out | (!is.na(v) & v %in% values)
  }
  out
}
