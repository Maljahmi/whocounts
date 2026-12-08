acs <- boundaryrobust::acs_disability
six <- c("hearing", "vision", "cognitive", "ambulatory", "selfcare", "independent")
reps <- paste0("PWGTP", 1:80)

test_that("acs_disability has the documented columns and types", {
  expect_s3_class(acs, "data.frame")
  expect_named(acs, c(six, "employed", "age", "sex", "educ", "PWGTP", reps))
  for (v in six) expect_type(acs[[v]], "logical")
  expect_true(all(acs$employed %in% 0:1))
  expect_type(acs$employed, "integer")
  expect_equal(range(acs$age), c(25, 61))
  expect_equal(levels(acs$sex), c("male", "female"))
  expect_equal(levels(acs$educ),
               c("less than high school", "high school or GED", "some college or associate", "bachelor's or higher"))
  for (v in c("PWGTP", reps)) expect_type(acs[[v]], "integer")
})

test_that("acs_disability has no missing values", {
  expect_false(anyNA(acs))
})

test_that("acs_disability has the size and totals of the checked build", {
  expect_equal(dim(acs), c(5979L, 91L))               # rows pinned after the build was checked
  expect_equal(sum(acs$PWGTP), 644896)
  any_dis <- rowSums(acs[six]) > 0
  expect_equal(round(sum(acs$PWGTP[any_dis]) / sum(acs$PWGTP), 5), 0.13556)
})
