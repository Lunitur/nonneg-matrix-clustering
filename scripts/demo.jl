using LinearAlgebra, Random, Printf
include(joinpath(@__DIR__, "..", "src", "NonnegativeMatrixClustering.jl"))
using .NonnegativeMatrixClustering

BLAS.set_num_threads(1)
seed = isempty(ARGS) ? 6 : parse(Int, only(ARGS))
bbc = load_bbc()
A = tfidf(bbc.counts)
fit = nmf(A, 5; method=:hals, rng=MersenneTwister(seed))
groups = topic_assignments(fit.W, fit.H)

println("BBC · $(size(A, 2)) članaka · HALS · k = 5 · sjeme = $seed")
for (r, terms) in enumerate(top_terms(fit.W, bbc.terms; count=5))
    println("Tema $r   ", join(terms, ", "))
end

titles = load_bbc_texts()
for id in ("business.006", "politics.006")
    j = only(findall(==(id), bbc.documents))
    weights = fit.H[:, j] ./ sum(fit.H[:, j])
    println("\n", first(split(titles[id], '\n')), "  [", id, "]")
    for r in sortperm(weights; rev=true)[1:2]
        @printf("  Tema %d   %.2f %%\n", r, 100weights[r])
    end
    println("  Grupa: ", groups[j], "   BBC: ", bbc.categories[bbc.labels[j]])
end
scores = clustering_scores(bbc.labels, groups)
@printf("\nCijeli korpus   ARI %.4f   NMI %.4f   (%d iteracija)\n",
        scores.ari, scores.nmi, fit.iterations)
