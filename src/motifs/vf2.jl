#=
Jake Harvey <jacob.harvey@mail.mcgill.ca>

This is an implementation of the VF2 algorithm for solving the subgraph
isomorphism problem.

Besides the VF2 paper, I also looked at the implementations in networkx and
Graphs.jl as references. These are particularily useful as the paper describes
an algrorithm which only finds _induced_ subgraphs. There are pretty simple ways
for modifying this to find non-induced subgraphs (as well as dealing better with
self loops) which are employed by these packages, but I don't seem to see them
documented elsewhere. I'll try my best to make sure I document them well here.

# References

    Cordella, L. P., Foggia, P., Sansone, C. and Vento, M. 2004. A (sub)graph
    isomorphism algorithm for matching large graphs. - IEEE Transactions on
    Pattern Analysis and Machine Intelligence 26: 1367–1372.

    Aric A. Hagberg, Daniel A. Schult and Pieter J. Swart, “Exploring network
    structure, dynamics, and function using NetworkX”, in Proceedings of the 7th
    Python in Science Conference (SciPy2008), Gäel Varoquaux, Travis Vaught, and
    Jarrod Millman (Eds), (Pasadena, CA USA), pp. 11–15, Aug 2008

    https://github.com/JuliaGraphs/Graphs.jl
=#

"""
Maintains the state of the VF2 algorithm. This data is passed in recursive
calls to vf2match! and is modified at each step until a mapping is found.
It's state is reset whenever the algorithm backtracks.
"""
struct VF2State

    """The small graph you're searching _for_"""
    g1::AnnotatedHypergraph
    """The large graph your searching _in_"""
    g2::AnnotatedHypergraph

    """Precomputed successors for each species in g1"""
    succ1::Vector{Vector{Int64}}
    """Precomputed successors for each species in g2"""
    succ2::Vector{Vector{Int64}}
    """Precomputed predecessor for each species in g1"""
    pred1::Vector{Vector{Int64}}
    """Precomputed predecessor for each species in g2"""
    pred2::Vector{Vector{Int64}}

    """core1[i] indicates the node in g2 to which node i in g1 is mapped"""
    core1::Vector{Int64}
    """core2[i] indicates the node in g1 to which node i in g2 is mapped"""
    core2::Vector{Int64}

    """
    tin1[i] is nonzero if node i in g1 is in the partial mapping or a predecessor
    of a node in the partial mapping
    """
    tin1::Vector{Int64}
    """
    tout1[i] is nonzero if node i in g1 is in the partial mapping or a successor 
    of a node in the partial mapping
    """
    tout1::Vector{Int64}
    
    """
    tin2[i] is nonzero if node i in g2 is in the partial mapping or a predecessor 
    of a node in the partial mapping
    """
    tin2::Vector{Int64}
    """
    tin2[i] is nonzero if node i in g2 is in the partial mapping or a successor
    of a node in the partial mapping
    """
    tout2::Vector{Int64}
end

function VF2State(g1, g2)

    if richness(g1) > richness(g2)
        error("A subgraph must be smaller than the graph you're searching in.")
    end

    # Precompute the neighbours in these next few blocks.
    succ1 = [Vector{Int64}() for i in 1:richness(g1)]
    for (i, sp) in (enumerate ∘ species)(g1)
        for s in successors(g1, sp)
            j = findfirst(x-> s == x, species(g1))
            push!(succ1[i], j)
        end
    end

    succ2 = [Vector{Int64}() for i in 1:richness(g2)]
    for (i, sp) in (enumerate ∘ species)(g2)
        for s in successors(g2, sp)
            j = findfirst(x-> s == x, species(g2))
            push!(succ2[i], j)
        end
    end

    pred1 = [Vector{Int64}() for i in 1:richness(g1)]
    for (i, sp) in (enumerate ∘ species)(g1)
        for s in predecessors(g1, sp)
            j = findfirst(x-> s == x, species(g1))
            push!(pred1[i], j)
        end
    end

    pred2 = [Vector{Int64}() for i in 1:richness(g2)]
    for (i, sp) in (enumerate ∘ species)(g2)
        for s in predecessors(g2, sp)
            j = findfirst(x-> s == x, species(g2))
            push!(pred2[i], j)
        end
    end

    return VF2State(
        g1,
        g2,
        succ1,
        succ2,
        pred1, 
        pred2,
        zeros(Int64, richness(g1)), # core1
        zeros(Int64, richness(g2)), # core2
        zeros(Int64, richness(g1)), # tin1
        zeros(Int64, richness(g1)), # tout1
        zeros(Int64, richness(g2)), # tin1
        zeros(Int64, richness(g2)), # tout2
    );
end

# These helpers mostly return vectors of indices of species. Thinking in terms
# of lists of species present in each set and using julia set functions makes
# things a little easier to think about, but is less efficient than looping and
# testing for some combination of set membership criteria. These should all be 
# phased out later.

#
# Accessors for neighours
#

function succ1(s::VF2State, sp::Int64)::Vector{Int64}
    return s.succ1[sp]
end

function succ2(s::VF2State, sp::Int64)::Vector{Int64}
    return s.succ2[sp]
end

function pred1(s::VF2State, sp::Int64)::Vector{Int64}
    return s.pred1[sp]
end

function pred2(s::VF2State, sp::Int64)::Vector{Int64}
    return s.pred2[sp]
end

#
# Accessors for t*
#

function tin1(s::VF2State)::Vector{Int64}

    return setdiff(findall(!iszero, s.tin1), core1(s))
end

function tin2(s::VF2State)::Vector{Int64}

    return setdiff(findall(!iszero, s.tin2), core2(s))
end

function tout1(s::VF2State)::Vector{Int64}

    return setdiff(findall(!iszero, s.tout1), core1(s))
end

function tout2(s::VF2State)::Vector{Int64}

    return setdiff(findall(!iszero, s.tout2), core2(s))
end

#
# Accessors for core*
#

function core1(s::VF2State)::Vector{Int64}

    return findall(!iszero, s.core1)
end

function core2(s::VF2State)::Vector{Int64}

    return findall(!iszero, s.core2)
end


"""
    candidate_pairs(s::VF2State)::Vector{Tuple{Int64, Int64}}

Return a vector of the node pairing that are candidates for addition to the
partial mapping.

There's a thing in the paper about a total ordering over the nodes of the
motif that can be used to make this algorithm produce no duplicate
matchings. Basically this function should ignore candidates when a smaller
node of the motif is already in the candidate set. I still need to do that.
"""
function candidate_pairs(s::VF2State)::Vector{Tuple{Int64, Int64}}

    # First case:
    # Check for candidate pairs among successor nodes of the partial mapping.
    to1 = tout1(s)
    to2 = tout2(s)
    if !isempty(to1) & !isempty(to2)
        return (vec ∘ collect ∘ Iterators.product)(to1, to2)
    end

    # Second case:
    # Check for candidate pairs among predecessor nodes of the partial mapping.
    ti1 = tin1(s)
    ti2 = tin2(s)
    if !isempty(ti1) & !isempty(ti2)
        return (vec ∘ collect ∘ Iterators.product)(ti1, ti2)
    end

    # This final case is reached when one of the graphs is non connected 
    # from the current state. The candidates are all nodes not already 
    # in the partial mapping.
    all1 = setdiff(collect(1:richness(s.g1)), core1(s))
    all2 = setdiff(collect(1:richness(s.g2)), core2(s))

    return (vec ∘ collect ∘ Iterators.product)(all1, all2)
end

"""
    isfeasible_pred(s::VF2State, n::Int64, m::Int64)::Bool

The first of five feasiblity checks on whether the candidate pair (n, m) is a
valid addition to the partial mapping.


The second for-block in this function is currently disabled. This block, in
part, enforces that g1 only matches to _induced_ subgraphs of g2. I'm only 
interested in matching non-induced subgraphs. I've left the code here in case I
want to generalize this later and add a user accessible switch.
"""
@inline function isfeasible_pred(s::VF2State, n::Int64, m::Int64)::Bool

    # For each predecessor nprime of n in the partial mapping, the corresponding
    # mprime is a predecessor of m. And vice versa.
    for nprime in pred1(s, n)
        if s.core1[nprime] != 0
            found = false
            for mprime in pred2(s, m)
                if s.core1[nprime] == mprime
                    found = true
                    continue
                end
            end

            if !found
                return false
            end
        end
    end
    
    # This second part of F pred is apparently what enforces induced subgraphs only
    if false 
        for mprime in pred2(s, m)
            if s.core2[mprime] != 0
                found = false
                for nprime in pred1(s, n)
                    if s.core2[mprime] == nprime
                        found = true
                        continue
                    end
                end

                if !found
                    return false
                end
            end
        end
    end

    return true
end

"""
    isfeasible_succ(s::VF2State, n::Int64, m::Int64)::Bool

The second of five feasiblity checks on whether the candidate pair (n, m) is a
valid addition to the partial mapping.

The second for-block in this function is currently disabled. This block, in
part, enforces that g1 only matches to _induced_ subgraphs of g2. I'm only 
interested in matching non-induced subgraphs. I've left the code here in case I
want to generalize this later and add a user accessible switch.
"""
@inline function isfeasible_succ(s::VF2State, n::Int64, m::Int64)::Bool

    # For each sucessor nprime of n in the partial mapping, the corresponding
    # mprime is a sucessor of m. And vice versa.
    for nprime in succ1(s, n)
        if s.core1[nprime] != 0
            found  = false
            for mprime in succ2(s, m)
                if s.core1[nprime] == mprime
                    found = true
                    continue
                end
            end

            if !found
                return false
            end
        end        
    end

    # This second part of F pred is apparently what enforces induced subgraphs only
    if false
        for mprime in succ2(s, m)
            if s.core2[mprime] != 0
                found  = false
                for nprime in succ1(s, n)
                    if s.core2[mprime] == nprime
                        found = true
                        continue
                    end
                end
            
                if !found
                    return false
                end
            end
        end
    end

    return true
end

"""
    isfeasible_in(s::VF2State, n::Int64, m::Int64)::Bool

Third of five feasiblity checks. `isfeasible_pred` and `isfeasible_succ` where
sufficient to ensure that (n,m) are a valid addition to the partial mapping. 
This check avoids inclusion of (n,m) if it would lead to future states that
dead-end before completing the mapping.
"""
@inline function isfeasible_in(s::VF2State, n::Int64, m::Int64)::Bool

    x, y = 0, 0
    for nprime in succ1(s, n)
        if (s.tin1[nprime] != 0) && (s.core1[nprime] == 0)
            x += 1
        end
    end
    for mprime in succ2(s, m)
        if (s.tin2[mprime] != 0) && (s.core2[mprime] == 0)
            y += 1
        end
    end

    if x > y
        return false
    end

    x, y = 0, 0
    for nprime in pred1(s, n)
        if (s.tin1[nprime] != 0) && (s.core1[nprime] == 0)
            x += 1
        end
    end
    for mprime in pred2(s, m)
        if (s.tin2[mprime] != 0) && (s.core2[mprime] == 0)
            y += 1
        end
    end

    if x > y
        return false
    end

    return true
end

"""
    isfeasible_out(s::VF2State, n::Int64, m::Int64)::Bool

Fourth of five feasiblity checks. `isfeasible_pred` and `isfeasible_succ` where
sufficient to ensure that (n,m) are a valid addition to the partial mapping. 
This check avoids inclusion of (n,m) if it would lead to future states that
dead-end before completing the mapping.
"""
@inline function isfeasible_out(s::VF2State, n::Int64, m::Int64)::Bool

    x, y = 0, 0
    for nprime in succ1(s, n)
        if (s.tout1[nprime] != 0) && (s.core1[nprime] == 0)
            x += 1
        end
    end
    for mprime in succ2(s, m)
        if (s.tout2[mprime] != 0) && (s.core2[mprime] == 0)
            y += 1
        end
    end

    if x > y
        return false
    end

    x, y = 0, 0
    for nprime in pred1(s, n)
        if (s.tout1[nprime] != 0) && (s.core1[nprime] == 0)
            x += 1
        end
    end
    for mprime in pred2(s, m)
        if (s.tout2[mprime] != 0) && (s.core2[mprime] == 0)
            y += 1
        end
    end

    if x > y
        return false
    end

    return true
end

"""
    isfeasible_new(s::VF2State, n::Int64, m::Int64)::Bool

Final feasiblity check. This also prunes future search space. Currently, this
always returns true as this check would prevent us matching with non-induced
subgraphs.
"""
@inline function isfeasible_new(s::VF2State, n::Int64, m::Int64)::Bool

    return true
end

"""
    isfeasible(s::VF2State, n::Int64, m::Int64)::Bool

Checks all five feasiblity rules for inclusion of (n,m) in the partial mapping.
"""
function isfeasible(s::VF2State, n::Int64, m::Int64)::Bool

    # The overall feasiblity rule comprises 5 sub rules: the first two check
    # consistency of the partial mapping formed by addition of the candidate
    # pair, the others attempt to prune the future search space.

    return isfeasible_pred(s, n, m) &&
           isfeasible_succ(s, n, m) &&
           isfeasible_in(s, n, m)   &&
           isfeasible_out(s, n, m)  &&
           isfeasible_new(s, n, m)
end

"""
    update_state!(s, depth, n, m)

Update the state `s`, to include (n,m) in the partial mapping. This also updates
the t* vectors to include nodes that are newly made neighbours to the species in
partial mapping.
"""
function update_state!(s, depth, n, m)
    
    s.core1[n] = m
    s.core2[m] = n

    # tin1
    for sp in pred1(s, n)
        if s.tin1[sp] == 0
            s.tin1[sp] = depth
        end
    end

    # tin2
    for sp in pred2(s, m)
        if s.tin2[sp] == 0
            s.tin2[sp] = depth
        end
    end

    # tout1
    for sp in succ1(s, n)
        if s.tout1[sp] == 0
            s.tout1[sp] = depth
        end
    end

    # tout2
    for sp in succ2(s, m)
        if s.tout2[sp] == 0
            s.tout2[sp] = depth
        end
    end

    return
end

"""
    restore_state!(s::VF2State, depth, n, m)

Restore the state by removing (n,m) from the partial mapping and removing
changes to the t* vectors that are made at the depth indicate by `depth`.
"""
function restore_state!(s::VF2State, depth, n, m)

    s.core1[n] = 0
    s.core2[m] = 0

    for i in eachindex(s.tin1)
        if s.tin1[i] == depth
            s.tin1[i] = 0
        end
    end

    for i in eachindex(s.tin2)
        if s.tin2[i] == depth
            s.tin2[i] = 0
        end
    end

    for i in eachindex(s.tout1)
        if s.tout1[i] == depth
            s.tout1[i] = 0
        end
    end

    for i in eachindex(s.tout2)
        if s.tout2[i] == depth
            s.tout2[i] = 0
        end
    end

    return
end

"""
    vf2match!(s, depth = 1)::Vector{Vector{Int64}}

Perform the VF2 matching procedure on the state `s`
"""
function vf2match!(s, depth = 1)::Vector{Vector{Int64}}

    if depth > richness(s.g1) + 1
        error("You've recursed deeper than you should have.")
    end

    # Check if we're done
    # Every node in the small graph is paired to something.
    if count(!iszero, s.core1) == richness(s.g1)
        return [copy(s.core1)]
    end

    candidates = candidate_pairs(s)
    filter!(x -> isfeasible(s, first(x), last(x)), candidates)

    if isempty(candidates)
        return Vector{Vector{Int64}}() 
    end

    matches = Vector{Vector{Int64}}()

    for (n, m) in candidates
        update_state!(s, depth, n, m)
        append!(matches, vf2match!(s, depth + 1))
        restore_state!(s, depth, n, m)
    end
    
    return matches
end