-- Les resultats couvrent tous les salaries, et la prime reste entre 0 et le salaire.
select 'prime hors bornes' as probleme
from {{ ref('prime_sportive') }}
where montant_prime < 0 or montant_prime > salaire_brut
union all
select 'salaries manquants'
where (select count(*) from {{ ref('prime_sportive') }})  <> (select count(*) from {{ ref('stg_salaries') }})
   or (select count(*) from {{ ref('jours_bien_etre') }}) <> (select count(*) from {{ ref('stg_salaries') }})
