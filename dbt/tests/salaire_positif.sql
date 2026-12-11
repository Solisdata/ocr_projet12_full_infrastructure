-- Un salaire doit etre strictement positif. Le test echoue s'il renvoie des lignes.
select *
from {{ source('raw', 'salaries') }}
where "Salaire brut" <= 0
