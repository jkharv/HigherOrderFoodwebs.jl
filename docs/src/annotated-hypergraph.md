
# Annotated Hypergraphs

## Creating an Annotated Hypergraph

```julia
using SpeciesInteractionNetwors
using HigherOrderFoodwebs

web = structuralmodel(NicheModel, 30, 0.3)
web = AnnotatedHypergraph(web)

```



# API Listing

```@autodocs
Modules = [AnnotatedHypergraphs]
Private = false
```