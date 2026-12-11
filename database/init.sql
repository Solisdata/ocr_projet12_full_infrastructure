-- Creation de la base du projet. A lancer UNE SEULE FOIS avec le compte postgres :
--   psql -U postgres -h localhost -f database/init.sql
-- Aucun mot de passe ici : ils sont demandes a la fin (ce fichier va sur GitHub).

\set ON_ERROR_STOP on

-- 1. La base
CREATE DATABASE avantages_sportifs;
\connect avantages_sportifs

-- 2. Les roles (comptes)
CREATE ROLE pipeline LOGIN;    -- Python et dbt : ecrivent les donnees
CREATE ROLE reporting LOGIN;   -- Power BI : lit seulement les resultats

-- Seuls ces deux roles (et postgres) peuvent se connecter a la base
REVOKE ALL ON DATABASE avantages_sportifs FROM PUBLIC;
GRANT CONNECT ON DATABASE avantages_sportifs TO pipeline, reporting;

-- 3. Les schemas
CREATE SCHEMA raw     AUTHORIZATION pipeline;  -- donnees chargees depuis les sources
CREATE SCHEMA staging AUTHORIZATION pipeline;  -- donnees nettoyees
CREATE SCHEMA marts   AUTHORIZATION pipeline;  -- resultats
CREATE SCHEMA ops;                             -- reglages et suivi

-- reporting lit les tables de marts, y compris celles que pipeline creera plus tard
GRANT USAGE ON SCHEMA marts TO reporting;
ALTER DEFAULT PRIVILEGES FOR ROLE pipeline IN SCHEMA marts
    GRANT SELECT ON TABLES TO reporting;

-- 4. Les parametres modifiables sans toucher au code
CREATE TABLE ops.parametres (
    nom         text    PRIMARY KEY,
    valeur      numeric NOT NULL CHECK (valeur >= 0),
    description text    NOT NULL
);

INSERT INTO ops.parametres (nom, valeur, description) VALUES
    ('taux_prime',              0.05, 'Prime sportive : part du salaire annuel brut'),
    ('distance_max_marche_km',  15,   'Distance domicile-travail maximale : marche, course'),
    ('distance_max_velo_km',    25,   'Distance domicile-travail maximale : velo, trottinette, autres'),
    ('activites_min_bien_etre', 15,   'Nombre minimal d activites dans l annee'),
    ('jours_bien_etre',         5,    'Nombre de journees bien-etre accordees');

-- 5. Le suivi du pipeline
CREATE TABLE ops.pipeline_runs (
    id        integer     GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    debut     timestamptz NOT NULL DEFAULT now(),
    fin       timestamptz,
    statut    text        NOT NULL DEFAULT 'en_cours'
                          CHECK (statut IN ('en_cours', 'succes', 'echec')),
    nb_lignes integer
);

CREATE TABLE ops.quality_results (
    id         integer     GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id     integer     REFERENCES ops.pipeline_runs (id),  -- vide si test lance a la main
    date_test  timestamptz NOT NULL DEFAULT now(),
    nom_test   text        NOT NULL,
    statut     text        NOT NULL CHECK (statut IN ('succes', 'avertissement', 'echec')),
    nb_erreurs integer     NOT NULL DEFAULT 0
);

-- pipeline lit les parametres (sans les modifier) et ecrit le suivi
GRANT USAGE ON SCHEMA ops TO pipeline;
GRANT SELECT ON ops.parametres TO pipeline;
GRANT SELECT, INSERT, UPDATE ON ops.pipeline_runs, ops.quality_results TO pipeline;

-- 6. Mots de passe des deux roles (saisie invisible, deux fois chacun)
\password pipeline
\password reporting
