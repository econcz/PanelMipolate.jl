using PanelMipolate
using DataFrames
using Dates
using DelimitedFiles
using Test

# reference results of Stata 19 with mipolate 1.2.0 (Cox) and xtmipolateu
# 2.0.0: mipolate_stata.csv holds the results of every method on 42 groups
# of mipolate_data.csv (z1-z18), panel_stata*.csv, stats_stata*.csv and
# summary/missing/filled_stata*.csv the results of three xtmipolateu calls
# on panel_data.csv

const DATA = joinpath(@__DIR__, "data")
function readcsv(f)
    M, h = readdlm(joinpath(DATA, f), ','; header = true)
    DataFrame([String(strip(h[j], '"')) =>
               [v == "" ? missing : v isa AbstractString ? String(v) : v
                for v in M[:, j]] for j in 1:size(M, 2)])
end
num(v) = Float64[ismissing(w) ? NaN : Float64(w) for w in v]
close(a, b; rtol = 1e-9) = all(isapprox.(num(a), num(b); rtol = rtol,
                                         atol = 1e-12, nans = true))

const METHODS = ["linear", "linear epolate", "cubic", "cubic epolate",
                 "spline", "spline epolate", "pchip", "idw", "idw2(1)",
                 "idw2(3)", "forward", "backward", "nearest",
                 "nearest ties(after)", "nearest ties(before)",
                 "nearest ties(min)", "nearest ties(max)"]
const CALLS = [(["c"], "spline", true), (["c", "reg"], "linear", false),
               (["reg", "c"], "pchip", false)]
const STATS = ["N", "mean", "sd", "min", "max", "N_hat", "mean_hat",
               "sd_hat", "min_hat", "max_hat", "filled"]

@testset "PanelMipolate.jl" begin

@testset "mipolate as Stata's mipolate" begin
    d = readcsv("mipolate_data.csv")
    o = readcsv("mipolate_stata.csv")
    o = o[indexin(d.id, o.id), :]
    for (k, m) in enumerate(METHODS)
        "z$k" in names(o) || continue        # cubic epolate fails in Stata
        w      = split(m)
        method = String(w[1])
        power  = startswith(method, "idw2") ?
                 parse(Float64, method[6:end-1]) : nothing
        power === nothing || (method = "idw")
        ties   = length(w) > 1 && startswith(w[2], "ties") ?
                 String(w[2][6:end-1]) : nothing
        z = mipolate(d.y, d.x; by = d.g, method = method,
                     epolate = "epolate" in w, power = power, ties = ties)
        keep = method == "nearest" ? d.g .!= 41 : trues(nrow(d))
        @test close(z[keep], o[keep, "z$k"])  # Stata fills an empty group
    end
    @test close(mipolate(d.w, d.x; by = d.g, method = "groupwise"), o.z18)
end

@testset "panelmipolate as Stata's xtmipolateu" begin
    d = readcsv("panel_data.csv")
    d.reg = String.(d.reg)
    for (k, (ids, method, epolate)) in enumerate(CALLS)
        r  = panelmipolate(d, ["y", "z"], vcat(ids, "t"); method = method,
                           epolate = epolate, generate = "h_", flag = "f_",
                           on_error = "skip")
        o  = readcsv("panel_stata$k.csv")
        o  = o[indexin(r.data.id, o.id), :]
        vs = k == 3 ? ["y"] : ["y", "z"]     # pchip of z fails in Stata
        for v in vs
            @test close(r.data[!, "h_" * v], o[!, "h_" * v])
            @test close(r.data[!, "f_" * v], o[!, "f_" * v])
        end
        s = readcsv("stats_stata$k.csv")
        s = s[in.(s.variable, Ref(vs)), :]
        q = r.stats[in.(r.stats.variable, Ref(vs)), :]
        @test all(string.(q[!, c]) == string.(s[!, c]) for c in ids)
        @test all(close(q[!, c], s[!, c]) for c in STATS)
        n = length(vs)
        @test close(Matrix(r.summary[1:n, 2:6]),
                    Matrix(readcsv("summary_stata$k.csv")[1:n, 1:5]);
                    rtol = 1e-6)
        @test close(Matrix(r.missing[:, vs]),
                    Matrix(readcsv("missing_stata$k.csv")[:, 1:n]))
        @test close(Matrix(r.filled[:, vs]),
                    Matrix(readcsv("filled_stata$k.csv")[:, 1:n]))
    end
end

@testset "observed values stay and rows limit use and change" begin
    d = readcsv("panel_data.csv")
    r = panelmipolate(d, "y", ["c", "t"]; method = "pchip")
    o = .!ismissing.(d.y)
    @test r.data.y[o] == d.y[o]
    @test count(ismissing, r.data.y) == r.summary.remaining[1]
    r = panelmipolate(d, "y", ["c", "t"]; rows = x -> x.t .>= 2005)
    e = d.t .< 2005
    @test isequal(r.data.y[e], d.y[e])
    @test r.info[:rows] == count(.!e)
end

@testset "a single series and the examples of Stata's help file" begin
    d = DataFrame(t = 1:7, y = [1, 4, missing, 2, 7, missing, missing])
    r = panelmipolate(d, "y", "t"; method = "linear", epolate = true)
    @test r.data.y == [1, 4, 3, 2, 7, 12, 17]
    @test r.info[:N_groups] == 1
    @test mipolate(d.y, d.t; method = "pchip") == [1, 4, 3, 2, 7, 10, -7]
    @test mipolate(d.y, d.t; method = "spline")[3] ≈ 2.625
    x = readcsv("xtline1.csv")
    x.day = Date.(x.day)
    x.calories = [ismissing(v) ? missing : Float64(v) for v in x.calories]
    r = panelmipolate(x, "calories", ["person", "day"])
    @test Vector(r.summary[1, [:missing, :filled, :remaining]]) ==
          [282, 278, 4]
    @test r.filled.calories[indexin(["Tess", "Sam", "Arnold"],
                                    r.filled.person)] == [92, 93, 93]
    r = panelmipolate(x, "calories", ["person", "day"]; method = "spline",
                      epolate = true)
    @test r.summary.filled[1] == 282
end

@testset "errors carry Stata's codes" begin
    d = readcsv("panel_data.csv")
    code(f) = try f(); nothing catch e; e.code end
    @test code(() -> panelmipolate(d, "y", ["c", "t"]; method = "nearest",
                                   ties = "up")) == 198
    @test code(() -> panelmipolate(d, "y", ["c", "t"]; ties = "min")) == 198
    @test code(() -> panelmipolate(d, "nope", ["c", "t"])) == 111
    @test code(() -> panelmipolate(d, "reg", ["c", "t"])) == 109
    @test code(() -> panelmipolate(d, "y", ["c", "t"]; generate = "")) == 110
    d.w = Float64.(d.c)
    d.w[1] = 99
    @test code(() -> panelmipolate(d, "w", ["c", "t"];
                                   method = "groupwise")) == 498
    r = @test_logs (:warn,) (:warn,) panelmipolate(d, ["w", "y"], ["c", "t"];
                                                   method = "groupwise",
                                                   on_error = "warn")
    @test all(r.summary.rc .== 498)
end

@testset "date-times in milliseconds, as Stata's %tc" begin
    t = DateTime(2026, 1, 1) .+ Hour.(0:2)
    for x in (t, t .- t[1])
        d = DataFrame(t = x, y = [10.0, missing, 30.0])
        r = panelmipolate(d, "y", "t"; method = "nearest")
        @test isequal(r.data.y, [10.0, 20.0, 30.0])
    end
end

end
