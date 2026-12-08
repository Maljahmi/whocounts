#' @keywords internal
#' @importFrom stats confint vcov
"_PACKAGE"

# column names the results table uses, so groups cannot take them
RESERVED <- c("code", "gap", "se", "t", "df", "n_category", "n_reference", "pop_category",
              "pop_reference", "n_changes", "moved", "official", "name", "change")

say <- function(verbose, fmt, ...) if (verbose) message(sprintf(fmt, ...))

fmt_int <- function(x) formatC(x, format = "d", big.mark = ",")
