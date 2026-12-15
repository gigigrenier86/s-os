# -*- coding: utf-8 -*-
"""S-Web est le navigateur ; Vivaldi n'en est que le moteur.

Une mise a jour de Vivaldi peut reposer son raccourci sur le bureau et reprendre
son icone au menu Demarrer. Tant que Constellation tourne, les deux sont defaits.
Rien ne bouge si S-Web n'est pas installe : on n'ote jamais le seul navigateur.
"""

import os
import shutil
import subprocess

SWEB = os.path.join(os.environ.get("PUBLIC", r"C:\Users\Public"), "Desktop", "S-Web.lnk")
ICONE = os.path.join(os.environ.get("ProgramData", r"C:\ProgramData"), "S", "web", "s-web.ico")
MENU = os.path.join(os.environ["APPDATA"], "Microsoft", "Windows", "Start Menu", "Programs",
                    "Vivaldi.lnk")


def ranger(bureau, etat):
    """Peu couteux : deux fichiers regardes, rien d'autre quand tout est en ordre."""
    if not (os.path.exists(SWEB) and os.path.exists(ICONE)):
        return
    revenu = os.path.join(bureau, "Vivaldi.lnk")
    try:
        if os.path.exists(revenu):
            shutil.move(revenu, os.path.join(etat, "Vivaldi (raccourci retire).lnk"))
            print("raccourci Vivaldi revenu sur le bureau : retire")
        if os.path.exists(MENU):
            with open(MENU, "rb") as f:
                if "s-web.ico".encode("utf-16-le") in f.read():
                    return
            subprocess.Popen(
                ["powershell.exe", "-NoProfile", "-Command",
                 "$s = (New-Object -ComObject WScript.Shell).CreateShortcut($env:S_LNK); "
                 "$s.IconLocation = $env:S_ICO + ',0'; $s.Save()"],
                env=dict(os.environ, S_LNK=MENU, S_ICO=ICONE), creationflags=0x08000000)
            print("icone de Vivaldi au menu : le S est repose")
    except OSError as err:
        print("vivaldi : %s" % err)
