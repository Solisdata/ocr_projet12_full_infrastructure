# Livrables du projet 12

## Compétences évaluées
1. Concevoir un système de suivi des flux de données pour valider en continu leur intégration
2. Ajuster les requêtes et les paramétrages des pipelines
3. Mettre en place un pipeline de données automatisé et adapté au besoin

## Livrables attendus
| N° | Livrable | Détail |
|----|----------|--------|
| 1 | Support de présentation | PDF, pas de nombre de pages imposé |

| 1 bis | Fichier Power BI (ou équivalent) | Visualisation des résultats. Démonstration en live pendant la soutenance |
| 2 | Lien GitHub | Ensemble du code du projet |

## Contenu attendu à la soutenance
- Présenter, avec un support, l'ensemble de la solution (architecture, pipeline des données, monitoring, etc.) en **justifiant les choix**
- Réaliser une **démonstration live** de la solution
- Présenter un **rapport Power BI** avec les principaux indicateurs
- **Contrainte forte:** pouvoir **relancer l'historique des indicateurs** si une source est modifiée (changement du taux ou des données entrantes). Le pipeline doit donc être rejouable / recalculable sur tout l'historique.

## Format de la soutenance
**Présentation (15 min)**
- Support avec l'ensemble des choix techniques
- Démo live, avec deux scénarios précis:
  1. **Changer un paramètre** (le pourcentage de la prime) et montrer l'évolution dans les résultats
  2. **Insérer une nouvelle course** et la voir apparaître dans **Slack** puis dans le **reporting final** (Power BI)

**Discussion (10 min)**: l'évaluateur challenge sur
- La pertinence des outils utilisés
- Le choix de la solution par rapport aux défis techniques
- La scalabilité de la solution
- La qualité des flux de données

Conséquences pour la conception: paramètres modifiables sans toucher au code, rafraîchissement rapide de bout en bout (insertion → Slack → Power BI), et un argumentaire prêt sur chacun des 4 points de challenge.

## Nommage (à régler à la toute fin du projet)
Format: `Nom_Prénom_Option_A` ou `Option_B` `_n°livrable_nomlivrable_mmaaaa` (mmaaaa = date de démarrage du projet)

- `Nom_Prénom_Option_A/B_1_support_mmaaaa`
- `Nom_Prénom_Option_A/B_2_lien_mmaaaa`
- Exemple: `Dupont_Jean_Option_B_1_support_012025`
- Titre du projet à utiliser: « Titre_du_projet_(Option B) nom_prénom »

À confirmer: l'option (A ou B) et la place du fichier Power BI dans la numérotation.
