# -*- coding: utf-8 -*-
"""Ce qui se voit de Windows avant que Constellation soit la.

    python habillage.py             le ciel de S en fond d'ecran et a la
                                    connexion, et le demarrage sans attente
    python habillage.py --retirer   tout remettre comme avant

La barre et les icones du bureau sont l'affaire de barre_windows.py.
"""

import ctypes
import json
import os
import subprocess
import sys
import time
import winreg

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)

import barre_windows  # noqa: E402

ETAT = os.path.join(os.environ["LOCALAPPDATA"], "S", "constellation")
ORIGINE = os.path.join(ETAT, "habillage_d_origine.json")
FOND = os.path.join(ETAT, "fond.png")
BUREAU = r"Control Panel\Desktop"
# Windows retient les programmes du demarrage une dizaine de secondes.
ATTENTE = r"Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize"
VALEURS = ("StartupDelayInMSec", "WaitForIdleState")


def _lire(cle, nom):
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, cle) as k:
            return winreg.QueryValueEx(k, nom)[0]
    except OSError:
        return None


def _poser_fond(chemin):
    ctypes.windll.user32.SystemParametersInfoW(20, 0, chemin, 3)     # SPI_SETDESKWALLPAPER


def peindre_le_ciel():
    """Le fond de S, seul, a la taille de l'ecran."""
    from PySide6.QtCore import Qt, QTimer, QUrl
    from PySide6.QtGui import QGuiApplication
    from PySide6.QtQuick import QQuickView

    app = QGuiApplication(sys.argv)
    ecran = app.primaryScreen().size()
    qml = os.path.join(ETAT, "qml")          # les QML deja adaptes par Constellation
    scene = os.path.join(qml, "_Ciel.qml")
    with open(scene, "w", encoding="utf-8") as f:
        f.write("import QtQuick\nFondEcran { width: %d; height: %d }\n"
                % (ecran.width(), ecran.height()))
    vue = QQuickView()
    # Sans cadre, sinon Windows rogne la fenetre a la hauteur sous le titre.
    vue.setFlags(Qt.FramelessWindowHint | Qt.Tool)
    vue.setSource(QUrl.fromLocalFile(scene))
    vue.setPosition(-ecran.width() - 100, 0)
    vue.show()
    reussi = []

    def photographier():
        image = vue.grabWindow()
        reussi.append(not image.isNull() and image.save(FOND, "PNG"))
        app.quit()

    QTimer.singleShot(2500, photographier)
    app.exec()
    os.remove(scene)
    return bool(reussi and reussi[0])


def _ecran_de_connexion(*arguments):
    subprocess.run(["powershell.exe", "-NoProfile", "-ExecutionPolicy", "RemoteSigned", "-File",
                    os.path.join(ICI, "ecran.ps1")] + list(arguments), timeout=90)


def habiller():
    os.makedirs(ETAT, exist_ok=True)
    if not os.path.exists(ORIGINE):
        with open(ORIGINE, "w", encoding="utf-8") as f:
            json.dump({"fond": _lire(BUREAU, "WallPaper"),
                       "attente": {n: _lire(ATTENTE, n) for n in VALEURS}}, f)
    if not peindre_le_ciel():
        raise SystemExit("le ciel n'a pas pu etre peint")
    _poser_fond(FOND)
    with winreg.CreateKey(winreg.HKEY_CURRENT_USER, ATTENTE) as k:
        for nom in VALEURS:
            winreg.SetValueEx(k, nom, 0, winreg.REG_DWORD, 0)
    print("fond : le ciel de S ; demarrage : sans attente", flush=True)
    _ecran_de_connexion("-Image", FOND)


def retirer():
    """Comme avant : plus de demarrage automatique, et Windows tel qu'il etait."""
    lnk = os.path.join(os.environ["APPDATA"], "Microsoft", "Windows", "Start Menu",
                       "Programs", "Startup", "Constellation.lnk")
    if os.path.exists(lnk):
        os.remove(lnk)
    os.makedirs(ETAT, exist_ok=True)
    open(os.path.join(ETAT, "quitter"), "w").close()     # ferme celle qui tourne
    time.sleep(4)
    barre_windows.rendre(os.path.join(ETAT, "barre_windows_d_origine"))
    _ecran_de_connexion("-Retirer")
    try:
        with open(ORIGINE, encoding="utf-8") as f:
            origine = json.load(f)
    except (OSError, ValueError):
        return
    _poser_fond(origine["fond"] or "")
    with winreg.CreateKey(winreg.HKEY_CURRENT_USER, ATTENTE) as k:
        for nom, valeur in origine["attente"].items():
            if valeur is None:
                try:
                    winreg.DeleteValue(k, nom)
                except OSError:
                    pass
            else:
                winreg.SetValueEx(k, nom, 0, winreg.REG_DWORD, valeur)
    os.remove(ORIGINE)
    print("Windows comme avant")


if __name__ == "__main__":
    retirer() if "--retirer" in sys.argv else habiller()
