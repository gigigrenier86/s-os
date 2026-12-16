# -*- coding: utf-8 -*-
"""La boite aux lettres de la bulle.

Les programmes de S qui ne passent pas par les notifications de Windows —
Linux (s-notifier, dans Ubuntu), « Liberer la memoire », l'entretien — y
deposent de petits fichiers JSON ; Constellation les lit, les montre dans la
bulle de 3 secondes, et les efface.

POURQUOI UN DOSSIER. Aucun port reseau n'est ouvert : seul le compte de
l'utilisateur ecrit dans %LOCALAPPDATA%, et rien n'ecoute sur le reseau virtuel
de WSL. Un fichier ecrit sous un nom provisoire puis renomme n'est jamais lu a
moitie.

CE QUI VIENT DE L'AUTRE COTE EST DU TEXTE ET RIEN D'AUTRE : titre et corps sont
tronques, sans caracteres de controle, et la bulle les affiche sans les lire
comme du balisage (textFormat: PlainText). Un fichier trop gros, mal forme ou
trop vieux est efface sans etre montre. Au plus PAR_PASSAGE messages a la fois.

Ne depend que de la bibliotheque standard : « Liberer la memoire » s'en sert
sans Qt.
"""

import json
import os
import time

APP_MAX, TITRE_MAX, CORPS_MAX = 60, 200, 1000
TAILLE_MAX = 16 * 1024          # un message plus gros n'est pas un message
PAR_PASSAGE = 5                 # pas plus de cinq bulles d'un coup
AGE_MAX = 15.0                  # secondes ; passe ce delai, la bulle n'a plus de sens
RESTE_MAX = 120.0               # un fichier plus vieux est efface sans etre lu


def dossier():
    base = os.environ.get("LOCALAPPDATA") or ""
    return os.path.join(base, "S", "constellation", "notifications-recues") if base else ""


def _texte(valeur, limite):
    """Du texte sans caracteres de controle (hors retour a la ligne), tronque."""
    brut = valeur if isinstance(valeur, str) else ("" if valeur is None else str(valeur))
    propre = "".join(c for c in brut if c in "\n\t" or (ord(c) >= 32 and ord(c) != 127))
    return propre.strip()[:limite]


def deposer(titre, corps="", app="S", urgence=1, numero=0, remplace=0):
    """Depose un message. Vrai si le fichier est ecrit."""
    place = dossier()
    if not place:
        return False
    try:
        os.makedirs(place, exist_ok=True)
        message = {"app": _texte(app, APP_MAX) or "S", "id": int(numero), "remplace": int(remplace),
                   "titre": _texte(titre, TITRE_MAX), "corps": _texte(corps, CORPS_MAX),
                   "urgence": 2 if int(urgence) >= 2 else 1, "quand": time.time()}
        nom = "%d-%d.json" % (time.time_ns(), os.getpid())
        provisoire = os.path.join(place, nom + ".tmp")
        with open(provisoire, "w", encoding="utf-8") as f:
            json.dump(message, f, ensure_ascii=False)
        os.replace(provisoire, os.path.join(place, nom))
        return True
    except (OSError, ValueError):
        return False


def prendre(age_max=AGE_MAX, maximum=PAR_PASSAGE):
    """Les messages a montrer, du plus ancien au plus recent ; leurs fichiers sont effaces.

    Chaque element : {"app", "id", "remplace", "titre", "corps", "urgence"} —
    deja nettoyes. Ce qui est trop vieux, trop gros ou illisible est efface sans
    etre rendu.
    """
    place = dossier()
    if not place or not os.path.isdir(place):
        return []
    rendus = []
    try:
        noms = sorted(n for n in os.listdir(place) if n.endswith(".json"))
        restes = [n for n in os.listdir(place) if n.endswith(".tmp")]
    except OSError:
        return []
    maintenant = time.time()
    for nom in restes:                                      # un depot interrompu
        chemin = os.path.join(place, nom)
        try:
            if maintenant - os.path.getmtime(chemin) > RESTE_MAX:
                os.remove(chemin)
        except OSError:
            pass
    for nom in noms:
        chemin = os.path.join(place, nom)
        if len(rendus) >= maximum:
            # Le reste attendra le prochain passage ... sauf s'il est deja perime.
            try:
                if maintenant - os.path.getmtime(chemin) > age_max:
                    os.remove(chemin)
            except OSError:
                pass
            continue
        message = None
        try:
            if os.path.getsize(chemin) <= TAILLE_MAX and maintenant - os.path.getmtime(chemin) <= age_max:
                with open(chemin, "r", encoding="utf-8") as f:
                    brut = json.load(f)
                if isinstance(brut, dict):
                    titre = _texte(brut.get("titre"), TITRE_MAX)
                    corps = _texte(brut.get("corps"), CORPS_MAX)
                    if titre or corps:
                        message = {"app": _texte(brut.get("app"), APP_MAX) or "S",
                                   "id": _entier(brut.get("id")), "remplace": _entier(brut.get("remplace")),
                                   "titre": titre, "corps": corps,
                                   "urgence": 2 if _entier(brut.get("urgence")) >= 2 else 1}
        except (OSError, ValueError):
            message = None
        try:
            os.remove(chemin)
        except OSError:
            pass
        if message:
            rendus.append(message)
    return rendus


def _entier(valeur):
    try:
        return max(0, min(int(valeur), 2 ** 31 - 1))
    except (TypeError, ValueError):
        return 0
