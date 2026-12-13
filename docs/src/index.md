# PanelMipolate.jl

```@docs
PanelMipolate
```

## Installation

Use Julia 1.10 or later. In the environment where you work, run:

```julia
using Pkg
Pkg.add(url = "https://github.com/econcz/PanelMipolate.jl", rev = "v2.0.2")
Pkg.add("DataFrames")
```

To use the conda source package instead, install `julia-panelmipolate=2.0.2`
from the `ilyabolotov` channel. Start Julia in the activated environment:

```julia
using Pkg
p = joinpath(ENV["CONDA_PREFIX"], "share", "julia", "panelmipolate")
Pkg.develop(path = joinpath(p, "PanelMipolate"))
Pkg.add("DataFrames")
```

## Quick start

Use [`mipolate`](@ref) for a vector. The value at time 2 is the mean of
the two equally distant observations.

```@example
using PanelMipolate
z = mipolate([10, missing, 30], 1:3; method = "nearest")
@assert z[2] == 20
z
```

Use [`panelmipolate`](@ref) when you need several variables, panel keys,
flags, or a report. Start with [Examples](@ref) and consult the
[User Reference](@ref) for the returned tables.
