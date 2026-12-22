# For now it's a symbol, but I wanna seperate use of Symbol for roles cause in the
# future, something fancier for roles may be to come.
const RoleType = Symbol

"""
    AnnotatedHyperedge

`AnnotatedHyperedge` represents the interactions in an `AnnotatedHypergraph`. A
list of species as well as a list of the roles they play is stored. The
`:subject` and `:object` roles are mandatory, each interactions must have
exactly one of each. Both species and roles are stored as `Symbol`s.
"""
struct AnnotatedHyperedge{T}

    spp::Vector{T}
    roles::Vector{RoleType}

    function AnnotatedHyperedge(
        spp::Vector{Symbol}, 
        roles::Vector{Symbol}
        )::AnnotatedHyperedge{Symbol}

        if length(spp) != length(roles)
            error("There must be that same number of roles given as species.")
        end

        if count(x -> x == :subject, roles) != 1
            error("An interaction must have extactly one :subject species.")
        end

        if count(x -> x == :object, roles) != 1
            error("An interaction must have extactly one :object species.")
        end

        return new{Symbol}(spp, roles)
    end
end

"""
    AnnotatedHypergraph

`AnnotatedHypergraph` is the main type used in this package. It represents an
(unipartite only) annotated hypergraph and implements much the same interface as
a `SpeciesInteractionNetwork` from
[SpeciesInteractionNetworks.jl](https://poisotlab.github.io/SpeciesInteractionNetworks.jl)
"""
struct AnnotatedHypergraph{T}

    nodes::Unipartite{T}
    edges::Vector{AnnotatedHyperedge{T}}

    function AnnotatedHypergraph(
        nodes::Unipartite{T}, 
        edges::Vector{AnnotatedHyperedge{T}}
    ) where T

        new{T}(nodes, edges)
    end
end

function AnnotatedHypergraph(
    web::SpeciesInteractionNetwork{Unipartite{T}, Binary{Bool}}
    )::AnnotatedHypergraph{T} where T

    hyperedges = Vector{AnnotatedHyperedge{T}}(undef, (length ∘ interactions)(web))

    for (i, intx) in (enumerate ∘ interactions)(web)

        sbj, obj, _ = intx
        hyperedges[i] = AnnotatedHyperedge([sbj, obj], [:subject, :object])
    end

    return AnnotatedHypergraph(copy(web.nodes), hyperedges)
end