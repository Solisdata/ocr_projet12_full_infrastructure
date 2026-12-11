-- Distances jamais negatives (vide autorise : sport sans distance).
select 'activites' as origine, id_salarie, distance_m
from {{ source('raw', 'activites') }}
where distance_m < 0
union all
select 'distances', id_salarie, distance_m
from {{ source('raw', 'distances') }}
where distance_m < 0
