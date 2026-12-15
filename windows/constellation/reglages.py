# -*- coding: utf-8 -*-
"""Les reglages rapides : le son, la lumiere, et des raccourcis vers Windows."""

import os

import materiel

# Les gestes sur Constellation elle-meme, fournis par constellation.py. Ils ne
# font que poser un fichier : « regler » peut venir d'un autre fil que Qt.
GESTES = {}

# cle, nom, glyphe, page ouverte
PAGES = [
    ("wifi", "Wi-Fi", "i-reseau", "ms-settings:network-wifi"),
    ("bluetooth", "Bluetooth", "i-manette", "ms-settings:bluetooth"),
    ("energie", "Energie", "i-alim", "ms-settings:powersleep"),
    ("capture", "Capturer", "i-image", "ms-screenclip:"),
    ("taches", "Taches", "i-grille", "taskmgr.exe"),
    ("parametres", "Parametres", "i-reglages", "ms-settings:"),
    ("verrouiller", "Verrouiller", "i-cadenas", ""),
    ("barre_windows", "Barre de Windows", "i-fenetre", ""),
    ("quitter", "Quitter Constellation", "i-sortie", ""),
]


def _curseurs():
    sortie = []
    son = materiel.volume()
    if son is not None:
        valeur, muet = son
        sortie.append({"cle": "volume", "nom": "Volume", "ico": "i-son", "type": "glissiere",
                       "valeur": valeur, "max": 100, "actif": not muet,
                       "detail": "muet" if muet else "%d %%" % valeur})
    lumiere = materiel.luminosite()
    if lumiere is not None:
        sortie.append({"cle": "luminosite", "nom": "Luminosite", "ico": "i-ecran",
                       "type": "glissiere", "valeur": lumiere, "max": 100, "actif": True,
                       "detail": "%d %%" % lumiere})
    return sortie


def rapides():
    return _curseurs() + [{"cle": c, "nom": n, "ico": i, "type": "action", "actif": True,
                           "detail": ""} for c, n, i, _ in PAGES]


def regler(cle, valeur):
    if cle == "volume":
        ok = materiel.regler_volume(valeur)
        # Monter le son le rallume, comme les touches du clavier.
        if ok and int(valeur) > 0:
            materiel.couper_le_son(False)
        return ok, "Volume %d %%" % int(valeur) if ok else "aucune sortie son"
    if cle == "volume-muet":
        son = materiel.volume()
        ok = son is not None and materiel.couper_le_son(not son[1])
        return ok, ("Son coupe" if not son[1] else "Son retabli") if ok else "aucune sortie son"
    if cle == "luminosite":
        ok = materiel.regler_luminosite(valeur)
        return ok, "Luminosite %d %%" % int(valeur) if ok else "luminosite non reglable"
    if cle in GESTES:
        return True, GESTES[cle]()
    for c, nom, _, page in PAGES:
        if c == cle and page:
            os.startfile(page)
            return True, nom
    return False, "reglage inconnu"
