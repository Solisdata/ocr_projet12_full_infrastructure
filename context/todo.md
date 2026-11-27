# TODO projet 12 (architecture D2), dans l'ordre chronologique

Chaque phase correspond à une case du logigramme. Les installations sont faites au début de la phase qui en a besoin, avec un test juste après. Pour suivre l'avancement: quand une phase est finie, passer sa classe de `todo` à `done` dans le logigramme (`doing` pour la phase en cours).

Échéance mentor: workflow, architecture et outils validés avant d'implémenter (séance suivant le 2026-11-27). Fin du projet: 2027-01-15.

## Logigramme d'avancement

```mermaid
flowchart TD
    P0["0 Validation mentor"]:::doing --> P1["1 Comptes et socle"]:::todo
    P1 --> P2["2 Base PostgreSQL"]:::todo
    P2 --> P3["3 Nettoyage RH et sportif"]:::todo
    P3 --> P4["4 Simulation Strava"]:::todo
    P4 --> P5["5 Controle trajets Google Maps"]:::todo
    P5 --> P6["6 Tests sources Great Expectations"]:::todo
    P6 --> P7["7 dbt : calcul et tests des avantages"]:::todo
    P7 --> P8["8 Airflow et Docker : pipeline complet"]:::todo
    P8 --> P9["9 Slack et monitoring"]:::todo
    P9 --> P10["10 Demo temps reel"]:::todo
    P10 --> P11["11 Power BI"]:::todo
    P11 --> P12["12 Livrables"]:::todo
    classDef done fill:#c8e6c9,stroke:#2e7d32
    classDef doing fill:#fff3cd,stroke:#b58900
    classDef todo fill:#f5f5f5,stroke:#999999
```

## Phase 0. Validation (en cours)
Fait: décisions D1 et D2, schémas d'architecture, diapositives 19 et 20, journal des décisions.
- [ ] Faire valider workflow, architecture et outils par le mentor
- [ ] Clarifier avec le mentor: messages Slack = un par activité, récapitulatif des primes, ou les deux (D6)

## Phase 1. Comptes et socle
Installations
- [ ] Git: `git --version`
- [ ] Compte GitHub et dépôt (privé au début)
- [ ] Slack: espace de travail, canaux `#activites` et `#alertes-pipeline`, une application avec un webhook entrant par canal
- [ ] Google Cloud: projet et clé API Maps (Distance Matrix ou Routes), clé restreinte. Un compte de facturation peut être exigé (à vérifier)
- [ ] Python 3.12 (déjà installé): `python -m venv .venv`, activer
- [ ] `pip install pandas openpyxl sqlalchemy psycopg2-binary requests python-dotenv`, vérifier les imports
- [ ] Docker Desktop (déjà installé): le démarrer, `docker version`, `docker compose version`
Fichiers
- [ ] `README.md` (squelette)
- [ ] `.gitignore` (`.env`, `.venv`, `data/raw`)
- [ ] `.env.example` et `.env` (secrets, jamais sur GitHub)
- [ ] `requirements.txt`
- [ ] dossiers `data/raw/`, `sql/`, `src/`, `dags/`, `dbt/`, `gx/`, `powerbi/`, `docs/`
- [ ] premier commit

## Phase 2. Base PostgreSQL
Installations
- [ ] PostgreSQL (installeur Windows), noter mot de passe et port 5432, `psql --version`
- [ ] DBeaver ou pgAdmin (facultatif)
Fichiers (`sql/`)
- [ ] `00_roles.sql`: rôles `pipeline` (écriture) et `reporting` (lecture seule sur marts)
- [ ] `01_schemas.sql`: schémas `raw`, `staging`, `marts`, `ops`
- [ ] `02_parametres.sql`: table `parametres` (taux 5 %, 15 km, 25 km, 15 activités, 5 jours) et valeurs de départ
- [ ] `03_ops.sql`: tables `ops.pipeline_runs` et `ops.quality_results`
- [ ] Exécuter les quatre fichiers, vérifier les droits avec chaque rôle

## Phase 3. Nettoyage RH et sportif
- [ ] `src/extract_clean.py`: lire les deux fichiers de `data/raw/`
- [ ] Supprimer les 838 lignes vides, corriger « Runing », convertir les ID en entiers
- [ ] Charger dans `raw`, sans doublon si on rejoue
- [ ] Vérifier: 161 salariés, 95 avec un sport

## Phase 4. Simulation Strava
- [ ] `pip install faker`
- [ ] `src/simulate_strava.py`: 12 mois d'activités pour les salariés sportifs (graine fixe), format du cadrage
- [ ] Charger dans `raw.activites`
- [ ] Vérifier: plusieurs milliers de lignes, sport cohérent avec le fichier sportif

## Phase 5. Contrôle des trajets Google Maps
- [ ] `pip install googlemaps`
- [ ] `src/check_commute.py`: distance domicile → 1362 Av. des Platanes, 34970 Lattes selon le mode déclaré
- [ ] Cache des résultats en base (limiter appels et coût)
- [ ] Comparer à 15 km / 25 km, marquer les anomalies (marche déclarée à 50 km)

## Phase 6. Tests des sources (Great Expectations)
- [ ] `pip install great-expectations`, vérifier l'import
- [ ] Initialiser le projet dans `gx/`
- [ ] Suite RH: ID unique, salaire > 0, colonnes attendues
- [ ] Suite sportif: sport dans la liste connue, pas de lignes vides
- [ ] Suite activités: distances ≥ 0, dates valides, fin après début, salarié connu
- [ ] Écrire les résultats dans `ops.quality_results`

## Phase 7. dbt
- [ ] `pip install dbt-postgres`, `dbt --version`
- [ ] `dbt/dbt_project.yml` et `dbt/profiles.yml` (sans mot de passe en clair)
- [ ] `dbt/models/sources.yml` (tables raw)
- [ ] `dbt/models/staging/` (nettoyage SQL léger)
- [ ] `dbt/models/marts/`: éligibilité prime, coût de la prime, jours bien-être, pratique sportive (lisent `parametres`)
- [ ] `schema.yml` avec `dbt test` sur les marts
- [ ] `dbt run`, `dbt test`, `dbt docs generate` à la main

## Phase 8. Airflow et Docker
- [ ] `Dockerfile`: image Airflow avec dbt, Great Expectations et les paquets Python (les tâches tournent dans le conteneur)
- [ ] `docker-compose.yml`: Airflow, volumes pour `dags/`, `src/`, `dbt/`, `gx/`
- [ ] Lancer, ouvrir l'interface Airflow
- [ ] Vérifier que le conteneur joint PostgreSQL (hôte `host.docker.internal`)
- [ ] `dags/pipeline_avantages.py`: nettoyage → simulation → trajets → Great Expectations → dbt run → dbt test → journalisation
- [ ] Rejeu de tout l'historique sans doublons
- [ ] Planification quotidienne

## Phase 9. Slack et monitoring
- [ ] `src/notify_slack.py`: message par activité (webhook `#activites`)
- [ ] Alerte sur échec de tâche ou de test (webhook `#alertes-pipeline`, callback d'échec Airflow)
- [ ] `src/log_run.py`: journaliser chaque exécution dans `ops.pipeline_runs` (début, fin, lignes, statut)
- [ ] Provoquer un échec volontaire pour vérifier l'alerte

## Phase 10. Démo temps réel
- [ ] Choisir le mécanisme (polling ou notification, D4)
- [ ] `src/insert_activity.py`: insérer une nouvelle course
- [ ] Vérifier: message Slack puis ligne dans Power BI
- [ ] Démo 1: changer le taux dans `parametres`, rejouer, voir le coût évoluer

## Phase 11. Power BI
- [ ] Vérifier Power BI Desktop et le connecteur PostgreSQL
- [ ] Connexion avec le rôle `reporting`
- [ ] Vue sans nom ni adresse (masquage des données sensibles)
- [ ] Pages: coûts de la prime, jours bien-être, pratique sportive, anomalies, suivi du pipeline
- [ ] Enregistrer le `.pbix` dans `powerbi/`

## Phase 12. Livrables
- [ ] README complet (installation pas à pas, lancement, schéma)
- [ ] Présentation: diapos 12, 15 et 22 (dbt, Great Expectations seul), 18 (mécanisme retenu), résultats chiffrés, bilan
- [ ] Export PDF
- [ ] Dépôt GitHub propre (sans secrets)
- [ ] Répétition de la démo de bout en bout
- [ ] Nommage des fichiers (en fin de projet)
