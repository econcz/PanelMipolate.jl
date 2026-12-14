# Worked examples with panel data

Install `DataFrames` and `DelimitedFiles` with `Pkg.add(["DataFrames", "DelimitedFiles"])` for these examples.

Examples 1, 3, 8, 9 and 11 use Stata's `xtline1` data (calories consumed by three persons on the 365 days of 2002) with every fifth and every fourteenth value removed, as in the help file of Stata's `xtmipolateu`; the file is [test/data/xtline1.csv](https://github.com/econcz/PanelMipolate.jl/blob/main/test/data/xtline1.csv). Each example is self-contained after the lines

```julia
using PanelMipolate, DataFrames, Dates, DelimitedFiles

file = joinpath(pkgdir(PanelMipolate), "test", "data", "xtline1.csv")
M, h = readdlm(file, ','; header = true)
d = DataFrame(person = String.(M[:, 1]), day = Date.(M[:, 2]),
              calories = [v == "" ? missing : Float64(v) for v in M[:, 3]])
```

and the output shown was produced by running it with PanelMipolate.jl 2.0.2.

## 1. A Panel with Gaps

```julia
r = panelmipolate(d, "calories", ["person", "day"])
r.filled
```

```
panelmipolate: linear on 1 variable(s) in 3 panel(s)
 row │ variable  N     missing  filled  remaining  share     rc
─────┼──────────────────────────────────────────────────────────
   1 │ calories  1095      282     278          4  0.985816   0

3×2 DataFrame
 Row │ person  calories
     │ String  Int64
─────┼──────────────────
   1 │ Arnold        93
   2 │ Sam           93
   3 │ Tess          92
```

Four values remain missing: they lie after the last observed day of a person, where linear interpolation has no neighbor.

## 2. The Methods on One Series

```julia
x = 1:7
y = [1, 4, missing, 2, 7, missing, missing]
for m in ["linear", "cubic", "spline", "pchip", "idw", "forward", "backward",
          "nearest"]
    println(rpad(m, 16), round.(mipolate(y, x; method = m), digits = 3))
end
println(rpad("spline, epolate", 16),
        mipolate(y, x; method = "spline", epolate = true))
```

```
linear          Union{Missing, Float64}[1.0, 4.0, 3.0, 2.0, 7.0, missing, missing]
cubic           Union{Missing, Float64}[1.0, 4.0, 2.667, 2.0, 7.0, missing, missing]
spline          Union{Missing, Float64}[1.0, 4.0, 2.625, 2.0, 7.0, missing, missing]
pchip           [1.0, 4.0, 3.0, 2.0, 7.0, 10.0, -7.0]
idw             [1.0, 4.0, 3.2, 2.0, 7.0, 5.76, 5.036]
forward         [1.0, 4.0, 4.0, 2.0, 7.0, 7.0, 7.0]
backward        Union{Missing, Float64}[1.0, 4.0, 2.0, 2.0, 7.0, missing, missing]
nearest         [1.0, 4.0, 3.0, 2.0, 7.0, 7.0, 7.0]
spline, epolate Union{Missing, Float64}[1.0, 4.0, 2.625, 2.0, 7.0, 12.0, 17.0]
```

At time 3, the nearest values 4 and 2 are equally near, so `nearest` takes their mean. The pchip extrapolation shows why values beyond the ends should be checked: the end polynomial turns down after time 6.

## 3. Spline with Extrapolation, New Variables and Flags

```julia
r = panelmipolate(d, "calories", ["person", "day"]; method = "spline",
                  epolate = true, generate = "c_", flag = "f_")
r.summary
first(r.data, 6)
combine(groupby(r.data, :f_calories), nrow => :n)
```

```
1×7 DataFrame
 Row │ variable  N      missing  filled  remaining  share     rc
     │ String    Int64  Int64    Int64   Int64      Float64?  Int64
─────┼──────────────────────────────────────────────────────────────
   1 │ calories   1095      282     282          0       1.0      0
6×5 DataFrame
 Row │ person  day         calories   c_calories  f_calories
     │ String  Date        Float64?   Float64     Int8?
─────┼───────────────────────────────────────────────────────
   1 │ Tess    2002-01-01     3700.0     3700.0            0
   2 │ Tess    2002-01-02     3700.0     3700.0            0
   3 │ Tess    2002-01-03     3718.0     3718.0            0
   4 │ Tess    2002-01-04     3702.4     3702.4            0
   5 │ Tess    2002-01-05  missing       3676.81           1
   6 │ Tess    2002-01-06     3655.8     3655.8            0
2×2 DataFrame
 Row │ f_calories  n
     │ Int8?       Int64
─────┼───────────────────
   1 │          0    813
   2 │          1    282
```

The original variable is kept; `c_calories` holds the completed series and `f_calories` marks the 282 filled values.

## 4. Nearest Values and Ties

```julia
x = 1:6
y = [10, missing, 20, missing, missing, 40]
println("nearest ", mipolate(y, x; method = "nearest"))
for s in ["after", "before", "min", "max"]
    println(s, " ", mipolate(y, x; method = "nearest", ties = s))
end
```

```
nearest Union{Missing, Float64}[10.0, 15.0, 20.0, 20.0, 40.0, 40.0]
after Union{Missing, Float64}[10.0, 20.0, 20.0, 20.0, 40.0, 40.0]
before Union{Missing, Float64}[10.0, 10.0, 20.0, 20.0, 40.0, 40.0]
min Union{Missing, Float64}[10.0, 10.0, 20.0, 20.0, 40.0, 40.0]
max Union{Missing, Float64}[10.0, 20.0, 20.0, 20.0, 40.0, 40.0]
```

Only time 2 is a tie (10 and 20 are both one step away); times 4 and 5 have a unique nearest value.

## 5. Inverse Distance Weights

```julia
x = 1:5
y = [10, missing, 20, missing, 40]
for p in 1:3
    println(p, " ", round.(mipolate(y, x; method = "idw", power = p),
                           digits = 3))
end
```

```
1 [10.0, 18.571, 20.0, 27.143, 40.0]
2 [10.0, 16.316, 20.0, 28.947, 40.0]
3 [10.0, 15.455, 20.0, 29.636, 40.0]
```

All observed values contribute; a higher `power` gives the nearest values more weight.

## 6. Carrying Values Forward and Backward

```julia
s = DataFrame(firm = repeat(["A", "B"], inner = 5),
              year = repeat(2001:2005, 2),
              staff = [missing, 12, missing, missing, 15,
                       30, missing, missing, 28, missing])
s.forward  = panelmipolate(s, "staff", ["firm", "year"];
                           method = "forward").data.staff
s.backward = panelmipolate(s, "staff", ["firm", "year"];
                           method = "backward").data.staff
s
```

```
10×5 DataFrame
 Row │ firm    year   staff    forward    backward
     │ String  Int64  Int64?   Float64?   Float64?
─────┼──────────────────────────────────────────────
   1 │ A        2001  missing  missing         12.0
   2 │ A        2002       12       12.0       12.0
   3 │ A        2003  missing       12.0       15.0
   4 │ A        2004  missing       12.0       15.0
   5 │ A        2005       15       15.0       15.0
   6 │ B        2001       30       30.0       30.0
   7 │ B        2002  missing       30.0       28.0
   8 │ B        2003  missing       30.0       28.0
   9 │ B        2004       28       28.0       28.0
  10 │ B        2005  missing       28.0  missing
```

Values are never carried from one firm to the other.

## 7. Constants of a Panel and Failing Variables

`groupwise` fills a panel with its only nonmissing value. With `on_error = "warn"`, a variable that cannot be completed is reported and left as it is:

```julia
g = DataFrame(country = repeat(["CZ", "SK"], inner = 4),
              year = repeat(2020:2023, 2),
              region = [1, missing, 1, missing, missing, 2, missing, 2],
              eu = [1, 1, missing, 1, missing, 1, 1, 0])
r = panelmipolate(g, ["region", "eu"], ["country", "year"];
                  method = "groupwise", on_error = "warn")
r.data
r.summary
```

```
┌ Warning: eu: mipolate failed (different nonmissing values of y within groups)
8×4 DataFrame
 Row │ country  year   region   eu
     │ String   Int64  Float64  Float64?
─────┼────────────────────────────────────
   1 │ CZ        2020      1.0        1.0
   2 │ CZ        2021      1.0        1.0
   3 │ CZ        2022      1.0  missing
   4 │ CZ        2023      1.0        1.0
   5 │ SK        2020      2.0  missing
   6 │ SK        2021      2.0        1.0
   7 │ SK        2022      2.0        1.0
   8 │ SK        2023      2.0        0.0
2×7 DataFrame
 Row │ variable  N      missing  filled  remaining  share     rc
     │ String    Int64  Int64    Int64   Int64      Float64?  Int64
─────┼──────────────────────────────────────────────────────────────
   1 │ region        8        4       4          0       1.0      0
   2 │ eu            8        2       0          2       0.0    498
```

With the default `on_error = "stop"`, the same call throws `PanelMipolateError("eu: different nonmissing values of y within groups", 498)`; its field `code` holds 498.

## 8. Statistics of the Original and the Completed Series

```julia
r = panelmipolate(d, "calories", ["person", "day"]; method = "nearest")
st = r.stats
for c in names(st)
    eltype(st[!, c]) <: Union{Missing, Float64} &&
        (st[!, c] = round.(st[!, c], digits = 1))
end
show(stdout, MIME"text/plain"(), st; allcols = true)
```

```
3×13 DataFrame
 Row │ variable  person  N      mean     sd       min      max      N_hat  mean_hat  sd_hat   min_hat  max_hat  filled
     │ String    String  Int64  Float64  Float64  Float64  Float64  Int64  Float64   Float64  Float64  Float64  Int64
─────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────────
   1 │ calories  Arnold    271   4097.8    156.6   3943.2   5069.8    365    4099.3    155.6   3943.2   5069.8      94
   2 │ calories  Sam       271   3823.3     76.0   3746.4   4407.6    365    3823.5     74.4   3746.4   4407.6      94
   3 │ calories  Tess      271   3655.9     20.2   3617.6   3728.8    365    3655.9     19.9   3617.6   3728.8      94
```

`r.stats` is the table that Stata's `export()` option writes; save it, for example, with CSV.jl: `CSV.write("stats.csv", r.stats)`.

## 9. A Subset of Rows

```julia
r = panelmipolate(d, "calories", ["person", "day"];
                  rows = x -> x.day .<= Date(2002, 6, 30))
r.summary
r.data[179:184, :]
```

```
1×7 DataFrame
 Row │ variable  N      missing  filled  remaining  share     rc
     │ String    Int64  Int64    Int64   Int64      Float64?  Int64
─────┼──────────────────────────────────────────────────────────────
   1 │ calories    543      139     137          2  0.985612      0
6×3 DataFrame
 Row │ person  day         calories
     │ String  Date        Float64?
─────┼───────────────────────────────
   1 │ Tess    2002-06-28     3660.8
   2 │ Tess    2002-06-29     3650.2
   3 │ Tess    2002-06-30     3639.6
   4 │ Tess    2002-07-01  missing
   5 │ Tess    2002-07-02     3635.4
   6 │ Tess    2002-07-03     3622.2
```

Only the first half of the year is used and completed; July 1 stays missing. `rows` is a function of the data returning a `Bool` vector, or the vector itself.

## 10. Repeated Times

```julia
dd = DataFrame(t = [1, 2, 2, 3, 4], y = [1, 3, 5, missing, 10])
panelmipolate(dd, "y", "t").data
```

```
5×2 DataFrame
 Row │ t      y
     │ Int64  Float64
─────┼────────────────
   1 │     1      1.0
   2 │     2      3.0
   3 │     2      5.0
   4 │     3      7.0
   5 │     4     10.0
```

The two rows at time 2 count as one value, their mean 4, so time 3 lies halfway between 4 and 10. Observed values are kept as they are.

## 11. Several Panel Dimensions

```julia
d.half = Int.(d.day .> Date(2002, 6, 30))
r = panelmipolate(d, "calories", ["person", "half", "day"]; method = "pchip")
r.missing
r.info[:N_groups]
```

```
6×3 DataFrame
 Row │ person  half   calories
     │ String  Int64  Int64
─────┼─────────────────────────
   1 │ Arnold      0        46
   2 │ Arnold      1        48
   3 │ Sam         0        47
   4 │ Sam         1        47
   5 │ Tess        0        46
   6 │ Tess        1        48
6
```

## 12. Vectors and Groups: `mipolate()`

```julia
mipolate([1, missing, 3, 10, missing, 30], [1, 2, 3, 1, 2, 3];
         by = [1, 1, 1, 2, 2, 2])
# Union{Missing, Float64}[1.0, 2.0, 3.0, 10.0, 20.0, 30.0]
```

`by` is one vector of group identifiers or a vector of several vectors.

## 13. The Examples of Stata's `xtmipolateu`

| Stata | PanelMipolate.jl |
|---|---|
| `xtset person day` and `xtmipolateu calories` | `panelmipolate(d, "calories", ["person", "day"])` (Example 1) |
| `xtmipolateu calories, i(person) t(day) spline epolate gen(c_) flag(f_)` | `panelmipolate(d, "calories", ["person", "day"]; method = "spline", epolate = true, generate = "c_", flag = "f_")` (Example 3) |
| `matrix list r(filled)` | `r.filled` |
| `xtmipolateu calories, i(person) t(day) nearest export(delimited using stats.csv, replace)` | `r = panelmipolate(d, "calories", ["person", "day"]; method = "nearest")` and `r.stats` (Example 8) |
| `xtmipolateu calories, i(person half) t(day) pchip` | `panelmipolate(d, "calories", ["person", "half", "day"]; method = "pchip")` (Example 11) |
| `xtmipolateu calories if day <= td(30jun2002), i(person) t(day)` | `rows = x -> x.day .<= Date(2002, 6, 30)` (Example 9) |
| `mipolate calories day, by(person) gen(c) idw2(3)` | `mipolate(d.calories, Dates.value.(d.day); by = d.person, method = "idw", power = 3)` |
