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
