-- Valeurs inhabituelles : a verifier par les RH, sans bloquer.
{{ config(severity='warn') }}
select "ID salarié"
from {{ source('raw', 'salaries') }}
where "Salaire brut" not between 20000 and 200000
   or "Date d'embauche" > current_date
   or age("Date d'embauche", "Date de naissance") < interval '16 years'
   or age("Date de naissance") > interval '70 years'
