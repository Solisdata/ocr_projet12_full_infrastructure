-- Volumetrie : une table vide ou incomplete bloque la suite.
with n as (
    select
        (select count(*) from {{ source('raw', 'salaries') }})  as salaries,
        (select count(*) from {{ source('raw', 'sportifs') }})  as sportifs,
        (select count(*) from {{ source('raw', 'activites') }}) as activites
)
select * from n
where salaries = 0
   or sportifs <> salaries   -- le fichier sportif a une ligne par salarie
   or activites < 1000       -- la note de cadrage attend plusieurs milliers de lignes
