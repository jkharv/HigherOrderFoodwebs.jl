"""
    generality(web::AnnotatedHyperedge, sp::T) where {T}

Returns the number of interactions in `web` in which `sp` plays the role of
`:subject`
"""
function SpeciesInteractionNetworks.generality(
    web::AnnotatedHypergraph, 
    sp::T) where {T}

    d = filter(x -> (subject(x) == sp) & (object(x) ≠ sp), interactions(web))

    return length(d)
end

"""
    generality(web::AnnotatedHyperedge, sp::T) where {T}

Returns the number of interactions in `web` in which `sp` plays the role of
`:object`
"""
function SpeciesInteractionNetworks.vulnerability(
    web::AnnotatedHypergraph, sp::T) where {T}

    d = filter(x -> (object(x) == sp) & (subject(x) ≠ sp), interactions(web))

    return length(d)
end

"""
    generality(web::AnnotatedHyperedge, sp::T) where {T}

Returns the number of interactions in `web` in which `sp` plays the role of
`:object` or `:subject`
"""
function SpeciesInteractionNetworks.degree(
    web::AnnotatedHypergraph, sp::T) where {T}

    return generality(web, sp) + vulnerability(web, sp)
end

"""
    generality(web::AnnotatedHypergraph)

Returns a `Dict{Symbol, Int64}` which contains the generality of each species in
`web`.
"""
function SpeciesInteractionNetworks.generality(web::AnnotatedHypergraph)

    Dict([sp => generality(web, sp) for sp in species(web)])
end

"""
    vulnerability(web::AnnotatedHypergraph)

Returns a `Dict{Symbol, Int64}` which contains the vulnerability of each species
in `web`.
"""
function SpeciesInteractionNetworks.vulnerability(N::AnnotatedHypergraph)
    
    Dict([sp => vulnerability(N, sp) for sp in species(N)])
end

"""
    degree(web::AnnotatedHypergraph)

Returns a `Dict{Symbol, Int64}` which contains the degree of each species in
`web`.
"""
function SpeciesInteractionNetworks.degree(N::AnnotatedHypergraph)

    Dict([sp => degree(N, sp) for sp in species(N)])
end