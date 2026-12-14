# Examples

## 1. Complete several panels and inspect the flags

```@example panels
using PanelMipolate, DataFrames, Dates
d = DataFrame(id = repeat(["A", "B"]; inner = 3),
              t = repeat(1:3, 2), y = [10, missing, 30, 2, missing, 8])
r = panelmipolate(d, "y", ["id", "t"]; generate = "c_", flag = "f_")
@assert r.data.c_y == [10, 20, 30, 2, 5, 8]
@assert ismissing(d.y[2]) && sum(r.data.f_y) == 2
r.data
```

The original series remains in `y`. The indicators distinguish filled
rows from observations even when an estimate equals an observed value.

```@example panels
@assert r.filled.y == [1, 1]
r.stats
```

## 2. Restrict the input

Rows outside the restriction neither supply values nor receive estimates.
The flag is `missing` there.

```@example panels
a = panelmipolate(d, "y", ["id", "t"]; rows = x -> x.id .== "A",
                  flag = "f_")
@assert a.data.y[2] == 20 && ismissing(a.data.f_y[5])
a.summary
```

## 3. Resolve a clock-time tie

```@example panels
t = DateTime(2020, 3, 29, 0, 30) .+ Hour.([0, 3, 6])
y = [10, missing, 30]
z = [mipolate(y, t; method = "nearest", ties = tie)[2]
     for tie in (nothing, "before", "after", "min", "max")]
@assert z == [20, 10, 30, 10, 30]
z
```

`DateTime` has no time zone. These are local clock readings. For elapsed
time, convert the instants to UTC before creating the `DateTime` values.

## 4. Distinguish repeated times from gaps

```@example panels
b = DataFrame(t = [1, 1, 2, 3], y = [1, 3, missing, 8])
v = mipolate(b.y, b.t)
p = panelmipolate(b, "y", "t")
@assert v == [2, 2, 5, 8] && p.data.y == [1, 3, 5, 8]
DataFrame(vector = v, panel = p.data.y)
```

## 5. Continue after a groupwise conflict

```@example panels
d.code = [7, missing, 7, 9, missing, 9]
g = panelmipolate(d, ["y", "code"], ["id", "t"];
                  method = "groupwise", on_error = "skip")
@assert g.summary.rc == [498, 0]
@assert g.data.code[2] == 7
g.summary
```

`y` varies within each panel, so only `code` can be completed.

For larger panels, see the [worked examples with panel data](worked.md).
