# boundaryrobust on the ACS study (control set 1, log points)

Run 2026-11-22 with boundaryrobust 0.3.2.

## Each group's own gap against the fixed reference (joint 95% band)

| Group | Gap | SE | Low | High | Rows | In official |
|:--|--:|--:|--:|--:|--:|:--|
| core | -4.50 | 0.48 | -5.83 | -3.17 | 56,723 | yes |
| ArabOther | -16.34 | 0.78 | -18.49 | -14.19 | 21,987 | no |
| Generic | -11.14 | 0.86 | -13.50 | -8.77 | 11,901 | no |
| Stateless | +0.76 | 1.77 | -4.10 | +5.62 |  2,079 | no |
| Iranian | -1.21 | 0.71 | -3.15 | +0.73 | 26,810 | yes |
| TurkCyp | -3.91 | 0.94 | -6.51 | -1.32 | 12,605 | no |
| Israeli | +10.05 | 1.20 | +6.75 | +13.35 |  5,746 | yes |
| IsrPalBirth | +7.23 | 1.14 | +4.10 | +10.36 |  8,024 | no |
| Caucasus | -2.81 | 0.64 | -4.57 | -1.05 | 21,769 | no |
| HornSahel | -37.48 | 1.38 | -41.27 | -33.69 |  4,720 | no |

## Breakdown frontier

| Target (x official) | Reached | Moved (% of official) | Decisions | Change | Gap | Difference (SE) |
|--:|:--|--:|--:|:--|--:|--:|
| 0.00 | no |  |  |  |  |  |
| 0.25 | no |  |  |  |  |  |
| 0.50 | no |  |  |  |  |  |
| 0.75 | yes | 5.3 | 1 | add IsrPalBirth | -1.00 | +0.49 (0.07) |
| 1.25 | yes | 6.5 | 1 | drop Israeli | -2.46 | -0.97 (0.08) |
| 1.50 | yes | 6.5 | 1 | drop Israeli | -2.46 | -0.97 (0.08) |
| 2.00 | yes | 8.9 | 1 | add HornSahel | -4.01 | -2.52 (0.11) |
| 3.00 | yes | 15.4 | 2 | add HornSahel; drop Israeli | -5.09 | -3.59 (0.14) |
| 4.00 | yes | 35.7 | 2 | add ArabOther, HornSahel | -6.36 | -4.87 (0.18) |
| 5.00 | yes | 58.9 | 4 | add Generic, HornSahel; drop Iranian, Israeli | -7.71 | -6.22 (0.28) |
| 6.00 | yes | 72.0 | 4 | add ArabOther, HornSahel; drop Iranian, Israeli | -9.50 | -8.01 (0.29) |

## Reference: shrinking (paper) versus fixed

| Reference | Official | Lowest | Highest |
|:--|--:|--:|--:|
| shrinks (paper) | -1.49 | -9.50 | -0.87 |
| fixed | -2.26 | -9.90 | -1.47 |

Largest change in any definition's gap from fixing the reference: 1.03 log points.
