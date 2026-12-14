using Documenter
using PanelMipolate

checkout = ispath(joinpath(@__DIR__, "..", ".git"))
github = Remotes.GitHub("econcz", "PanelMipolate.jl")
makedocs(;
    sitename = "PanelMipolate.jl",
    authors = "Ilya Bolotov",
    modules = [PanelMipolate],
    repo = github,
    remotes = checkout ? Dict() : nothing,
    format = Documenter.HTML(;
        prettyurls = get(ENV, "CI", "false") == "true",
        canonical = "https://econcz.github.io/PanelMipolate.jl",
        edit_link = checkout ? "main" : nothing,
        repolink = "https://github.com/econcz/PanelMipolate.jl",
        size_threshold = 400 * 2^10,
    ),
    pages = [
        "Home" => "index.md",
        "How Interpolation Works" => "method.md",
        "Examples" => "examples.md",
        "Worked Examples with Panel Data" => "worked.md",
        "User Reference" => "reference.md",
        "Troubleshooting and Limitations" => "troubleshooting.md",
        "Differences and Changes" => "versions.md",
        "Citing and License" => "citing.md",
        "API" => "api.md",
    ],
    checkdocs = :exports,
)

checkout && deploydocs(;
    repo = "github.com/econcz/PanelMipolate.jl",
    devbranch = "main",
)
