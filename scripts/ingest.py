"""Copie les fichiers RH et sportif dans le schema raw, tels quels.

Memes noms de colonnes que dans les Excel : renommage et nettoyage se font dans dbt.
Lancement depuis la racine du projet : python scripts/ingest.py
Rejouable : chaque table est videe puis remplie, dans une seule transaction.
"""
import pandas as pd
from sqlalchemy import text

from db import RACINE, moteur

DONNEES = RACINE / "data" / "raw"

# table -> motif du nom de fichier (evite le probleme d'encodage du "é" de "Données")
SOURCES = {
    "salaries": "*RH*.xlsx",
    "sportifs": "*Sportive*.xlsx",
}


def main():
    tables = {}
    for table, motif in SOURCES.items():
        fichiers = list(DONNEES.glob(motif))
        if len(fichiers) != 1:
            raise FileNotFoundError(f"{motif} : {len(fichiers)} fichier(s) dans {DONNEES}, 1 attendu")
        tables[table] = pd.read_excel(fichiers[0])

    with moteur().begin() as connexion:
        for table, df in tables.items():
            # delete_rows : vide la table sans la supprimer (dbt pourra en dependre)
            df.to_sql(table, connexion, schema="raw", if_exists="delete_rows", index=False)
            # date du chargement, remplie par la base : sert au test de fraicheur de dbt
            connexion.execute(text(
                f"ALTER TABLE raw.{table} ADD COLUMN IF NOT EXISTS charge_le timestamptz DEFAULT now()"))
            print(f"raw.{table} : {len(df)} lignes")


if __name__ == "__main__":
    main()
