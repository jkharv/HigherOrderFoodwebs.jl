# HigherOrderFoodwebs

# Model Semantics

Annotated hypergraphs provide a _syntax_ for labeling the role that a species
plays in an interaction. The _semantics_ of what it entails for a species to
play that role depends on what we're modeling. This produced some difficulty in
planning the API for this package as we can't know ahead of time what operations
make sense for arbitrary modifiers. For example, the concept of nodes being
"neighbours" to each other may not make sense between any arbitrary pairing of
roles. If your model includes parasites as modifiers of predator-prey
interactions, making prey easier to catch, would it make sense for the predator
to be a "neighbour" to the parasites of it's prey? Deciding that is a matter for
the you, not us.

Because this package is dedicated to food webs, we make one imposition on the
semantics of the model which made designing this API significantly easier: Each
`AnnotatedHyperedge` represents a flow of biomass from an `:object` to a
`:subject`. Functions in this package assume (and enforce) the presence of
exactly one object and one subject in each interaction. As such, this isn't a
completely domain-agnostic implementation of annotated hypergraphs, this package
would be ill-suited if that's what you need.

We use the term subject and object rather than consumer and resource to be a
little more general. Flows of biomass can take more forms that consumer resource
interactions. Spatial flows of biomass are possible, in which case the object
would be a source population and the subject would be a sink population of the
same species. We could also consider intraspecific dynamics to be a flow of
biomass within a population; in this case the subject and object are the same
species. In this package, we adopt the convention of explicitly including
self-loops in the network to represent intraspecific dyanmics.

# Note on API

We aim for an API that conforms as closely as possible to the API of
[SpeciesInteractionNetworks.jl](https://poisotlab.github.io/SpeciesInteractionNetworks.jl).
However, The added complexity of annotated hypergraphs does necessitate some
divergences from their API. Some elements of their API are not implemented on
`AnnotatedHypergraph`. In still other instances, our API may differ slightly
from that of SpeciesInteractionNetworks.jl. As best as possible, those
differences are noted in the documentation for functions, and we offer a general
summary here:

* Functions that return interactions will return `AnnotatedHyperedge` or
  `Vector{AnnotatedHyperedge}` instead of `Tuple`s of species as in 
  SpeciesInteractionNetworks.jl

* Many functions such as `predecessors`, `successors`, `neighbors`,
  `trophic_level` ignore the presence of any modifier species on an interaction.


# References

Chodrow, P. and Mellor, A. 2020. Annotated hypergraphs: models and applications. - 
Appl Netw Sci 5: 9.
