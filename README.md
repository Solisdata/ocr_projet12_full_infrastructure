# Projet 12 : POC avantages sportifs

Pipeline de données qui calcule les avantages liés au sport pour les salariés d'une entreprise de Lattes (34970) :

- une **prime de 5 % du salaire annuel brut** pour les salariés qui viennent au bureau de façon sportive (marche, course, vélo, trottinette) ;
- **5 jours bien-être** pour ceux qui ont au moins 15 activités sportives dans l'année.

Les taux et les seuils sont des **paramètres modifiables en base**, et le pipeline est **rejouable** : tout l'historique est recalculé.

## Sommaire

1. [Résultats](#résultats)
2. [Architecture](#architecture)
3. [Déroulement du pipeline](#déroulement-du-pipeline)
4. [Règles métier](#règles-métier)
5. [Qualité des données](#qualité-des-données)
6. [Sécurité](#sécurité)
7. [Installation](#installation)
8. [Utilisation](#utilisation)
9. [Structure du dépôt](#structure-du-dépôt)
10. [Choix techniques](#choix-techniques)
11. [Limites du POC](#limites-du-poc)

## Résultats

| Indicateur | Valeur |
|---|---|
| Salariés | 161, dont 95 déclarent un sport |
| Éligibles à la prime | 68, pour 172 482,50 € par an |
| Éligibles aux jours bien-être | 80, soit 400 jours |
| Activités sur 12 mois | 4 480 (**simulées**) |

## Architecture

Architecture cible. L'état de chaque brique est indiqué sous le schéma.

```mermaid
flowchart LR
    subgraph SOURCES["Sources"]
        RH["Fichier RH<br/>Excel"]
        SP["Fichier sportif<br/>Excel"]
        STR["Simulateur Strava<br/>Python"]
        MAPS["API Google Maps<br/>Routes"]
    end

    subgraph PY["Scripts Python"]
        ING["ingest.py"]
        SIM["simulate_strava.py"]
        API["api_googlemaps.py"]
    end

    subgraph PG["PostgreSQL"]
        RAW[("raw")]
        STG[("staging")]
        MARTS[("marts")]
        OPS[("ops<br/>paramètres et suivi")]
    end

    RH --> ING
    SP --> ING
    ING --> RAW
    STR --- SIM
    SIM --> RAW
    MAPS --- API
    API --> RAW
    RAW -->|dbt| STG
    STG -->|dbt| MARTS
    OPS -->|paramètres| MARTS

    MARTS --> PBI["Power BI"]
    RAW -->|nouvelle activité| SLACK["Slack<br/>#activites"]
    OPS -->|échec| ALERT["Slack<br/>#alertes-pipeline"]
    AIR["Airflow dans Docker"] -->|orchestre| PY
    AIR -->|orchestre| PG
```

| Brique | Rôle | État |
|---|---|---|
| Python | Charger les fichiers, simuler Strava, calculer les distances | Construit |
| PostgreSQL 17 | Stocker les données, les paramètres et le suivi | Construit |
| dbt | Nettoyer, tester, calculer | Construit |
| Airflow (Docker Compose) | Orchestrer et planifier | Prévu |
| Slack | Message par activité, alertes | Prévu |
| Power BI | Restitution | Prévu |

## Déroulement du pipeline

Aujourd'hui les scripts se lancent à la main, dans cet ordre.

Chaque étape peut être **rejouée sans doublon** :

| Étape | Au rejeu |
|---|---|
| Ingestion | tables vidées puis remplies, dans une seule transaction |
| Simulation | rien n'est touché si des activités existent (`--reset` pour régénérer, graine fixe) |
| Distances | nouvel appel seulement si le salarié, l'adresse ou le mode est nouveau |
| Calculs | tables `marts` reconstruites |

## Règles métier

Les deux avantages sont **indépendants**.

**Prime sportive**

```mermaid
flowchart LR
    A{"Trajet<br/>sportif ?"} -->|oui| B["salaire × taux_prime"]
    A -->|non| C["0 €"]
    B --> D{"Distance<br/>crédible ?"}
    D -->|non| E["Avertissement RH<br/>prime maintenue"]
```

**Jours bien-être**

```mermaid
flowchart LR
    A{"15 activités<br/>sur 12 mois ?"} -->|oui| B["5 jours"]
    A -->|non| C["0 jour"]
```

« L'année » : les 12 mois qui précèdent la dernière activité connue.

### Paramètres (`ops.parametres`)

| Nom | Valeur | Effet |
|---|---|---|
| `taux_prime` | 0,05 | montant de la prime |
| `distance_max_marche_km` | 15 | seuil marche et course |
| `distance_max_velo_km` | 25 | seuil vélo, trottinette, autres |
| `activites_min_bien_etre` | 15 | accès aux jours bien-être |
| `jours_bien_etre` | 5 | nombre de jours accordés |

## Qualité des données

Les tests sont écrits avec **`dbt test`**, sur les trois couches. `dbt build` suit l'ordre des dépendances : une erreur en amont empêche les calculs qui en dépendent.

```mermaid
flowchart LR
    A["raw"] --> TA{"Tests sources"}
    TA -->|erreur| X["Arrêt des calculs<br/>dépendants"]
    TA -->|ok ou avertissement| B["staging"]
    B --> TB{"Tests staging"}
    TB -->|erreur| X
    TB -->|ok| C["marts"]
    C --> TC{"Tests résultats"}
    TA --> Q[("ops.quality_results")]
    TB --> Q
    TC --> Q
```

| Couche | Contrôles | Fichiers |
|---|---|---|
| `raw` | unicité, valeurs remplies et autorisées, clés connues, salaire positif, dates et distances valides | `dbt/models/sources.yml`, `dbt/tests/` |
| `raw` | volume, valeurs plausibles, cohérence des trajets | `dbt/tests/` |
| `raw` | fraîcheur : avertissement après 2 jours, erreur après 7 | `dbt/models/sources.yml` |
| `staging` | unicité, sports corrigés, clés connues | `dbt/models/staging/schema.yml` |
| `marts` | une ligne par salarié, prime entre 0 et le salaire | `dbt/models/marts/schema.yml`, `dbt/tests/resultats_coherents.sql` |

**Gravité** : une *erreur* bloque (données inutilisables), un *avertissement* est enregistré sans bloquer (valeur inhabituelle, sport inconnu, trajet peu crédible).

Résultat actuel : 47 succès, 1 avertissement (la faute de saisie « Runing », corrigée en `staging`).

## Sécurité

Les données RH sont personnelles.

Trois comptes : `postgres` administre, `pipeline` écrit les données et lit les paramètres, `reporting` ne lit que `marts`.

- `marts` ne contient **ni nom ni adresse**.
- Les mots de passe et la clé Google sont dans `.env`, **jamais versionné**. Les fichiers RH (`data/raw/`) non plus.
- Google Maps ne reçoit **que l'adresse**, sans nom ni identifiant.
- La clé Google est restreinte à Routes API.

## Installation

Prérequis : Windows, Python 3.12, PostgreSQL 17, une clé Google Maps (Routes API, facturation activée).

```powershell
# 1. Environnement Python
py -3.12 -m venv .venv
.venv\Scripts\python.exe -m pip install -r requirements.txt

# 2. Base de données (une seule fois, demande les mots de passe)
psql -U postgres -h localhost -f database/init.sql

# 3. Secrets : copier le modèle puis le remplir
Copy-Item .env.example .env
```

Dans `.env` : `POSTGRES_DB=avantages_sportifs`, `POSTGRES_USER=pipeline`, son mot de passe et `GOOGLE_MAPS_API_KEY`.

Déposer les deux fichiers Excel (RH et sportif) dans `data/raw/`.

## Utilisation

### Premier lancement

```powershell
.venv\Scripts\python.exe scripts\ingest.py
.venv\Scripts\dotenv.exe run -- .venv\Scripts\dbt.exe run --select stg_salaries stg_sportifs --project-dir dbt --profiles-dir dbt
.venv\Scripts\python.exe scripts\simulate_strava.py
.venv\Scripts\python.exe scripts\api_googlemaps.py
.venv\Scripts\python.exe scripts\run_tests.py
```

### Documentation dbt (lignage et tests)

```powershell
.venv\Scripts\dotenv.exe run -- .venv\Scripts\dbt.exe docs generate --project-dir dbt --profiles-dir dbt
.venv\Scripts\dotenv.exe run -- .venv\Scripts\dbt.exe docs serve --project-dir dbt --profiles-dir dbt
```

Un site local s'ouvre : cliquer sur l'icône de graphe en bas à droite pour voir le lignage.

### Changer un paramètre et recalculer

Avec le compte `postgres`, puis relancer les calculs :

```sql
UPDATE ops.parametres SET valeur = 0.06 WHERE nom = 'taux_prime';
```

```powershell
.venv\Scripts\python.exe scripts\run_tests.py
```

### Voir les salariés au trajet peu crédible

```powershell
.venv\Scripts\dotenv.exe run -- .venv\Scripts\dbt.exe show --select coherence_trajet --project-dir dbt --profiles-dir dbt
```

## Structure du dépôt

```
.
├── database/
│   └── init.sql            base, rôles, schémas, paramètres, tables de suivi
├── scripts/
│   ├── db.py               connexion partagée
│   ├── ingest.py           Excel vers raw
│   ├── simulate_strava.py  12 mois d'activités simulées
│   ├── api_googlemaps.py   distances domicile-entreprise
│   └── run_tests.py        dbt build, fraîcheur, enregistrement des résultats
├── dbt/
│   ├── models/
│   │   ├── sources.yml     tables raw et leurs tests
│   │   ├── staging/        nettoyage
│   │   └── marts/          résultats
│   ├── tests/              tests écrits en SQL
│   └── macros/             nom des schémas
├── presentation/           support de soutenance
├── data/raw/               fichiers sources, non versionnés
├── requirements.txt
└── .env.example
```

## Choix techniques

| Sujet | Choix | Écarté | Raison |
|---|---|---|---|
| Base | PostgreSQL | SQLite, MySQL, entrepôt cloud | droits par rôle, gratuit, connectable à Power BI |
| Ingestion | script Python | Airbyte | deux fichiers seulement |
| Transformations | dbt Core | SQL dans Python | versionné, testé, lignage |
| Tests | `dbt test` | Great Expectations, Soda | un seul outil, pas de doublon |
| Distances | Routes API, résultat gardé en base | recalcul à chaque lancement | coût, et panne de l'API sans effet sur l'existant |
| Orchestration (prévu) | Airflow | Kestra | découvrir un outil répandu |

## Limites du POC

- Les activités sont **simulées** : le nombre d'éligibles aux jours bien-être dépend des hypothèses du simulateur (3 à 100 activités par sportif).
- La prime porte sur le salaire annuel complet, sans prorata à la date d'embauche.
- La distance écarte les trajets invraisemblables, elle ne prouve pas que le salarié vient réellement à vélo ou à pied.
- Une adresse mal comprise par Google peut donner une distance fausse mais sous le seuil.
- Tout tourne en local. En production : base gérée, hébergée en Europe, connexion chiffrée.
