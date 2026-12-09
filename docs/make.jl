using Documenter
using EcologicalKnowledgeGraphs

DocMeta.setdocmeta!(
    EcologicalKnowledgeGraphs,
    :DocTestSetup,
    :(using EcologicalKnowledgeGraphs);
    recursive = true,
)

function vignette_pages()
    dir = joinpath(@__DIR__, "src", "vignettes")
    isdir(dir) || return Pair{String, String}[]
    files = sort(filter(f -> endswith(f, ".md"), readdir(dir)))
    return map(files) do f
        title = f
        for line in eachline(joinpath(dir, f))
            m = match(r"^#\s+(.*)", line)
            if m !== nothing
                title = String(strip(m.captures[1]))
                break
            end
        end
        return title => "vignettes/" * f
    end
end

pages = Any[
    "Home" => "index.md",
    "User Guide" => "guide.md",
]
vigs = vignette_pages()
isempty(vigs) || push!(pages, "Vignettes" => vigs)
push!(pages, "API Reference" => "api.md")

has_commit = success(
    pipeline(
        `git -C $(@__DIR__) rev-parse HEAD`; stderr = devnull, stdout = devnull,
    ),
)
remote_kw = has_commit ?
    (; repo = Remotes.GitHub("ecorecipes", "EcologicalKnowledgeGraphs.jl")) :
    (; remotes = nothing)

makedocs(;
    remote_kw...,
    modules = [EcologicalKnowledgeGraphs],
    checkdocs = :exports,
    warnonly = false,
    sitename = "EcologicalKnowledgeGraphs.jl",
    authors = "Simon Frost",
    format = Documenter.HTML(;
        prettyurls = get(ENV, "CI", "false") == "true",
        canonical = "https://ecorecipes.github.io/EcologicalKnowledgeGraphs.jl",
        repolink = "https://github.com/ecorecipes/EcologicalKnowledgeGraphs.jl",
        edit_link = "main",
        size_threshold_warn = 250_000,
        size_threshold = 400_000,
    ),
    pages = pages,
)

"--no-deploy" in ARGS || deploydocs(;
    repo = "github.com/ecorecipes/EcologicalKnowledgeGraphs.jl.git",
    devbranch = "main",
)
