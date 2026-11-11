using Test
using LinearAlgebra
using Random
using SparseArrays
include(joinpath(@__DIR__, "..", "src", "NonnegativeMatrixClustering.jl"))
using .NonnegativeMatrixClustering

BLAS.set_num_threads(1)

@testset "Ciljna funkcija i skaliranje" begin
    rng = MersenneTwister(7)
    W, H = rand(rng, 12, 3), rand(rng, 3, 9)
    A = sprand(rng, 12, 9, 0.5)
    @test reconstruction_loss(A, W, H) ≈ sum(abs2, A - W * H) / 2
    factors = normalize_factors(W, H)
    @test factors.W * factors.H ≈ W * H
    @test vec(sum(abs2, factors.W; dims=1)) ≈ ones(3)
    scaledW, scaledH = W * Diagonal([2, 0.1, 4]), Diagonal([0.5, 10, 0.25]) * H
    @test topic_assignments(W, H) == topic_assignments(scaledW, scaledH)
end

@testset "NMF: silazak, točno rješenje, rijetki ulaz" begin
    rng = MersenneTwister(11)
    W0, H0 = rand(rng, 15, 3) .+ 0.1, rand(rng, 3, 12) .+ 0.1
    A = W0 * H0
    for method in (:mu, :hals)
        exact = nmf(A, 3; method, W0, H0, maxiter=5, tol=0)
        @test norm(A - exact.W * exact.H) / norm(A) < 1e-12
        fit = nmf(A, 3; method, rng=MersenneTwister(2), maxiter=800, tol=0)
        @test all(isfinite, fit.W) && all(isfinite, fit.H)
        @test minimum(fit.W) >= 0 && minimum(fit.H) >= 0
        @test all(diff(fit.losses) .<= 1e-10 * sum(abs2, A))
        @test fit.relative_error < 0.025
        @test fit.relative_error ≈ norm(A - fit.W * fit.H) / norm(A) atol=1e-10
        densefit = nmf(A, 3; method, rng=MersenneTwister(5), maxiter=20, tol=0)
        sparsefit = nmf(sparse(A), 3; method, rng=MersenneTwister(5), maxiter=20, tol=0)
        @test densefit.W * densefit.H ≈ sparsefit.W * sparsefit.H
        @test W0 * H0 == A
    end
    rankone = [1.0, 2, 4] * [2.0, 1, 3, 5]'
    for method in (:mu, :hals)
        fit = nmf(rankone, 1; method, maxiter=10)
        @test norm(rankone - fit.W * fit.H) / norm(rankone) < 1e-12
    end
    @test_throws ArgumentError nmf([-1.0 2; 3 4], 1)
    @test_throws ArgumentError nmf(zeros(3, 3), 1)
    @test_throws ArgumentError nmf(ones(3, 3), 4)
    @test_throws ArgumentError nmf(ones(3, 3), 1; method=:unknown)
    @test_throws DimensionMismatch nmf(ones(3, 3), 1; W0=ones(2, 1))
end

@testset "TF-IDF i oznake" begin
    counts = sparse([2.0 0 0; 1 1 0; 0 2 0])
    original = copy(counts)
    A = tfidf(counts)
    weighted = [2(log(4/2)+1) 0 0; log(4/3)+1 log(4/3)+1 0; 0 2(log(4/2)+1) 0]
    weighted[:, 1] ./= norm(weighted[:, 1])
    weighted[:, 2] ./= norm(weighted[:, 2])
    @test Matrix(A) ≈ weighted
    @test counts == original
    @test all(isfinite, nonzeros(A))
    @test A[:, 3] == zeros(3)
    labels, permuted = [1, 1, 2, 2], [2, 2, 1, 1]
    @test clustering_scores(labels, permuted) == (; ari=1.0, nmi=1.0)
    @test clustering_scores(labels, [1, 2, 1, 2]).ari ≈ -0.5
    @test clustering_scores(labels, [1, 2, 1, 2]).nmi ≈ 0.0 atol=1e-14
    @test clustering_scores(ones(Int, 4), ones(Int, 4)).nmi == 1.0
    @test contingency(labels, permuted) == [0 2; 2 0]
end
