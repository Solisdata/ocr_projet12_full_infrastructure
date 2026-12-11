-- Declaration de trajet peu credible : distance au-dessus du seuil du mode declare.
-- Avertissement seulement (D15) : la prime reste versee, les RH verifient.
{{ config(severity='warn') }}
select s."ID salarié" as id_salarie, d.mode, d.distance_m, p.valeur as seuil_km
from {{ source('raw', 'distances') }} d
join {{ source('raw', 'salaries') }} s
  on s."ID salarié" = d.id_salarie
 and s."Adresse du domicile" = d.adresse   -- ignore une distance devenue perimee
join {{ source('ops', 'parametres') }} p
  on p.nom = case d.mode when 'WALK' then 'distance_max_marche_km' else 'distance_max_velo_km' end
where s."Moyen de déplacement" = case d.mode when 'WALK' then 'Marche/running' else 'Vélo/Trottinette/Autres' end
  and d.distance_m > p.valeur * 1000
