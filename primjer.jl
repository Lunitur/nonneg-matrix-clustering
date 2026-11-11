# %% [markdown]
# # Nenegativna matrična faktorizacija i grupiranje novinskih članaka
#
# Cilj je grupirati BBC članke prema riječima koje sadrže. Za to koristimo
# nenegativnu matričnu faktorizaciju (NMF). Implementiramo MU i HALS,
# najprije ih provjeravamo na malom primjeru, a zatim primjenjujemo na članke.
# Za usporedbu koristimo k-means i poznate kategorije BBC skupa.
#
# Algoritmi se temelje na radovima Leeja i Seunga te Gillisovu pregledu.
# Primjena na tekst slijedi ideju rada Xu, Liu i Gong.
# Radovi su u `literatura/`, a kratke bilješke u `literatura.md`.

# %%
using LinearAlgebra, SparseArrays, Random, Statistics
include(joinpath(@__DIR__, "src", "NonnegativeMatrixClustering.jl"))
using .NonnegativeMatrixClustering
include(joinpath(@__DIR__, "scripts", "plots.jl"))

BLAS.set_num_threads(1)
set_theme!(Theme(fontsize=14))
results_directory = joinpath(@__DIR__, "results")
mkpath(results_directory)
display((julia=string(VERSION), cpu=Sys.CPU_NAME, blas_threads=BLAS.get_num_threads()))

# %% [markdown]
# ## 1. Model i ciljna funkcija
#
# Stupac matrice $A\in\mathbb{R}_+^{m\times n}$ predstavlja jedan dokument,
# a redak jedan termin iz rječnika. Tražimo
#
# $$A\approx WH,\qquad W\in\mathbb{R}_+^{m\times k},\quad H\in\mathbb{R}_+^{k\times n},$$
#
# minimiziranjem $f(W,H)=\tfrac12\|A-WH\|_F^2$.
# Stupci $W$ predstavljaju teme, a $H_{rj}$ težinu teme $r$ u dokumentu $j$.
# Nenegativnost dopušta zbrajanje tema bez međusobnog poništavanja.
#
# Problem je konveksan po jednom faktoru uz fiksiran drugi, ali zajednički nije
# konveksan. Zato ispitujemo više inicijalizacija i ne očekujemo jamstvo globalnog minimuma.
# Također, $WH=(WD)(D^{-1}H)$ za pozitivnu dijagonalnu matricu $D$.
# Prije pridruživanja dokumenta dominantnoj temi normaliziramo stupce $W$
# na jediničnu L2 normu i odgovarajuće skaliramo retke $H$.

# %% [markdown]
# ## 2. Lee–Seungova multiplikativna ažuriranja (MU)
#
# Gradijenti cilja su
#
# $$\nabla_H f=W^TWH-W^TA,\qquad \nabla_W f=WHH^T-AH^T.$$
#
# Elementnim množenjem i dijeljenjem dobivamo ažuriranja
#
# $$H\leftarrow H\odot\frac{W^TA}{(W^TW)H},\qquad
# W\leftarrow W\odot\frac{AH^T}{W(HH^T)}.$$
#
# Drugo ažuriranje koristi već obnovljeni $H$. Pozitivna inicijalizacija izbjegava
# početno zaključavanje elemenata na nuli. U implementaciji nazivnike odozdo
# ograničavamo strojnim epsilonom radi zaštite od dijeljenja nulom.
# Lee i Seung dokazuju nerast cilja za izvorna ažuriranja; sam nerast ne jamči
# konvergenciju faktora u stacionarnu točku. MU može vrlo sporo napredovati.

# %% [markdown]
# ## 3. HALS: egzaktno ažuriranje jednog retka ili stupca
#
# Uz fiksiran $W$ označimo $B=W^TA$ i $C=W^TW$.
# Minimizacija po retku $H_{r,:}$ uz ostale retke fiksirane daje
#
# $$H_{r,:}\leftarrow\max\!\left(0,
# H_{r,:}+\frac{B_{r,:}-(CH)_{r,:}}{C_{rr}}\right).$$
#
# Nakon prolaza po recima $H$ izračunamo $B=AH^T$, $C=HH^T$ i ažuriramo
#
# $$W_{:,r}\leftarrow\max\!\left(0,
# W_{:,r}+\frac{B_{:,r}-(WC)_{:,r}}{C_{rr}}\right).$$
#
# Svako ažuriranje rješava pripadni nenegativni potproblem u zatvorenom obliku.
# Koristimo najnovije vrijednosti prethodno ažuriranih redaka i stupaca.
# Ako je nazivnik nula, pripadnu komponentu preskačemo.
# HALS je opisan u Gillisovu pregledu (§3.1.5).
#
# Obje metode koristit će isti seed, početne faktore i početno skaliranje.
# Uobičajeno zaustavljanje prati malu relativnu promjenu cilja ili dosezanje
# maksimalnog broja iteracija; to nije potvrda stacionarnosti.

# %% [markdown]
# ## 4. Sintetički primjer s tri poznate teme
#
# Svaka tema ima četiri karakteristične značajke, a svaka skupina 30 dokumenata.
# Dodajemo malu pozitivnu primjesu drugih tema i šum. Gledamo rekonstrukciju
# i grupiranje; identični faktori nisu nužni zbog permutacije i nejedinstvenosti NMF-a.

# %%
rng = MersenneTwister(42)
W_true = zeros(12, 3)
for r in 1:3
    W_true[4r-3:4r, r] = 0.5 .+ rand(rng, 4)
end
H_true = 0.03 .* rand(rng, 3, 90)
synthetic_labels = repeat(1:3; inner=30)
for j in eachindex(synthetic_labels)
    H_true[synthetic_labels[j], j] += 1 + rand(rng)
end
A_synthetic = W_true * H_true + 0.015 .* rand(rng, 12, 90)
nmf(A_synthetic, 3; maxiter=2)
nmf(A_synthetic, 3; method=:hals, maxiter=2)
synthetic_fits = (
    mu=nmf(A_synthetic, 3; rng=MersenneTwister(1), maxiter=300, tol=0),
    hals=nmf(A_synthetic, 3; method=:hals, rng=MersenneTwister(1), maxiter=300, tol=0),
)
display([(method=name, relative_error=fit.relative_error,
          clustering_scores(synthetic_labels, topic_assignments(fit.W, fit.H))...)
         for (name, fit) in pairs(synthetic_fits)])

# %%
display(save_figure("synthetic_factors", synthetic_figure(A_synthetic, synthetic_fits.hals.W, synthetic_fits.hals.H)))
display(save_figure("synthetic_convergence", convergence_figure(synthetic_fits, sum(abs2, A_synthetic))))

# %% [markdown]
# ## 5. BBC News i konstrukcija TF-IDF matrice
#
# Koristimo [BBC skup Dereka Greenea](https://derekgreene.com/bbc/):
# 2 225 članaka iz 2004.–2005. u pet kategorija. Pripremljeni podaci imaju
# 9 635 termina; stemming, stop-riječi i rijetki termini već su obrađeni.
# Matrica sadrži frekvencije, pa računamo
#
# $$\operatorname{idf}_i=\log\frac{n+1}{\operatorname{df}_i+1}+1,
# \qquad A_{ij}=\operatorname{tf}_{ij}\operatorname{idf}_i,$$
#
# te svaki nenulti stupac normaliziramo na jediničnu L2 normu. Koristimo
# zaglađeni IDF; to je navedena varijanta, a ne doslovna reprodukcija Xuova pokusa.
# Ne centriramo podatke jer bismo time mogli dobiti negativne vrijednosti.
#
# Podaci se pri prvom pozivu preuzimaju u `data/`, uz provjeru SHA-256.
# Oznake izvornih kategorija ne sudjeluju u faktorizaciji.

# %%
bbc = load_bbc()
A = tfidf(bbc.counts)
display((termini=size(A, 1), dokumenti=size(A, 2), nenulti=nnz(A),
         gustoca=nnz(A)/length(A), prazni_dokumenti=count(iszero, vec(sum(abs2, A; dims=1)))))
display(save_figure("bbc_dataset", dataset_figure(bbc)))

# %% [markdown]
# ## 6. Konvergencija na BBC-u
#
# Za prikaz putanje obje metode izvodimo 300 iteracija s istim seedom, bez
# prijevremenog zaustavljanja. Prikazujemo relativnu pogrešku $\|A-WH\|_F/\|A\|_F$.
# Puna matrica $WH$ ne stvara se u svakoj iteraciji: cilj računamo preko malih
# Gramovih matrica i identiteta
#
# $$\|A-WH\|_F^2=\|A\|_F^2-2\langle W,AH^T\rangle
# +\langle W^TW,HH^T\rangle.$$
#
# Blizu točnog rješenja koristimo izravni rezidual po blokovima zbog gubitka
# znamenaka u prethodnom izrazu. Kod BBC-a je bitna rijetkost matrice $A$.

# %%
nmf(A[:, 1:40], 5; maxiter=2)
nmf(A[:, 1:40], 5; method=:hals, maxiter=2)
bbc_curves = (
    mu=nmf(A, 5; rng=MersenneTwister(1), maxiter=300, tol=0),
    hals=nmf(A, 5; method=:hals, rng=MersenneTwister(1), maxiter=300, tol=0),
)
display(save_figure("bbc_convergence", convergence_figure(bbc_curves, sum(abs2, A))))

# %% [markdown]
# ## 7. Usporedba metoda, broja tema i inicijalizacije
#
# Ispitujemo $k\in\{3,5,8,10\}$ i deset seedova. Pokus s $k=5$ koristi
# unaprijed poznat broj kategorija; ostali pokazuju osjetljivost na izbor $k$.
# To je opisna analiza istog korpusa, bez tvrdnje o predviđanju na novim dokumentima.
#
# K-means iz paketa `Clustering.jl` dobiva istu normaliziranu matricu, uz k-means++
# inicijalizaciju. Za njega jednom stvaramo gustu kopiju (oko 164 MiB), jer
# paket pri ažuriranju centara pristupa pojedinim elementima. Pretvorba je
# izvan mjerenja; NMF koristi rijetki ulaz. Njegov prikaz dokumenta jednim centroidom ima drukčije
# ograničenje od aditivne NMF kombinacije; zato pogreška rekonstrukcije sama
# ne odlučuje koja metoda bolje grupira.
#
# **ARI** uspoređuje parove dokumenata uz korekciju za slučajno slaganje.
# **NMI** koristimo u obliku $2I(C;K)/(H(C)+H(K))$. Obje mjere ne ovise
# o proizvoljnom numeriranju grupa; identične particije daju 1.
#
# Prije mjerenja zagrijavamo metode. Vrijeme uključuje inicijalizaciju i
# računanje, a isključuje preuzimanje, kompilaciju zagrijanih poziva, grafove i
# evaluaciju. Bilježnica koristi jednu BLAS dretvu. Prikazujemo medijan vremena
# te sredinu i standardnu devijaciju mjera grupiranja. Granica je 300 iteracija;
# tolerancija relativne promjene cilja je $10^{-6}$ za NMF. K-means koristi
# vlastiti kriterij zaustavljanja, pa broj iteracija nije izravno usporediv.

# %%
ks = [3, 5, 8, 10]
seeds = 1:10
experiments = run_experiments(A, bbc.labels; ks, seeds, maxiter=300, tol=1e-6)
summary = summarize_runs(experiments.rows)
write_results(joinpath(results_directory, "bbc_runs.csv"), experiments.rows)
write_results(joinpath(results_directory, "bbc_summary.csv"), summary)
display(markdown_table(sort(summary; by=row -> (row.k, row.method)), [
    :method=>"Metoda", :k=>"k", :runs=>"Pokusi", :ari_mean=>"ARI sredina", :ari_std=>"ARI std",
    :nmi_mean=>"NMI sredina", :nmi_std=>"NMI std", :error_mean=>"Rel. pogreška",
    :seconds_median=>"Vrijeme (s)",
]))

# %%
display(save_figure("bbc_comparison", comparison_figure(summary)))

# %% [markdown]
# ## 8. Koje smo teme otkrili?
#
# Za tumačenje uzimamo HALS s $k=5$, s najmanjom ciljnom funkcijom među deset
# inicijalizacija. Izbor ne koristi ARI, NMI ni oznake kategorija. Brojevi tema
# nemaju unaprijed zadano značenje. Termini su stemovi iz pripremljenog rječnika.
#
# Izvorne kategorije uredničke su oznake: mogu se preklapati sadržajem. Članak
# o televizijskoj tehnologiji ili ekonomiji nogometa može imati više tema.

# %%
selected = experiments.best[(:hals, 5)]
fit = selected.fit
topics = top_terms(fit.W, bbc.terms; count=12)
topic_rows = [(topic=r, terms=join(topics[r], ", ")) for r in 1:5]
display((odabrani_seed=selected.seed, clustering_scores(bbc.labels, fit.assignments)...))
display(markdown_table(topic_rows, [:topic=>"Tema", :terms=>"Najvažniji termini"]))
write_results(joinpath(results_directory, "bbc_assignments.csv"),
    [(document=bbc.documents[j], category=bbc.categories[bbc.labels[j]], topic=fit.assignments[j])
     for j in eachindex(bbc.labels)])
open(joinpath(results_directory, "bbc_topics.md"), "w") do io
    println(io, "# BBC teme — HALS, k=5, seed=$(selected.seed)\n")
    for row in topic_rows
        println(io, "- Tema $(row.topic): $(row.terms)")
    end
end
display(save_figure("bbc_confusion", confusion_figure(bbc.labels, fit.assignments, bbc.categories, 5)))

# %% [markdown]
# ## 9. Reprezentativni i mješoviti članci
#
# Sljedeća tablica prikazuje dokument s najvećim relativnim udjelom svake teme
# među dokumentima pridruženima toj temi. Udjeli su L1 normalizirane težine $H$;
# nisu kalibrirane vjerojatnosti. Identifikatori upućuju na članke u izvornom
# [arhivu tekstova](https://derekgreene.com/datasets/bbc-fulltext.zip).
# Uz oznaku kategorije prikazujemo najvažnije TF-IDF termine samog dokumenta.

# %%
article_texts = load_bbc_texts()
article_title(document) = first(split(article_texts[document], '\n'))
weights = fit.H ./ max.(sum(fit.H; dims=1), eps(Float64))
representatives = [begin
    members = findall(==(r), fit.assignments)
    if isempty(members)
        (topic=r, document="—", title="—", category="—", weight=0.0, terms="Prazna grupa")
    else
        j = members[argmax(weights[r, members])]
        words = bbc.terms[sortperm(Vector(A[:, j]); rev=true)[1:10]]
        (topic=r, document=bbc.documents[j], title=article_title(bbc.documents[j]), category=bbc.categories[bbc.labels[j]],
         weight=weights[r, j], terms=join(words, ", "))
    end
end for r in 1:5]
display(markdown_table(representatives, [:topic=>"Tema", :document=>"Dokument", :title=>"Naslov", :category=>"Kategorija",
                                        :weight=>"Udio teme", :terms=>"Termini dokumenta"]))

# %% [markdown]
# Za analizu neslaganja svakoj temi opisno pridružimo njezinu najčešću izvornu
# kategoriju. To preslikavanje koristi oznake **nakon** grupiranja i služi
# tumačenju primjera; ne koristimo ga za učenje ni kao klasifikacijsku točnost.
# Prikazujemo neslaganja s najmanjim razmakom dviju najvećih težina tema.

# %%
cross_table = contingency(bbc.labels, fit.assignments; classes=5, k=5)
majority = [argmax(column) for column in eachcol(cross_table)]
margins = [begin
    ordered = sort(weights[:, j]; rev=true)
    ordered[1] - ordered[2]
end for j in axes(weights, 2)]
disagreements = findall(j -> majority[fit.assignments[j]] != bbc.labels[j], eachindex(bbc.labels))
examples = sort(disagreements; by=j -> margins[j])[1:min(8, length(disagreements))]
display(markdown_table([
    (document=bbc.documents[j], title=article_title(bbc.documents[j]), category=bbc.categories[bbc.labels[j]], topic=fit.assignments[j],
     topic_category=bbc.categories[majority[fit.assignments[j]]], margin=margins[j],
     terms=join(bbc.terms[sortperm(Vector(A[:, j]); rev=true)[1:8]], ", "))
    for j in examples
], [:document=>"Dokument", :title=>"Naslov", :category=>"Izvorna kategorija", :topic=>"Tema",
    :topic_category=>"Većina u temi", :margin=>"Razmak", :terms=>"Termini"]))

# %% [markdown]
# ## 10. Zaključci i granice pokusa
#
# Sljedeći sažetak nastaje iz stvarno izračunatih rezultata za $k=5$.
# Za zaključak o praktičnoj korisnosti zajedno gledamo interpretabilnost tema,
# kvalitetu grupiranja, osjetljivost na seed i vrijeme.

# %%
five_topics = filter(row -> row.k == 5, summary)
display(markdown_table(five_topics, [:method=>"Metoda", :ari_mean=>"ARI sredina", :ari_std=>"ARI std",
                                   :nmi_mean=>"NMI sredina", :seconds_median=>"Medijan vremena (s)"]))
mu_summary = only(filter(row -> row.method == "mu", five_topics))
hals_summary = only(filter(row -> row.method == "hals", five_topics))
display(Markdown.parse("""
Na ovom računalu medijan vremena MU-a iznosi **$(round(mu_summary.seconds_median; digits=3)) s**,
a HALS-a **$(round(hals_summary.seconds_median; digits=3)) s**.
Prosječni ARI iznosi **$(round(mu_summary.ari_mean; digits=3))** za MU i
**$(round(hals_summary.ari_mean; digits=3))** za HALS.
To su rezultati ovog korpusa, inicijalizacija i kriterija zaustavljanja;
ne predstavljaju opću tvrdnju o poretku metoda.
"""))

# %% [markdown]
# - Pet tema ne može opisati sve pojedinosti teksta, pa pogreška rekonstrukcije
#   ostaje velika i kad su grupe razumne. Više tema ne mora poboljšati ARI/NMI.
# - Rezultat ovisi o inicijalizaciji. Zato uspoređujemo deset pokretanja;
#   njihovo rasipanje ne govori koliko bi metoda bila dobra na novim člancima.
# - Za rad s novim člancima trebalo bi izdvojiti testni skup i učiti rječnik
#   i IDF samo na skupu za učenje.
# - Za nastavak bi bilo zanimljivo isprobati HierNMF2 i 20 Newsgroups.
#
# ## Literatura
#
# 1. D. D. Lee, H. S. Seung, *Learning the parts of objects by non-negative matrix factorization*, Nature, 1999.
# 2. D. D. Lee, H. S. Seung, *Algorithms for Non-negative Matrix Factorization*, NIPS 2000, zbornik 2001.
# 3. N. Gillis, *The Why and How of Nonnegative Matrix Factorization*, 2014, arXiv:1401.5226.
# 4. W. Xu, X. Liu, Y. Gong, *Document Clustering Based On Non-negative Matrix Factorization*, SIGIR 2003.
# 5. M. W. Berry i sur., *Algorithms and Applications for Approximate Nonnegative Matrix Factorization*, priloženi preprint 2006.
# 6. D. Kuang, B. Drake, H. Park, *Fast Clustering and Topic Modeling Based on Rank-2 Nonnegative Matrix Factorization*, 2015.
# 7. D. Greene, P. Cunningham, *Practical Solutions to the Problem of Diagonal Dominance in Kernel Document Clustering*, ICML 2006.
