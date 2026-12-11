# Projet 12 : POC avantages sportifs

Pipeline de données qui calcule les avantages liés au sport pour les salariés d'une entreprise de Lattes (34970) :

- une **prime de 5 % du salaire annuel brut** pour les salariés qui viennent au bureau de façon sportive (marche, course, vélo, trottinette) ;
- **5 jours bien-être** pour ceux qui ont au moins 15 activités sportives dans l'année.

Les taux et les seuils sont des **paramètres modifiables en base**, et le pipeline est **rejouable** : tout l'historique est recalculé.

## Sommaire

1. [Résultats](#résultats)
2. [Architecture](#architecture)
3. [Déroulement du pipeline](#déroulement-du-pipeline)
4. [Données et lignage](#données-et-lignage)
5. [Règles métier](#règles-métier)
6. [Qualité des données](#qualité-des-données)
7. [Sécurité](#sécurité)
8. [Installation](#installation)
9. [Utilisation](#utilisation)
10. [Structure du dépôt](#structure-du-dépôt)
11. [Choix techniques](#choix-techniques)
12. [Avancement et limites](#avancement-et-limites)

## Résultats

| Indicateur | Valeur |
|---|---|
| Salariés | 161, dont 95 déclarent un sport |
| Éligibles à la prime | 68, pour 172 482,50 € par an |
| Éligibles aux jours bien-être | 80, soit 400 jours |
| Activités sur 12 mois | 4 480 (**simulées**) |

## Architecture

Trait plein : construit. Pointillés : prévu.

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

    MARTS -.-> PBI["Power BI"]
    RAW -.->|nouvelle activité| SLACK["Slack<br/>#activites"]
    OPS -.->|échec| ALERT["Slack<br/>#alertes-pipeline"]
    AIR["Airflow dans Docker"] -.->|orchestre| PY
    AIR -.->|orchestre| PG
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

```mermaid
sequenceDiagram
    actor U as Utilisateur
    participant I as ingest.py
    participant S as simulate_strava.py
    participant G as api_googlemaps.py
    participant T as run_tests.py
    participant DB as PostgreSQL
    participant M as Google Maps

    U->>I: 1. charger les fichiers
    I->>DB: raw.salaries, raw.sportifs
    U->>S: 2. simuler 12 mois
    S->>DB: lit les sportifs, écrit raw.activites
    U->>G: 3. calculer les distances
    G->>DB: lit les adresses
    loop trajets sportifs nouveaux ou modifiés
        G->>M: adresse seule
        M-->>G: distance
        G->>DB: raw.distances
    end
    U->>T: 4. tester et calculer
    T->>DB: dbt build puis fraîcheur
    T->>DB: ops.quality_results
    T-->>U: code 1 si un échec
```

Chaque étape peut être **rejouée sans doublon** :

| Étape | Au rejeu |
|---|---|
| Ingestion | tables vidées puis remplies, dans une seule transaction |
| Simulation | rien n'est touché si des activités existent (`--reset` pour régénérer, graine fixe) |
| Distances | nouvel appel seulement si le salarié, l'adresse ou le mode est nouveau |
| Calculs | tables `marts` reconstruites |

## Données et lignage

```mermaid
flowchart LR
    subgraph RAW["raw : tel que reçu"]
        r1["salaries"]
        r2["sportifs"]
        r3["activites"]
        r4["distances"]
    end
    subgraph STG["staging : nettoyé (vues)"]
        s1["stg_salaries"]
        s2["stg_sportifs"]
        s3["stg_activites"]
    end
    subgraph MARTS["marts : résultats (tables)"]
        m1["prime_sportive"]
        m2["jours_bien_etre"]
        m3["pratique_sportive"]
    end
    P["ops.parametres"]

    r1 --> s1
    r2 --> s2
    r3 --> s3
    s2 -.->|"liste des sportifs"| r3
    s1 -.->|"adresses"| r4
    s1 --> m1
    P --> m1
    s1 --> m2
    s3 --> m2
    P --> m2
    s1 --> m3
    s3 --> m3
    r4 --> c{{"test coherence_trajet"}}
    r1 --> c
    P --> c
```

### Modèle de données

```mermaid
erDiagram
    SALARIE ||--|| SPORTIF : "pratique"
    SALARIE ||--o{ ACTIVITE : "réalise"
    SALARIE ||--o| DISTANCE : "habite à"
    SALARIE ||--|| PRIME : "reçoit"
    SALARIE ||--|| JOURS_BIEN_ETRE : "obtient"

    SALARIE {
        int id_salarie PK
        string bu
        numeric salaire_brut
        string adresse_domicile
        string moyen_deplacement
    }
    SPORTIF {
        int id_salarie PK
        string sport
    }
    ACTIVITE {
        int id PK
        int id_salarie FK
        timestamp date_debut
        string sport
        int distance_m
        timestamp date_fin
        string commentaire
    }
    DISTANCE {
        int id_salarie PK
        string adresse
        string mode
        int distance_m
    }
    PRIME {
        int id_salarie PK
        boolean eligible
        numeric montant_prime
    }
    JOURS_BIEN_ETRE {
        int id_salarie PK
        int nb_activites
        boolean eligible
        int nb_jours
    }
```

## Règles métier

Les deux avantages sont **indépendants**.

### Prime sportive

```mermaid
flowchart TD
    A["Salarié"] --> B{"Mode déclaré :<br/>marche, course, vélo,<br/>trottinette, autres ?"}
    B -->|non| C["Prime = 0"]
    B -->|oui| D["Prime = salaire brut × taux_prime"]
    D --> E{"Distance au-dessus<br/>du seuil du mode ?"}
    E -->|non| F["Rien à signaler"]
    E -->|oui| G["Avertissement aux RH<br/>la prime reste versée"]
```

### Jours bien-être

```mermaid
flowchart TD
    A["Activités du salarié<br/>sur 12 mois glissants"] --> B{"Au moins<br/>activites_min_bien_etre ?"}
    B -->|oui| C["jours_bien_etre accordés"]
    B -->|non| D["0 jour"]
```

« L'année » : les 12 mois qui précèdent la dernière activité connue. Les mêmes données donnent ainsi les mêmes résultats.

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

### Gestion des erreurs visée avec Airflow (prévu)

```mermaid
flowchart TD
    A["Tâche Airflow"] --> B{"Succès ?"}
    B -->|oui| C["Étape suivante"]
    B -->|non| D{"Panne passagère ?"}
    D -->|oui| E["Relance"]
    E --> A
    D -->|non| F["Alerte Slack<br/>et trace en base"]
```

## Sécurité

Les données RH sont personnelles.

```mermaid
flowchart LR
    ADM["postgres<br/>administrateur"] -->|"crée, modifie les paramètres"| DB[("avantages_sportifs")]
    PIP["pipeline<br/>Python et dbt"] -->|"écrit"| W["raw, staging, marts"]
    PIP -->|"lit"| PAR["ops.parametres"]
    PIP -->|"écrit"| SUI["ops : suivi"]
    REP["reporting<br/>Power BI"] -->|"lit seulement"| M["marts"]
```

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

## Avancement et limites

```mermaid
flowchart LR
    A["Base"]:::fait --> B["Ingestion"]:::fait --> C["Simulation"]:::fait --> D["Trajets"]:::fait --> E["Tests et marts"]:::fait
    E --> F["Airflow"]:::prevu --> G["Slack et monitoring"]:::prevu --> H["Démo en direct"]:::prevu --> I["Power BI"]:::prevu
    classDef fait fill:#c8e6c9,stroke:#2e7d32,color:#000
    classDef prevu fill:#f5f5f5,stroke:#999999,color:#555,stroke-dasharray:4 3
```

Limites du POC :

- Les activités sont **simulées** : le nombre d'éligibles aux jours bien-être dépend des hypothèses du simulateur (3 à 100 activités par sportif).
- La prime porte sur le salaire annuel complet, sans prorata à la date d'embauche.
- La distance écarte les trajets invraisemblables, elle ne prouve pas que le salarié vient réellement à vélo ou à pied.
- Une adresse mal comprise par Google peut donner une distance fausse mais sous le seuil.
- Tout tourne en local. En production : base gérée, hébergée en Europe, connexion chiffrée.
