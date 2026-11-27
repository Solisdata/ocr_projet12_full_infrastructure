# Données sources (dossier `data/raw/`)

## `Données+RH (1).xlsx` : 161 salariés
Colonnes: ID salarié, Nom, Prénom, Date de naissance, BU, Date d'embauche, Salaire brut, Type de contrat, Nombre de jours de CP, Adresse du domicile, Moyen de déplacement.

- ID salarié: 161 valeurs uniques, aucune vide
- BU: Finance 42, Support 35, Ventes 33, R&D 26, Marketing 25
- Contrat: CDI 149, CDD 12
- Salaire brut: de 25 570 à 74 990, masse salariale ≈ 8,12 M. Donc la prime de 5 % pour tous les éligibles coûterait au maximum ≈ 406 k
- Jours de CP: de 25 à 29
- Moyen de déplacement: véhicule thermique/électrique 73, Vélo/Trottinette/Autres 54, Transports en commun 20, Marche/running 14
- Adresses: surtout autour de Montpellier (Lattes, Pérols, Mauguio, Castelnau-le-Lez...), certaines plus lointaines (ex. Nîmes)
- Données sensibles (salaire, adresse, naissance): à protéger

**Éligibilité à la prime (à confirmer)**: moyen de déplacement sportif = « Marche/running » ou « Vélo/Trottinette/Autres » (68 salariés au plus), puis contrôle de la distance par Google Maps (≤ 15 km marche, ≤ 25 km vélo).

## `Données+Sportive.xlsx` : 161 lignes utiles (+ 838 lignes vides)
Colonnes: ID salarié, Pratique d'un sport.
- Le fichier compte 999 lignes, dont **838 lignes totalement vides** (ID vide, sport vide). Il reste **161 lignes, une par salarié**, tous présents dans le RH, sans doublon.
- 95 salariés déclarent un sport, 66 aucun
- Valeurs: Runing (faute de frappe, à normaliser en Running) 18, Randonnée 16, Tennis 11, Natation 8, Football 6, Rugby 6, Badminton 5, Voile 5, Judo 4, Boxe 4, Escalade 3, Triathlon 3, Équitation 2, Tennis de table 2, Basketball 2
- Un seul sport par salarié (une seule valeur par ID)
- Les ID sont stockés en nombres décimaux (float): à convertir en entier

## Croisement sport pratiqué / moyen de déplacement
| Déplacement | Avec sport | Sans sport |
|---|---|---|
| Véhicule thermique/électrique | 46 | 27 |
| Vélo/Trottinette/Autres | 29 | 25 |
| Transports en commun | 12 | 8 |
| Marche/running | 8 | 6 |

## Points de qualité à traiter dans le pipeline
- Faute « Runing »
- 838 lignes vides à supprimer
- ID en float à convertir en entier
- Cohérence entre sport pratiqué et moyen de déplacement
- Le fichier sportif ne contient que le sport pratiqué, pas les activités: les activités (dates, distances) viennent de la simulation Strava
