"""Copie les fichiers RH et sportif dans le schema raw, tels quels.

Memes noms de colonnes que dans les Excel : renommage et nettoyage se font dans dbt.
Lancement depuis la racine du projet : python scripts/ingest.py
Rejouable : chaque table est videe puis remplie, dans une seule transaction.
"""
import os
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import URL, create_engine

RACINE = Path(__file__).resolve().parents[1]
DONNEES = RACINE / "data" / "raw"

# table -> motif du nom de fichier (evite le probleme d'encodage du "é" de "Données")
SOURCES = {
    "salaries": "*RH*.xlsx",
    "sportifs": "*Sportive*.xlsx",
}


def main():
    load_dotenv(RACINE / ".env")
    url = URL.create(
        "postgresql+psycopg2",
        username=os.environ["POSTGRES_USER"],
        password=os.environ["POSTGRES_PASSWORD"],
        host=os.environ["POSTGRES_HOST"],
        port=int(os.environ["POSTGRES_PORT"]),
        database=os.environ["POSTGRES_DB"],
    )
    # Tout est lu avant d'ecrire : un fichier en erreur ne laisse pas la base a moitie chargee
    tables = {}
    for table, motif in SOURCES.items():
        fichiers = list(DONNEES.glob(motif))
        if len(fichiers) != 1:
            raise FileNotFoundError(f"{motif} : {len(fichiers)} fichier(s) dans {DONNEES}, 1 attendu")
        tables[table] = pd.read_excel(fichiers[0])

    with create_engine(url).begin() as connexion:
        for table, df in tables.items():
            # delete_rows : vide la table sans la supprimer (dbt pourra en dependre)
            df.to_sql(table, connexion, schema="raw", if_exists="delete_rows", index=False)
            print(f"raw.{table} : {len(df)} lignes")


if __name__ == "__main__":
    main()
