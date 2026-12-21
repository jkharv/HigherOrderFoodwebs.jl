using Documenter
using HigherOrderFoodwebs

# Disables prettyurls when not in a CI environment. This makes browing the
# generated HTML easier, eg no need to use a webserver.
# when in CI it uses prettyurls that look good in deployment.
# fmt = Documenter.HTML(prettyurls = get(ENV, "CI", nothing) == "true")
fmt = Documenter.HTML(prettyurls = false)

makedocs(
    sitename = "HigherOrderFoodwebs", 
    format = fmt,
    authors = "Jake Harvey",
    modules = [HigherOrderFoodwebs],
    pages = [
        "Index" => "index.md"
        "Reference" => [
            "Public API" => "api.md"
        ]
    ],
    warnonly = true
)

# deploydocs(
#     repo   = "github.com/jkharv/HigherOrderFoodwebs.jl.git",
#     devbranch = "main"
# )