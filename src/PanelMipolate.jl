"""
    PanelMipolate

Interpolate and extrapolate missing values in time series and
multidimensional panels with the methods of Nicholas J. Cox's Stata command
mipolate (linear, cubic, natural cubic spline, pchip, inverse distance
weighting, forward, backward, nearest and groupwise), and report the numbers
of missing and filled values and the statistics of the original and the
completed series.

The Julia implementation of Stata's xtmipolateu 2.0.0, corresponding to the
Python package pypanelmipolate 2.0.0 and the R package rpanelmipolate 2.0.0;
see [`panelmipolate`](@ref) and [`mipolate`](@ref).
"""
module PanelMipolate

using DataFrames
using Dates
using Statistics

export PanelMipolateError, PanelMipolateResult, panelmipolate, mipolate,
       as_dict

include("errors.jl")
include("mipolate.jl")
include("panel.jl")

end # module PanelMipolate
