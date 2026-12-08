# boundary_check() against a loop of survey::svyglm()

Written by `validation/benchmark_svyglm.R`. Simulated data: 20,000 rows, 6 contested groups (64 definitions), a core, 50 strata, household clusters, two controls, and year fixed effects.

| Method | Seconds |
|:--|--:|
| `boundary_check()`, median of 3 runs | 1.56 |
| loop of 64 `svyglm()` fits on subset designs, 1 run | 7.25 |

Largest absolute difference over the 64 definitions: gap 2.3e-15, standard error 1.6e-16.

`boundary_check()` also estimates the covariance across all 64 definitions, the joint band, the group gaps, and its own direct refits in that time; the loop gives gaps and standard errors only. The times depend on the machine and on the size of the problem.

R version 4.5.2 (2025-10-31 ucrt); survey 4.5; boundaryrobust 0.4.0; Windows; processor AMD64 Family 23 Model 113 Stepping 0, AuthenticAMD.
