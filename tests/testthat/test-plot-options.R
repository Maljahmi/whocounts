d <- sim(8)
res <- boundary_check(d, "y", G, official = c("A", "B"), reference = "ref", core = "core",
                      weights = "w", strata = "st", cluster = "hh", verbose = FALSE)

# the text a plot writes, read back from an uncompressed PDF
drawn <- function(...) {
  f <- tempfile(fileext = ".pdf")
  on.exit(unlink(f))
  grDevices::pdf(f, compress = FALSE, useKerning = FALSE)
  plot(res, ...)
  grDevices::dev.off()
  paste(readLines(f, warn = FALSE), collapse = "\n")
}
has <- function(pdf, s) grepl(s, pdf, fixed = TRUE, useBytes = TRUE)

test_that("plot() takes display labels for the groups in the grid", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_no_warning(plot(res, group_labels = c(A = "Alpha", C = "Gamma Origins")))
  expect_no_warning(plot(res, type = "scatter", group_labels = c(A = "Alpha")))
  s <- drawn(group_labels = c(A = "Qxalpha", C = "Qxgamma"))
  expect_true(has(s, "Qxalpha") && has(s, "Qxgamma"))
})

test_that("bad group_labels give a clear error", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_error(plot(res, group_labels = c(A = "x", Zed = "y")), "not in the groups: Zed")
  expect_error(plot(res, group_labels = c("x", "y")), "named character vector")
  expect_error(plot(res, group_labels = c(A = "x", A = "y")), "named character vector")
  expect_error(plot(res, group_labels = list(A = "x")), "named character vector")
})

test_that("caption = FALSE drops only the line under the title", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_no_warning(plot(res, caption = FALSE))
  expect_true(has(drawn(), "confidence"))
  expect_false(has(drawn(caption = FALSE), "confidence"))
  expect_error(plot(res, caption = NA), "TRUE or FALSE")
})
