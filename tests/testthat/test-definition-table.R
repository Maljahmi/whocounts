d <- sim(8)
res <- boundary_check(d, "y", G, official = c("A", "B"), reference = "ref", core = "core",
                      weights = "w", strata = "st", cluster = "hh",
                      named = list(Wide = G, `Narrow & 50%_x` = character(0)), verbose = FALSE)
r <- res$results
codes <- c(3, 15, 0)                               # official, then the named ones in order

test_that("definition_table() lists the official and named definitions", {
  t <- definition_table(res, scale = 100, digits = 3)
  expect_named(t, c("definition", "gap", "se", "low", "high", "moved_pct"))
  expect_equal(t$definition, c("official", "Wide", "Narrow & 50%_x"))
  ci <- confint(res, parm = codes, joint = FALSE)
  expect_equal(t$gap, round(100 * r$gap[codes + 1], 3))
  expect_equal(t$se, round(100 * r$se[codes + 1], 3))
  expect_equal(t$low, round(100 * ci$low, 3))
  expect_equal(t$high, round(100 * ci$high, 3))
  expect_equal(t$moved_pct, round(100 * r$moved[codes + 1], 1))
})

test_that("definition_table(which = \"all\") has one row per definition, in code order", {
  t <- definition_table(res, which = "all")
  expect_equal(nrow(t), 16)
  expect_equal(t$gap, round(r$gap, 2))
})

test_that("definition_table() writes markdown and LaTeX as lines of text", {
  md <- definition_table(res, format = "markdown")
  expect_type(md, "character")
  expect_length(md, 2 + 3)
  expect_equal(md[1], "| Definition | Gap | SE | 95% CI | People moved (%) |")
  o <- definition_table(res)[1, ]
  expect_equal(md[3], sprintf("| official | %.2f | %.2f | [%.2f, %.2f] | 0.0 |",
                              o$gap, o$se, o$low, o$high))
  tex <- definition_table(res, format = "latex")
  expect_equal(tex[1], "\\begin{tabular}{lrrrr}")
  expect_equal(tex[length(tex)], "\\end{tabular}")
  expect_match(tex[3], "95\\% CI", fixed = TRUE)
  expect_true(any(grepl("Narrow \\& 50\\%\\_x", tex, fixed = TRUE)))
})

test_that("definition_table() shows a dash for a definition that cannot be estimated", {
  none <- boundary_check(d, "y", G, official = "A", reference = "ref", weights = "w",
                         strata = "st", cluster = "hh", verbose = FALSE)
  md <- definition_table(none, which = "all", format = "markdown")
  expect_match(md[3], "| no groups | -- | -- | -- |", fixed = TRUE)
  expect_error(definition_table(d), "boundary_check")
})
