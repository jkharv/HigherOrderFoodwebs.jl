using HigherOrderFoodwebs
using AnnotatedHypergraphs
using SpeciesInteractionNetworks
using BenchmarkTools

# This is an implementation of the VF2 algorithm for solving the subgraph
# isomorphism problem.
#
#    Cordella, L. P., Foggia, P., Sansone, C. and Vento, M. 2004. A (sub)graph
#    isomorphism algorithm for matching large graphs. - IEEE Transactions on
#    Pattern Analysis and Machine Intelligence 26: 1367–1372.

struct VF2State

    depth::Int64

    g1::AnnotatedHypergraph
    g2::AnnotatedHypergraph

    current_mapping::Dict{Symbol, Symbol}

    tin1::Set{Symbol}
    tout1::Set{Symbol}
    
    tin2::Set{Symbol}
    tout2::Set{Symbol}
end

function VF2State(g1, g2)

    return VF2State(
        1,
        g1,
        g2,
        Dict{Symbol, Symbol}(),
        Set{Symbol}(),
        Set{Symbol}(),
        Set{Symbol}(),
        Set{Symbol}(),
    );
end

# sp is a object, other species is a subject. Arrows point in the direction of biomass flow.
function outneighbours(g::AnnotatedHypergraph, spp::Vector{Symbol})::Vector{Symbol}

    nhbs = []

    for intx in interactions(g)
        if object(intx) in spp
            push!(nhbs, subject(intx))
        end
    end

    return unique(nhbs)
end

function outneighbours(g, sp::Symbol)::Vector{Symbol}
    return outneighbours(g, [sp])
end

# sp is a subject, other species is a object. Arrows point in the direction of biomass flow.
function inneighbours(g::AnnotatedHypergraph, spp::Vector{Symbol})::Vector{Symbol}

    nhbs = []

    for intx in interactions(g)
        if subject(intx) in spp
            push!(nhbs, object(intx))
        end
    end

    return unique(nhbs)
end

function inneighbours(g::AnnotatedHypergraph, sp::Symbol)::Vector{Symbol}
    return inneighbours(g, [sp])
end

function neighbours(g::AnnotatedHypergraph, spp::Vector{Symbol})::Vector{Symbol}

    x = vcat(inneighbours(g, spp), outneighbours(g, spp))
    return unique(x) 
end

function neighbours(g::AnnotatedHypergraph, sp::Symbol)::Vector{Symbol}
    return neighbours(g, [sp])
end

function candidate_pairs(s::VF2State)::Vector{Tuple{Symbol, Symbol}}

    current_mapping1::Vector{Symbol} = (collect ∘ keys)(s.current_mapping)
    current_mapping2::Vector{Symbol} = (collect ∘ values)(s.current_mapping)

    for v in setdiff(outneighbours(s.g1, current_mapping1), current_mapping1)
        push!(s.tout1, v)
    end

    for v in setdiff(outneighbours(s.g2, current_mapping2), current_mapping2)
        push!(s.tout2, v)
    end

    for v in setdiff(inneighbours(s.g1, current_mapping1), current_mapping1)
        push!(s.tin1, v)
    end

    for v in setdiff(inneighbours(s.g2, current_mapping2), current_mapping2)
        push!(s.tin2, v)
    end

    # First case
    if !isempty(s.tout1) & !isempty(s.tout1)

        return (vec ∘ collect ∘ Iterators.product)(s.tout1, s.tout2)
    end

    # Second case
    if !isempty(s.tin1) & !isempty(s.tin1)

        return (vec ∘ collect ∘ Iterators.product)(s.tin1, s.tin2)
    end

    # This final case is reached when one of the graphs is non connected from
    # the current state. The candidates are all nodes not already in the
    # partial mapping.
    all1 = setdiff(species(s.g1), current_mapping1)
    all2 = setdiff(species(s.g2), current_mapping2)

    return (vec ∘ collect ∘ Iterators.product)(all1, all2)
end

function hasmapping(s::VF2State, n::Symbol, m::Symbol)::Bool

    if !(n in keys(s.current_mapping))
        return false
    end

    if !(m in values(s.current_mapping))
        return false
    end

    return s.current_mapping[n] == m
end



function isfeasible(s::VF2State, n::Symbol, m::Symbol)::Bool

    # The overall feasiblity rule comprises 5 sub rules:
    # the first two check consistency of the partial solution,
    # the others attempt to prune the future search space.

    #
    # F pred
    #

    # For each predecessor nprime of n in the partial mapping, the corresponding
    # mprime is a predecessor of m. And vice versa.
    for (nprime, mprime) in s.current_mapping

        if nprime in inneighbours(s.g1, n)
            if !(mprime in inneighbours(s.g2, m))
                return false
            end
        end 
    
        if mprime in inneighbours(s.g2, m)
            if !(nprime in inneighbours(s.g1, n))
                return false
            end
        end
    end

    #
    # F succ
    #

    # For each sucessor nprime of n in the partial mapping, the corresponding
    # mprime is a sucessor of m. And vice versa.
    for (nprime, mprime) in s.current_mapping

        if nprime in outneighbours(s.g1, n)
            if !(mprime in outneighbours(s.g2, m))
                return false
            end
        end 
    
        if mprime in outneighbours(s.g2, m)
            if !(nprime in outneighbours(s.g1, n))
                return false
            end
        end
    end

    #
    # F in
    #

    x =  (length ∘ intersect)(outneighbours(s.g1, n), s.tin1)
    y =  (length ∘ intersect)(outneighbours(s.g2, m), s.tin2)

    if x > y
        return false
    end

    z = (length ∘ intersect)(inneighbours(s.g1, n), s.tin1)
    w = (length ∘ intersect)(inneighbours(s.g2, m), s.tin2)

    if z > w
        return false
    end

    #
    # F out
    # 

    x = (length ∘ intersect)(outneighbours(s.g1, n), s.tout1)
    y = (length ∘ intersect)(outneighbours(s.g2, m), s.tout2)

    if x > y
        return false
    end

    z = (length ∘ intersect)(inneighbours(s.g1, n), s.tout1)
    w = (length ∘ intersect)(inneighbours(s.g2, m), s.tout2)

    if z > w
        return false
    end

    #
    # F new
    #    

    t1 = union(s.tout1, s.tin1)
    t2 = union(s.tout2, s.tin2)

    N1 = setdiff(setdiff(species(s.g1), keys(s.current_mapping)), t1)
    N2 = setdiff(setdiff(species(s.g2), values(s.current_mapping)), t2)

    x = (length ∘ intersect)(outneighbours(s.g1, n), N1)
    y = (length ∘ intersect)(outneighbours(s.g2, m), N2)

    z = (length ∘ intersect)(inneighbours(s.g1, n), N1)
    w = (length ∘ intersect)(inneighbours(s.g2, m), N2)

    if (x > y) | (z > w)
        return false
    end

    return true
end


function vf2match(s)::Vector{Dict{Symbol, Symbol}}

    if s.depth > 100
        error("Hit maximum recursion depth")
    end

    # Check if we're done
    if length(s.current_mapping) == richness(s.g1)
        return [s.current_mapping]
    end

    ps = candidate_pairs(s)
    filter!(x -> isfeasible(s, first(x), last(x)), ps)
    
    if isempty(ps)
        return []
    end

    matches = []

    for (n, m) in ps
    
        new_mapping = copy(s.current_mapping)
        new_mapping[n] = m
        
        snew = VF2State(
            s.depth + 1,
            s.g1,
            s.g2,
            new_mapping,
            Set{Symbol}(),
            Set{Symbol}(),
            Set{Symbol}(),
            Set{Symbol}(),
        );

        append!(matches, vf2match(snew))
    end

    return unique(matches)
end

net = structuralmodel(NicheModel, 100, 0.3)
web = AnnotatedHypergraph(net)
web = optimal_foraging(web)

intxs = [
    AnnotatedHyperedge([:sp1, :sp2], [:subject, :object]),
    AnnotatedHyperedge([:sp1, :sp3], [:subject, :object]),
]
spp = Unipartite([:sp1, :sp2, :sp3])
motif = AnnotatedHypergraph(spp, intxs)

s = VF2State(motif,web);
@time x = vf2match(s)
