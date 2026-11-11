const BBC_ARCHIVES = (
    bbc=(sha256="976a091f7579f65c20b2738829e63a6cbae988ca7af1d7a4dfadefcefd460ca6",
         categories=["business", "entertainment", "politics", "sport", "tech"]),
    bbcsport=(sha256="f41c3d3c2b39c91af60205efa08933d3f19e6986074d4686393dfced4d50a0a9",
              categories=["athletics", "cricket", "football", "rugby", "tennis"]),
)

function download_verified(filename, expected_hash, directory)
    mkpath(directory)
    path = joinpath(directory, filename)
    if !isfile(path)
        temporary = path * ".part"
        try
            Downloads.download("https://derekgreene.com/datasets/$filename", temporary)
            bytes2hex(open(sha256, temporary)) == expected_hash ||
                error("SHA-256 preuzete arhive ne odgovara očekivanom sadržaju.")
            mv(temporary, path; force=true)
        finally
            isfile(temporary) && rm(temporary)
        end
    end
    bytes2hex(open(sha256, path)) == expected_hash ||
        error("Neispravna arhiva $path; uklonite je i ponovite preuzimanje.")
    path
end

function read_bbc_matrix(text)
    lines = filter(line -> !isempty(line) && !startswith(line, '%'), split(text, '\n'))
    m, n, count = parse.(Int, split(first(lines)))
    length(lines) == count + 1 || error("Broj zapisa u matrici ne odgovara zaglavlju.")
    rows, cols, values = Vector{Int}(undef, count), Vector{Int}(undef, count), Vector{Float64}(undef, count)
    for (i, line) in enumerate(Iterators.drop(lines, 1))
        row, col, value = split(line)
        rows[i], cols[i], values[i] = parse(Int, row), parse(Int, col), parse(Float64, value)
    end
    sparse(rows, cols, values, m, n)
end

"""Učitava provjerenu BBC/BBCSport arhivu; prvi poziv preuzima je u `data/`."""
function load_bbc(; dataset=:bbc, directory=joinpath(@__DIR__, "..", "data"))
    dataset in keys(BBC_ARCHIVES) || throw(ArgumentError("dataset mora biti :bbc ili :bbcsport."))
    archive = ZipFile.Reader(download_verified("$dataset.zip", getproperty(BBC_ARCHIVES, dataset).sha256, directory))
    files = try
        Dict(file.name => read(file, String) for file in archive.files)
    finally
        close(archive)
    end
    counts = read_bbc_matrix(files["$dataset.mtx"])
    terms = split(chomp(files["$dataset.terms"]), '\n')
    documents = split(chomp(files["$dataset.docs"]), '\n')
    lines = filter(line -> !isempty(line) && !startswith(line, '%'), split(files["$dataset.classes"], '\n'))
    pairs = [parse.(Int, split(line)) for line in lines]
    first.(pairs) == collect(0:size(counts, 2)-1) || error("Neusklađen redoslijed oznaka dokumenata.")
    labels = last.(pairs) .+ 1
    size(counts) == (length(terms), length(documents)) || error("Neusklađeni metapodaci.")
    check_nonnegative(counts, "Frekvencije")
    (; counts, terms, documents, labels, categories=getproperty(BBC_ARCHIVES, dataset).categories)
end

"""Izvorni BBC članci, indeksirani identifikatorima iz `bbc.docs`."""
function load_bbc_texts(; directory=joinpath(@__DIR__, "..", "data"))
    checksum = "a351031a62325b3d7ff13146eeb035c22feca8290913b5183d1ff3be35109495"
    archive = ZipFile.Reader(download_verified("bbc-fulltext.zip", checksum, directory))
    try
        Dict(replace(replace(file.name, r"^bbc/|\.txt$" => ""), '/' => '.') => read(file, String)
             for file in archive.files if endswith(file.name, ".txt"))
    finally
        close(archive)
    end
end

"""TF-IDF: tf × [log((n+1)/(df+1))+1], uz L2 normalizaciju stupaca."""
function tfidf(counts::SparseMatrixCSC)
    check_nonnegative(counts, "Frekvencije")
    A = sparse(Float64.(counts))
    dropzeros!(A)
    df = zeros(Int, size(A, 1))
    for row in rowvals(A)
        df[row] += 1
    end
    idf = log.((size(A, 2) + 1) ./ (df .+ 1)) .+ 1
    for column in axes(A, 2)
        entries = nzrange(A, column)
        for index in entries
            nonzeros(A)[index] *= idf[rowvals(A)[index]]
        end
        scale = norm(view(nonzeros(A), entries))
        iszero(scale) && continue
        nonzeros(A)[entries] ./= scale
    end
    A
end
