#set document(title: "Možemo li iz teksta prepoznati BBC-jevu rubriku?")
#let ink = rgb("#15383b")
#let teal = rgb("#10726e")
#let rust = rgb("#aa4d32")
#let pale = rgb("#e0eeeb")
#let cream = rgb("#fbf9f2")
#let mint = rgb("#a3e2cb")
#set page(width: 320mm, height: 180mm, margin: (x: 17mm, top: 12mm, bottom: 16mm))
#set text(font: "TeX Gyre Heros", lang: "hr", size: 22pt, fill: ink, hyphenate: false)
#set par(leading: 0.52em)
#let title(t) = block(below: 7mm, text(size: 32pt, weight: "bold", t))
#let label(t) = text(size: 15pt, fill: teal, weight: "bold", t)
#let callout(t) = block(width: 100%, inset: (x: 6mm, y: 4mm), fill: pale, t)
#let num(t) = text(size: 35pt, weight: "bold", fill: teal, t)
#let cols(a, b) = grid(columns: (1fr, 1fr), gutter: 12mm, a, b)
#let ref(t) = text(size: 14pt, fill: teal, t)
#set table(stroke: none, inset: (x: 12pt, y: 8pt), align: (x,y) => if x == 0 {left} else {center},
 fill: (x,y) => if y == 0 {pale})

#set page(fill: ink, footer: none)
#set text(fill: cream)
#v(7mm)
#text(size: 17pt, fill: mint)[Nenegativna matrična faktorizacija]
#v(8mm)
#text(size: 46pt, weight: "bold")[Možemo li iz teksta prepoznati BBC‑jevu rubriku?]
#v(10mm)
#line(length: 37mm, stroke: 2pt + mint)
#v(3mm)
#text(size: 24pt)[Državna revizija istražuje prodaju Millennium Domea. U koju biste rubriku stavili članak?]
#v(3mm)
#text(size: 23pt, fill: mint)[Politika ili gospodarstvo?]

#pagebreak()
#set page(fill: cream, footer: context [#set text(size: 11pt, fill: teal)
  Grupiranje BBC-jevih članaka #h(1fr) #counter(page).display() / #counter(page).final().first()])
#set text(fill: ink)
#title[Jedan članak, jedan stupac]
#cols([
  #num[2 225] članaka

  #num[9 635] termina

  #v(4mm)
  Gospodarstvo, zabava, politika, sport i tehnologija. Oznake otvaramo pri vrednovanju.
], [
  #label[Kako nastaje stupac $a_j$]

  1. Prebrojimo pojavljivanja svake riječi u članku.
  2. TF-IDF daje veću težinu riječima koje se javljaju u manje članaka.
  3. Podijelimo stupac njegovom euklidskom normom.
])
#v(4mm)
#ref[Greene i Cunningham, BBC News, 2004.–2005. U 1,34 % polja matrice nalazi se nenulta vrijednost.]

#pagebreak()
#title[Članak kao zbroj tema]
#align(center, text(size: 40pt)[$ a_j approx sum_(r=1)^k w_r h_(r j) $])
#cols([
  #label[$W$ · termini × teme]

  U stupcu teme gospodarstva najveće težine imaju _growth_, _economi_ i _bank_.
], [
  #label[$H$ · teme × članci]

  U stupcu članka o japanskoj recesiji najveću težinu ima upravo gospodarstvo.
])
#v(5mm)
#callout[Tražimo $W,H >= 0$ koji minimiziraju $1/2 norm(A-W H)_F^2$. Stupce $W$ normiramo, retke $H$ odgovarajuće skaliramo i uzimamo najveću težinu u stupcu $H$.]

#pagebreak()
#title[MU množi svaku težinu omjerom]
#label[Uz fiksni $W$ računamo gradijent po $H$]
#align(center, text(size: 29pt)[$nabla_H f = (W^T W) H - W^T A$])
#label[Lee–Seungova ažuriranja]
#align(center, text(size: 28pt)[$H <- H ⊙ frac(W^T A, (W^T W)H), quad W <- W ⊙ frac(A H^T, W(H H^T))$])
#v(4mm)
#callout[Omjer veći od 1 pojačava odgovarajuću težinu. Ako jednom postane nula, množenjem ostaje nula. Zato krećemo od pozitivnih faktora.]
#ref[Množenje znakom $⊙$ i dijeljenje provodimo po elementima. Drugi korak koristi novi $H$.]

#pagebreak()
#title[HALS izdvaja po jednu temu]
#label[Od članka oduzmemo doprinose ostalih tema]
#align(center, text(size: 30pt)[$R_r = A - sum_(s != r) w_s h_s$])
#label[Iz preostalog dijela izračunamo novi redak težina]
#align(center, text(size: 30pt)[$h_r <- max(0, frac(w_r^T R_r, norm(w_r)_2^2))$])
#callout[Za svaki članak ostaje problem najmanjih kvadrata s jednom nepoznanicom. Negativno rješenje postavimo na nulu. Nakon svih redaka $H$ na isti način obnovimo stupce $W$.]
#ref[Formula vrijedi za nenulti $w_r$. Implementacija koristi Gramove matrice kako bi izbjegla računanje cijelog $R_r$.]

#pagebreak()
#title[Provjera na tri poznate grupe]
#align(center, image("../results/figures/synthetic_factors.png", width: 96%))
#v(4mm)
#cols([
  #label[Kako čitati sliku]

  Svijetla polja označuju veće težine. U $H$ se izmjenjuju blokovi od po 30 dokumenata.
], [
  #label[Rezultat nakon 300 iteracija]

  Svih 90 dokumenata vraćeno je u zadane grupe. Relativna pogreška obje metode iznosi oko 0,0046.
])

#pagebreak()
#title[Pet tema na BBC-ju]
#align(center, table(columns: 4,
 [Metoda], [ARI], [NMI], [Vrijeme],
 [MU], [*0,831* ± 0,005], [0,797 ± 0,004], [82 ms],
 [HALS], [0,765 ± 0,135], [0,751 ± 0,094], [*31 ms*],
 [$k$-sredina], [0,605 ± 0,094], [0,683 ± 0,067], [374 ms]))
#v(4mm)
#callout[U osam pokretanja HALS ima ARI oko 0,83. U preostala dva pada na 0,51. Taj se raspon ne vidi ako pokažemo samo najbolje pokretanje.]
#ref[ARI mjeri slaganje parova, NMI zajedničku informaciju dviju podjela. Prikazane su sredine ± standardna devijacija za deset inicijalizacija i medijan vremena na jednoj BLAS dretvi.]

#pagebreak()
#title[Što dobivamo s deset tema?]
#label[MU na istim člancima · sredine deset pokretanja]
#v(3mm)
#align(center, table(columns: (2.1fr, 1fr, 1fr, 1fr, 1fr),
 [Broj tema], [3], [5], [8], [10],
 [Rel. pogreška], [0,973], [0,964], [0,956], [*0,951*],
 [ARI], [0,466], [*0,831*], [0,622], [0,551]))
#v(5mm)
#callout[S više tema preciznije rekonstruiramo riječi u članku. Najbolje slaganje s pet uredničkih rubrika u ovom pokusu dobivamo za $k=5$.]
#ref[Broj pet poznajemo iz opisa korpusa. Vrijednosti $k$ uspoređujemo na istim podacima.]

#pagebreak()
#title[Pokrenimo grupiranje]
#label[U terminalu, iz korijena repozitorija]
#v(4mm)
#block(fill: ink, width: 100%, inset: 7mm, text(fill: cream, size: 24pt)[`julia --project=. scripts/demo.jl`])
#v(6mm)
1. Iz prvih pet riječi pokušajte imenovati svaku temu.
2. Usporedite dvije najveće težine za članak o japanskoj recesiji i za članak o prodaji Domea.
3. Pogledajte kojoj je rubrici uredništvo dodijelilo svaki članak.
#v(4mm)
#ref[Program računa novi HALS s pet tema. Sjeme 6 u spremljenom pokusu dalo je najmanju rekonstrukcijsku pogrešku.]

#pagebreak()
#title[Prodaja Domea, izbliza]
#text(style: "italic", size: 26pt)[‘Errors’ doomed first Dome sale]
#v(5mm)
#let bar(name, value, share, color) = grid(columns: (54mm, 1fr, 40mm), gutter: 4mm, align: horizon,
 name, block(width: 100%, height: 9mm, fill: pale, block(width: share, height: 9mm, fill: color)), value)
#bar([Gospodarstvo], [34,73 %], 34.73%, teal)
#v(3mm)
#bar([Politika], [34,20 %], 34.20%, rust)
#v(2mm)
#ref[Udio u zbroju težina svih pet tema. Svaka traka seže do 100 %.]
#v(7mm)
#callout[O grupi odlučuje razlika od 0,53 postotna boda. BBC je izvijestio o nalazu državne revizije, dok riječi o prodaji i ugovoru približavaju članak gospodarstvu.]

#pagebreak()
#title[Što bismo zadržali za novinski arhiv?]
#cols([
  #label[Za pregled rubrika]

  MU je najdosljednije obnovio pet BBC-jevih rubrika kroz različite početne faktore.
], [
  #label[Za čitanje pojedinog članka]

  Uz grupu vrijedi pokazati prve dvije teme i njihove težine. Kod Domea to mijenja tumačenje rezultata.
])
#v(7mm)
#callout[Za nove članke ostaje provjeriti pokus s odvojenim podacima. Rječnik, IDF i teme tada učimo samo na člancima za učenje.]
#v(3mm)
#ref[Podaci: Greene i Cunningham. Metode: Lee i Seung, Xu i sur., Gillis. Izvori, izvođenje formula i postavke pokusa navedeni su u seminarskom radu.]
