# Simulation study

Written by `validation/simulate_study.R`: 500 replications in each of 48 cells, the 24 bootstrap cells rerun in 18 minutes on 10 workers. Percentages, with Monte Carlo standard errors in parentheses. Targets: coverage 95, border test size 5.

Design: 20 rows in every cluster, 5 clusters in every stratum, weights uniform on 0.5 to 3, a cluster effect with standard deviation 0.5, core share 0.15, contested groups 0.30 in total split equally, fixed reference. The bootstrap cells use 100 stratified cluster bootstrap replicate weights. Under the null the core and every group have a true gap of 0.3; under the alternative group A's is 0.0. Group membership and weights are unrelated to the clusters and to the controls, so this is a mild design: it does not cover a category concentrated in a few clusters (see `simulate_concentrated.R`).

## Null: the border does not matter

| Variance | Clusters | K | Controls | Pointwise coverage | Joint coverage | Border test size |
|:--|--:|--:|:--|--:|--:|--:|
| linearization | 20 | 3 | no | 94.6 (1.0) | 93.8 (1.1) | 5.4 (1.0) |
| linearization | 20 | 3 | yes | 94.8 (1.0) | 93.8 (1.1) | 5.8 (1.0) |
| linearization | 20 | 6 | no | 94.0 (1.1) | 90.4 (1.3) | 6.6 (1.1) |
| linearization | 20 | 6 | yes | 94.2 (1.0) | 94.0 (1.1) | 8.2 (1.2) |
| linearization | 50 | 3 | no | 94.0 (1.1) | 93.0 (1.1) | 7.2 (1.2) |
| linearization | 50 | 3 | yes | 95.4 (0.9) | 95.8 (0.9) | 5.0 (1.0) |
| linearization | 50 | 6 | no | 93.8 (1.1) | 93.2 (1.1) | 5.8 (1.0) |
| linearization | 50 | 6 | yes | 95.8 (0.9) | 94.0 (1.1) | 5.6 (1.0) |
| linearization | 200 | 3 | no | 94.6 (1.0) | 94.8 (1.0) | 6.0 (1.1) |
| linearization | 200 | 3 | yes | 95.0 (1.0) | 94.4 (1.0) | 6.0 (1.1) |
| linearization | 200 | 6 | no | 94.2 (1.0) | 95.0 (1.0) | 6.8 (1.1) |
| linearization | 200 | 6 | yes | 94.2 (1.0) | 94.2 (1.0) | 6.8 (1.1) |
| bootstrap | 20 | 3 | no | 94.2 (1.0) | 92.0 (1.2) | 5.8 (1.0) |
| bootstrap | 20 | 3 | yes | 95.0 (1.0) | 93.4 (1.1) | 3.4 (0.8) |
| bootstrap | 20 | 6 | no | 92.8 (1.2) | 93.2 (1.1) | 6.0 (1.1) |
| bootstrap | 20 | 6 | yes | 94.4 (1.0) | 91.8 (1.2) | 7.2 (1.2) |
| bootstrap | 50 | 3 | no | 94.2 (1.0) | 93.0 (1.1) | 6.6 (1.1) |
| bootstrap | 50 | 3 | yes | 93.8 (1.1) | 93.0 (1.1) | 5.0 (1.0) |
| bootstrap | 50 | 6 | no | 95.0 (1.0) | 92.4 (1.2) | 6.4 (1.1) |
| bootstrap | 50 | 6 | yes | 93.8 (1.1) | 93.2 (1.1) | 6.2 (1.1) |
| bootstrap | 200 | 3 | no | 95.6 (0.9) | 96.0 (0.9) | 6.4 (1.1) |
| bootstrap | 200 | 3 | yes | 94.6 (1.0) | 93.8 (1.1) | 5.8 (1.0) |
| bootstrap | 200 | 6 | no | 96.4 (0.8) | 93.6 (1.1) | 8.0 (1.2) |
| bootstrap | 200 | 6 | yes | 94.0 (1.1) | 92.6 (1.2) | 4.8 (1.0) |

## Alternative: group A differs

| Variance | Clusters | K | Controls | Pointwise coverage | Joint coverage | Border test power |
|:--|--:|--:|:--|--:|--:|--:|
| linearization | 20 | 3 | no | 93.4 (1.1) | 92.6 (1.2) | 14.4 (1.6) |
| linearization | 20 | 3 | yes | 93.8 (1.1) | 93.8 (1.1) | 17.0 (1.7) |
| linearization | 20 | 6 | no | 94.0 (1.1) | 92.8 (1.2) | 10.8 (1.4) |
| linearization | 20 | 6 | yes | 94.0 (1.1) | 91.6 (1.2) | 11.8 (1.4) |
| linearization | 50 | 3 | no | 96.6 (0.8) | 96.0 (0.9) | 34.8 (2.1) |
| linearization | 50 | 3 | yes | 96.4 (0.8) | 94.8 (1.0) | 45.8 (2.2) |
| linearization | 50 | 6 | no | 95.2 (1.0) | 94.6 (1.0) | 16.4 (1.7) |
| linearization | 50 | 6 | yes | 94.8 (1.0) | 94.6 (1.0) | 17.6 (1.7) |
| linearization | 200 | 3 | no | 96.0 (0.9) | 94.0 (1.1) | 95.8 (0.9) |
| linearization | 200 | 3 | yes | 96.2 (0.9) | 93.8 (1.1) | 97.4 (0.7) |
| linearization | 200 | 6 | no | 95.4 (0.9) | 95.4 (0.9) | 71.6 (2.0) |
| linearization | 200 | 6 | yes | 95.2 (1.0) | 96.2 (0.9) | 73.6 (2.0) |
| bootstrap | 20 | 3 | no | 94.8 (1.0) | 93.4 (1.1) | 14.8 (1.6) |
| bootstrap | 20 | 3 | yes | 95.6 (0.9) | 93.6 (1.1) | 15.6 (1.6) |
| bootstrap | 20 | 6 | no | 94.6 (1.0) | 94.0 (1.1) | 12.2 (1.5) |
| bootstrap | 20 | 6 | yes | 94.0 (1.1) | 93.4 (1.1) | 10.6 (1.4) |
| bootstrap | 50 | 3 | no | 94.2 (1.0) | 94.0 (1.1) | 36.8 (2.2) |
| bootstrap | 50 | 3 | yes | 94.2 (1.0) | 94.8 (1.0) | 40.6 (2.2) |
| bootstrap | 50 | 6 | no | 95.2 (1.0) | 95.4 (0.9) | 21.6 (1.8) |
| bootstrap | 50 | 6 | yes | 94.6 (1.0) | 94.6 (1.0) | 23.0 (1.9) |
| bootstrap | 200 | 3 | no | 93.6 (1.1) | 96.8 (0.8) | 94.2 (1.0) |
| bootstrap | 200 | 3 | yes | 95.8 (0.9) | 95.0 (1.0) | 94.4 (1.0) |
| bootstrap | 200 | 6 | no | 95.8 (0.9) | 94.8 (1.0) | 69.6 (2.1) |
| bootstrap | 200 | 6 | yes | 95.4 (0.9) | 96.4 (0.8) | 72.2 (2.0) |

## Cells with coverage below 93%

- null, linearization, 20 clusters, K = 6, controls no: pointwise 94.0, joint 90.4
- null, bootstrap, 20 clusters, K = 3, controls no: pointwise 94.2, joint 92.0
- null, bootstrap, 20 clusters, K = 6, controls no: pointwise 92.8, joint 93.2
- null, bootstrap, 20 clusters, K = 6, controls yes: pointwise 94.4, joint 91.8
- null, bootstrap, 50 clusters, K = 6, controls no: pointwise 95.0, joint 92.4
- null, bootstrap, 200 clusters, K = 6, controls yes: pointwise 94.0, joint 92.6
- alternative, linearization, 20 clusters, K = 3, controls no: pointwise 93.4, joint 92.6
- alternative, linearization, 20 clusters, K = 6, controls no: pointwise 94.0, joint 92.8
- alternative, linearization, 20 clusters, K = 6, controls yes: pointwise 94.0, joint 91.6
