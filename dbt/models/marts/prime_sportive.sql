-- Une ligne par salarie, sans nom ni adresse. La distance n'exclut personne (D15).
with parametres as (
    select max(valeur) filter (where nom = 'taux_prime') as taux_prime
    from {{ source('ops', 'parametres') }}
),
salaries as (
    select
        id_salarie, bu, salaire_brut, moyen_deplacement,
        moyen_deplacement in ('Marche/running', 'Vélo/Trottinette/Autres') as eligible
    from {{ ref('stg_salaries') }}
)
select
    s.*,
    case when s.eligible then round(s.salaire_brut * p.taux_prime, 2) else 0 end as montant_prime
from salaries s
cross join parametres p
