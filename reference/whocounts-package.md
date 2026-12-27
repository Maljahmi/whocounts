# whocounts: Test Whether a Finding Depends on Who Counts in a Group

When a population category has a contested border (which origins count
as Middle Eastern or North African, as Hispanic, or as Asian), a gap
measured between that category and a reference group depends on where
the border is drawn. Given K contested groups, the package estimates the
gap under all 2^K in-or-out definitions as a weighted least-squares
coefficient or, for a binary outcome, as a difference in probability or
log odds ratio from a logit model, with optional controls and fixed
effects, and with design-based standard errors for stratified, clustered
samples (the linearization estimator of the 'survey' package) or for
replicate weights. The rows are read once, so hundreds of definitions
take seconds to minutes. It reports the range of estimates, a
simultaneous confidence band over all definitions, the smallest change
to the border that moves the gap by more than sampling noise, how much
each group moves the gap, and how the category's size and makeup change.

## See also

Useful links:

- <https://github.com/Maljahmi/whocounts>

- Report bugs at <https://github.com/Maljahmi/whocounts/issues>

## Author

**Maintainer**: Mohamed Aljahmi <maljahmi00@gmail.com>

Authors:

- Mohamed Aljahmi <maljahmi00@gmail.com>
