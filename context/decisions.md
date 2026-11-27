# Journal des décisions

Pour chaque décision: choix, alternatives, raison, point de challenge visé (outils / défis techniques / scalabilité / qualité des flux).

## D1. Orchestrateur: Apache Airflow
- **Date**: 2026-11-27
- **Choix**: Airflow, lancé via Docker Compose
- **Alternatives évoquées**: orchestrateur plus léger (Prefect, Kestra...), simples scripts planifiés
- **Raison**: souhait d'apprendre Airflow (décision de Mathilde). Outil standard du métier, interface de suivi des exécutions utile pour le monitoring.
- **Contrepartie**: plus lourd à installer et à faire tourner qu'un outil léger. À justifier devant l'évaluateur (pertinence des outils / scalabilité).

## D2. Architecture: proposition B sans Prometheus ni Grafana
- **Date**: 2026-11-27
- **Choix**: Airflow (orchestration, D1) + Python (extraction, nettoyage, simulation Strava, contrôle des trajets) + PostgreSQL (couches raw, staging, marts + table parametres) + dbt (transformations SQL, calcul des avantages, `dbt test` sur les marts) + Great Expectations (tests des sources avant écriture) + Power BI (vues en lecture seule) + Slack (message par activité et alertes). Le tout dans Docker Compose.
- **Monitoring**: tables de suivi `pipeline_runs` et `quality_results` + interface Airflow + alertes Slack. Pas de Prometheus ni Grafana.
- **Alternatives**: A (sans dbt), C (Kestra seul pour orchestration et monitoring). Schémas dans l'artifact « Architectures Avantages Sportifs ».
- **Raison**: dbt apporte des transformations SQL versionnées, un graphe de lignage (`dbt docs`) et des tests sur les tables finales. Prometheus et Grafana écartés: deux outils de plus et du développement pour exposer des métriques, alors que 161 salariés et un pipeline quotidien sont couverts par les tables de suivi et l'interface Airflow.
- **Contreparties**: plus d'outils à apprendre et défendre qu'en A. Risque de doublon entre dbt test et Great Expectations, à éviter par une répartition (voir D3).
- **Scalabilité**: Docker Compose maintenant. Trajectoire: Airflow multi-workers puis base gérée dans le cloud puis entrepôt cloud. Traitements idempotents, paramètres hors du code, transformations dans la base.
- **Environnement (précision du 2026-11-27)**: Docker Compose uniquement pour Airflow. Airflow ne tourne pas nativement sous Windows et Docker est la pratique standard en entreprise (conseillé par le mentor). Le reste (Python, dbt, Great Expectations, PostgreSQL) peut rester en natif. Alternative écartée: Airflow dans WSL2 (Ubuntu), possible mais moins courant et plus long à configurer. Docker Desktop est déjà installé sur le poste, WSL2 n'a que la distribution interne de Docker.
- **Alertes (précision du 2026-11-27)**: un message Slack est envoyé quand un problème survient pendant l'exécution du pipeline (tâche Airflow en échec, test Great Expectations ou dbt test en échec). Il part sur un **canal Slack dédié aux alertes**, distinct du canal des messages par activité. Personne ne consulte les tables de suivi chaque matin: elles servent à diagnostiquer après une alerte, à garder l'historique (volumétrie, tests) et à alimenter une page de suivi dans Power BI.
- **Statut**: choisi par Mathilde, à faire valider par le mentor (workflow, architecture et outils attendus la semaine suivant le 2026-11-27).

## À décider ensuite
- D3. Répartition des tests: proposition Great Expectations sur les fichiers sources, `dbt test` sur les marts (à confirmer, éviter le doublon)
- D4. Mécanisme « temps réel » pour la démo (polling ou notification Postgres)
- D5. Stockage des paramètres et calcul des KPI (table de paramètres + dbt/vues SQL)
- D6. Nature des messages Slack: un par activité, récapitulatif des primes, ou les deux (à clarifier avec le mentor)

## Logigramme (mermaid, compatible Notion)
```mermaid
flowchart TD
    A[Fichiers RH] --> C[1 Nettoyage et chargement PostgreSQL]
    B[Fichier sportif] --> C
    C --> D[2 Simulateur Strava]
    D --> E[3 Controle trajets Google Maps]
    E --> F[4 Tests qualite]
    F --> G[(5 PostgreSQL + parametres + vues SQL)]
    G --> H[6a Slack]
    G --> I[6b Power BI]
    G --> J[6c Monitoring]
    K{{Airflow orchestre 1 a 4}} -.-> C
```
