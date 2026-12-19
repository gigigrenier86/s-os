# -*- coding: utf-8 -*-
"""La liste des programmes du menu Demarrer, demandee a Windows.

Deux facons, la meme liste : le programme Rust `s-inventaire.exe`, s'il est pose a
cote de Constellation, sinon `inventaire.ps1`. Le Rust n'est jamais le seul
chemin : s'il manque, echoue ou rend autre chose qu'une vraie liste, le script
prend sa place.

Retour en arriere, une ligne : renommer `s-inventaire.exe` (par exemple en
`s-inventaire.exe.off`). Le releve suivant, deux minutes plus tard, reprend le script.
"""
import json
import os
import subprocess
import sys

EXE = "s-inventaire.exe"
SANS_CONSOLE = 0x08000000
ERREURS = (OSError, ValueError, subprocess.SubprocessError)

_plainte_faite = False


def commande_rust(ici):
    return [os.path.join(ici, EXE)]


def commande_powershell(ici):
    return ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "RemoteSigned", "-File",
            os.path.join(ici, "inventaire.ps1")]


def _par_rust(ici, run):
    sortie = run(commande_rust(ici), capture_output=True, timeout=20, creationflags=SANS_CONSOLE)
    if sortie.returncode != 0:
        raise ValueError("code %s" % sortie.returncode)
    liste = json.loads(sortie.stdout.decode("utf-8"))
    if not isinstance(liste, list) or not liste or not all(
            isinstance(a, dict) and isinstance(a.get("nom"), str) and isinstance(a.get("appid"), str)
            for a in liste):
        raise ValueError("ce n'est pas une liste de programmes")
    return liste


def lire(ici, run=subprocess.run):
    """Rend (liste, "rust" ou "powershell"). Leve une des ERREURS si les deux echouent."""
    global _plainte_faite
    if os.path.isfile(os.path.join(ici, EXE)):
        try:
            return _par_rust(ici, run), "rust"
        except ERREURS as err:
            if not _plainte_faite:               # toutes les deux minutes, une fois suffit
                _plainte_faite = True
                print("releve : %s a echoue (%s), inventaire.ps1 prend le relais" % (EXE, err),
                      file=sys.stderr)
    sortie = run(commande_powershell(ici), capture_output=True, timeout=90, creationflags=SANS_CONSOLE)
    return json.loads(sortie.stdout.decode("utf-8-sig")), "powershell"
