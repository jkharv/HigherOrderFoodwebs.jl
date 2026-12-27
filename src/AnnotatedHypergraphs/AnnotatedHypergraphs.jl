"""
# AnnotatedHypergraphs

The purpose of this module is to house an implementation of Annotated
Hypergraphs (called `AnnotatedHypergraph`) with an interface as similar as
possible to that of
[SpeciesInteractionNetworks.jl](https://poisotlab.github.io/SpeciesInteractionNetworks.jl).

This covers just the basic interface. Many of the things that can be done to a
`SpeciesInteractionNetwork` may not be implemented in this module (or elsewhere
in `HigherOrderFoodwebs.jl`).
"""
module AnnotatedHypergraphs

using SpeciesInteractionNetworks

include("types.jl")
export AnnotatedHyperedge, AnnotatedHypergraph

include("interface.jl")
export species, richness, interactions
export isloop
export role, roles, has_role, with_role, subject, object, modifiers

include("degree.jl")
export degree
export generality, vulnerability

include("neighbours.jl")
export successors, predecessors, neighbors

include("pretty_printing.jl")

end