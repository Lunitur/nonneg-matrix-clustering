#set document(title: "Grupiranje BBC-jevih članaka nenegativnom matričnom faktorizacijom")
#let ink = rgb("#172f35")
#let teal = rgb("#126b69")
#set page(paper: "a4", margin: (x: 23mm, top: 22mm, bottom: 22mm),
  footer: context [
    #line(length: 100%, stroke: 0.4pt + luma(185))
    #set text(size: 8.5pt, font: "TeX Gyre Heros", fill: ink)
    Grupiranje BBC-jevih članaka #h(1fr) #counter(page).display() / #counter(page).final().first()
  ])
#set text(font: "Libertinus Serif", lang: "hr", size: 12pt, fill: ink)
#set par(justify: true, leading: 0.58em, spacing: 0.82em)
#set heading(numbering: "1.")
#show heading: set text(font: "TeX Gyre Heros", fill: teal)
#show heading.where(level: 1): set text(size: 19pt)
#show heading.where(level: 2): set text(size: 13pt)
#set table(stroke: none, inset: (x: 6pt, y: 4pt), align: (x, y) => if x == 0 {left} else {center},
  fill: (x, y) => if y == 0 {rgb("#e0eeeb")})
#let plot(file, w, caption) = figure(image("../results/figures/" + file + ".png", width: w), caption: caption)
#show figure.caption: set text(size: 10pt)
#show raw: set text(size: 0.88em)

#text(font: "TeX Gyre Heros", size: 10pt, fill: teal)[SEMINARSKI RAD]
#v(3mm)
#block[
  #set par(justify: false)
  #text(font: "TeX Gyre Heros", size: 28pt, weight: "bold", hyphenate: false)[Grupiranje BBC-jevih članaka nenegativnom matričnom faktorizacijom]
]

*Sažetak.* Možemo li iz riječi u članku prepoznati kojoj ga je rubrici dodijelilo uredništvo? Na 2 225 BBC-jevih članaka usporedili smo dvije metode nenegativne matrične faktorizacije (NMF) i algoritam $k$-sredina. Za pet tema najbolji prosječni prilagođeni Randov indeks postigla su multiplikativna ažuriranja (0,831). HALS je ranije zadovoljio kriterij zaustavljanja, ali su dvije od deset inicijalizacija dale osjetno slabije grupe. Na članku o prodaji Millennium Domea vidjet ćemo što se gubi kad sadržaj opišemo jednom oznakom.

= Od novinskog teksta do matrice

Zamislimo arhiv članaka kojemu nedostaju oznake rubrika. Za pregled arhiva korisno je grupirati srodne tekstove i uz svaku grupu pokazati riječi po kojima se razlikuje od ostalih. BBC-jev korpus za to je pogodan jer uz tekstove već imamo uredničku podjelu s kojom naknadno možemo usporediti rezultat. NMF za grupiranje dokumenata na taj su način primijenili Xu, Liu i Gong #super[\[1\]].

Koristimo pripremljeni korpus Greenea i Cunninghama iz 2004. i 2005. godine #super[\[2\]]. Sadrži 511 članaka o sportu, 510 o gospodarstvu, 417 o politici, 401 o tehnologiji i 386 o zabavi. U rječniku je ostalo 9 635 termina nakon uklanjanja čestih funkcijskih riječi, svođenja riječi na zajedničku osnovu i uklanjanja rijetkih termina. Otuda zapisi poput `economi` i `elect` među rezultatima.

Neka je $t_(i j)$ broj pojavljivanja termina $i$ u članku $j$, $d_i$ broj članaka u kojima se termin pojavljuje, a $n$ broj članaka. Učestalost množimo zaglađenim inverznim dokumentnim frekvencijama (TF-IDF) i normaliziramo svaki neprazni stupac:

$ x_(i j) = t_(i j) (1 + log ((n+1)/(d_i+1))), quad a_j = x_j / norm(x_j)_2 . $

Riječ koja se pojavljuje u gotovo svakom članku tako dobiva manju težinu od jednako učestale riječi ograničene na nekoliko tekstova. Normalizacijom dugi i kratki članci ulaze u pokus s jednakom normom. Matrica $A$ ima 286 774 nenulta elementa (1,34 %) i nema praznih stupaca.

#pagebreak()
= Model i algoritmi

Za $m$ termina, $n$ članaka i odabrani broj tema $k$ rješavamo problem
$ min_(W,H >= 0) 1/2 norm(A - W H)_F^2, quad
 W in RR^(m times k), quad H in RR^(k times n). $
Ciljnu funkciju označimo s $f$. Stupac $w_r$ matrice $W$ opisuje temu $r$ težinama riječi. Stupac $h_j$ matrice $H$ govori koliko svaka tema doprinosi članku, pa vrijedi $a_j approx sum_(r=1)^k w_r h_(r j)$. Nenegativnost omogućuje da doprinose čitamo kao zbroj. Ako jedan $w_r$ udvostručimo, a pripadni redak $H$ prepolovimo, produkt ostaje isti. Stoga svaki nenulti $w_r$ svedemo na jediničnu normu i njegovom starom normom pomnožimo redak $H$. Tek tada članku dodijelimo grupu $arg max_r h_(r j)$.

== Multiplikativna ažuriranja (MU)

Za fiksni $W$ gradijent po $H$ je $(W^T W)H-W^T A$. U pojedinoj koordinati od $H$ oduzmemo gradijent pomnožen omjerom te koordinate i odgovarajućeg elementa matrice $(W^T W)H$. Sređivanjem dobivamo prvo Lee–Seungovo pravilo #super[\[3\]]. Zamjenom uloga faktora dobivamo drugo:

$ H <- H ⊙ frac(W^T A, (W^T W) H), quad
  W <- W ⊙ frac(A H^T, W (H H^T)). $

Dijeljenje i znak $⊙$ označuju operacije po elementima. Drugi korak već koristi obnovljeni $H$. Izvorna pravila daju nerastući cilj. Nula se množenjem više ne može promijeniti, pa počinjemo pozitivnim faktorima. U kodu nazivnike odozdo ograničavamo strojnim epsilonom.

== HALS (hijerarhijski alternirajući najmanji kvadrati)

Fiksirajmo sve osim retka $h_r = H_(r,:)$ i definirajmo $R_r = A - sum_(s != r) w_s h_s$. Za svaki članak $j$ preostaje minimizirati $norm((R_r)_(:,j) - w_r h_(r j))_2^2$ po jednom nenegativnom broju. Izjednačimo derivaciju s nulom i dobivenu vrijednost ograničimo odozdo nulom. Za $B=W^T A$ i $C=W^T W$ to daje

$ h_r <- [h_r + (B_(r,:) - (C H)_(r,:)) / C_(r r)]_+, quad [x]_+ = max(0,x). $

Retke ažuriramo redom, pa sljedeći redak već koristi prethodnu izmjenu. Potom uz $E=A H^T$ i $G=H H^T$ istim postupkom računamo $w_r <- [w_r + (E_(:,r)-(W G)_(:,r))/G_(r r)]_+$. Kad je dijagonalni element nula, preskačemo tu komponentu #super[\[4\]].

Uz jedan fiksirani faktor oba su potproblema konveksna. Zajednički problem nije konveksan, pa različiti početni faktori mogu dati različita rješenja.

#pagebreak()
= Provjera na poznatim grupama

Prije rada s vijestima sastavili smo matricu s tri poznate grupe po 30 dokumenata. Svaka tema ima četiri vlastite značajke od ukupno dvanaest. U matrici $H$ svakom dokumentu zadamo jednu dominantnu temu s težinom između 1 i 2, dodamo male primjese svih tema (do 0,03), a produktu $W H$ pozitivan šum do 0,015. Time dobivamo primjer u kojem znamo što bi algoritam trebao prepoznati.

#plot("synthetic_factors", 100%, [Sintetička matrica i faktori koje je našao HALS. Svijetli blokovi u desnoj matrici prate tri skupine dokumenata. Redoslijed tema proizvoljan je.])

Nakon 300 iteracija relativna Frobeniusova pogreška $e = norm(A-W H)_F / norm(A)_F$ iznosila je 0,00461 za MU i 0,00459 za HALS. Obje su metode svih 90 dokumenata razvrstale prema zadanoj podjeli (ARI = NMI = 1). Poredak stupaca $W$ može se promijeniti bez ikakve promjene grupe kojoj zajedno pripadaju dva članka.

= Kako uspoređujemo metode na BBC-u

Ispitali smo $k in {3,5,8,10}$ s deset inicijalizacija za svaku od tri metode, ukupno 120 pokusa. Pet je poznati broj rubrika. Za isti $k$ i sjeme generatora MU i HALS dobivaju iste početne faktore. U obje metode zaustavljamo se kad relativni pad cilja postane najviše $10^(-6)$ ili nakon 300 iteracija. Mala promjena cilja sama ne potvrđuje stacionarnost. Algoritam $k$-sredina iz paketa `Clustering.jl` koristi inicijalizaciju $k$-means++ i svoj kriterij zaustavljanja.

*Mjere grupiranja.* Prilagođeni Randov indeks (ARI) uspoređuje za svaki par članaka jesu li zajedno u objema podjelama i korigira slaganje očekivano slučajno. Normalizirana uzajamna informacija iznosi $2 I(C;K)/(cal(H)(C)+cal(H)(K))$, gdje su $C$ urednička rubrika, $K$ dobivena grupa, $I$ uzajamna informacija, a $cal(H)$ entropija. Obje mjere daju 1 za jednake podjele i ne ovise o imenima grupa.

*Računanje.* Za NMF čuvamo rijetku matricu $A$. Cilj računamo iz $norm(A)_F^2 - 2 ⟨ W, A H^T ⟩ + ⟨ W^T W, H H^T ⟩ = 2 f$, gdje zagrade označuju Frobeniusov skalarni produkt. Tako izbjegavamo stvaranje guste matrice $W H$ u svakoj iteraciji. Blizu točne rekonstrukcije računamo rezidual izravno po blokovima zbog gubitka znamenaka pri oduzimanju.

*Pokretanje pokusa.* Iz korijena pripremljenog projekta naredba `julia --project=. scripts/demo.jl` računa pet tema i ispisuje težine za dva članka iz završnog primjera. Cijeli pokus može se ponoviti naredbom `julia --project=. primjer.jl`. Pojedinačna mjerenja nalaze se u datoteci `results/bbc_runs.csv`.

#pagebreak()
= Rezultati na člancima

#figure(table(columns: 4,
  [Metoda], [ARI], [NMI], [Vrijeme (ms)],
  [MU], [0,831 ± 0,005], [0,797 ± 0,004], [81,8],
  [HALS], [0,765 ± 0,135], [0,751 ± 0,094], [30,6],
  [$k$-sredina], [0,605 ± 0,094], [0,683 ± 0,067], [374,2]),
  caption: [Pet tema, deset inicijalizacija. Za ARI i NMI navodimo sredinu i uzoračku standardnu devijaciju, a za trajanje medijan.])

MU je na pet tema postigao najveći prosječni ARI. Za HALS prosjek skriva dva različita ishoda. U osam pokretanja ARI je bio između 0,825 i 0,833, a sa sjemenima 8 i 10 pao je na 0,507 i 0,510. Relativna pogreška pritom se pomaknula tek s približno 0,964 na 0,966. Mali pomak u ukupnoj pogrešci može pratiti velika promjena u tome koji su članci zajedno.

Medijan broja iteracija iznosio je 57 za MU i 20,5 za HALS. Vrijeme smo mjerili nakon zagrijavanja, s jednom BLAS dretvom (Julia 1.13.3, procesor `znver5`). Mjerenje obuhvaća inicijalizaciju i izračun, a priprema podataka i evaluacija obavljene su zasebno. Za $k$-sredina unaprijed smo pripremili gustu kopiju ulaza od približno 164 MiB. Zato navedeni medijani opisuju cijenu samog pokretanja na tom računalu.

== Što se mijenja s brojem tema?

#plot("bbc_comparison", 100%, [Slaganje s rubrikama i trajanje kroz četiri izbora broja tema. Okomite crte prikazuju jednu standardnu devijaciju preko inicijalizacija.])

Za MU srednji ARI raste s 0,466 pri $k=3$ na 0,831 pri $k=5$, a zatim pada na 0,622 i 0,551 pri osam i deset tema. Istodobno srednja relativna pogreška pada s 0,964 pri pet tema na 0,951 pri deset. Dodatni stupci matrice $W$ dopuštaju finiji opis teksta, dok uredništvo i dalje razlikuje pet rubrika. Za procjenu korisnosti grupe treba zato pogledati i riječi te članke koje ona okuplja.

Algoritam $k$-sredina svaki članak predstavlja jednim centroidom. Kod NMF-a rekonstrukcija članka može sadržavati više tema i kada za evaluaciju zadržimo samo jednu. ARI i NMI uspoređuju dobivene podjele na zajedničkoj osnovi.

#pagebreak()
= Koje riječi određuju pojedinu temu?

Za čitanje tema uzeli smo HALS-ovo rješenje s najmanjim ciljem od deset pokretanja za $k=5$ (sjeme 6, ARI 0,8322, NMI 0,7978). Taj izbor možemo napraviti prije nego što pogledamo oznake rubrika. Nazive u drugom stupcu dodali smo nakon pregleda riječi s najvećim težinama.

#align(center, table(columns: (auto, auto, auto), align: left,
 [Tema], [Tumačenje], [Prvih pet termina u stupcu $W$],
 [1], [Politika], [labour, elect, blair, parti, tori],
 [2], [Film i zabava], [film, award, best, star, oscar],
 [3], [Sport], [game, plai, england, win, player],
 [4], [Tehnologija], [mobil, phone, peopl, technolog, music],
 [5], [Gospodarstvo], [growth, economi, bank, rate, price]))

U treću je temu ušlo 508 od 511 sportskih članaka, a u drugu 324 od 386 članaka iz rubrike zabave. Od ostalih članaka o zabavi njih 34 završila su u tehnološkoj temi. Među riječima te teme nalazimo i `music`, što upućuje na djelomično preklapanje rječnika.

Za dva članka iz demonstracije podijelili smo svaki koeficijent $h_(r j)$ sa zbrojem koeficijenata njegova stupca. Kod članka _Japan narrowly escapes recession_ sav udio pripada gospodarstvu. Tekst _‘Errors’ doomed first Dome sale_ govori o primjedbama državne revizije na prodaju londonskog Millennium Domea. Gospodarstvu pripada 34,73 % ukupne težine, politici 34,20 %. Razlika od samo 0,53 postotna boda odlučuje o grupi. Uredništvo je članak objavilo u politici. Ti udjeli opisuju sastav rekonstrukcije i nemaju tumačenje kalibrirane vjerojatnosti.

== Zaključak

Za arhiv uređen u pet rubrika izabrali bismo MU ako je cilj pri jednom pokretanju dobiti podjelu blisku uredničkoj. HALS-ova kraća pokretanja omogućuju da isprobamo više inicijalizacija i pregledamo rješenje s najmanjim ciljem. Uz granične članke zadržali bismo i drugu najjaču temu. Sve smo mjere izračunali na istom arhivu. Za provjeru na novim vijestima trebalo bi odvojiti članke prije računanja rječnika i IDF-a.

== Literatura i podaci
#set text(size: 10pt)
#set par(spacing: 0.45em)
1. W. Xu, X. Liu i Y. Gong (2003). _Document Clustering Based on Non-negative Matrix Factorization._ SIGIR, 267–273. #link("https://doi.org/10.1145/860435.860485")[Rad]
2. D. Greene i P. Cunningham (2006). _Practical Solutions to the Problem of Diagonal Dominance in Kernel Document Clustering._ ICML, 377–384. #link("https://derekgreene.com/bbc/")[BBC News, podaci autora]
3. D. D. Lee i H. S. Seung (2001). _Algorithms for Non-negative Matrix Factorization._ Advances in Neural Information Processing Systems 13, 556–562. #link("https://proceedings.neurips.cc/paper/2000/hash/f9d1152547c0bde01830b7e8bd60024c-Abstract.html")[Rad]
4. N. Gillis (2014). _The Why and How of Nonnegative Matrix Factorization_, § 3.1.5. #link("https://arxiv.org/abs/1401.5226")[arXiv:1401.5226]
