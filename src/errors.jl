"""
    PanelMipolateError(message = "An error occurred in PanelMipolate";
                       code = nothing)

Exception type of PanelMipolate errors (pypanelmipolate:
`PanelMipolateError`). `code` is the code of the corresponding Stata error,
e.g. 198 for an invalid option or 498 for different values within a panel
with the groupwise method.

# Examples
```jldoctest
julia> using PanelMipolate

julia> e = PanelMipolateError("invalid option"; code = 198);

julia> as_dict(e)["code"]
198
```
"""
struct PanelMipolateError <: Exception
    message::String
    code::Union{Nothing, Int, String}
end
PanelMipolateError(message::AbstractString = "An error occurred in " *
                                             "PanelMipolate";
                   code = nothing) = PanelMipolateError(String(message), code)

function Base.showerror(io::IO, e::PanelMipolateError)
    print(io, "PanelMipolateError: ", e.message)
    e.code === nothing || print(io, " [Code: ", e.code, "]")
end

"""
    as_dict(e::PanelMipolateError)

Return the error as a dictionary with the keys `"error"` and `"code"`.
"""
as_dict(e::PanelMipolateError) = Dict{String, Any}("error" => e.message,
                                                   "code"  => e.code)
