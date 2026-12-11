-- Chaque salarie au trajet sportif doit avoir une ligne de distance.
select s."ID salarié"
from {{ source('raw', 'salaries') }} s
left join {{ source('raw', 'distances') }} d on d.id_salarie = s."ID salarié"
where s."Moyen de déplacement" in ('Marche/running', 'Vélo/Trottinette/Autres')
  and d.id_salarie is null
