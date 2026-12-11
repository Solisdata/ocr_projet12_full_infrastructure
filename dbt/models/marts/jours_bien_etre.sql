-- Une ligne par salarie. « L'annee » : 12 mois glissants jusqu'a la derniere activite connue
-- (memes donnees = memes resultats, meme rejoue plus tard).
with parametres as (
    select
        max(valeur) filter (where nom = 'activites_min_bien_etre') as activites_min,
        max(valeur) filter (where nom = 'jours_bien_etre')         as jours
    from {{ source('ops', 'parametres') }}
),
periode as (
    select max(date_debut) - interval '12 months' as depuis from {{ ref('stg_activites') }}
),
comptes as (
    select a.id_salarie, count(*) as nb_activites
    from {{ ref('stg_activites') }} a
    cross join periode
    where a.date_debut > periode.depuis
    group by a.id_salarie
)
select
    s.id_salarie,
    s.bu,
    coalesce(c.nb_activites, 0) as nb_activites,
    coalesce(c.nb_activites, 0) >= p.activites_min as eligible,
    case when coalesce(c.nb_activites, 0) >= p.activites_min then p.jours::int else 0 end as nb_jours
from {{ ref('stg_salaries') }} s
left join comptes c using (id_salarie)
cross join parametres p
