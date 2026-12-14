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

## Cross-language options

| | Julia | Python | R | Stata |
|---|---|---|---|---|
| Package | PanelMipolate.jl | pypanelmipolate | rpanelmipolate | xtmipolateu (+ mipolate) |
| Main function | `panelmipolate()` | `panelmipolate()` | `panelmipolate()` | `xtmipolateu` |
| One series | `mipolate()` | `mipolate()` | `mipolate()` | `mipolate` |
| Panels and time | `dimensions` | `dimensions` | `dimensions` | `i()`, `t()` or `xtset` |
| New variables, flags | `generate`, `flag` | `generate`, `flag` | `generate`, `flag` | `generate()`, `flag()` |
| Subset | `rows` | `rows` | `rows` | `if`, `in` |
| Errors | `on_error` | `on_error` | `on_error` | `onerror()` |
| Counts | `summary`, `missing`, `filled` | `summary`, `missing`, `filled` | `summary`, `missing`, `filled` | `r(summary)`, `r(missing)`, `r(filled)` |
| Statistics | `stats` | `stats` | `stats` | `export()`, `put()` |

The tests compare values, fill indicators, counts, panel order, and descriptive statistics with Stata/MP 19. For numeric results, the cross-language comparison uses an absolute tolerance of `1e-9 × (1 + |Stata value|)`. A nearest-neighbor decision must agree exactly.

- `panelmipolate()` returns a copy. Stata changes the data in memory unless `generate()` is specified. The ports return tables rather than creating Stata report documents.
- At repeated times, `mipolate()` returns the mean of the observed values at that time. `panelmipolate()` uses the same mean for interpolation but keeps each observed value.
- A panel with no observations stays empty under `nearest` in the reference tests. The Stata wrapper `xtmipolateu` handles complete and single-gap `pchip` panels and single-time `idw` panels. Calling the underlying `mipolate` 1.2.0 directly can fail on these inputs.
- With `cubic epolate`, the ports can compute results where Stata's `mipolate` 1.2.0 returns `r(110)`. Inspect the return code before comparing estimates.
- On one-second grids far from the clock origin, spline extrapolation can lose significant digits. Five tested endpoints differed from Stata by up to about `1.53e-5`. Use offsets from a nearby origin, for example `seconds = Dates.value.(d.t .- minimum(skipmissing(d.t))) ./ 1000` for a `DateTime` column, then use `seconds` as the time variable. This preserves spacing and reduces cancellation.
