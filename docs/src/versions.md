# Differences and Changes

## Correspondence with Stata, Python, and R

Version 2.0.2 corresponds to `xtmipolateu`, `pypanelmipolate`, and
`rpanelmipolate` 2.0.2. Julia returns a completed copy. Stata changes
the data in memory unless `generate()` is specified and can also create
report documents. Julia returns the statistics as a data frame.

Compare coded identifiers by code. Stata has one missing string, `""`;
Julia distinguishes `""` (first) from `missing` (last). `Date` uses
days and `DateTime` uses milliseconds since January 1, 1960.

Stata's `mipolate` 1.2.0 can return `r(110)` for `cubic epolate` where
the ports compute estimates. The `xtmipolateu` wrapper handles the
complete and single-gap PCHIP cases and the single-time IDW case.

## Changes

- **2.0.2:** The manual includes executable examples. The tests compare
  every panel, including the empty one, for each nearest-neighbor rule.
- **2.0.1:** Whole milliseconds preserve exact clock-time ties.
- **2.0.0:** Initial implementation of the panel and vector functions.
