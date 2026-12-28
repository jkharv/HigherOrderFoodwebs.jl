function SpeciesInteractionNetworks.findmotif(
    motif::AnnotatedHypergraph, 
    web::AnnotatedHypergraph
    )

    s = VF2State(motif, web)
    return vf2match!(s, 1)
end