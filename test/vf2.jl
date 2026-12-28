@testset "Argument Order" begin 
    x = AnnotatedHypergraph(Unipartite([:sp1, :sp2]), Vector{AnnotatedHyperedge{Symbol}}())    
    y = AnnotatedHypergraph(Unipartite([:sp1, :sp2, :sp3]), Vector{AnnotatedHyperedge{Symbol}}())    

    @test_throws ErrorException findmotif(y, x)
    @test (length ∘ unique ∘ findmotif)(x, y) == 6
end

@testset "Motif Counts" begin

    @load "test-data/vf2-test-data.jld2" graphs motifs motif_counts

    count_all = 0
    count_correct = 0
    for (i, g) in enumerate(graphs)
        for (j, m) in enumerate(motifs)
            testcount = (length ∘ unique ∘ findmotif)(m, g) 
            if testcount - motif_counts[i][j] == 0 
                count_correct += 1
            end
            count_all += 1
        end 
    end

    @test count_correct == count_all
end

@testset "Uniqueness" begin
    
    @load "test-data/vf2-test-data.jld2" graphs motifs motif_counts

    count_unique = 0
    count_all = 0
    for g in graphs
        for m in motifs
            r = findmotif(m, g)
            if length(r) == (length ∘ unique)(r)
                count_unique += 1
            end
            count_all += 1
        end
    end

    @test count_unique == count_all broken=true
end
