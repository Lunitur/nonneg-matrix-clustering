"""Izradi SVG infografiku iz spremljenih BBC rezultata."""

import csv
from html import escape
from pathlib import Path


root = Path(__file__).resolve().parent.parent
with (root / "results/bbc_summary.csv").open(encoding="utf-8") as stream:
    results = {row["method"]: row for row in csv.DictReader(stream) if row["k"] == "5"}
with (root / "results/bbc_runs.csv").open(encoding="utf-8") as stream:
    trials = len(list(csv.DictReader(stream)))
with (root / "results/bbc_assignments.csv").open(encoding="utf-8") as stream:
    documents = list(csv.DictReader(stream))

ink, muted = "#20363b", "#5c6f72"
teal, orange, grey = "#177b72", "#cf6946", "#74888c"
paper, line = "#f5f3ed", "#d9e1dc"


def text(x, y, content, size=22, fill=ink, weight=400, anchor="start"):
    return (
        f'<text x="{x}" y="{y}" font-size="{size}" fill="{fill}" '
        f'font-weight="{weight}" text-anchor="{anchor}">{escape(str(content))}</text>'
    )


def rect(x, y, width, height, fill, radius=0, extra=""):
    return (
        f'<rect x="{x}" y="{y}" width="{width}" height="{height}" '
        f'rx="{radius}" fill="{fill}" {extra}/>'
    )


def segment(x1, y1, x2, y2, color=line, width=1):
    return f'<path d="M{x1},{y1} L{x2},{y2}" stroke="{color}" stroke-width="{width}"/>'


def number(value, digits=3):
    return f"{float(value):.{digits}f}".replace(".", ",")


def matrix(x, y, rows, columns, kind):
    cells = []
    colors = [teal, orange, "#6b84ab", "#b39547", "#8a6d96"]
    for row in range(rows):
        for column in range(columns):
            topic = column % 5 if kind == "W" else row % 5
            if kind == "A":
                topic = (row + column // 2) % 5
            opacity = 0.24 + ((row * 7 + column * 3) % 6) * 0.13
            cells.append(rect(x + column * 21, y + row * 21, 17, 17,
                              colors[topic], 2, f'opacity="{opacity:.2f}"'))
    return "".join(cells)


svg = [
    '<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="1800" '
    'viewBox="0 0 1200 1800" role="img" aria-labelledby="title description">',
    '<title id="title">NMF: kako pronaći teme u novinskim člancima?</title>',
    '<desc id="description">Projekt u Juliji i Jupyteru na 2225 BBC članaka. '
    'Uspoređuju se MU, HALS i k-means kroz 120 pokusa. Za pet tema prosječni '
    f'ARI iznosi {number(results["mu"]["ari_mean"])}, '
    f'{number(results["hals"]["ari_mean"])} i {number(results["kmeans"]["ari_mean"])}. '
    'MU je u ovom pokusu stabilniji, a HALS brže završava. '
    'Pogreška rekonstrukcije sama ne određuje kvalitetu grupiranja.</desc>',
    rect(0, 0, 1200, 1800, paper),
    '<g font-family="DejaVu Sans, sans-serif">',
    rect(70, 48, 42, 5, teal, 2),
    text(128, 58, "NUMERIČKA LINEARNA ALGEBRA · JULIA + JUPYTER", 17, muted, 600),
    text(70, 126, "Kako pronaći teme", 52, weight=700),
    text(70, 188, "u novinskim člancima?", 52, weight=700),
    text(70, 229, "Nenegativna matrična faktorizacija na BBC vijestima", 24, muted),
]

statistics = [
    (f"{len(documents):,}".replace(",", " "), "članaka"),
    ("9 635", "termina"),
    (str(len({row["category"] for row in documents})), "kategorija"),
    (str(trials), "pokusa"),
]
for index, (value, label) in enumerate(statistics):
    x = 70 + index * 270
    svg += [
        rect(x, 267, 250, 112, "#ffffff", 14),
        text(x + 22, 315, value, 37, teal, 700),
        text(x + 22, 350, label, 21, muted),
    ]

svg += [
    text(70, 431, "01", 21, teal, 700),
    text(122, 431, "Članak kao kombinacija tema", 30, weight=700),
    text(70, 467, "Učenje koristi riječi, a oznake kategorija služe za provjeru.", 22, muted),
    rect(70, 492, 1060, 228, "#ffffff", 16),
    text(100, 531, "A", 30, weight=700),
    text(137, 530, "riječi u člancima", 21, muted),
    matrix(102, 548, 6, 10, "A"),
    text(363, 615, "≈", 48, muted, 500, "middle"),
    text(425, 531, "W", 30, weight=700),
    text(475, 530, "riječi u temama", 21, muted),
    matrix(455, 548, 6, 5, "W"),
    text(664, 615, "×", 40, muted, 400, "middle"),
    text(738, 531, "H", 30, weight=700),
    text(780, 530, "teme u člancima", 21, muted),
    matrix(755, 548, 5, 10, "H"),
    text(205, 700, "9 635 × 2 225", 18, muted, anchor="middle"),
    text(535, 700, "9 635 × 5", 18, muted, anchor="middle"),
    text(858, 700, "5 × 2 225", 18, muted, anchor="middle"),
    text(70, 758, "TF-IDF  →  MU / HALS  →  dominantna tema članka", 22, teal, 600),
    text(1128, 758, "W, H ≥ 0", 22, muted, anchor="end"),
    text(70, 817, "02", 21, teal, 700),
    text(122, 817, "Usporedba za pet tema", 30, weight=700),
    text(70, 852, "Deset inicijalizacija · ARI: sredina ± standardna devijacija", 21, muted),
    rect(70, 877, 1060, 370, "#ffffff", 16),
    text(255, 911, "Slaganje s kategorijama (ARI)", 18, muted),
    text(1098, 911, "Vrijeme (s)", 18, muted, anchor="end"),
]

plot_x, plot_width = 255, 480
for tick in (0, 0.25, 0.5, 0.75, 1):
    x = plot_x + tick * plot_width
    svg += [
        segment(x, 928, x, 1113),
        text(x, 1141, number(tick, 2).rstrip("0").rstrip(","), 17, muted, anchor="middle"),
    ]

for index, (key, label, color) in enumerate([
    ("mu", "MU", teal), ("hals", "HALS", orange), ("kmeans", "k-means", grey)
]):
    row = results[key]
    mean, std = float(row["ari_mean"]), float(row["ari_std"])
    y = 953 + index * 68
    end = plot_x + mean * plot_width
    low, high = plot_x + (mean - std) * plot_width, plot_x + (mean + std) * plot_width
    svg += [
        text(94, y + 8, label, 25, color, 700),
        rect(plot_x, y - 17, plot_width, 34, "#edf1ee", 5),
        rect(plot_x, y - 17, mean * plot_width, 34, color, 5),
        segment(low, y, high, y, ink, 2),
        segment(low, y - 8, low, y + 8, ink, 2),
        segment(high, y - 8, high, y + 8, ink, 2),
        f'<circle cx="{end}" cy="{y}" r="4" fill="{ink}"/>',
        text(783, y + 7, f'{number(mean)} ± {number(std)}', 21, ink, 600),
        text(1098, y + 7, number(row["seconds_median"]), 25, ink, 600, "end"),
    ]

svg += [
    text(94, 1182, "NMI", 19, muted, 700),
    text(165, 1182, "   ·   ".join(
        f'{label} {number(results[key]["nmi_mean"])}'
        for key, label in [("mu", "MU"), ("hals", "HALS"), ("kmeans", "k-means")]
    ), 21),
    text(94, 1220, "Vrijeme: medijan, nakon zagrijavanja; jedna BLAS dretva.", 18, muted),
    text(70, 1284, "03", 21, teal, 700),
    text(122, 1284, "Teme se mogu protumačiti", 30, weight=700),
    text(70, 1318, "Najvažnije riječi odabranog HALS rezultata", 21, muted),
]

topics = [
    ("Politika", "labour · elect", "blair", teal),
    ("Zabava i film", "film · award", "oscar", orange),
    ("Sport", "game · england", "match", "#6b84ab"),
    ("Tehnologija", "mobil · phone", "digit", "#8a6d96"),
    ("Gospodarstvo", "growth · bank", "market", "#9a813a"),
]
for index, (name, first, second, color) in enumerate(topics):
    x = 70 + index * 215
    svg += [
        rect(x, 1343, 200, 126, "#ffffff", 12),
        rect(x + 18, 1359, 27, 4, color, 2),
        text(x + 18, 1392, name, 20, color, 700),
        text(x + 18, 1423, first, 18),
        text(x + 18, 1450, second, 18),
    ]

svg += [
    text(70, 1503, "Teme: najmanji cilj među 10 HALS pokretanja, seed 6; termini su stemovi.", 18, muted),
    rect(70, 1534, 1060, 137, ink, 16),
    text(96, 1578, "MU je ovdje stabilniji, HALS brže završava.", 28, "#ffffff", 700),
    text(96, 1616, "Manja pogreška rekonstrukcije ne jamči bolje grupiranje.", 22, "#dce9e4"),
    text(96, 1647, "Broj tema i početni faktori utječu na rezultat.", 22, "#dce9e4"),
    segment(70, 1703, 1130, 1703),
    text(70, 1732, "Podaci: BBC News · Greene i Cunningham (2006). Metode: Lee–Seung, Gillis.", 16, muted),
    text(70, 1759, "Izvor brojki: results/bbc_summary.csv · Kriteriji zaustavljanja razlikuju se.", 16, muted),
    text(70, 1785, "Broj pet tema je poznat unaprijed. Rezultati opisuju ovaj korpus, bez testa na novim člancima.", 16, muted),
    "</g></svg>",
]

(root / "infografika.svg").write_text("\n".join(svg) + "\n", encoding="utf-8")
print(root / "infografika.svg")
