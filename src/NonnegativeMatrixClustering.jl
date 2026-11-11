module NonnegativeMatrixClustering

using LinearAlgebra
using Random
using SparseArrays
using Statistics
using Downloads
using SHA
using ZipFile
import Clustering

export nmf, reconstruction_loss, normalize_factors, topic_assignments,
       load_bbc, load_bbc_texts, tfidf, clustering_scores, contingency, top_terms,
       run_experiments, summarize_runs, write_results

include("nmf.jl")
include("data.jl")
include("experiments.jl")

end
