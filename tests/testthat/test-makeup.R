test_that("size and makeup match direct weighted sums and means", {
  d <- sim(8)
  d$educ[sample(nrow(d), 15)] <- NA
  d$older <- d$age >= 45
  res <- boundary_check(d, "y", G, official = "A", reference = "ref", core = "core",
                        weights = "w", strata = "st", cluster = "hh", describe = ~ older + educ + age,
                        verbose = FALSE)
  r <- res$results
  expect_true(all(c("mean_older", "mean_age", "mean_educ=a", "mean_educ=b", "mean_educ=c") %in% names(r)))
  ok <- !is.na(d$y)
  for (i in c(1, 4, 16)) {
    on <- G[unlist(r[i, G]) == 1]
    incat <- (d$core | Reduce(`|`, c(list(FALSE), d[on]))) & ok
    inref <- d$ref & !(d$core | Reduce(`|`, c(list(FALSE), d[on]))) & ok
    expect_equal(r$pop_category[i], sum(d$w[incat]))
    expect_equal(r$pop_reference[i], sum(d$w[inref]))
    expect_equal(r$n_category[i], sum(incat))
    expect_equal(r$mean_older[i], stats::weighted.mean(d$older[incat], d$w[incat]))
    e <- incat & !is.na(d$educ)
    expect_equal(r[["mean_educ=b"]][i], stats::weighted.mean(d$educ[e] == "b", d$w[e]))
  }
  shares <- r[["mean_educ=a"]] + r[["mean_educ=b"]] + r[["mean_educ=c"]]
  expect_equal(shares, rep(1, nrow(r)))
  out <- utils::capture.output(summary(res))
  expect_true(any(grepl("mean_educ=b", out, fixed = TRUE)))
})
