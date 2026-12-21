"""
    successors(web::AnnotatedHypergraph, sp::Symbol)::Set{Symbol}

Returns a `Set{Symbol}` of all species which consume `sp`
"""
function SpeciesInteractionNetworks.successors(web::AnnotatedHypergraph, sp::T)::Set{T} where {T}

    if !(sp in species(web))
        error("The species $sp is not in the network")
    end

    nhbs = Set{T}()

    for intx in interactions(web)

        if object(intx) == sp
            push!(nhbs, subject(intx))
        end
    end

    return nhbs
end

"""
    predecessors(web::AnnotatedHypergraph, sp::Symbol)::Set{Symbol}

Returns a `Set{Symbol}` of all species which are consumed by `sp`
"""
function SpeciesInteractionNetworks.predecessors(N::AnnotatedHypergraph, sp::T)::Set{T} where {T}

    if !(sp in species(N))
        error("The species $sp is not in the network")
    end

    nhbs = Set{T}()

    for intx in interactions(N)

        if subject(intx) == sp
            push!(nhbs, object(intx))
        end
    end

    return nhbs
end

"""
    neighbors(web::AnnotatedHypergraph, sp::Symbol)::Set{Symbol}

Returns a `Set{Symbol}` of all neighbors of `sp`
"""
function SpeciesInteractionNetworks.neighbors(N::AnnotatedHypergraph, sp::T)::Set{T} where {T}

    return union(successors(N, sp), predecessors(N, sp)) 
end