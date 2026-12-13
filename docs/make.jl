using Documenter
using PanelMipolate

makedocs(;
    sitename = "PanelMipolate.jl",
    authors = "Ilya Bolotov",
    modules = [PanelMipolate],
    remotes = nothing,
    format = Documenter.HTML(;
        prettyurls = get(ENV, "CI", "false") == "true",
        edit_link = nothing,
        repolink = "https://github.com/econcz/PanelMipolate.jl",
        size_threshold = 400 * 2^10,
    ),
    pages = [
        "Home" => "index.md",
        "How Interpolation Works" => "method.md",
        "Examples" => "examples.md",
        "User Reference" => "reference.md",
        "Troubleshooting and Limitations" => "troubleshooting.md",
        "Differences and Changes" => "versions.md",
        "Citing and License" => "citing.md",
        "API" => "api.md",
    ],
    checkdocs = :exports,
)
