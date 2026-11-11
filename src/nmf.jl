stored_values(A::AbstractMatrix) = A
stored_values(A::SparseMatrixCSC) = nonzeros(A)

function check_nonnegative(A, name)
    all(x -> isfinite(x) && x >= 0, stored_values(A)) ||
        throw(ArgumentError("$name mora sadržavati konačne nenegativne vrijednosti."))
end

function loss_from_grams(A, W, H, normA2, AHt, HHt)
    residual2 = normA2 - 2dot(W, AHt) + dot(W' * W, HHt)
    if residual2 <= sqrt(eps(Float64)) * normA2
        # Blizu točnog rješenja Gramov izraz gubi znamenke zbog oduzimanja.
        residual2 = sum(sum(abs2, A[:, columns] - W * H[:, columns])
                        for columns in Iterators.partition(axes(A, 2), 128))
    end
    residual2 / 2
end

reconstruction_loss(A, W, H) = loss_from_grams(A, W, H, sum(abs2, A), A * H', H * H')

function normalize_factors(W, H)
    scales = vec(sqrt.(sum(abs2, W; dims=1)))
    scales = ifelse.(iszero.(scales), 1.0, scales)
    (; W=W ./ scales', H=H .* scales)
end

function topic_assignments(W, H)
    factors = normalize_factors(W, H)
    [argmax(column) for column in eachcol(factors.H)]
end

function mu_step!(A, W, H)
    H .*= (W' * A) ./ max.((W' * W) * H, eps(Float64))
    AHt, HHt = A * H', H * H'
    W .*= AHt ./ max.(W * HHt, eps(Float64))
    AHt, HHt
end

function hals_step!(A, W, H)
    WtA, WtW = W' * A, W' * W
    for r in axes(H, 1)
        iszero(WtW[r, r]) && continue
        @views H[r, :] .= max.(0.0, H[r, :] .+
            (WtA[r, :] .- vec(WtW[r:r, :] * H)) ./ WtW[r, r])
    end
    AHt, HHt = A * H', H * H'
    for r in axes(W, 2)
        iszero(HHt[r, r]) && continue
        @views W[:, r] .= max.(0.0, W[:, r] .+
            (AHt[:, r] .- W * HHt[:, r]) ./ HHt[r, r])
    end
    AHt, HHt
end

"""
    nmf(A, k; method=:mu, rng=MersenneTwister(0), maxiter=300, tol=1e-6,
        W0=nothing, H0=nothing)

Minimizira ½‖A − WH‖²_F metodom :mu ili :hals. Ulazne faktore kopira.
Zaustavlja se pri maloj relativnoj promjeni cilja; to nije potvrda
stacionarnosti ni globalnog minimuma. `times` i `losses` uključuju početno stanje.
"""
function nmf(A::AbstractMatrix, k::Integer; method=:mu, rng=MersenneTwister(0),
             maxiter=300, tol=1e-6, W0=nothing, H0=nothing)
    m, n = size(A)
    1 <= k <= min(m, n) || throw(ArgumentError("Nevaljan broj tema k."))
    method in (:mu, :hals) || throw(ArgumentError("Metoda mora biti :mu ili :hals."))
    maxiter >= 1 || throw(ArgumentError("maxiter mora biti pozitivan."))
    isfinite(tol) && tol >= 0 || throw(ArgumentError("tol mora biti konačan i nenegativan."))
    check_nonnegative(A, "A")
    normA2 = sum(abs2, A)
    normA2 > 0 || throw(ArgumentError("A ne smije biti nulmatrica."))
    W = isnothing(W0) ? rand(rng, m, k) .+ 0.01 : Matrix{Float64}(W0)
    H = isnothing(H0) ? rand(rng, k, n) .+ 0.01 : Matrix{Float64}(H0)
    size(W) == (m, k) && size(H) == (k, n) || throw(DimensionMismatch("Dimenzije W0 i H0."))
    check_nonnegative(W, "W0")
    check_nonnegative(H, "H0")
    # Jednako početno skaliranje za obje metode, bez promjene zadanih faktora.
    if isnothing(W0) && isnothing(H0)
        scale = sqrt(dot(W, A * H') / dot(W' * W, H * H'))
        W .*= scale
        H .*= scale
    end
    losses = [reconstruction_loss(A, W, H)]
    times = [0.0]
    update! = method === :mu ? mu_step! : hals_step!
    stopping_reason = :maxiter
    started = time_ns()
    for iteration in 1:maxiter
        AHt, HHt = update!(A, W, H)
        loss = loss_from_grams(A, W, H, normA2, AHt, HHt)
        isfinite(loss) || error("NMF je proizveo nekonačnu vrijednost cilja.")
        push!(losses, loss)
        push!(times, (time_ns() - started) / 1e9)
        decrease = losses[end-1] - loss
        if tol > 0 && 0 <= decrease <= tol * max(losses[end-1], eps(Float64) * normA2)
            stopping_reason = :relative_loss_change
            break
        end
    end
    factors = normalize_factors(W, H)
    (; factors..., losses, times, iterations=length(losses)-1, stopping_reason,
       relative_error=sqrt(2last(losses) / normA2))
end
