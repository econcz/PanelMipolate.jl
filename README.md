# PanelMipolate.jl — Interpolate and Extrapolate Missing Values in Time Series and Panels

[![CI](https://github.com/econcz/PanelMipolate.jl/actions/workflows/CI.yml/badge.svg?branch=main)](https://github.com/econcz/PanelMipolate.jl/actions/workflows/CI.yml?query=branch%3Amain)
[![Coverage](https://codecov.io/gh/econcz/PanelMipolate.jl/branch/main/graph/badge.svg)](https://codecov.io/gh/econcz/PanelMipolate.jl)
[![Docs](https://img.shields.io/badge/docs-dev-blue.svg)](https://econcz.github.io/PanelMipolate.jl/dev/)

**PanelMipolate.jl** fills gaps in time series and panel data without changing observed values. Use `mipolate` for one series or `panelmipolate` to interpolate by group and flag the values it filled.

## Installation

In Julia 1.10 or later:

```julia
using Pkg
Pkg.add("PanelMipolate")
```

## Example

Interpolate a missing observation and extrapolate the last two values:

```julia
using PanelMipolate

mipolate([1, 4, missing, 2, 7, missing, missing], 1:7; method = "spline",
         epolate = true)
# Union{Missing, Float64}[1.0, 4.0, 2.625, 2.0, 7.0, 12.0, 17.0]
```

## Documentation

[Manual](https://econcz.github.io/PanelMipolate.jl/dev/) · [Examples](https://econcz.github.io/PanelMipolate.jl/dev/examples/) · [User reference](https://econcz.github.io/PanelMipolate.jl/dev/reference/) · [API](https://econcz.github.io/PanelMipolate.jl/dev/api/) · [Citation and license](https://econcz.github.io/PanelMipolate.jl/dev/citing/)
