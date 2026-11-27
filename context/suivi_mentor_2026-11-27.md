# Suivi mentor — 2026-11-27

Compte rendu collé tel quel par Mathilde. Mes commentaires sont dans la section finale.

## Action items
- [ ] Mathilde: préparer pour la semaine prochaine le diagramme de workflow, l'architecture technique et le choix des outils (avec justification), à faire valider par le mentor avant l'implémentation.

## Décisions
- Mathilde prend l'**option B** du projet 12, avec la mission fictive (aucune raison donnée).
- **Pas d'anonymisation** des données RH, mais les données sensibles pourront être masquées. La solution est destinée aux RH et ces informations sont nécessaires à l'analyse, donc on ne peut pas les supprimer.
- Le choix des outils se fait juste après la planification (workflow), avant l'implémentation. Le workflow fait ressortir les étapes, ce qui montre quel outil sert à quelle étape.

## Résumé

### Statut de formation et de projet
- La soutenance de Mathilde s'est bien passée. Le projet précédent sera repris par le projet 13.
- Le dashboard affiche un retard. Une nouvelle formation s'ouvre le 2 décembre. Mathilde aurait préféré qu'on allonge la formation actuelle plutôt que d'en ouvrir une nouvelle. Le prochain suivi passera sur un autre bloc de formation.

### Cadrage du projet 12
- Projet global qui reprend les compétences acquises depuis le projet 2.
- Sources: données RH (salaire, moyen de déplacement, pratique sportive) et données Strava simulées (POC).
- Objectif: un outil qui calcule des primes selon l'activité sportive et les déplacements actifs (non motorisés).
- Le paramétrage doit être facile à changer, pour simuler des scénarios de coût pour l'entreprise. Les primes sont envoyées aux employés par Slack.
- Le projet ne fournit pas d'étapes. Le mentor demande de s'organiser et de suivre les étapes des projets précédents:
  1. Planification, avec un diagramme de workflow
  2. Extraction, nettoyage, transformation
  3. Monitoring, tests, alertes
  4. Utilisation de GitHub, comme pour les autres projets
- Le mentor demande de « se mettre dans la casquette d'un ingénieur ».

### Choix des outils
- Mathilde se demande si Airflow est surdimensionné, mais il lui permettrait de le découvrir.
- Le mentor conseille d'**éviter les doublons**. Exemple: Kestra fait orchestration et monitoring, donc inutile d'ajouter Airflow pour l'orchestration si Kestra sert au monitoring.
- Il conseille d'essayer un **outil nouveau** plutôt que Kestra, que Mathilde connaît déjà.
- Pistes citées par le mentor:
  - Extraction, nettoyage, transformation: Python
  - Transformations et tests: dbt, avec `dbt test`
  - Tests: Great Expectations. Pytest déconseillé, car déjà utilisé.
  - Monitoring: Grafana et Prometheus, ou rester sur Kestra
  - Alertes: email ou Slack
  - Orchestration: Airflow ou Kestra
  - Visualisation: Power BI ou Tableau
- Environnement: Docker conseillé. Mathilde peut aussi se projeter sur une mise en production (quel cloud, comment gérer la scalabilité).
- **Question ouverte**: quels outils exacts retenir (orchestration, monitoring, tests, base de données, visualisation)? Cela dépend du workflow et de l'architecture présentés. La base de données n'a pas été choisie.

### Données sensibles
- Les données contiennent des noms et des adresses, et certaines pourraient poser problème. Mathilde propose d'en reparler le moment venu.
- Le mentor indique que l'outil est destiné aux RH, donc pas besoin d'anonymiser.

### Prochaine session
- Pour la semaine prochaine: workflow, architecture technique et outils, puis validation avant l'implémentation. Le mentor précise « pas de pression ».
- Mathilde doute de sa disponibilité à midi. Un déplacement de session est possible.
