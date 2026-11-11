function contingency(labels, predicted; classes=maximum(labels), k=maximum(predicted))
    length(labels) == length(predicted) || throw(DimensionMismatch("Broj oznaka."))
    table = zeros(Int, classes, k)
    for (label, cluster) in zip(labels, predicted)
        table[label, cluster] += 1
    end
    table
end

"""ARI i NMI = 2I(C;K)/(H(C)+H(K)); ne ovise o imenovanju grupa."""
function clustering_scores(labels, predicted)
    length(labels) == length(predicted) && !isempty(labels) ||
        throw(ArgumentError("Potrebni su jednako dugi neprazni vektori oznaka."))
    nmi = length(unique(labels)) == length(unique(predicted)) == 1 ? 1.0 :
          Clustering.mutualinfo(labels, predicted; normed=true)
    (; ari=first(Clustering.randindex(labels, predicted)), nmi)
end

function top_terms(W, terms; count=10)
    [terms[sortperm(column; rev=true)[1:min(count, length(terms))]] for column in eachcol(W)]
end

"""
Uspoređuje MU, HALS i k-means. Svaki par (k, seed) daje istu inicijalizaciju
MU-u i HALS-u. Reprezentativni rezultat bira se najmanjim ciljem, bez oznaka.
Vrijeme uključuje inicijalizaciju i faktorizaciju, a isključuje evaluaciju.
"""
function run_experiments(A, labels; ks=[3, 5, 8, 10], seeds=1:10, maxiter=300, tol=1e-6)
    length(labels) == size(A, 2) || throw(DimensionMismatch("Broj oznaka i dokumenata."))
    sample = A[:, 1:min(40, size(A, 2))]
    for method in (:mu, :hals)
        nmf(sample, min(2, minimum(size(sample))); method, maxiter=2)
    end
    # Clustering.jl ažurira centre skalarnim pristupom; gusta kopija izbjegava
    # skupe pretrage rijetkih stupaca pri svakom pristupu elementu.
    kmeans_data = Matrix(A)
    Clustering.kmeans(Matrix(sample), min(2, size(sample, 2)); maxiter=2, rng=MersenneTwister(0))
    rows = NamedTuple[]
    best = Dict{Tuple{Symbol,Int},Any}()
    normA2 = sum(abs2, A)
    for k in ks, seed in seeds, method in (:mu, :hals, :kmeans)
        rng = MersenneTwister(seed)
        if method === :kmeans
            seconds = @elapsed fit = Clustering.kmeans(kmeans_data, k; rng, maxiter, tol)
            assignments = fit.assignments
            result = (; W=fit.centers, assignments, iterations=fit.iterations,
                       stopping_reason=fit.converged ? :relative_loss_change : :maxiter,
                       relative_error=sqrt(fit.totalcost / normA2),
                       losses=[fit.totalcost / 2])
        else
            seconds = @elapsed result = nmf(A, k; method, rng, maxiter, tol)
            assignments = topic_assignments(result.W, result.H)
            result = merge(result, (; assignments))
        end
        scores = clustering_scores(labels, assignments)
        push!(rows, (; method=String(method), k, seed, scores...,
                      relative_error=result.relative_error, loss=last(result.losses),
                      seconds, iterations=result.iterations,
                      groups=length(unique(assignments)), stopping_reason=String(result.stopping_reason)))
        key = (method, k)
        if !haskey(best, key) || last(result.losses) < last(best[key].fit.losses)
            best[key] = (; seed, fit=result)
        end
        println("$(rpad(String(method), 6)) k=$k seed=$seed: ARI=$(round(scores.ari; digits=3)), " *
                "NMI=$(round(scores.nmi; digits=3)), $(round(seconds; digits=2)) s")
        flush(stdout)
    end
    (; rows, best)
end

function summarize_runs(rows)
    groups = unique((row.method, row.k) for row in rows)
    map(groups) do (method, k)
        group = filter(row -> row.method == method && row.k == k, rows)
        (; method, k, runs=length(group),
           ari_mean=mean(row.ari for row in group),
           ari_std=length(group) > 1 ? std(row.ari for row in group) : 0.0,
           nmi_mean=mean(row.nmi for row in group),
           nmi_std=length(group) > 1 ? std(row.nmi for row in group) : 0.0,
           error_mean=mean(row.relative_error for row in group),
           seconds_median=median([row.seconds for row in group]),
           iterations_median=median([row.iterations for row in group]))
    end
end

function write_results(path, rows)
    isempty(rows) && throw(ArgumentError("Nema rezultata za spremanje."))
    mkpath(dirname(path))
    open(path, "w") do io
        println(io, join(string.(keys(first(rows))), ','))
        for row in rows
            println(io, join(values(row), ','))
        end
    end
    path
end
