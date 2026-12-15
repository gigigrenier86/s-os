# -*- coding: utf-8 -*-
"""Ce que Windows lance au demarrage et qui peut attendre.

On passe par le meme reglage que le Gestionnaire des taches, onglet
« Applications de demarrage » : chacun peut y etre reactive a la main.
OneDrive n'est pas coupe, il est retarde : Constellation le lance elle-meme
une fois le bureau en place.
"""

import subprocess
import winreg

RUN = r"Software\Microsoft\Windows\CurrentVersion\Run"
APPROUVE = r"Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run"
COUPE = b"\x03" + b"\x00" * 11
INTEL = (r"Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel"
         r"\SystemAppData\AppUp.IntelGraphicsExperience_8j3eq9eme6ctt\GCPStartupId")


def _lire(cle, nom):
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, cle) as k:
            return winreg.QueryValueEx(k, nom)[0]
    except OSError:
        return None


def _cibles():
    noms = []
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, RUN) as k:
            for i in range(winreg.QueryInfoKey(k)[1]):
                noms.append(winreg.EnumValue(k, i)[0])
    except OSError:
        return []
    return [n for n in noms if n == "OneDrive" or n.startswith("MicrosoftEdgeAutoLaunch_")]


def alleger(origine):
    """Retient l'etat d'avant dans origine, puis allege."""
    memoire = origine.setdefault("demarrage", {})
    for nom in _cibles():
        if nom not in memoire:
            avant = _lire(APPROUVE, nom)
            memoire[nom] = avant.hex() if avant else None
        with winreg.CreateKey(winreg.HKEY_CURRENT_USER, APPROUVE) as k:
            winreg.SetValueEx(k, nom, 0, winreg.REG_BINARY, COUPE)
    if _lire(INTEL, "State") == 2:                       # panneau graphique Intel
        origine["intel"] = 2
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, INTEL, 0, winreg.KEY_SET_VALUE) as k:
            winreg.SetValueEx(k, "State", 0, winreg.REG_DWORD, 1)


def rendre(origine):
    for nom, avant in origine.get("demarrage", {}).items():
        with winreg.CreateKey(winreg.HKEY_CURRENT_USER, APPROUVE) as k:
            if avant is None:
                try:
                    winreg.DeleteValue(k, nom)
                except OSError:
                    pass
            else:
                winreg.SetValueEx(k, nom, 0, winreg.REG_BINARY, bytes.fromhex(avant))
    if origine.get("intel") == 2:
        with winreg.CreateKey(winreg.HKEY_CURRENT_USER, INTEL) as k:
            winreg.SetValueEx(k, "State", 0, winreg.REG_DWORD, 2)


def lancer_differe(origine):
    """OneDrive, seulement s'il demarrait avec Windows avant nous."""
    memoire = origine.get("demarrage", {})
    if "OneDrive" not in memoire:
        return False
    avant = memoire["OneDrive"]
    if avant is not None and bytes.fromhex(avant)[0] & 1:      # deja coupe a la main
        return False
    commande = _lire(RUN, "OneDrive")
    if not commande:
        return False
    subprocess.Popen(commande)
    return True
