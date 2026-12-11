select
    "ID salarié" as id_salarie,
    case
        when "Pratique d'un sport" = 'Runing' then 'Running'
        else "Pratique d'un sport"
    end as sport
from {{ source('raw', 'sportifs') }}
