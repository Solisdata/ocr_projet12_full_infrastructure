-- Fin apres le debut, et pas d'activite dans le futur.
select *
from {{ source('raw', 'activites') }}
where date_fin <= date_debut
   or date_debut > current_timestamp
