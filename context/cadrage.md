# Note de cadrage: POC Avantages Sportifs

Source: `Note_cadrage_projet12.pdf` + mail du commanditaire. Ce fichier est un résumé de travail.

## Contexte
Après un système de récompense pour les gestes écologiques, l'entreprise veut récompenser les salariés sportifs. Un POC est lancé avant l'annonce officielle.

## Objectifs du POC
1. Tester la faisabilité technique
2. Déterminer les données à collecter pour évaluer l'activité physique
3. Calculer l'impact financier des avantages pour l'entreprise

## Avantages
- **Prime sportive**: 5 % du salaire annuel brut pour les salariés qui viennent au bureau en pratiquant une activité physique (vélo, trottinette, course à pied, marche...). Le déplacement doit être sportif **la majorité du temps**. Basé sur le **déclaratif** (colonne du fichier RH).
- **5 journées bien-être**: pour les salariés ayant une activité physique hors travail. Éligibilité: **au moins 15 activités dans l'année**. Aujourd'hui déclaré dans un Google Doc, à terme récupéré via Strava.
- **Les paramètres ne sont pas fixes** (taux, seuils, jours...): ils doivent être modifiables sans toucher au code.

## Périmètre
1. Infrastructure de données: base de données **sécurisée**
2. Création des données: simuler l'API Strava, générer les messages Slack et les infos de pratique sportive
3. Tests sur les données (Great Expectations ou Soda): distances non négatives, dates valides, etc. Tests documentés
4. Pipeline ETL
5. Monitoring des flux: volumétrie et état d'exécution du pipeline
6. Restitution Power BI: coût des solutions, nombre de jours supplémentaires, pratique sportive...

## Contraintes
- Outils au choix
- Robustesse et sécurité: données RH sensibles
- Code sur GitHub avec un **README détaillé**

## Spécificités du POC
1. **Contrôle des déclarations de trajet**: calculer avec l'**API Google Maps** la distance domicile → entreprise selon le mode de déplacement. Adresse entreprise: 1362 Av. des Platanes, 34970 Lattes.
   - Marche / course à pied: max **15 km**
   - Vélo / trottinette / autres: max **25 km**
   - Règles à faire évoluer. Exemple: marche déclarée mais 50 km de distance = erreur probable, à **faire remonter**.
2. **Générer 12 mois d'historique** d'activités (plusieurs milliers de lignes), à partir des fichiers RH, stockés en **base de données** pour pouvoir injecter des données « live » (test des messages Slack).
3. **Messages Slack** automatiques à chaque activité, par exemple:
   - « Bravo Juliette Mendes ! Tu viens de courir 10,8 km en 46 min ! Quelle énergie ! 🔥🏅 »
   - « Magnifique Laurence Morvan ! Une randonnée de 10 km terminée et un nouveau spot à découvrir ! 🌄 ("commentaire") 🏕 »

## Format des données d'activité (simulation Strava)
ID ; ID salarié ; Date de début ; Type (sport) ; Distance en mètres (vide si non pertinent, ex. escalade) ; Date de fin (l'exemple de la note montre un temps écoulé en secondes) ; Commentaire.

## Architecture
Un exemple d'architecture figure en page 3 de la note (schéma image, non lisible en texte). À consulter dans le PDF.

## Questions ouvertes
- Fichiers RH: pas encore dans `context/` (le mail dit qu'ils sont en pièces jointes)
- Incohérence date de fin / temps écoulé: à trancher
