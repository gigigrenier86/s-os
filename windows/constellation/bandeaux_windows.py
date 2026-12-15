# -*- coding: utf-8 -*-
"""Cacher les bandeaux de Windows pendant que Constellation tourne, et toujours les rendre.

POURQUOI. La bulle de S montre chaque notification 3 secondes (notifications.py).
Windows, lui, montre AUSSI son propre bandeau des qu'un autre programme est
devant, et il reste 5 secondes ou plus : la notification s'afficherait deux fois.

COMMENT, ET CE QUI A ETE MESURE LE 2026-12-15, notification posee par un toast de
test et ecran photographie 1,8 s plus tard :
  - PushNotifications\\ToastEnabled = 0        : le bandeau s'affiche quand meme ;
  - Settings\\NOC_GLOBAL_SETTING_TOASTS_ENABLED = 0 : idem ;
  - Settings\\<programme>\\ShowBanner = 0       : PAS de bandeau, et Windows enregistre
    quand meme la notification (le centre de notifications la garde, et la base
    que Constellation lit aussi). C'est la case « Afficher les banderoles de
    notification » de Parametres > Systeme > Notifications, programme par programme.

Il n'y a donc pas d'interrupteur general : on pose ShowBanner = 0 pour chaque
programme que Windows connait, au demarrage, puis pour chaque nouveau programme
au moment ou sa premiere notification arrive (celle-la peut encore se montrer
une fois : Windows l'a deja affichee quand on la lit).

LE FICHIER DE MEMOIRE. Pour chaque programme : la valeur d'origine de ShowBanner
(ou « absente »), et les cles de registre que NOUS avons du creer pour la poser.
La valeur d'origine se note une seule fois : apres un arret brutal, une relance
ne doit pas prendre « cache » pour le reglage d'origine (meme regle que
barre_windows.py). rendre() remet chaque valeur — ou la supprime —, efface les
cles qu'on avait creees (un programme qui n'avait jamais parle n'en avait pas),
puis efface le fichier.

Lance seul, ce fichier n'a rien a faire : c'est barre_windows.py, le garde, qui
appelle rendre() apres la fin de Constellation, plantage compris.

Que la bibliotheque standard : le garde doit peser le moins possible.
"""

import json
import os
import sqlite3
import winreg

RACINE = r"Software\Microsoft\Windows\CurrentVersion\Notifications\Settings"
VALEUR = "ShowBanner"

_faits = set()          # les programmes deja traites par ce processus


def _base():
    return os.path.join(os.environ.get("LOCALAPPDATA", ""), "Microsoft", "Windows",
                        "Notifications", "wpndatabase.db")


def _entree(brute):
    """Une entree de memoire : {"v": valeur d'origine ou None, "c": cles creees}."""
    if isinstance(brute, dict):
        return {"v": brute.get("v"), "c": list(brute.get("c") or [])}
    return {"v": brute, "c": []}


def _lire_etat(memoire):
    try:
        with open(memoire, "r", encoding="utf-8") as f:
            donnees = json.load(f)
    except (OSError, ValueError):
        return {}
    return {k: _entree(v) for k, v in donnees.items()} if isinstance(donnees, dict) else {}


def _ecrire_etat(memoire, etat):
    ecrit = memoire + ".neuf"
    with open(ecrit, "w", encoding="utf-8") as f:
        json.dump(etat, f)
    os.replace(ecrit, memoire)


def _cle_existe(chemin):
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, chemin):
            return True
    except OSError:
        return False


def _valeur_actuelle(ident):
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, RACINE + "\\" + ident) as cle:
            return winreg.QueryValueEx(cle, VALEUR)[0]
    except OSError:
        return None


def _cles_a_creer(ident):
    """Les cles de RACINE\\ident qui n'existent pas encore, de la plus haute a la plus basse."""
    manquantes, morceaux = [], ident.split("\\")
    for i in range(1, len(morceaux) + 1):
        relatif = "\\".join(morceaux[:i])
        if not _cle_existe(RACINE + "\\" + relatif):
            manquantes.append(relatif)
    return manquantes


def _poser(ident, valeur):
    """valeur None : supprime ShowBanner (il n'existait pas)."""
    chemin = RACINE + "\\" + ident
    if valeur is None:
        try:
            with winreg.OpenKey(winreg.HKEY_CURRENT_USER, chemin, 0, winreg.KEY_SET_VALUE) as cle:
                winreg.DeleteValue(cle, VALEUR)
        except OSError:
            pass
        return
    with winreg.CreateKeyEx(winreg.HKEY_CURRENT_USER, chemin, 0, winreg.KEY_SET_VALUE) as cle:
        winreg.SetValueEx(cle, VALEUR, 0, winreg.REG_DWORD, int(valeur))


def _effacer_si_vide(relatif):
    """Efface la cle seulement si plus rien n'y vit : Windows a pu y ecrire (une
    notification est arrivee pendant la session), et ce n'est pas a nous."""
    chemin = RACINE + "\\" + relatif
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, chemin) as cle:
            sous_cles, valeurs, _ = winreg.QueryInfoKey(cle)     # (sous-cles, valeurs, date)
        if not valeurs and not sous_cles:
            winreg.DeleteKey(winreg.HKEY_CURRENT_USER, chemin)
    except OSError:
        pass


def _programmes_du_registre(chemin=RACINE, relatif=""):
    """Les cles qui portent des valeurs : un programme, dont l'identifiant peut contenir des « \\ »."""
    trouves = []
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, chemin) as cle:
            sous_cles, valeurs, _ = winreg.QueryInfoKey(cle)     # (sous-cles, valeurs, date)
            if relatif and valeurs:
                trouves.append(relatif)
            for i in range(sous_cles):
                nom = winreg.EnumKey(cle, i)
                trouves += _programmes_du_registre(chemin + "\\" + nom, (relatif + "\\" + nom) if relatif else nom)
    except OSError:
        pass
    return trouves


def _programmes_de_la_base():
    try:
        base = sqlite3.connect("file:" + _base().replace("\\", "/") + "?mode=ro", uri=True, timeout=0.5)
        try:
            return [r[0] for r in base.execute("select distinct PrimaryId from NotificationHandler")
                    if r[0]]
        finally:
            base.close()
    except sqlite3.Error:
        return []


def _valide(ident):
    return bool(ident) and len(ident) < 240 and not any(c in ident for c in '\x00*?"<>|') \
        and not ident.startswith("\\") and not ident.endswith("\\")


def _noter(etat, ident):
    """Note l'origine de ce programme, une seule fois. Rend la valeur actuelle."""
    actuelle = _valeur_actuelle(ident)
    if ident not in etat:
        etat[ident] = {"v": actuelle, "c": _cles_a_creer(ident)}
    return actuelle


def cacher(memoire):
    """Les bandeaux de tous les programmes connus de Windows s'effacent."""
    etat = _lire_etat(memoire)
    a_faire = []
    for ident in dict.fromkeys(_programmes_du_registre() + _programmes_de_la_base()):
        if not _valide(ident):
            continue
        if _noter(etat, ident) != 0:
            a_faire.append(ident)
        _faits.add(ident)
    # L'origine est notee AVANT le premier changement.
    _ecrire_etat(memoire, etat)
    for ident in a_faire:
        try:
            _poser(ident, 0)
        except OSError:
            pass


def cacher_un(memoire, ident):
    """Un programme qui vient de parler pour la premiere fois."""
    if ident in _faits or not _valide(ident):
        return
    _faits.add(ident)
    etat = _lire_etat(memoire)
    deja = ident in etat
    actuelle = _noter(etat, ident)
    if not deja:
        _ecrire_etat(memoire, etat)
    if actuelle != 0:
        try:
            _poser(ident, 0)
        except OSError:
            pass


def rendre(memoire):
    """Remet chaque reglage comme il etait. Sans effet si on n'a rien cache."""
    if not os.path.exists(memoire):
        return
    etat = _lire_etat(memoire)
    reste = {}
    for ident, entree in etat.items():
        try:
            _poser(ident, entree["v"])
            for relatif in reversed(entree["c"]):           # la plus basse d'abord
                _effacer_si_vide(relatif)
        except OSError:
            reste[ident] = entree
    if reste:                                   # on reessaiera : rien n'est oublie
        _ecrire_etat(memoire, reste)
        return
    try:
        os.remove(memoire)
    except OSError:
        pass
    _faits.clear()
