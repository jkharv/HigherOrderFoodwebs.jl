function SpeciesInteractionNetworks.successors(N::AnnotatedHypergraph, sp::T)::Set{T} where {T}

    if !(sp in species(N))
        error("The species $sp is not in the network")
    end

    nhbs = Set{T}()

    for intx in interactions(N)

        if object(intx) == sp
            push!(nhbs, subject(intx))
        end
    end

    return nhbs
end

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

function SpeciesInteractionNetworks.neighbors(N::AnnotatedHypergraph, sp::T)::Set{T} where {T}

    return union(successors(N, sp), predecessors(N, sp)) 
end