# -*- coding: utf-8 -*-
"""Les reglages rapides : des raccourcis vers les pages de Windows."""

import os

# Les gestes sur Constellation elle-meme, fournis par constellation.py. Ils ne
# font que poser un fichier : « regler » peut venir d'un autre fil que Qt.
GESTES = {}

# cle, nom, glyphe, page ouverte
PAGES = [
    ("son", "Son", "i-son", "ms-settings:sound"),
    ("wifi", "Wi-Fi", "i-reseau", "ms-settings:network-wifi"),
    ("bluetooth", "Bluetooth", "i-manette", "ms-settings:bluetooth"),
    ("ecran", "Ecran", "i-ecran", "ms-settings:display"),
    ("energie", "Energie", "i-alim", "ms-settings:powersleep"),
    ("capture", "Capturer", "i-image", "ms-screenclip:"),
    ("taches", "Taches", "i-grille", "taskmgr.exe"),
    ("parametres", "Parametres", "i-reglages", "ms-settings:"),
    ("verrouiller", "Verrouiller", "i-cadenas", ""),
    ("barre_windows", "Barre de Windows", "i-fenetre", ""),
    ("quitter", "Quitter Constellation", "i-sortie", ""),
]


def rapides():
    return [{"cle": c, "nom": n, "ico": i, "type": "action", "actif": True, "detail": ""}
            for c, n, i, _ in PAGES]


def regler(cle, valeur):
    if cle in GESTES:
        return True, GESTES[cle]()
    for c, nom, _, page in PAGES:
        if c == cle and page:
            os.startfile(page)
            return True, nom
    return False, "reglage inconnu"
