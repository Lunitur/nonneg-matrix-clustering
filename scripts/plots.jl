using CairoMakie
using Markdown
using Printf

const METHOD_STYLE = [("mu", "MU", :steelblue), ("hals", "HALS", :darkorange),
                      ("kmeans", "k-means", :seagreen)]

function markdown_table(rows, columns)
    header = "| " * join(last.(columns), " | ") * " |\n"
    separator = "| " * join(fill("---", length(columns)), " | ") * " |\n"
    format(value) = value isa AbstractFloat ? @sprintf("%.4f", value) : string(value)
    body = join(["| " * join([format(getproperty(row, key)) for (key, _) in columns], " | ") * " |"
                 for row in rows], '\n')
    Markdown.parse(header * separator * body)
end

function convergence_figure(fits, normA2)
    figure = Figure(size=(1050, 380))
    by_iteration = Axis(figure[1, 1]; xlabel="Iteracija", ylabel="Relativna pogreška", yscale=log10)
    by_time = Axis(figure[1, 2]; xlabel="Vrijeme iteracija (s)", ylabel="Relativna pogreška", yscale=log10)
    for (name, label, color) in METHOD_STYLE[1:2]
        fit = getproperty(fits, Symbol(name))
        errors = sqrt.(max.(2 .* fit.losses ./ normA2, eps(Float64)))
        lines!(by_iteration, 0:fit.iterations, errors; color, label)
        lines!(by_time, fit.times, errors; color, label)
    end
    axislegend(by_iteration)
    figure
end

function synthetic_figure(A, W, H)
    figure = Figure(size=(1100, 330))
    for (column, (matrix, title, xlabel, ylabel)) in enumerate([
        (A, "Podaci A", "Dokument", "Značajka"),
        (W, "Teme W", "Tema", "Značajka"),
        (H, "Težine H", "Dokument", "Tema"),
    ])
        axis = Axis(figure[1, column]; title, xlabel, ylabel)
        column == 2 && (axis.xticks = 1:size(W, 2))
        column == 3 && (axis.yticks = 1:size(H, 1))
        heatmap!(axis, permutedims(matrix); colormap=:viridis)
    end
    figure
end

function dataset_figure(data)
    figure = Figure(size=(1000, 350))
    sizes = [count(==(i), data.labels) for i in eachindex(data.categories)]
    axis = Axis(figure[1, 1]; title="Izvorne kategorije", ylabel="Broj članaka",
                xticks=(eachindex(sizes), data.categories), xticklabelrotation=0.35)
    barplot!(axis, sizes; color=:steelblue)
    lengths = vec(sum(data.counts; dims=1))
    hist!(Axis(figure[1, 2]; title="Duljina nakon predobrade", xlabel="Zbroj frekvencija", ylabel="Broj članaka"),
          lengths; bins=50, color=:darkorange)
    figure
end

function comparison_figure(summary)
    figure = Figure(size=(1250, 380))
    ari_axis = Axis(figure[1, 1]; xlabel="Broj tema k", ylabel="ARI (sredina ± std)")
    nmi_axis = Axis(figure[1, 2]; xlabel="Broj tema k", ylabel="NMI (sredina ± std)")
    time_axis = Axis(figure[1, 3]; xlabel="Broj tema k", ylabel="Medijan vremena (s)", yscale=log10)
    for (name, label, color) in METHOD_STYLE
        rows = sort(filter(row -> row.method == name, summary); by=row -> row.k)
        ks = [row.k for row in rows]
        for (axis, metric, deviation) in [(ari_axis, :ari_mean, :ari_std), (nmi_axis, :nmi_mean, :nmi_std)]
            means, deviations = [getproperty(row, metric) for row in rows], [getproperty(row, deviation) for row in rows]
            errorbars!(axis, ks, means, deviations; color)
            scatterlines!(axis, ks, means; color, label)
        end
        scatterlines!(time_axis, ks, [row.seconds_median for row in rows]; color, label)
    end
    axislegend(time_axis; position=:lt)
    figure
end

function confusion_figure(labels, predicted, categories, k)
    table = contingency(labels, predicted; classes=length(categories), k)
    figure = Figure(size=(720, 430))
    axis = Axis(figure[1, 1]; xlabel="Dobivena tema", ylabel="Izvorna kategorija",
                xticks=1:k, yticks=(eachindex(categories), categories), yreversed=true)
    image = heatmap!(axis, Float64.(permutedims(table)); colormap=:Blues)
    for i in axes(table, 1), j in axes(table, 2)
        text!(axis, j, i; text=string(table[i, j]), align=(:center, :center),
              color=table[i, j] > maximum(table)/2 ? :white : :black)
    end
    Colorbar(figure[1, 2], image; label="Broj članaka")
    figure
end

function save_figure(name, figure; directory=joinpath(@__DIR__, "..", "results", "figures"))
    mkpath(directory)
    svg, png = joinpath(directory, "$name.svg"), joinpath(directory, "$name.png")
    save(svg, figure)
    save(png, figure; px_per_unit=1.5)
    isdefined(Main, :IJulia) ? figure : (; svg, png)
end
