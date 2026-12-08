# Second application: who counts as Evangelical? (cumulative CES)

Run 2026-11-21 with boundaryrobust 0.3.2. Two-party presidential vote, 2008 to 2024, year fixed effects, 187,788 voters.
The gap is the Republican share among Evangelicals minus the share among everyone else, in percentage points.

- Official definition (white born-again Protestants): +41.3 (SE 0.3).
- All 128 definitions: +22.2 to +42.5.
- Does the border matter? Largest difference from the official definition: -19.1 (SE 0.3), joint p < 1e-04.
- Smallest change that differs from the official gap by more than noise: add HispProtBA (5% of the official category moved; gap +40.5).

## Named definitions

| Definition | Gap | SE | People (weighted, relative to official) |
|:--|--:|--:|--:|
| White born-again Protestants (official) | +41.3 | 0.3 | 1.00 |
| White born-again, any church | +42.3 | 0.3 | 1.32 |
| Born-again Protestants, any race | +29.6 | 0.4 | 1.30 |
| All born-again | +28.7 | 0.3 | 1.80 |
| White Protestants, born-again or weekly | +38.1 | 0.3 | 1.12 |

## Each group's own gap against people in no group (joint 95% band)

| Group | Gap | SE | Low | High | Voters |
|:--|--:|--:|--:|--:|--:|
| core | +43.6 | 0.3 | +42.7 | +44.6 | 30,704 |
| WhiteCatholicBA | +32.3 | 1.1 | +29.2 | +35.4 |  2,833 |
| WhiteOtherBA | +38.2 | 0.8 | +36.1 | +40.3 |  6,233 |
| BlackProtBA | -27.2 | 0.7 | -29.1 | -25.4 |  5,537 |
| HispProtBA | +21.0 | 2.2 | +15.0 | +27.0 |  1,370 |
| OtherProtBA | +35.4 | 1.4 | +31.6 | +39.2 |  2,156 |
| NonwhiteOtherBA | -7.0 | 1.1 | -10.0 | -4.0 |  4,137 |
| WhiteProtWeekly | +11.4 | 0.9 | +8.8 | +14.0 |  4,918 |

## Breakdown frontier

| Target (x official) | Reached | Moved (% of official) | Change | Gap |
|--:|:--|--:|:--|--:|
| 0.00 | no |  |  |  |
| 0.25 | no |  |  |  |
| 0.50 | no |  |  |  |
| 0.75 | yes | 18 | add BlackProtBA | +29.2 |
| 1.10 | no |  |  |  |
| 1.25 | no |  |  |  |
