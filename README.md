# Projet 12 : POC avantages sportifs

Pipeline de données qui calcule les avantages liés aux activités sportives des salariés d'une entreprise de Lattes (34970) :
- une **prime de 5 % du salaire brut** pour les salariés dont le trajet domicile-travail est sportif (marche, course, vélo, trottinette);
- **5 jours bien-être** pour ceux qui font au moins 15 activités par an.

Les taux et les seuils sont des paramètres modifiables, et le pipeline est rejouable (recalcul de tout l'historique).

> Ce README est un squelette. Les sections installation, lancement et schéma d'architecture seront complétées en fin de projet.

## Structure du dépôt

Les dossiers sont créés au fur et à mesure, avec leur premier fichier. Les chiffres renvoient aux phases de `context/todo.md`.

| Dossier | Ce que ça signifie | Ce qu'on y trouvera |
|---|---|---|
| `data/raw/` | Données **brutes**: les fichiers d'origine, jamais modifiés. À ne pas confondre avec le schéma `raw` de la base, qui est la copie de ces données en base. | Les deux fichiers Excel sources (RH et sportif). **Exclu de GitHub**: données personnelles. |
| `database/` | Mise en place de la **base de données** PostgreSQL. Scripts lancés une fois, à la main. | Création des rôles (écriture pour le pipeline, lecture seule pour Power BI), des schémas `raw`, `staging`, `marts`, `ops`, de la table `parametres` et des tables de suivi (phase 2). |
| `scripts/` | Les **scripts Python** du pipeline. | Nettoyage des fichiers, simulation des activités Strava, contrôle des trajets Google Maps, messages Slack, journalisation des exécutions (phases 3, 4, 5, 9, 10). |
| `dags/` | Les **DAG** Airflow. Un DAG est un enchaînement d'étapes dans un ordre fixe, sans retour en arrière. | Le pipeline complet: nettoyage, simulation, trajets, tests, dbt, journalisation (phase 8). |
| `dbt/` | Le projet **dbt**: transformations SQL et calcul des avantages, relancés à chaque exécution. | Modèles `staging` et `marts` (éligibilité à la prime, coût, jours bien-être, pratique sportive) et leurs tests (phase 7). |
| `gx/` | Les tests de qualité des sources (**Great Expectations**). | Les règles qui vérifient les données avant écriture: ID unique, salaire positif, sports connus, dates valides (phase 6). |
| `powerbi/` | Le **reporting** Power BI. | Le fichier `.pbix` (phase 11). |
| `docs/` | La **documentation** du projet. | Schémas d'architecture, captures, notes techniques. |
| `context/` | Le **contexte du projet** (travail de pilotage, pas du code). | Cadrage, décisions, todo, suivi du mentor, veille. |

À la racine:
- `CLAUDE.md`: règles de travail avec l'assistant IA.
- `log_ia.md`: journal de chaque modification faite par l'IA et de son objectif.
- `.gitignore`: ce qui ne doit jamais partir sur GitHub (`.env`, `.venv/`, `data/raw/`).
