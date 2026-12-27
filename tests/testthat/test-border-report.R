d <- sim(8)
fit <- function(data = d, ...) {
  boundary_check(data, "y", G, official = c("A", "B"), reference = "ref", core = "core",
                 weights = "w", strata = "st", cluster = "hh", verbose = FALSE, ...)
}
f2 <- function(v) formatC(v, format = "f", digits = 2)
quiet <- fit()                                          # no definition differs beyond noise
d2 <- d
d2$y <- d2$y + 1.5 * (d2$D & !d2$core)                  # switching D on moves the gap a lot
res <- fit(d2)
has <- function(rep, ...) any(grepl(paste0(...), rep$text, fixed = TRUE))

test_that("border_report has the documented parts and changes nothing", {
  before <- res
  rep <- border_report(res)
  expect_s3_class(rep, "border_report")
  expect_true(all(c("text", "table", "x") %in% names(rep)))
  expect_type(rep$text, "character")
  expect_equal(rep$table, definition_table(res))
  expect_identical(rep$x, res)
  expect_identical(res, before)
  expect_false(anyNA(rep$text))
  expect_false(any(grepl("NA|NaN|Inf", rep$text)))
})

test_that("the numbers in the text are the source functions' numbers", {
  rep <- border_report(res, digits = 3)
  f3 <- function(v) formatC(v, format = "f", digits = 3)
  o <- res$results[res$results$official, ]
  expect_true(has(rep, f3(o$gap)))
  expect_true(has(rep, "SE ", f3(o$se)))
  tab <- definition_table(res, digits = 3)
  expect_true(has(rep, f3(tab$low[1]), " to ", f3(tab$high[1])))
  rg <- range_ci(res)
  expect_true(has(rep, f3(rg$estimate[1])))
  expect_true(has(rep, f3(rg$estimate[2])))
  expect_true(has(rep, "[", f3(rg$low[1]), ", ", f3(rg$high[1]), "]"))
  expect_true(has(rep, "[", f3(rg$low[2]), ", ", f3(rg$high[2]), "]"))
  fr <- border_fragility(res)
  expect_true(has(rep, sprintf("%.1f%% of the official category", 100 * fr$moved)))
  expect_true(has(rep, fr$change))
  est <- res$results[!is.na(res$results$gap), ]
  expect_true(has(rep, nrow(est), " of ", nrow(res$results), " possible"))
  p <- res$joint$border$p
  expect_true(has(rep, if (p < 1e-4) "p < 0.0001" else sprintf("p = %.4f", p)))
})

test_that("scale and unit apply to gaps; unit is appended", {
  rep <- border_report(res, scale = 100, digits = 1, unit = "percentage points")
  o <- res$results[res$results$official, ]
  expect_true(has(rep, formatC(100 * o$gap, format = "f", digits = 1), " percentage points"))
  none <- border_report(res, scale = 100, digits = 1)
  expect_false(any(grepl("percentage points", none$text)))
})

test_that("the reference rule and the standard error method are stated", {
  expect_true(has(border_report(res), "changes with the definition"))
  fixed <- fit(d2, fixed_reference = TRUE)
  expect_true(has(border_report(fixed), "same people under every definition"))
  expect_true(has(border_report(res), "linearization"))
  rw <- boundary_check(acs_disability, "employed", c("hearing", "vision"),
                       official = c("hearing", "vision"), fixed_reference = TRUE,
                       weights = "PWGTP", repweights = paste0("PWGTP", 1:80),
                       rep_type = "sdr", verbose = FALSE)
  expect_true(has(border_report(rw), "80 replicate weights"))
})

test_that("with nothing beyond noise it says how far was searched", {
  rep <- border_report(quiet)
  fr <- border_fragility(quiet)
  expect_true(has(rep, "No definition examined moved the gap by more than sampling noise, up to ",
                  sprintf("%.1f%%", 100 * fr$max_moved), " of the category"))
  expect_false(any(grepl("NA|Inf", rep$text)))
})

test_that("no causal or evaluative wording", {
  for (r in list(border_report(res), border_report(quiet))) {
    bad <- "robust|striking|effect|cause|because of|impact|surpris|remarkabl|strong"
    expect_false(any(grepl(bad, r$text, ignore.case = TRUE)), info = paste(r$text, collapse = " "))
  }
})

test_that("without the joint covariance it leaves things out in one sentence and does not error", {
  nj <- fit(joint = FALSE)
  rep <- expect_silent(border_report(nj))
  expect_false(any(grepl("NA|NaN|Inf", rep$text)))
  expect_equal(sum(grepl("^Not computed", rep$text)), 1)
  expect_false(any(grepl("Border test|interval for the gap under", rep$text)))
  expect_true(has(rep, f2(nj$results$gap[nj$results$official])))
  expect_output(print(rep))
})

test_that("a restricted object reports what it holds", {
  keep <- keep_definitions(fit(d2), nested_definitions(G))
  rep <- expect_silent(border_report(keep))
  expect_false(any(grepl("NA|NaN|Inf", rep$text)))
  expect_true(has(rep, nrow(keep$results), " of 16 possible"))
  expect_true(has(rep, "keep_definitions()"))
})

test_that("one estimable definition does not error", {
  one <- boundary_check(d, "y", "A", official = "A", reference = "ref",
                        weights = "w", strata = "st", cluster = "hh", verbose = FALSE)
  expect_equal(sum(!is.na(one$results$gap)), 1)
  rep <- expect_silent(border_report(one))
  expect_false(any(grepl("NA|NaN|Inf", rep$text)))
  expect_true(has(rep, "Only one definition"))
  expect_output(print(rep))
})

test_that("an official definition that cannot be estimated is reported, not an error", {
  bad <- suppressWarnings(boundary_check(d, "y", G, official = character(0), reference = "ref",
                                         weights = "w", strata = "st", cluster = "hh", verbose = FALSE))
  rep <- expect_silent(border_report(bad))
  expect_true(has(rep, "could not be estimated"))
  expect_false(any(grepl("NA|NaN|Inf", rep$text)))
})

test_that("file writes only when given, as .md, into the path given", {
  before <- list.files(tempdir())
  invisible(border_report(res))
  expect_equal(list.files(tempdir()), before)
  path <- file.path(tempdir(), "report.md")
  expect_message(rep <- border_report(res, file = path), "report.md")
  expect_true(file.exists(path))
  lines <- readLines(path)
  expect_equal(lines[seq_along(rep$text)], rep$text)
  expect_true(all(definition_table(res, format = "markdown") %in% lines))
  unlink(path)
})

test_that("other file extensions are an error and write nothing", {
  for (name in c("bad.txt", "bad.docx", "bad.csv", "bad")) {
    path <- file.path(tempdir(), name)
    expect_error(border_report(res, file = path), "\\.md")
    expect_false(file.exists(path))
  }
  expect_error(border_report(res, file = c("a.md", "b.md")), "file")
})

test_that("group_labels replace group names in the table and the text", {
  rep <- border_report(res, group_labels = c(A = "Alpha", B = "Beta", C = "Gamma", D = "Delta"))
  expect_true(has(rep, "(core + Alpha + Beta)"))
  expect_false(any(grepl("\\bA\\b", c(rep$text, rep$table$definition))))
  wide <- border_report(fit(d2, named = list(Wide = G)), group_labels = c(A = "Alpha"))
  expect_equal(wide$table$definition[2], "Wide")
})

test_that("print shows the text and the table; plot draws the existing plot", {
  rep <- border_report(res)
  out <- capture.output(ret <- print(rep))
  expect_identical(ret, rep)
  expect_true(any(grepl(rep$text[1], out, fixed = TRUE)))
  expect_true(any(grepl("definition", out)))
  pdf(NULL)
  on.exit(dev.off())
  expect_no_error(plot(rep))
})

test_that("argument checks", {
  expect_error(border_report(1), "boundary_check")
  expect_error(border_report(res, unit = 3), "unit")
  expect_error(border_report(res, digits = -1), "digits")
})

test_that("the range sentence names largest and smallest gap when the signs agree, and each interval's definition", {
  txt <- function(r) paste(border_report(r)$text, collapse = " ")
  est <- res$results$gap[is.finite(res$results$gap)]
  # flip the outcome so every gap has the other sign
  dn <- d2; dn$y <- -dn$y
  neg <- fit(dn)
  pos <- res
  for (r in list(pos, neg)) {
    g <- r$results$gap[is.finite(r$results$gap)]
    s <- txt(r)
    if (all(g < 0)) expect_true(grepl("largest gap (farthest below zero)", s, fixed = TRUE))
    if (all(g > 0)) expect_true(grepl("smallest gap (closest to zero)", s, fixed = TRUE))
    if (any(g < 0) && any(g > 0)) expect_true(grepl("sign depends on the definition", s, fixed = TRUE))
    expect_true(grepl("interval for the lowest gap, whichever definition has it", s, fixed = TRUE))
    expect_false(grepl("interval for the gap under", s, fixed = TRUE))
  }
})

test_that("the standard-error sentence says which design features were given", {
  se_line <- function(r) grep("^Standard errors use", border_report(r)$text, value = TRUE)
  both <- fit()
  none <- boundary_check(d, "y", G, official = c("A", "B"), reference = "ref", core = "core",
                         weights = "w", verbose = FALSE)
  clus <- boundary_check(d, "y", G, official = c("A", "B"), reference = "ref", core = "core",
                         weights = "w", cluster = "hh", verbose = FALSE)
  stra <- boundary_check(d, "y", G, official = c("A", "B"), reference = "ref", core = "core",
                         weights = "w", strata = "st", verbose = FALSE)
  expect_match(se_line(both), "stratified, clustered design", fixed = TRUE)
  expect_match(se_line(none), "no strata or clusters", fixed = TRUE)
  expect_false(grepl("stratified", se_line(none), fixed = TRUE))
  expect_false(grepl("stratified", se_line(clus), fixed = TRUE))
  expect_match(se_line(clus), "clusters but no strata", fixed = TRUE)
  expect_false(grepl("clustered", se_line(stra), fixed = TRUE))
  expect_match(se_line(stra), "strata but no clusters", fixed = TRUE)
})
