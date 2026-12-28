using JLD2
using Test
using HigherOrderFoodwebs
using SpeciesInteractionNetworks

@testset verbose=true "HigherOrderFoodwebs" begin 

@testset "VF2" begin
    include("vf2.jl")
end

@testset "Basic Test" begin
    
end

end