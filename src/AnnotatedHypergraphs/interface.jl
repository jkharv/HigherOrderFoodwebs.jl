"""
    species(int::AnnotatedHyperedge)

Returns a `Vector{Symbol}` of species which play a role in the interaction `int`
"""
function SpeciesInteractionNetworks.species(int::AnnotatedHyperedge)::Vector{Symbol}

    return int.spp
end

"""
    species(int::AnnotatedHypergraph)

Returns a `Vector{Symbol}` of species in the network `net`
"""
function SpeciesInteractionNetworks.species(net::AnnotatedHypergraph)

    return species(net.nodes)
end

"""
    ricness(net::AnnotatedHypergraph)

Returns the species richness of `net`
"""
function SpeciesInteractionNetworks.richness(net::AnnotatedHypergraph) 

    return length(species(net))
end


"""
    interactions(net::AnnotatedHypergraph)

Returns a `Vector{AnnotatedHyperedge}` of the interactions present in `net`.

!! Note
The return type differs here from when used on types from `SpeciesInteractionNetworks.jl`
"""
function SpeciesInteractionNetworks.interactions(net::AnnotatedHypergraph)

    return [net.edges[i] for i ∈ eachindex(net.edges)]
end

"""
    role(sp::T, int::AnnotatedHyperedge{T})::Symbol where T

Returns the role that `sp` plays in interaction `int`. If `sp` plays multiple
roles in this interaction, it returns only the first. There is no guarantee on
the order that roles are listed in.
"""
function role(sp::T, int::AnnotatedHyperedge{T})::Symbol where T

    return roles(sp, int)[1] 
end

"""
    roles(sp::T, int::AnnotatedHyperedge{T})

Returns a `Vector` of the roles played by `sp` in the interaction `int`
"""
function roles(sp::T, int::AnnotatedHyperedge{T})::Vector{RoleType} where T

    indices = findall(x -> x == sp, int.spp)

    if isnothing(indices)

        throw(ArgumentError("Can't find $sp in this interaction: $int"))
    end

    return int.roles[indices]
end

"""
    has_role(sp::T, int::AnnotatedHyperedge{T}, role::Symbol)

Return true if `sp` plays role `role` in interaction `int`.
"""
function has_role(sp::T, int::AnnotatedHyperedge{T}, role::RoleType)::Bool where T

    return role ∈ roles(sp, int)
end

"""
    with_role(role::Symbol, int::AnnotatedHyperedge)

Returns a `Vector` of all species in `int` which play role `role`.
"""
function with_role(
    role::RoleType, 
    int::AnnotatedHyperedge{T})::Vector{T} where T

    indices = findall(x -> x == role, int.roles)

    return int.spp[indices]
end

"""
    subject(int::AnnotatedHyperedge)

Returns the species playing the role of `:subject` in the interaction `int`.
"""
function subject(int::AnnotatedHyperedge{T})::T where T

    sbj = with_role(:subject, int)

    if length(sbj) ≠ 1

        error("`subject()` only works if an interaction has exactly one subject species")
    end

    return first(sbj)
end

"""
    object(int::AnnotatedHyperedge)

Returns the species playing the role of `:object` in the interaction `int`.
"""
function object(int::AnnotatedHyperedge{T})::T where T

    obj = with_role(:object, int)

    if length(obj) ≠ 1

        error("`object()` only works if an interaction has exactly one subject species")
    end

    return first(obj)
end

"""
    modifiers(int::AnnotatedHyperedge)

Returns a `Vector` of all species playing modifier roles (not `:subject` or
`:object`) in `int`.
"""
function modifiers(int::AnnotatedHyperedge{T})::Vector{T} where T

    return  setdiff(species(int), [subject(int), object(int)])
end

"""
    isloop(int::AnnotatedHyperedge)

Returns `true` if `int` is a loop coming from and going to the same species.
"""
function isloop(int::AnnotatedHyperedge)

    return subject(int) == object(int)
end

"""
    isproducer(web::AnnotatedHypergraph, sp::Symbol)

Returns `true` if `sp` is a basal species in `web`. 
"""
function isproducer(web::AnnotatedHypergraph{T}, sp::T)::Bool where T

    @assert sp ∈ species(web)

    for intx ∈ interactions(web)

        if isloop(intx)

            continue
        elseif subject(intx) == sp

            return false
        end
    end

    return true
end

"""
    isconsumer(web::AnnotatedHypergraph, sp::Symbol)

Returns `true` if `sp` is not a basal species in `web`. 
"""
function isconsumer(web::AnnotatedHypergraph{T}, sp::T)::Bool where T

    return !isproducer(web, sp)
end

"""
This only works on unipartite networks right now.
"""
function subset(
    web::AnnotatedHypergraph{T}, 
    spp::Vector{T}
    )::AnnotatedHypergraph{T} where T

    @assert spp ⊆ species(web) 

    sub_edges = filter(x -> species(x) ⊆ spp, interactions(web))
    sub_spp   = Unipartite(spp)
    
    return AnnotatedHypergraph(sub_spp, sub_edges)
end

function trophic_network(
    web::AnnotatedHypergraph{T}
    )::AnnotatedHypergraph{T} where T

    intxs = Vector{eltype(interactions(web))}(undef, length(interactions(web)))

    for (intx, i) in zip(interactions(web), eachindex(intxs))

        intxs[i] = AnnotatedHyperedge(
            [subject(intx), object(intx)], 
            [:subject, :object]
        )

    end

    return AnnotatedHypergraph(web.nodes, intxs)
end