"""Construit les tables avec leurs tests (dbt build), verifie la fraicheur, enregistre les resultats.

Lancement depuis la racine du projet : python scripts/run_tests.py
dbt build suit l'ordre des dependances : une erreur sur une source empeche les calculs qui en dependent.
Ecrit une ligne par controle dans ops.quality_results : succes, avertissement ou echec.
Code de sortie 1 si au moins un echec (Airflow arretera la suite).
"""
import json
import shutil
import subprocess
import sys
from pathlib import Path

from dotenv import load_dotenv
from sqlalchemy import text

from db import RACINE, moteur

CIBLE = RACINE / "dbt" / "target"
STATUTS = {"pass": "succes", "warn": "avertissement"}  # tout le reste est un echec


def dbt(*commande, resultats):
    """Lance dbt et renvoie les resultats de son fichier JSON."""
    fichier = CIBLE / resultats
    fichier.unlink(missing_ok=True)  # ne jamais relire un resultat d'un lancement precedent
    executable = shutil.which("dbt", path=str(Path(sys.executable).parent)) or "dbt"
    subprocess.run([executable, *commande, "--project-dir", "dbt", "--profiles-dir", "dbt"], cwd=RACINE)
    if not fichier.exists():
        sys.exit(f"dbt {' '.join(commande)} n'a produit aucun resultat")
    return json.loads(fichier.read_text(encoding="utf-8"))["results"]


def main():
    load_dotenv(RACINE / ".env")  # dbt herite de ces variables
    lignes = []
    for r in dbt("build", resultats="run_results.json"):
        # un modele reussi n'est pas un controle ; "skipped" n'a pas ete execute
        if r["status"] in ("success", "skipped"):
            continue
        statut = STATUTS.get(r["status"], "echec")
        # failures est vide si le test n'a pas pu s'executer
        erreurs = r["failures"] if r["failures"] is not None else 1
        lignes.append({"nom": r["unique_id"].split(".")[2], "statut": statut, "erreurs": erreurs})
    for r in dbt("source", "freshness", resultats="sources.json"):
        statut = STATUTS.get(r["status"], "echec")
        lignes.append({"nom": "fraicheur_" + r["unique_id"].split(".")[-1],
                       "statut": statut, "erreurs": 0 if statut == "succes" else 1})

    with moteur().begin() as connexion:
        connexion.execute(text(
            "INSERT INTO ops.quality_results (nom_test, statut, nb_erreurs) VALUES (:nom, :statut, :erreurs)"
        ), lignes)

    total = {s: sum(ligne["statut"] == s for ligne in lignes) for s in ("succes", "avertissement", "echec")}
    print(f"ops.quality_results : {total}")
    sys.exit(1 if total["echec"] else 0)


if __name__ == "__main__":
    main()
