# Sažetak projekta za infografiku

## Naslov

**Kako pronaći teme u novinskim člancima?**

Grupiranje BBC vijesti nenegativnom matričnom faktorizacijom.
Projekt je napravljen u Juliji i Jupyteru.

## Pitanje i podaci

Mogu li se članci razvrstati prema sadržaju bez oznaka kategorija?
NMF traži teme u riječima koje se često pojavljuju zajedno.

- 2 225 BBC članaka iz 2004.–2005.
- 9 635 termina nakon predobrade.
- Pet kategorija: gospodarstvo, zabava, politika, sport i tehnologija.
- 286 774 nenulta elementa, odnosno oko 1,34 % matrice.

Izvor: [BBC dataset Dereka Greenea](https://derekgreene.com/bbc/).
Kategorije služe za provjeru rezultata. U pokusu s pet tema njihov je broj
unaprijed poznat, ali pojedinačne oznake ne ulaze u učenje.

## Kako radi NMF?

Polaznu matricu približno zapisujemo kao **A ≈ WH**, uz **W, H ≥ 0**.

| Matrica | Značenje | Dimenzije za pet tema |
| --- | --- | --- |
| A | TF-IDF težine riječi u člancima | 9 635 × 2 225 |
| W | Važnost riječi u pojedinoj temi | 9 635 × 5 |
| H | Zastupljenost tema u člancima | 5 × 2 225 |

Postupak: frekvencije riječi → TF-IDF i normalizacija → NMF → dominantna
tema svakog članka → usporedba s izvornim kategorijama.
Minimiziramo ½‖A − WH‖²_F.

## Metode i pokus

Vlastite implementacije **MU-a** (Lee–Seungova multiplikativna ažuriranja)
i **HALS-a** uspoređujemo s **k-meansom** iz paketa Clustering.jl.

Ukupno je provedeno **120 pokusa**: tri metode, četiri vrijednosti broja tema
(3, 5, 8 i 10) i deset inicijalizacija. MU i HALS za isti seed počinju istim faktorima.

## Rezultati za pet tema

| Metoda | ARI, sredina ± std | NMI, sredina ± std | Medijan vremena |
| --- | --- | --- | --- |
| MU | 0,831 ± 0,005 | 0,797 ± 0,004 | 0,082 s |
| HALS | 0,765 ± 0,135 | 0,751 ± 0,094 | 0,031 s |
| k-means | 0,605 ± 0,094 | 0,683 ± 0,067 | 0,374 s |

ARI i NMI uspoređuju dobivene grupe s poznatim kategorijama, neovisno o
numeriranju grupa. Vrijednost 1 znači potpuno slaganje. Crte uz stupce na
infografici prikazuju standardnu devijaciju ARI-ja kroz deset inicijalizacija.

Vrijeme je mjereno nakon zagrijavanja, s jednom BLAS dretvom, na Juliji 1.13.3.
MU i HALS imaju najviše 300 iteracija i toleranciju promjene cilja 10⁻⁶.
K-means ima vlastiti kriterij zaustavljanja. Njegova se gusta kopija ulaza
stvara prije mjerenja; NMF koristi rijetku matricu. Vrijeme ovisi o računalu.

## Primjeri otkrivenih tema

Za prikaz koristimo HALS s pet tema, odabran najmanjom ciljnom funkcijom
među deset inicijalizacija (seed 6), bez korištenja oznaka kategorija.

| Tumačenje teme | Primjeri termina iz rezultata |
| --- | --- |
| Politika | labour, elect, blair |
| Zabava i film | film, award, oscar |
| Sport | game, england, match |
| Tehnologija | mobil, phone, digit |
| Gospodarstvo | growth, bank, market |

Termini su stemovi iz pripremljenog rječnika. Nazivi tema dodani su nakon
pregleda najvažnijih riječi.

## Glavni zaključak

**MU je u ovom pokusu stabilniji, a HALS brže završava.**

Veći broj tema smanjuje rekonstrukcijsku pogrešku, ali ne mora poboljšati
grupiranje. NMF ovisi o inicijalizaciji, pa treba usporediti više pokretanja.
Rezultati opisuju ovaj korpus i odabrane postavke, bez testa na novim člancima.

## Izvori

- Rezultati: `results/bbc_summary.csv`, `results/bbc_runs.csv` i `results/bbc_topics.md`.
- Bilježnica: `NMF-BBC.ipynb`.
- Lee i Seung, *Algorithms for Non-negative Matrix Factorization*.
- Gillis, *The Why and How of Nonnegative Matrix Factorization*.
- Xu, Liu i Gong, *Document Clustering Based On Non-negative Matrix Factorization*.
- Greene i Cunningham, ICML 2006, izvor BBC skupa.

Gotova infografika je u `infografika.svg`. Obnavlja se naredbom
`python3 scripts/build_infographic.py`, koja čita spremljene rezultate.
