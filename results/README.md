# BBC rezultati

Izračunato 11. studenoga 2026. u bilježnici `NMF-BBC.ipynb`, s Julijom
1.13.3, jednom BLAS dretvom i procesorom koji Julia prepoznaje kao `znver5`.
Provedeno je 120 pokusa: tri metode × četiri vrijednosti k × deset seedova.

## Pet tema

| Metoda | ARI (sredina ± std) | NMI (sredina ± std) | Medijan vremena (s) |
| --- | --- | --- | --- |
| MU | 0.8311 ± 0.0051 | 0.7975 ± 0.0044 | 0.0818 |
| HALS | 0.7648 ± 0.1351 | 0.7506 ± 0.0941 | 0.0306 |
| k-means | 0.6054 ± 0.0945 | 0.6831 ± 0.0671 | 0.3742 |

MU daje stabilnije grupiranje kroz ovih deset inicijalizacija. HALS se
zaustavlja brže, ali u dvije inicijalizacije završava s ARI-jem oko 0,51.
To pokazuje zašto jedno pokretanje nije dovoljno za usporedbu metoda.
Različiti kriteriji zaustavljanja i ograničenja modela ograničavaju tumačenje vremena.

HALS predstavnik odabran najmanjom ciljnom funkcijom, bez korištenja kategorija,
ima seed 6, ARI 0,8322 i NMI 0,7978. Dobivene teme odgovaraju politici,
filmu i zabavi, sportu, tehnologiji i gospodarstvu. U bilježnici su najvažniji
termini, naslovi reprezentativnih članaka i primjeri neslaganja s kategorijama.

S osam i deset tema rekonstrukcijska pogreška pada, dok se ARI uglavnom
smanjuje: dodatne teme dijele uredničke kategorije u manje skupine.
Velika relativna pogreška, oko 0,96 pri pet tema, nije pogreška programa;
pet komponenti opisuje samo dio raznolikosti visokodimenzionalnog teksta.

Ovo je opisna analiza istog korpusa. Broj pet dolazi iz poznatih kategorija,
a standardna devijacija preko seedova opisuje inicijalizaciju, ne generalizaciju.
Vrijeme ovisi o računalu. Gusta kopija ulaza za k-means stvara se izvan mjerenja;
MU i HALS računaju s rijetkom matricom.

## Datoteke

- `bbc_runs.csv`: svih 120 pokusa, uključujući seed, broj iteracija i razlog zaustavljanja.
- `bbc_summary.csv`: sredine, standardne devijacije i medijani po metodi i broju tema.
- `bbc_assignments.csv`: pridruživanje svih članaka odabranim HALS temama.
- `bbc_topics.md`: najvažniji termini pet odabranih tema.
- `figures/`: šest grafova, svaki u PNG i SVG formatu.

Ponovno izvršavanje bilježnice obnavlja CSV datoteke i grafove. Ovaj tekst
opisuje spremljeno početno izvođenje; pri promjeni pokusa treba ga ažurirati.
