# -*- coding: utf-8 -*-
"""Un fichier glisse sur une icone s'ouvre avec CE programme, dans son monde.

Windows : le fichier est donne au programme. Linux : au programme de WSL, avec
le chemin vu de Linux. Android ne recoit pas de fichier : il est copie dans
« Partage » et l'application est ouverte.
"""

import ctypes
import os
import shlex
import shutil
import subprocess
from ctypes import wintypes as W

from materiel import guid, methode, relacher

PARTAGE = os.path.join(os.path.expanduser("~"), "Partage")
TROP_GROS = 500 * 1024 * 1024
NOUVELLE_CONSOLE = 0x10
SANS_CONSOLE = 0x08000000

_ole = ctypes.windll.ole32
_shell = ctypes.windll.shell32

_I_ELEMENT = guid("43826D1E-E718-42EE-BC55-A1E261C37BFE")
_I_AUMID = guid("36DB0196-9665-46D1-9BA7-D3709EECF9ED")
_DONNEES = guid("B8C0BD9F-ED24-455C-83E6-D5390C4FE8C4")
_I_DONNEES = guid("0000010E-0000-0000-C000-000000000046")


def _identite(programme):
    """L'identifiant d'un programme de la liste « Ouvrir avec », ou ""."""
    objet, texte = ctypes.c_void_p(), ctypes.c_void_p()
    try:
        methode(programme, 0, ctypes.c_void_p, ctypes.c_void_p)(_I_AUMID, ctypes.byref(objet))
        methode(objet, 4, ctypes.c_void_p)(ctypes.byref(texte))
        return ctypes.wstring_at(texte.value) if texte.value else ""
    except OSError:
        return ""
    finally:
        _ole.CoTaskMemFree(texte)
        relacher(objet)


def _ouvrir_avec_la_liste(ident, chemin):
    """Les programmes du Store ne prennent pas de chemin en ligne de commande :
    on passe par la liste « Ouvrir avec » de Windows pour ce genre de fichier."""
    extension = os.path.splitext(chemin)[1]
    if not extension or os.path.isdir(chemin):
        return False
    ouvert = _ole.CoInitializeEx(None, 2) in (0, 1)
    liste, element, donnees = ctypes.c_void_p(), ctypes.c_void_p(), ctypes.c_void_p()
    try:
        if (_shell.SHAssocEnumHandlers(ctypes.c_wchar_p(extension), 0, ctypes.byref(liste)) != 0
                or _shell.SHCreateItemFromParsingName(ctypes.c_wchar_p(chemin), None, _I_ELEMENT,
                                                      ctypes.byref(element)) != 0):
            return False
        while True:
            programme, lus = ctypes.c_void_p(), W.ULONG()
            methode(liste, 3, W.ULONG, ctypes.c_void_p, ctypes.c_void_p)(
                1, ctypes.byref(programme), ctypes.byref(lus))
            if not lus.value:
                return False
            try:
                if _identite(programme) != ident:
                    continue
                methode(element, 3, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p,
                        ctypes.c_void_p)(None, _DONNEES, _I_DONNEES, ctypes.byref(donnees))
                methode(programme, 8, ctypes.c_void_p)(donnees)
                return True
            finally:
                relacher(programme)
    except OSError:
        return False
    finally:
        for objet in (donnees, element, liste):
            relacher(objet)
        if ouvert:
            _ole.CoUninitialize()


def chemin_linux(chemin):
    """Le meme fichier vu de WSL, ou None (partage reseau)."""
    bas = chemin.lower()
    for prefixe in ("\\\\wsl.localhost\\", "\\\\wsl$\\"):
        if bas.startswith(prefixe):
            reste = chemin[len(prefixe):].split("\\", 1)
            return "/" + (reste[1].replace("\\", "/") if len(reste) > 1 else "")
    if chemin[1:3] == ":\\":
        return "/mnt/%s%s" % (chemin[0].lower(), chemin[2:].replace("\\", "/"))
    return None


def _libre(chemin):
    base, ext = os.path.splitext(chemin)
    n, essai = 1, chemin
    while os.path.exists(essai):
        n += 1
        essai = "%s (%d)%s" % (base, n, ext)
    return essai


def _vers_android(app, chemin, lancer):
    nom = os.path.basename(chemin)
    if not os.path.isdir(PARTAGE):
        return False, "le dossier Partage n'existe pas (partage.ps1)"
    if os.path.isdir(chemin):
        return False, "glissez un fichier, pas un dossier"
    if nom.lower().endswith(".exe"):
        return False, "Android ne voit pas les programmes Windows"
    if os.path.normcase(os.path.dirname(chemin)) != os.path.normcase(PARTAGE):
        if os.path.getsize(chemin) > TROP_GROS:
            return False, "fichier trop gros : copiez-le dans Partage"
        try:
            shutil.copy2(chemin, _libre(os.path.join(PARTAGE, nom)))
        except OSError as err:
            return False, str(err)
    lancer(app)
    return True, "%s est dans le dossier « Windows » d'Android" % nom


def _vers_linux(app, chemin):
    linux = chemin_linux(chemin)
    if linux is None:
        return False, "Linux ne voit pas cet emplacement"
    if app["cible"].lower().endswith("wslg.exe") and " -- " in app["args"]:
        # Le raccourci de WSL, rejoue par wsl.exe avec « --exec » : aucun
        # interpreteur ne lit le nom du fichier. (wslg.exe refuse « --exec ».)
        arguments = ["--exec" if a == "--" else a for a in shlex.split(app["args"])]
        subprocess.Popen(["wsl.exe"] + arguments + [linux], creationflags=SANS_CONSOLE,
                         stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                         stderr=subprocess.DEVNULL)
        return True, "ouvert avec " + app["nom"]
    if app["nom"] in ("Ubuntu", "WSL"):
        dossier = chemin if os.path.isdir(chemin) else os.path.dirname(chemin)
        subprocess.Popen(["wsl.exe", "--cd", dossier], creationflags=NOUVELLE_CONSOLE)
        return True, "terminal Linux ouvert dans ce dossier"
    return False, app["nom"] + " ne prend pas de fichier"


def _vers_windows(app, chemin, terminal):
    ident, cible = app["id"], app["cible"]
    if ident == "Microsoft.Windows.Explorer":
        if os.path.isdir(chemin):
            os.startfile(chemin)
        else:
            subprocess.Popen('explorer.exe /select,"%s"' % chemin)
        return True, "montre dans l'Explorateur"
    if app["nom"] == "Terminal":
        return terminal(chemin if os.path.isdir(chemin) else os.path.dirname(chemin))
    if cible.lower().endswith(".exe"):
        subprocess.Popen('"%s" %s %s' % (cible, app["args"], subprocess.list2cmdline([chemin])))
        return True, "ouvert avec " + app["nom"]
    if "!" in ident and _ouvrir_avec_la_liste(ident, chemin):
        return True, "ouvert avec " + app["nom"]
    return False, app["nom"] + " n'ouvre pas ce fichier"


def vers(app, chemin, lancer, terminal):
    """« app » est une entree de l'inventaire ; rend (reussi, phrase)."""
    chemin = os.path.normpath(chemin)
    try:
        if app["src"] == "android":
            return _vers_android(app, chemin, lancer)
        if app["src"] == "linux" and not app["cible"].lower().endswith("wslsettings.exe"):
            return _vers_linux(app, chemin)
        return _vers_windows(app, chemin, terminal)
    except OSError as err:
        return False, str(err)
