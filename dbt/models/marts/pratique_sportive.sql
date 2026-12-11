-- Pratique par salarie, sport et mois.
select
    a.id_salarie,
    s.bu,
    a.sport,
    date_trunc('month', a.date_debut)::date as mois,
    count(*)                                as nb_activites,
    round(sum(a.distance_m) / 1000.0, 1)    as distance_km,
    round(sum(extract(epoch from a.duree)) / 3600, 1) as duree_h
from {{ ref('stg_activites') }} a
join {{ ref('stg_salaries') }} s using (id_salarie)
group by 1, 2, 3, 4
