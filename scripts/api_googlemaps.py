"""Distance domicile -> entreprise (Google Maps, Routes API) des salaries au trajet sportif.

Lancement depuis la racine du projet :
    python scripts/api_googlemaps.py --test   un appel avec une adresse publique, rien en base
    python scripts/api_googlemaps.py          les salaries, resultat dans raw.distances
Cache : un salarie n'est recalcule que si son adresse ou son mode a change.
Seule l'adresse est envoyee a Google (ni nom ni identifiant).
"""
import os
import sys

import requests
import truststore
from dotenv import load_dotenv
from sqlalchemy import text

from db import RACINE, moteur

URL_ROUTES = "https://routes.googleapis.com/directions/v2:computeRoutes"
ENTREPRISE = "1362 Avenue des Platanes, 34970 Lattes, France"
ADRESSE_TEST = "Place de la Comédie, 34000 Montpellier, France"
# mode declare dans le fichier RH -> mode Google ; les autres modes ne sont pas sportifs
MODES = {
    "Marche/running": "WALK",
    "Vélo/Trottinette/Autres": "BICYCLE",
}

CREATION = """
CREATE TABLE IF NOT EXISTS raw.distances (
    id_salarie  bigint    PRIMARY KEY,
    adresse     text      NOT NULL,
    mode        text      NOT NULL,
    distance_m  integer,                          -- vide si Google ne trouve pas d'itineraire
    date_appel  timestamp NOT NULL DEFAULT now()
)
"""

ENREGISTREMENT = """
INSERT INTO raw.distances (id_salarie, adresse, mode, distance_m)
VALUES (:id_salarie, :adresse, :mode, :distance_m)
ON CONFLICT (id_salarie) DO UPDATE
SET adresse = excluded.adresse, mode = excluded.mode,
    distance_m = excluded.distance_m, date_appel = now()
"""


def distance(cle, adresse, mode):
    """Distance en metres jusqu'a l'entreprise, ou None sans itineraire."""
    reponse = requests.post(
        URL_ROUTES,
        headers={"X-Goog-Api-Key": cle, "X-Goog-FieldMask": "routes.distanceMeters"},
        json={"origin": {"address": adresse},
              "destination": {"address": ENTREPRISE},
              "travelMode": mode},
        timeout=30,
    )
    if reponse.status_code != 200:
        raise RuntimeError(f"Google Maps {reponse.status_code} : {reponse.text}")
    itineraires = reponse.json().get("routes")
    return itineraires[0].get("distanceMeters", 0) if itineraires else None


def main():
    # certificats de Windows : l'antivirus intercepte HTTPS, la verification reste active
    truststore.inject_into_ssl()
    load_dotenv(RACINE / ".env")
    cle = os.environ.get("GOOGLE_MAPS_API_KEY")
    if not cle:
        sys.exit("GOOGLE_MAPS_API_KEY absente du fichier .env")

    if "--test" in sys.argv:
        print(f"{ADRESSE_TEST} -> entreprise : {distance(cle, ADRESSE_TEST, 'WALK')} m a pied")
        return

    base = moteur()
    with base.begin() as connexion:
        connexion.execute(text(CREATION))
        salaries = connexion.execute(text(
            "SELECT id_salarie, adresse_domicile, moyen_deplacement FROM staging.stg_salaries ORDER BY id_salarie"
        )).all()
        deja = {tuple(ligne) for ligne in connexion.execute(text(
            "SELECT id_salarie, adresse, mode FROM raw.distances"
        ))}

    a_calculer = [(i, adresse, MODES[moyen]) for i, adresse, moyen in salaries
                  if moyen in MODES and (i, adresse, MODES[moyen]) not in deja]
    for id_salarie, adresse, mode in a_calculer:
        metres = distance(cle, adresse, mode)
        # une transaction par appel : en cas d'erreur, les appels deja payes sont gardes
        with base.begin() as connexion:
            connexion.execute(text(ENREGISTREMENT), {
                "id_salarie": id_salarie, "adresse": adresse, "mode": mode, "distance_m": metres})
    print(f"raw.distances : {len(a_calculer)} appel(s) a Google Maps")


if __name__ == "__main__":
    main()
