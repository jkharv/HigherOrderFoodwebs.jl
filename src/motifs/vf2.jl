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

    succ1::Dict{Symbol, Set{Symbol}}
    succ2::Dict{Symbol, Set{Symbol}}
    pred1::Dict{Symbol, Set{Symbol}}
    pred2::Dict{Symbol, Set{Symbol}}

    current_mapping::Dict{Symbol, Symbol}

    tin1::Dict{Symbol, Int64}
    tout1::Dict{Symbol, Int64}

    tin2::Dict{Symbol, Int64}
    tout2::Dict{Symbol, Int64}
end

function VF2State(g1, g2)

    succ1 = Dict{Symbol, Set{Symbol}}()
    for sp in species(g1)
        succ1[sp] = successors(g1, sp)
    end

    succ2 = Dict{Symbol, Set{Symbol}}()
    for sp in species(g2)
        succ2[sp] = successors(g2, sp)
    end

    pred1 = Dict{Symbol, Set{Symbol}}()
    for sp in species(g1)
        pred1[sp] = predecessors(g1, sp)
    end

    pred2 = Dict{Symbol, Set{Symbol}}()
    for sp in species(g2)
        pred2[sp] = predecessors(g2, sp)
    end

    return VF2State(
        0,
        g1,
        g2,
        succ1,
        succ2,
        pred1, 
        pred2,
        Dict{Symbol, Symbol}(),
        Dict{Symbol, Int64}(),
        Dict{Symbol, Int64}(),
        Dict{Symbol, Int64}(),
        Dict{Symbol, Int64}(),
    );
end

#
# Accessors for neighours
#

function succ1(s::VF2State, sp::Symbol)::Set{Symbol}
    return s.succ1[sp]
end

function succ2(s::VF2State, sp::Symbol)::Set{Symbol} 
    return s.succ2[sp]
end

function pred1(s::VF2State, sp::Symbol)::Set{Symbol}
    return s.pred1[sp]
end

function pred2(s::VF2State, sp::Symbol)::Set{Symbol}
    return s.pred2[sp]
end

#
# Accessors for tin tout ... 
#

function tin1(s::VF2State)::Set{Symbol}

    return setdiff(keys(s.tin1), keys(s.current_mapping))
end

function tin2(s::VF2State)::Set{Symbol}

    return setdiff(keys(s.tin2), values(s.current_mapping))
end

function tout1(s::VF2State)::Set{Symbol}

    return setdiff(keys(s.tout1), keys(s.current_mapping))
end

function tout2(s::VF2State)::Set{Symbol}

    return setdiff(keys(s.tout2), values(s.current_mapping))
end

function candidate_pairs(s::VF2State)::Vector{Tuple{Symbol, Symbol}}

    # First case:
    # Check for candidate pairs among successor nodes of the partial mapping.
    if !(isempty ∘ tout1)(s) & !(isempty ∘ tout2)(s)
        return (vec ∘ collect ∘ Iterators.product)(tout1(s), tout2(s))
    end

    # Second case:
    # Check for candate pairs among predecessor ndoes of the partial mapping.
    if !(isempty ∘ tin1)(s) & !(isempty ∘ tin2)(s)
        return (vec ∘ collect ∘ Iterators.product)(tin1(s), tin2(s))
    end

    # This final case is reached when one of the graphs is non connected 
    # from the current state. The candidates are all nodes not already 
    # in the partial mapping.
    all1 = setdiff(species(s.g1), keys(s.current_mapping))
    all2 = setdiff(species(s.g2), values(s.current_mapping))

    return (vec ∘ collect ∘ Iterators.product)(all1, all2)
end

function isfeasible(s::VF2State, n::Symbol, m::Symbol)::Bool

    # The overall feasiblity rule comprises 5 sub rules: the first two check
    # consistency of the partial mapping formed by addition of the candidate
    # pair, the others attempt to prune the future search space.

    #
    # F pred
    #

    # For each predecessor nprime of n in the partial mapping, the corresponding
    # mprime is a predecessor of m. And vice versa.
    for (nprime, mprime) in s.current_mapping

        if nprime in pred1(s, n)
            if !(mprime in pred2(s, m))
                return false
            end
        end 
    
        if mprime in pred2(s, m)
            if !(nprime in pred1(s, n))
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

        if nprime in succ1(s, n)
            if !(mprime in succ2(s, m))
                return false
            end
        end 
    
        if mprime in succ2(s, m)
            if !(nprime in succ1(s, n))
                return false
            end
        end
    end

    #
    # F in
    #

    x = (length ∘ intersect)(succ1(s, n), tin1(s))
    y = (length ∘ intersect)(succ2(s, m), tin2(s))

    if x > y
        return false
    end

    z = (length ∘ intersect)(pred1(s, n), tin1(s))
    w = (length ∘ intersect)(pred2(s, m), tin2(s))

    if z > w
        return false
    end

    #
    # F out
    # 

    x = (length ∘ intersect)(succ1(s, n), tout1(s))
    y = (length ∘ intersect)(succ2(s, m), tout2(s))

    if x > y
        return false
    end

    z = (length ∘ intersect)(pred1(s, n), tout1(s))
    w = (length ∘ intersect)(pred2(s, m), tout2(s))

    if z > w
        return false
    end

    #
    # F new
    #    

    t1 = union(tout1(s), tin1(s))
    t2 = union(tout2(s), tin2(s))

    N1 = setdiff(setdiff(species(s.g1), keys(s.current_mapping)), t1)
    N2 = setdiff(setdiff(species(s.g2), values(s.current_mapping)), t2)

    x = (length ∘ intersect)(succ1(s, n), N1)
    y = (length ∘ intersect)(succ2(s, m), N2)

    z = (length ∘ intersect)(pred1(s, n), N1)
    w = (length ∘ intersect)(pred2(s, m), N2)

    if (x > y) | (z > w)
        return false
    end

    return true
end

"""
    the fout t_ vectors are assembled iteratively at each step of the tree by
    adding just the new neighbours that are introduced by the latest pair added
    to the partial mapping.

    The value of the dict is the depth it was added at, this is used to restore
    the state when backtracking.
"""
function update_t!(s, n, m)

    # tin1
    for sp in pred1(s, n)
        if !haskey(s.tin1, sp)
            s.tin1[sp] = s.depth
        end
    end

    # tin2
    for sp in pred2(s, m)
        if !haskey(s.tin2, sp)
            s.tin2[sp] = s.depth
        end
    end

    # tout1
    for sp in succ1(s, n)
        if !haskey(s.tout1, sp)
            s.tout1[sp] = s.depth
        end
    end

    # tout2
    for sp in succ2(s, m)
        if !haskey(s.tout2, sp)
            s.tout2[sp] = s.depth
        end
    end

    return
end

"""
Restore the state to what it was before working on this node of the SSR Remove
the last added pair from the mapping and remove anything from t_* that was added
at this depth.
"""
function restore_state!(s::VF2State)

    for (k, v) in s.tin1 
        if v == s.depth
            delete!(s.tin1, k)
        end
    end

    for (k, v) in s.tin2 
        if v == s.depth
            delete!(s.tin2, k)
        end
    end

    for (k, v) in s.tout1 
        if v == s.depth
            delete!(s.tout1, k)
        end
    end

    for (k, v) in s.tout2 
        if v == s.depth
            delete!(s.tout2, k)
        end
    end

    return
end

function vf2match(s)::Vector{Dict{Symbol, Symbol}}

    if s.depth > min(richness(s.g1), richness(s.g2))
        error("You've recursed deeper than you should have.")
    end

    if richness(s.g1) > richness(s.g2)
        error("A subgraph must be smaller than the graph you're searching in.")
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

        # I am not reusing state to nearly the degree I could be.        
        new_mapping = copy(s.current_mapping)
        new_mapping[n] = m

        snew = VF2State(
            s.depth + 1,
            s.g1,
            s.g2,
            s.succ1,
            s.succ2,
            s.pred1,
            s.pred2,
            new_mapping,
            s.tin1,
            s.tout1,
            s.tin2,
            s.tout2,
        );

        update_t!(snew, n, m)
        append!(matches, vf2match(snew))
    end

    restore_state!(s)

    return unique(matches)
end