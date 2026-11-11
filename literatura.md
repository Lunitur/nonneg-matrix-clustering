# Bilješke uz literaturu

Radovi su spremljeni u `literatura/`. Za projekt su najvažniji Gillisov
pregled, Lee–Seungovi algoritmi i rad o grupiranju dokumenata.

| Rad | Što koristimo |
| --- | --- |
| Gillis, *The Why and How of Nonnegative Matrix Factorization* (2014) | Pregled modela i algoritama, osobito HALS (§3.1.5). Datoteka `main_NNMF-general.pdf`. |
| Lee i Seung, *Learning the parts of objects by non-negative matrix factorization* (1999) | Prikaz podataka kao zbroja nenegativnih dijelova. Datoteka `nmf_nature.pdf`. |
| Lee i Seung, *Algorithms for Non-negative Matrix Factorization* (NIPS 2000, zbornik 2001) | Multiplikativna ažuriranja i nerast ciljne funkcije. Datoteka `1861-algorithms-for-non-negative-matrix-factorization.pdf`. |
| Xu, Liu i Gong, *Document Clustering Based On Non-negative Matrix Factorization* (2003) | TF-IDF, normalizacija i grupiranje prema dominantnoj temi. Datoteka `NMF-document-clustering.pdf`. |
| Berry i sur., *Algorithms and Applications for Approximate Nonnegative Matrix Factorization* (preprint 2006) | Inicijalizacija, konvergencija i primjene na tekst. Datoteka `BBLPP-rev.pdf`. |
| Kuang, Drake i Park, *Fast Clustering and Topic Modeling Based on Rank-2 Nonnegative Matrix Factorization* (2015) | HierNMF2 i FlatNMF2, moguća nadogradnja. Datoteka `FastClusteringTopicModelingBasedOnRank2NMF2015.pdf`. |

NMF nije zajednički konveksan po oba faktora pa rješenje ovisi o početnim
faktorima. Nerast ciljne funkcije kod MU-a sam po sebi ne jamči konvergenciju
u stacionarnu točku, što Gillis posebno objašnjava.

## Izbor podataka

[BBC News](https://derekgreene.com/bbc/) sadrži 2 225 članaka iz 2004.–2005.
u pet kategorija: business, entertainment, politics, sport i tech.
Pripremljena matrica ima 9 635 termina i 286 774 nenulta elementa.
Skup je dovoljno malen za ponavljanje pokusa, a dovoljno raznolik za
tumačenje tema. Poznate kategorije omogućuju provjeru grupiranja.

Frekvencije pretvaramo u TF-IDF i normaliziramo dokumente. Predobrada skupa
već uključuje stemming, uklanjanje stop-riječi i rijetkih termina.
Koristimo zaglađeni IDF pa pokus nije doslovna reprodukcija rada Xu i sur.

Izvor: D. Greene i P. Cunningham, *Practical Solutions to the Problem of
Diagonal Dominance in Kernel Document Clustering*, ICML 2006. Podaci su
namijenjeni nekomercijalnoj i istraživačkoj uporabi.

Za manji pokus dostupan je BBCSport sa 737 članaka. Za kasniji rad na
hijerarhijskom grupiranju zanimljiv je 20 Newsgroups iz rada Kuanga i sur.
