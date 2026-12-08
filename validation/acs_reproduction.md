# Reproducing the ACS paper's boundary check

Run 2026-11-21 with boundaryrobust 0.3.2, against `output/T12_boundary_definitions.csv` in the paper folder (written 2026-09-28 19:13 by `R/22_boundary.R`).

702,015 rows in the estimation sample, 1,207,107 clusters in 40,803 strata, 512 definitions.

| | Raw (year FE) | Control set 1 |
|:--|--:|--:|
| Largest difference in a gap | 3.2e-15 | 1.3e-13 |
| Largest difference in a standard error | 1.1e-15 | 2.8e-16 |
| Largest relative difference in a standard error | 3.4e-13 | 6.1e-14 |
| Largest difference in people moved (share) | 4.9e-15 |  |
| Direct-refit check (relative to the SE) | 1.1e-11 | 2.5e-11 |
| Largest difference from the paper's rung contrasts: difference, SE, correlation |  | 4.3e-13, 1.3e-15, 1.5e-13 |
| Joint 95% critical value over the 512 definitions | 2.91 | 2.69 |
| Run time, with the covariance across all 512 definitions | 122 s | 139 s |

Identical to the paper: code yes; switches yes; rows yes; decisions yes; descriptions yes; ladder_names yes.
