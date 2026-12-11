select
    "ID salarié"              as id_salarie,
    "Nom"                     as nom,
    "Prénom"                  as prenom,
    "Date de naissance"::date as date_naissance,
    "BU"                      as bu,
    "Date d'embauche"::date   as date_embauche,
    "Salaire brut"            as salaire_brut,
    "Type de contrat"         as type_contrat,
    "Nombre de jours de CP"   as jours_cp,
    "Adresse du domicile"     as adresse_domicile,
    "Moyen de déplacement"    as moyen_deplacement
from {{ source('raw', 'salaries') }}
