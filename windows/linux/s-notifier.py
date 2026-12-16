#!/usr/bin/python3
# -*- coding: utf-8 -*-
"""Les notifications des programmes Linux (WSL), montrees par la bulle de Constellation.

Un programme Linux envoie sa notification au bus de session, a
« org.freedesktop.Notifications ». Sous WSL personne n'y repond : la
notification se perd. Ce petit service prend ce nom et, pour chaque
notification, depose un fichier JSON dans un dossier que Constellation (sous
Windows) regarde — %LOCALAPPDATA%\\S\\constellation\\notifications-recues, la
boite aux lettres de la bulle (messages_s.py, cote Windows) — et qui la montre
dans la bulle de S, 3 secondes.

POURQUOI UN DOSSIER ET NON UNE PRISE RESEAU. Aucun port n'est ouvert : rien
d'autre que le compte de l'utilisateur ne peut ecrire dans ce dossier, et
rien ne ecoute sur le reseau virtuel de WSL.

Le service demarre tout seul a la premiere notification (activation D-Bus) et
ne tourne pas quand rien ne notifie. Constellation absente (Windows sans son
bureau), rien n'est depose : la notification est perdue, comme avant.

Ce que ca ne fait pas : les boutons d'action, les images, le son. Il le dit
(GetCapabilities ne promet que « body »).
"""

import html
import json
import os
import re
import subprocess
import sys
import time
import warnings

import gi

# register_object est declare « obsolete » (PyGObject 3.5x) mais reste le seul
# moyen d'enregistrer un objet avec un simple rappel : on tait l'avertissement.
warnings.filterwarnings("ignore", category=DeprecationWarning)

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib  # noqa: E402

XML = """
<node>
  <interface name="org.freedesktop.Notifications">
    <method name="GetCapabilities"><arg direction="out" type="as"/></method>
    <method name="Notify">
      <arg direction="in" type="s" name="app_name"/>
      <arg direction="in" type="u" name="replaces_id"/>
      <arg direction="in" type="s" name="app_icon"/>
      <arg direction="in" type="s" name="summary"/>
      <arg direction="in" type="s" name="body"/>
      <arg direction="in" type="as" name="actions"/>
      <arg direction="in" type="a{sv}" name="hints"/>
      <arg direction="in" type="i" name="expire_timeout"/>
      <arg direction="out" type="u"/>
    </method>
    <method name="CloseNotification"><arg direction="in" type="u" name="id"/></method>
    <method name="GetServerInformation">
      <arg direction="out" type="s"/><arg direction="out" type="s"/>
      <arg direction="out" type="s"/><arg direction="out" type="s"/>
    </method>
    <signal name="NotificationClosed"><arg type="u"/><arg type="u"/></signal>
    <signal name="ActionInvoked"><arg type="u"/><arg type="s"/></signal>
  </interface>
</node>
"""

MAX_APP, MAX_TITRE, MAX_CORPS = 60, 200, 1000
RAFALE = (20, 10.0)                 # au plus 20 notifications en 10 secondes
INACTIF = 60                        # secondes sans notification : le service s'arrete

_suivant = 0
_recentes = []
_derniere = time.monotonic()
_dossier = None


def dossier_de_depot():
    """Le dossier de Constellation, vu d'ici (/mnt/c/...), ou None."""
    global _dossier
    if _dossier and os.path.isdir(_dossier):
        return _dossier
    # Chemin ABSOLU : sous systemd, le PATH d'un service n'a pas les dossiers de
    # Windows, « cmd.exe » seul n'y serait pas trouve (mesure). Le repertoire
    # courant doit etre un lecteur Windows : cmd.exe refuse un chemin « \\wsl.localhost ».
    cmd = "/mnt/c/Windows/System32/cmd.exe"
    try:
        sortie = subprocess.run(
            [cmd, "/c", "chcp 65001 >nul & echo %LOCALAPPDATA%"],
            cwd="/mnt/c", capture_output=True, timeout=15).stdout.decode("utf-8", "replace").strip()
        if not sortie or "%" in sortie:
            print("s-notifier : %LOCALAPPDATA% illisible", file=sys.stderr)
            return None
        base = subprocess.run(["/usr/bin/wslpath", "-u", sortie], capture_output=True, timeout=5,
                              text=True).stdout.strip()
    except (OSError, subprocess.SubprocessError) as erreur:
        print("s-notifier : le dossier de Windows n'est pas joignable (%s)" % erreur, file=sys.stderr)
        return None
    constellation = os.path.join(base, "S", "constellation")
    if not base or not os.path.isdir(constellation):
        print("s-notifier : Constellation n'est pas installee (%s)" % constellation, file=sys.stderr)
        return None
    _dossier = os.path.join(constellation, "notifications-recues")
    os.makedirs(_dossier, exist_ok=True)
    return _dossier


def nettoyer(texte, limite):
    texte = re.sub(r"<[^>]*>", "", texte or "")         # le balisage des corps : <b>, <i>, <a>, <img>
    texte = html.unescape(texte)
    texte = re.sub(r"[\x00-\x08\x0b-\x1f\x7f]", "", texte)
    return texte.strip()[:limite]


def deposer(app, numero, remplace, titre, corps, urgence):
    dossier = dossier_de_depot()
    if not dossier:
        return
    maintenant = time.time()
    message = {"app": nettoyer(app, MAX_APP) or "Linux", "id": numero, "remplace": remplace,
               "titre": nettoyer(titre, MAX_TITRE), "corps": nettoyer(corps, MAX_CORPS),
               "urgence": urgence, "quand": maintenant}
    nom = "%d-%d.json" % (time.time_ns(), numero)
    provisoire = os.path.join(dossier, nom + ".tmp")
    with open(provisoire, "w", encoding="utf-8") as f:
        json.dump(message, f, ensure_ascii=False)
    os.replace(provisoire, os.path.join(dossier, nom))     # jamais un fichier a moitie ecrit
    # Les restes (Constellation arretee) ne s'accumulent pas.
    try:
        for ancien in os.listdir(dossier):
            chemin = os.path.join(dossier, ancien)
            if os.path.getmtime(chemin) < maintenant - 120:
                os.remove(chemin)
    except OSError:
        pass


def appel(connexion, expediteur, chemin, interface, methode, parametres, invocation):
    global _suivant, _derniere
    _derniere = time.monotonic()
    if methode == "GetCapabilities":
        invocation.return_value(GLib.Variant("(as)", (["body"],)))
    elif methode == "GetServerInformation":
        invocation.return_value(GLib.Variant("(ssss)", ("S", "S", "1.0", "1.2")))
    elif methode == "CloseNotification":
        invocation.return_value(None)
    elif methode == "Notify":
        app, remplace, _icone, titre, corps, _actions, hints, _delai = parametres.unpack()
        maintenant = time.monotonic()
        _recentes[:] = [t for t in _recentes if maintenant - t < RAFALE[1]]
        if len(_recentes) < RAFALE[0]:
            _recentes.append(maintenant)
            if remplace:
                numero = remplace
            else:
                _suivant += 1
                numero = _suivant
            urgence = hints.get("urgency", 1)
            try:
                urgence = int(urgence)
            except (TypeError, ValueError):
                urgence = 1
            try:
                deposer(app, numero, int(remplace), titre, corps, urgence)
            except OSError as erreur:
                print("s-notifier : depot impossible (%s)" % erreur, file=sys.stderr)
        else:
            _suivant += 1
            numero = _suivant            # trop d'un coup : on repond, on ne montre pas
        invocation.return_value(GLib.Variant("(u)", (numero,)))
    else:
        invocation.return_dbus_error("org.freedesktop.DBus.Error.UnknownMethod", methode)


def en_veille(boucle):
    if time.monotonic() - _derniere > INACTIF:
        boucle.quit()
        return False
    return True


def main():
    boucle = GLib.MainLoop()
    noeud = Gio.DBusNodeInfo.new_for_xml(XML)

    def au_bus(connexion, nom):
        connexion.register_object("/org/freedesktop/Notifications", noeud.interfaces[0], appel, None, None)

    def nom_perdu(connexion, nom):
        boucle.quit()

    Gio.bus_own_name(Gio.BusType.SESSION, "org.freedesktop.Notifications",
                     Gio.BusNameOwnerFlags.NONE, au_bus, None, nom_perdu)
    GLib.timeout_add_seconds(15, en_veille, boucle)
    boucle.run()


if __name__ == "__main__":
    main()
