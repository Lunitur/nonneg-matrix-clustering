# BBC podaci

`load_bbc()` automatski preuzima `bbc.zip` s
<https://derekgreene.com/datasets/bbc.zip> i provjerava SHA-256.
`load_bbc(dataset=:bbcsport)` na isti način preuzima manji sportski skup.
Preuzete arhive ostaju lokalno i ne dodaju se u repozitorij.
`load_bbc_texts()` preuzima i provjerava `bbc-fulltext.zip` za naslove i
čitanje članaka pri interpretaciji rezultata.

Izvor: <https://derekgreene.com/bbc/>. Podaci su dostupni za nekomercijalnu
i istraživačku uporabu; autorska prava nad člancima pripadaju BBC-ju.
Citirati: D. Greene i P. Cunningham, *Practical Solutions to the Problem
of Diagonal Dominance in Kernel Document Clustering*, ICML 2006.

Pripremljene arhive sadrže frekvencije termina u Matrix Market formatu,
rječnik, identifikatore dokumenata i oznake kategorija. TF-IDF računa Julia.
