# Grupiranje članaka nenegativnom matričnom faktorizacijom

U projektu uspoređujemo dvije metode za NMF: Lee–Seungova multiplikativna
ažuriranja (MU) i HALS. Primjenjujemo ih na 2 225 BBC članaka i uspoređujemo
dobivene grupe s pet izvornih kategorija. Kao usporedbu koristimo i k-means.

## Seminarski projekt

| Dio | Materijal |
| --- | --- |
| Seminarski rad | [Tehnički izvještaj u PDF-u](seminar/rad.pdf) · [izvor za uređivanje](seminar/rad.typ) |
| Programsko rješenje | [Demonstracija na dva članka](scripts/demo.jl) · [bilježnica sa svim pokusima i izlazima](NMF-BBC.ipynb) |
| Usmeno izlaganje | [Slajdovi u PDF-u](seminar/slajdovi.pdf) · [izvor za uređivanje](seminar/slajdovi.typ) · [raspored izlaganja i pitanja za probu](seminar/izlaganje.md) |

## Kratka demonstracija

Iz korijena repozitorija, s instaliranom Julijom, pokrenite

```sh
julia --project=. -e 'using Pkg; Pkg.instantiate()'
julia --project=. scripts/demo.jl
```

Prvo pokretanje treba mrežu za pakete i podatke. Program izračuna pet tema metodom HALS, ispiše njihove najvažnije riječi i pokaže dvije najveće težine za članak o japanskoj recesiji i članak o prodaji Millennium Domea. Poziv `julia --project=. scripts/demo.jl 8` ponavlja isti pokus s drugom inicijalizacijom.

## Pokretanje

Iz ovog direktorija:

```sh
nix develop
jupyter notebook NMF-BBC.ipynb
```

Odabrati kernel **Julia NMF**. Prva instalacija Julia paketa može potrajati.
Ako su Julia i Jupyter već instalirani, umjesto `nix develop` pokrenuti
`julia --project=. scripts/install_kernel.jl`.

Za pokretanje bez Jupytera i za provjere:

```sh
julia --project=. primjer.jl
julia --project=. tests/runtests.jl
```

## Datoteke

- `primjer.jl` — izvor bilježnice; ovdje se uređuju tekst i pokusi.
- `src/` — NMF, učitavanje podataka i izvođenje pokusa.
- `scripts/` — grafovi, izrada bilježnice i postavljanje kernela.
- `data/` — lokalno preuzeti BBC podaci; preuzimaju se pri prvom pokretanju.
- `results/` — CSV rezultati, teme i grafovi; [sažetak rezultata](results/README.md).
- `literatura/` i [literatura.md](literatura.md) — priloženi radovi i kratke bilješke.
- [infografiku.md](infografiku.md) i [infografika.svg](infografika.svg) — sažetak za infografiku i gotov prikaz.

Nakon izmjene `primjer.jl` obnoviti bilježnicu i njezine izlaze:

```sh
python3 scripts/build_notebook.py
jupyter nbconvert --execute --to notebook --inplace --ExecutePreprocessor.timeout=1200 NMF-BBC.ipynb
```

Infografika se obnavlja naredbom `python3 scripts/build_infographic.py`.

Za ponovnu izradu PDF-ova potreban je Typst (provjereno s verzijom 0.15.1). Naredbe se izvode iz korijena repozitorija:

```sh
typst compile --root . seminar/rad.typ seminar/rad.pdf
typst compile --root . seminar/slajdovi.typ seminar/slajdovi.pdf
```

## Pokus

Ulaz je rijetka TF-IDF matrica s L2 normaliziranim stupcima. Ispitujemo
3, 5, 8 i 10 tema, svaku s deset inicijalizacija. MU i HALS počinju istim
faktorima. Oznake kategorija služe samo za evaluaciju ARI-jem i NMI-jem;
pokus s pet tema koristi poznat broj kategorija.

Na spremljenom pokusu MU daje prosječni ARI 0,831, HALS 0,765, a k-means
0,605 za pet tema. HALS brže završava, ali više ovisi o inicijalizaciji.
Postavke mjerenja i ograničenja opisani su u bilježnici.

Podaci: [BBC dataset](https://derekgreene.com/bbc/), Greene i Cunningham
(ICML 2006), za nekomercijalnu i istraživačku uporabu.
