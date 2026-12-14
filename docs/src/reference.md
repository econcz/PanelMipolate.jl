# User Reference

## Data and options

`panelmipolate(data, vars, dimensions; ...)` accepts a data frame, the
numeric columns to complete, and the dimensions. With just a time
variable, the data form one series. For example, `["region", "id", "t"]`
groups by region and ID. Missing IDs form groups and sort last.

`mipolate(y, x; by = nothing, ...)` accepts equally long vectors. Use
`by` for one grouping vector or a vector of grouping vectors. A missing
position produces a missing result.

Both functions accept `method`, `epolate`, `power`, and `ties`. The
default is linear interpolation without extrapolation. For `nearest`,
omit `ties` to take the mean, choose `"before"` or `"after"` by time,
or `"min"` or `"max"` by value.

The panel function also accepts `generate` and `flag` (column name
prefixes), `rows` (a Boolean vector or a function returning one), and
`on_error` (`"stop"`, `"warn"`, or `"skip"`).

## Reading the result

| Field | Contents |
|:--|:--|
| `data` | A copy in input order. Without `generate`, estimates replace gaps in that copy. |
| `summary` | Rows used, missing, filled, remaining, share filled, and return code per variable. |
| `missing`, `filled` | Counts by panel and variable. |
| `stats` | Count, mean, standard deviation, minimum, and maximum before and after completion, plus fills. |
| `info` | Method, options, variable names, dimensions, and sample information. |

The denominator of `share` is the number of initial gaps. A missing share
with no gaps is expected. Check `rc` before interpreting counts.

## Panels: `panelmipolate()`

```julia
panelmipolate(data, vars, dimensions; method = "linear", epolate = false,
              power = nothing, ties = nothing, generate = nothing,
              flag = nothing, rows = nothing, on_error = "stop")
```

- `data`: an `AbstractDataFrame`; it is not changed, a completed copy is returned.
- `vars`: the numeric variables to complete (a name or a vector of names, as strings or symbols).
- `dimensions`: the panel variables followed by the time variable (numbers, `Date` or `DateTime`; dates in days, date-times in milliseconds). One name: a single series.
- `method`: `"linear"` (default), `"cubic"`, `"spline"`, `"pchip"`, `"idw"`, `"forward"`, `"backward"`, `"nearest"` or `"groupwise"` (case-insensitive).
- `epolate`: extrapolate linear, cubic and spline results linearly (ignored by the other methods, as in Stata).
- `power`: the power of `"idw"` (default 2; Stata's `idw2(#)`); must be nonnegative.
- `ties`: `"after"`, `"before"`, `"min"` or `"max"`; only with `"nearest"`.
- `generate`: a prefix; the completed series are stored in new variables and the original variables are kept.
- `flag`: a prefix; new 0/1 variables (`Int8`) mark the filled values (`missing` in the rows that are not used, as in Stata).
- `rows`: the rows to use, a `Bool` vector (`missing` counts as `false`) or a function of the data returning one, e.g. `x -> x.year .>= 2000`; the other rows are neither used nor changed.
- `on_error`: `"stop"` (default) throws an error when a variable cannot be completed, `"warn"` warns and continues, `"skip"` continues silently; the summary records the error code in `rc`.

## Results of `panelmipolate()`

A `PanelMipolateResult` (shown as a short summary) with the fields

- `data`: the completed `DataFrame` (variables completed in place, or the new `generate` and `flag` variables added). Integer variables that receive filled values become `Float64`.
- `summary`: per variable `N` (rows used), `missing`, `filled`, `remaining`, `share` (filled / missing; `missing` if nothing was missing) and `rc` (Stata's `r(summary)`).
- `missing`, `filled`: the panel variables and the number of missing and filled values per panel and variable (Stata's `r(missing)` and `r(filled)`).
- `stats`: per variable and panel `N`, `mean`, `sd`, `min`, `max` of the original series, `N_hat`, `mean_hat`, `sd_hat`, `min_hat`, `max_hat` of the completed series and `filled`.
- `info`: a `Dict` with `:method` (with `epolate`, e.g. `"spline epolate"`), `:epolate`, `:power`, `:ties`, `:vars`, `:panelvars`, `:timevar`, `:N_groups` and `:rows` (the number of rows used).

## One Series: `mipolate()`

```julia
mipolate(y, x; by = nothing, method = "linear", epolate = false,
         power = nothing, ties = nothing)
```

- `y`: the values (`missing` or `NaN` for missing).
- `x`: the times or positions; rows with a missing `x` are not used and get `missing`.
- `by`: a vector of group identifiers or a vector of several vectors; every group is completed on its own.
- `method`, `epolate`, `power`, `ties`: as in `panelmipolate()`.

Returns a vector: the value of every row's time (the mean of `y` over rows with the same `x` and group), the interpolated value where it was missing, and `missing` where `x` is missing or nothing could be computed. The docstrings are available with `?panelmipolate` and `?mipolate`.
