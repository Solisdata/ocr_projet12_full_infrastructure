select
    id,
    id_salarie,
    date_debut,
    type        as sport,
    distance_m,
    date_fin,
    date_fin - date_debut as duree,
    commentaire
from {{ source('raw', 'activites') }}
