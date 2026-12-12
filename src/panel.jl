################################################################################
# panelmipolate(): the Julia version of Stata's xtmipolateu (2.0.0) and of
# panelmipolate() of pypanelmipolate and rpanelmipolate: the missing values of
# every variable are interpolated (and optionally extrapolated) along the time
# dimension within every panel with the methods of Stata's mipolate, observed
# values are never changed, and the result reports how many values were
# missing and filled
################################################################################

"""
    PanelMipolateResult

The result of [`panelmipolate`](@ref): `data` (the completed data),
`summary` (per variable `N`, `missing`, `filled`, `remaining`, `share` and
`rc`), `missing` and `filled` (the panel variables and the numbers of
missing and filled values per panel and variable), `stats` (per variable
and panel `N`, `mean`, `sd`, `min`, `max` of the original and of the
completed series, and the number of filled values) and `info` (the method,
its options, the variables, the panel and time variables, the number of
panels and of rows used).
"""
struct PanelMipolateResult
    data::DataFrame
    summary::DataFrame
    missing::DataFrame
    filled::DataFrame
    stats::DataFrame
    info::Dict{Symbol, Any}
end

function Base.show(io::IO, x::PanelMipolateResult)
    i = x.info
    println(io, "panelmipolate: ", i[:method], " on ", length(i[:vars]),
            " variable(s) in ", i[:N_groups], " panel(s)")
    show(io, x.summary; summary = false, eltypes = false, rowlabel = :row)
end

_istime(v) = nonmissingtype(eltype(v)) <: Union{Dates.TimeType,
                                                  Dates.Period}

function _stats(a)
    a = filter(!isnan, a)
    isempty(a) && return (0, NaN, NaN, NaN, NaN)
    (length(a), mean(a), length(a) > 1 ? std(a) : NaN, minimum(a),
     maximum(a))
end

_miss(v) = isnan(v) ? missing : v

"""
    panelmipolate(data, vars, dimensions; method = "linear", epolate = false,
                  power = nothing, ties = nothing, generate = nothing,
                  flag = nothing, rows = nothing, on_error = "stop")

Interpolate and extrapolate missing values in time series and
multidimensional panels like Stata's `xtmipolateu`: the missing values of
the variables `vars` are filled along the last of `dimensions` (the time
variable; numbers or dates) within every combination of the preceding
dimensions (the panels), with the methods of Nicholas J. Cox's `mipolate`.
Observed values are never changed. With one dimension, the data form a
single series.

Within every panel, the values are ordered by time; where several rows share
one time, their nonmissing values are averaged. A missing value is filled by

- `"linear"` (default): the line through the nearest observed values before
  and after (none beyond the first and last observation);
- `"cubic"`: the cubic through the two observed values before and the two
  after;
- `"spline"`: the natural cubic spline through all observed values, within
  their range and only if a panel has more than one missing time;
- `"pchip"`: the shape-preserving piecewise cubic Hermite interpolation,
  extrapolated by its end polynomials (at least three observed times);
- `"idw"`: the mean of all observed values weighted by their distance to the
  power `-power` (default 2);
- `"forward"`, `"backward"`: the last observed value before (after);
- `"nearest"`: the nearest observed value; `ties` (`"after"`, `"before"`,
  `"min"`, `"max"`) decides between two equally near values (default their
  mean);
- `"groupwise"`: the only nonmissing value of the panel.

With `epolate = true`, linear, cubic and spline results are extrapolated
linearly from the first and the last two completed values.

`generate` and `flag` are prefixes: the completed series are stored in new
variables (the original variables are kept), and new 0/1 variables mark the
filled values (`missing` in the rows that are not used). `rows` (a `Bool` vector or a function of the data returning
one) selects the rows to use; the other rows are neither used nor changed.
`on_error` is `"stop"` (throw a [`PanelMipolateError`](@ref)), `"warn"` or
`"skip"` when a variable cannot be completed; `summary.rc` records the
error code.

The panels are ordered by the sorted values of the panel variables (as
Stata's `egen group()`); rows with a missing panel value form panels of their
own. Returns a [`PanelMipolateResult`](@ref).

# Examples
```julia
using PanelMipolate, DataFrames, Dates, DelimitedFiles
M, h = readdlm("xtline1.csv", ','; header = true)
d = DataFrame(person = String.(M[:, 1]), day = Date.(M[:, 2]),
              calories = [v == "" ? missing : Float64(v) for v in M[:, 3]])
r = panelmipolate(d, "calories", ["person", "day"])
r.filled
r = panelmipolate(d, "calories", ["person", "day"]; method = "spline",
                  epolate = true, generate = "c_", flag = "f_")
```
"""
function panelmipolate(data::AbstractDataFrame, vars, dimensions;
                       method = "linear", epolate::Bool = false,
                       power = nothing, ties = nothing, generate = nothing,
                       flag = nothing, rows = nothing,
                       on_error::AbstractString = "stop")
    vars = vars isa Union{AbstractString, Symbol} ? [string(vars)] :
           string.(collect(vars))
    dims = dimensions isa Union{AbstractString, Symbol} ?
           [string(dimensions)] : string.(collect(dimensions))
    (isempty(vars) || isempty(dims)) &&
        throw(PanelMipolateError("vars and dimensions are required";
                                 code = 198))
    for v in vcat(vars, dims)
        v in names(data) ||
            throw(PanelMipolateError("variable $v not found"; code = 111))
    end
    t, ids = dims[end], dims[1:end-1]
    (!isempty(intersect(vars, dims)) || !allunique(dims)) &&
        throw(PanelMipolateError("a variable may not be a dimension, and " *
                                 "the dimensions must differ"; code = 198))
    on_error in ("stop", "warn", "skip") ||
        throw(PanelMipolateError("on_error must be \"stop\", \"warn\" or " *
                                 "\"skip\""; code = 198))
    method = _check(method, epolate, power, ties)
    for v in vcat(vars, [t])
        T = nonmissingtype(eltype(data[!, v]))
        T === Union{} ||                         # only missing values
        (T <: Real && !(T <: Bool)) || (v == t && _istime(data[!, v])) ||
            throw(PanelMipolateError("$v must be numeric"; code = 109))
    end
    for pre in (generate, flag)
        pre === nothing && continue
        for v in vars
            string(pre, v) in names(data) &&
                throw(PanelMipolateError("variable $(pre)$v already " *
                                         "defined"; code = 110))
        end
    end
    n   = nrow(data)
    sel = rows === nothing ? trues(n) : rows isa Function ? rows(data) : rows
    (sel isa AbstractVector && length(sel) == n &&
     all(v -> ismissing(v) || v isa Bool, sel)) ||
        throw(PanelMipolateError("'rows' must be nothing, a Bool vector " *
                                 "with one value per row or a function " *
                                 "returning one"; code = 198))
    x   = Float64[_num(v) for v in data[!, t]]
    use = [coalesce(s, false) for s in sel] .& .!isnan.(x)
    any(use) || throw(PanelMipolateError("no observations"; code = 2000))
    keys = isempty(ids) ? fill((), n) :
           [Tuple(data[r, c] for c in ids) for r in 1:n]
    ukeys = sort(unique(keys))
    g     = [searchsortedfirst(ukeys, k) for k in keys]
    panels = sort(unique(g[use]))
    index  = isempty(ids) ? DataFrame(panel = [1]) :
             DataFrame([c => [ukeys[p][j] for p in panels]
                        for (j, c) in enumerate(ids)])
    label = method * (epolate && method in ("linear", "cubic", "spline") ?
                      " epolate" : "")
    out   = copy(data)
    summ  = DataFrame(variable = vars, N = 0, missing = 0, filled = 0,
                      remaining = 0, share = Union{Missing, Float64}[missing
                                                                     for _ in vars],
                      rc = 0)
    nmis, nfil = copy(index), copy(index)
    stats = DataFrame()
    for (k, v) in enumerate(vars)
        y  = Float64[_num(w) for w in data[!, v]]
        rc = 0
        z  = try
            Float64[coalesce(w, NaN) for w in
                    mipolate(ifelse.(use, y, NaN), ifelse.(use, x, NaN);
                             by = g, method = method, epolate = epolate,
                             power = power, ties = ties)]
        catch e
            e isa PanelMipolateError || rethrow()
            on_error == "stop" &&
                throw(PanelMipolateError("$v: $(e.message)"; code = e.code))
            on_error == "warn" &&
                @warn "$v: mipolate failed ($(e.message))"
            rc = e.code isa Int ? e.code : 498
            fill(NaN, n)
        end
        m0 = use .& isnan.(y)
        f0 = m0 .& .!isnan.(z)
        cv = ifelse.(f0, z, y)
        out[!, generate === nothing ? v : string(generate, v)] = _miss.(cv)
        flag === nothing ||                   # missing outside the rows
            (out[!, string(flag, v)] = Union{Missing, Int8}[u ? Int8(f) : missing
                                                            for (u, f) in
                                                            zip(use, f0)])
        n0, n1 = count(m0), count(f0)
        summ[k, 2:end] = (count(use), n0, n1, n0 - n1,
                          n0 > 0 ? n1 / n0 : missing, rc)
        nmis[!, v] = [count(m0 .& (g .== p)) for p in panels]
        nfil[!, v] = [count(f0 .& (g .== p)) for p in panels]
        for (j, p) in enumerate(panels)
            s = use .& (g .== p)
            a, b = _stats(y[s]), _stats(cv[s])
            row = merge((variable = v,), NamedTuple(index[j, :]),
                        (N = a[1], mean = _miss(a[2]), sd = _miss(a[3]),
                         min = _miss(a[4]), max = _miss(a[5]),
                         N_hat = b[1], mean_hat = _miss(b[2]),
                         sd_hat = _miss(b[3]), min_hat = _miss(b[4]),
                         max_hat = _miss(b[5]), filled = count(f0[s])))
            push!(stats, row; promote = true)
        end
    end
    info = Dict{Symbol, Any}(:method => label, :epolate => epolate,
                             :power => power, :ties => ties, :vars => vars,
                             :panelvars => ids, :timevar => t,
                             :N_groups => length(panels),
                             :rows => count(use))
    PanelMipolateResult(out, summ, nmis, nfil, stats, info)
end
