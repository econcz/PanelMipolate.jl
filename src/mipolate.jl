################################################################################
# The interpolation methods of Nicholas J. Cox's Stata command mipolate
# (1.2.0), which is the core of Stata's xtmipolateu: a missing value of y is
# computed from the nonmissing values of y in the same group, ordered by x.
# Rows with the same x share one value of y, the mean of its nonmissing
# values. See the manual for differences from the Stata command and for
# numerical limitations when extrapolating on absolute clock scales.
################################################################################

const METHODS = ("linear", "cubic", "spline", "pchip", "idw", "forward",
                 "backward", "nearest", "groupwise")
const TIES    = ("after", "before", "min", "max")

function _check(method, epolate, power, ties)
    m = lowercase(string(method))
    m in METHODS ||
        throw(PanelMipolateError("method must be one of " *
                                 join(METHODS, ", "); code = 198))
    if ties !== nothing
        m == "nearest" ||
            throw(PanelMipolateError("ties may only be used with the " *
                                     "nearest method"; code = 198))
        string(ties) in TIES ||
            throw(PanelMipolateError("ties must be one of " *
                                     join(TIES, ", "); code = 198))
    end
    power === nothing || (power isa Real && power >= 0) ||
        throw(PanelMipolateError("power must be a number of 0 or more";
                                 code = 198))
    m
end

# numbers as Float64 with NaN for missing values; dates in days and
# date-times in milliseconds since 1 January 1960 (as Stata's %td and %tc),
# periods in milliseconds
_num(v::Missing)  = NaN
_num(v::Nothing)  = NaN
_num(v::Real)     = Float64(v)
_num(v::Date)     = Float64(Dates.value(v) - 715510)
_num(v::DateTime) = Float64(Dates.value(v) - 61820064000000)
_num(v::Dates.Period) = Float64(Dates.value(convert(Dates.Millisecond, v)))
_num(v) = throw(PanelMipolateError("$(typeof(v)) is not numeric"; code = 109))

# natural cubic spline through (x, y) at u; missing outside x
function _spline(x, y, u)
    n = length(x)
    z = fill(NaN, length(u))
    n < 2 && return z
    h = diff(x)
    s = zeros(n)                              # second derivatives
    if n > 2
        a = h[1:n-2] ./ 6                     # below the diagonal
        b = (h[1:n-2] .+ h[2:n-1]) ./ 3       # the diagonal
        c = h[2:n-1] ./ 6                     # above the diagonal
        r = diff(y[2:n]) ./ h[2:n-1] .- diff(y[1:n-1]) ./ h[1:n-2]
        for i in 2:n-2                        # tridiagonal elimination
            w     = a[i] / b[i-1]
            b[i] -= w * c[i-1]
            r[i] -= w * r[i-1]
        end
        m = zeros(n - 2)
        m[n-2] = r[n-2] / b[n-2]
        for i in n-3:-1:1
            m[i] = (r[i] - c[i] * m[i+1]) / b[i]
        end
        s[2:n-1] = m
    end
    for (j, uj) in enumerate(u)
        x[1] <= uj <= x[n] || continue
        k  = clamp(searchsortedlast(x, uj), 1, n - 1)
        t  = uj - x[k]
        hk = h[k]
        z[j] = (s[k] * (hk - t)^3 + s[k+1] * t^3) / (6hk) +
               (y[k] / hk - s[k] * hk / 6) * (hk - t) +
               (y[k+1] / hk - s[k+1] * hk / 6) * t
    end
    z
end

function _pchip_end(h1, h2, del1, del2)
    d = ((2h1 + h2) * del1 - h1 * del2) / (h1 + h2)
    if sign(d) != sign(del1)
        d = 0.0
    elseif sign(del1) != sign(del2) && abs(d) > abs(3del1)
        d = 3del1
    end
    d
end

# piecewise cubic Hermite interpolation of mipolate (extrapolates)
function _pchip(x, y, u)
    n     = length(x)
    h     = diff(x)
    delta = diff(y) ./ h
    d     = zeros(n)
    for k in 2:n-1
        if sign(delta[k-1]) * sign(delta[k]) > 0
            w1, w2 = 2h[k] + h[k-1], h[k] + 2h[k-1]
            d[k]   = (w1 + w2) / (w1 / delta[k-1] + w2 / delta[k])
        end
    end
    d[1] = _pchip_end(h[1], h[2], delta[1], delta[2])
    d[n] = _pchip_end(h[n-1], h[n-2], delta[n-1], delta[n-2])
    c = (3 .* delta .- 2 .* d[1:n-1] .- d[2:n]) ./ h
    b = (d[1:n-1] .- 2 .* delta .+ d[2:n]) ./ h .^ 2
    map(u) do uj
        k = clamp(searchsortedlast(view(x, 2:n-1), uj) + 1, 1, n - 1)
        s = uj - x[k]
        y[k] + s * (d[k] + s * (c[k] + s * b[k]))
    end
end

# carry the last non-NaN value forward
function _carry(v)
    out  = copy(v)
    last = NaN
    for i in eachindex(v)
        isnan(v[i]) ? (out[i] = last) : (last = v[i])
    end
    out
end

# extend z linearly at both ends from the first and the last valid pair
function _epolate(x, z)
    m  = diff(z) ./ diff(x)
    ok = findall(!isnan, m)
    isempty(ok) && return z
    obs = findall(!isnan, z)
    z   = copy(z)
    i   = ok[1]
    for j in 1:obs[1]-1
        z[j] = m[i] * x[j] + (z[i] - m[i] * x[i])
    end
    i   = ok[end]
    for j in obs[end]+1:length(z)
        z[j] = m[i] * x[j] + (z[i] - m[i] * x[i])
    end
    z
end

# Lagrange cubic through the two observed rows before and the two after
function _cubic(ux, uy, cnt)
    obs = .!isnan.(uy)
    ox  = reduce(vcat, [fill(ux[i], cnt[i]) for i in findall(obs)];
                 init = Float64[])                # observed rows, by x
    oy  = reduce(vcat, [fill(uy[i], cnt[i]) for i in findall(obs)];
                 init = Float64[])
    z   = copy(uy)
    for j in findall(.!obs)
        lo = searchsortedfirst(ox, ux[j]) - 1     # rows before
        (lo < 2 || length(ox) - lo < 2) && continue
        xs, ys = ox[lo-1:lo+2], oy[lo-1:lo+2]
        v = 0.0
        for a in 1:4
            o  = [b for b in 1:4 if b != a]
            v += ys[a] * prod(ux[j] .- xs[o]) / prod(xs[a] .- xs[o])
        end
        z[j] = isfinite(v) ? v : NaN
    end
    z
end

# fill the missing values of one group, given on its distinct x
function _group(ux, uy, cnt, method, epolate, power, ties)
    obs = .!isnan.(uy)
    mis = .!obs
    z   = copy(uy)
    if (!any(obs) || !any(mis)) && (method == "spline" || !any(obs))
        return z
    end
    idx = Float64.(eachindex(uy))
    if method == "linear"
        prev = _carry(ifelse.(obs, idx, NaN))
        nxt  = reverse(_carry(reverse(ifelse.(obs, idx, NaN))))
        for j in findall(mis .& .!isnan.(prev) .& .!isnan.(nxt))
            lo, hi = Int(prev[j]), Int(nxt[j])
            m      = (uy[hi] - uy[lo]) / (ux[hi] - ux[lo])
            z[j]   = m * ux[j] + (uy[lo] - m * ux[lo])
        end
    elseif method == "cubic"
        z = _cubic(ux, uy, cnt)
    elseif method == "nearest"
        prev = _carry(ifelse.(obs, idx, NaN))
        nxt  = reverse(_carry(reverse(ifelse.(obs, idx, NaN))))
        for j in findall(mis)
            p, q = prev[j], nxt[j]
            isnan(p) && isnan(q) && continue
            if isnan(p) || isnan(q)
                z[j] = uy[Int(isnan(p) ? q : p)]
                continue
            end
            p, q   = Int(p), Int(q)
            dp, dq = ux[j] - ux[p], ux[q] - ux[j]
            z[j] = dq < dp ? uy[q] : dp < dq ? uy[p] :
                   ties === nothing ? (uy[p] + uy[q]) / 2 :
                   ties == "after"  ? uy[q] : ties == "before" ? uy[p] :
                   ties == "min"    ? min(uy[p], uy[q]) : max(uy[p], uy[q])
        end
    elseif method == "forward"
        z = _carry(uy)
    elseif method == "backward"
        z = reverse(_carry(reverse(uy)))
    elseif method == "groupwise"
        v = unique(uy[obs])
        length(v) > 1 &&
            throw(PanelMipolateError("different nonmissing values of y " *
                                     "within groups"; code = 498))
        z[mis] .= v[1]
    elseif method == "spline"
        if count(mis) > 1                     # as mipolate: two or more
            z[mis] = _spline(ux[obs], uy[obs], ux[mis])
        end
    elseif method == "pchip"
        if count(obs) > 2
            z[mis] = _pchip(ux[obs], uy[obs], ux[mis])
        end
    elseif method == "idw"
        p = power === nothing ? 2.0 : Float64(power)
        xo, yo = ux[obs], uy[obs]
        for j in findall(mis)
            w    = abs.(ux[j] .- xo) .^ (-p)
            z[j] = sum(w .* yo) / sum(w)
        end
    end
    if epolate && method in ("linear", "cubic", "spline")
        z = _epolate(ux, z)
    end
    z
end

"""
    mipolate(y, x; by = nothing, method = "linear", epolate = false,
             power = nothing, ties = nothing)

Interpolate and extrapolate missing values like Stata's `mipolate`: the
missing values of `y` are filled from its nonmissing values in the same group
(`by`, a vector or a vector of vectors), ordered by `x`. Rows with the same
`x` in a group share one value, the mean of their nonmissing values of `y`;
rows with a missing `x` are not used and get a missing result.

`method` is `"linear"` (default), `"cubic"`, `"spline"`, `"pchip"`,
`"idw"`, `"forward"`, `"backward"`, `"nearest"` or `"groupwise"` (see
[`panelmipolate`](@ref)); `epolate` extrapolates linear, cubic and spline
results linearly; `power` is the power of `"idw"` (default 2); `ties` is
`"after"`, `"before"`, `"min"` or `"max"` with `"nearest"` (default: the
mean of the two nearest values).

Returns a `Vector{Union{Missing, Float64}}`.

# Examples
```jldoctest
julia> using PanelMipolate

julia> mipolate([1, 4, missing, 2, 7, missing, missing], 1:7;
                method = "spline", epolate = true)
7-element Vector{Union{Missing, Float64}}:
  1.0
  4.0
  2.625
  2.0
  7.0
 12.0
 17.0
```
"""
function mipolate(y, x; by = nothing, method = "linear", epolate::Bool = false,
                  power = nothing, ties = nothing)
    method = _check(method, epolate, power, ties)
    ties   = ties === nothing ? nothing : string(ties)
    y = Float64[_num(v) for v in y]
    x = Float64[_num(v) for v in x]
    length(x) == length(y) ||
        throw(PanelMipolateError("y and x must have the same length";
                                 code = 198))
    n = length(y)
    g = if by === nothing
        ones(Int, n)
    else
        keys = by isa AbstractVector && !isempty(by) &&
               first(by) isa AbstractVector ? collect(zip(by...)) : collect(by)
        length(keys) == n ||
            throw(PanelMipolateError("by must have one value per row";
                                     code = 198))
        u = Dict{Any, Int}()
        [get!(u, k, length(u) + 1) for k in keys]
    end
    use = .!isnan.(x)
    any(use) || throw(PanelMipolateError("no observations"; code = 2000))
    z = fill(NaN, n)
    for k in unique(g[use])
        rows = findall(use .& (g .== k))
        ux   = sort(unique(x[rows]))
        inv  = [searchsortedfirst(ux, v) for v in x[rows]]
        cnt  = zeros(Int, length(ux))
        s    = zeros(length(ux))
        c    = zeros(Int, length(ux))
        for (r, i) in zip(rows, inv)
            cnt[i] += 1
            isnan(y[r]) || (s[i] += y[r]; c[i] += 1)
        end
        uy = [c[i] > 0 ? s[i] / c[i] : NaN for i in eachindex(ux)]
        z[rows] = _group(ux, uy, cnt, method, epolate, power, ties)[inv]
    end
    Union{Missing, Float64}[isnan(v) ? missing : v for v in z]
end
