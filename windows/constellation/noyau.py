# -*- coding: utf-8 -*-
"""Le noyau de S, version Windows.

Memes noms de fonctions et memes formes de retour que files/usr/lib/s/noyau.py :
la classe « Pont » de s-constellation et tous les QML de S tournent dessus sans
une ligne de difference.
"""

import ctypes
import hashlib
import json
import os
import shutil
import struct
import subprocess
import sys
import threading
import time
import urllib.parse
import uuid
import zipfile
from ctypes import wintypes as W

from PySide6.QtCore import QUrl
from PySide6.QtGui import QImage, QImageReader

import glisser
import win32

ICI = os.path.dirname(os.path.abspath(__file__))
ETAT = os.environ.get("S_ETAT") or os.path.join(os.environ["LOCALAPPDATA"], "S", "constellation")
ICONES = os.path.join(ETAT, "icones")
EPINGLEES_PAR_DEFAUT = 7
SANS_CONSOLE = 0x08000000
IMAGES = (".png", ".jpg", ".jpeg", ".webp", ".bmp")

_apps = {}
_verrou = threading.Lock()
_dernier_releve = 0.0


# ── Les fichiers d'etat ────────────────────────────────────────────────────

def _lire(nom, defaut):
    try:
        with open(os.path.join(ETAT, nom), "r", encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return defaut


def _ecrire(nom, valeur):
    os.makedirs(ETAT, exist_ok=True)
    chemin = os.path.join(ETAT, nom)
    with open(chemin + ".tmp", "w", encoding="utf-8") as f:
        json.dump(valeur, f, ensure_ascii=False)
    os.replace(chemin + ".tmp", chemin)


def charger_usage():
    return _lire("usage.json", {})


def sauver_usage(usage):
    _ecrire("usage.json", usage)


def charger_badges():
    return _lire("badges.json", {})


def sauver_badges(badges):
    _ecrire("badges.json", badges)


def charger_placees():
    return _lire("placees.json", {})


def sauver_placees(placees):
    _ecrire("placees.json", placees)


def charger_epingles():
    p = _lire("epingles.json", None)
    return [str(x) for x in p] if isinstance(p, list) else None


def sauver_epingles(epingles):
    _ecrire("epingles.json", list(epingles))


def epingler(ident, oui):
    epingles = charger_epingles() or []
    if oui and ident not in epingles:
        epingles.append(ident)
    elif not oui:
        epingles = [e for e in epingles if e != ident]
    sauver_epingles(epingles)
    return epingles


THEMES = ("constellation", "windows", "android", "arcade")
REGLAGES_DEFAUT = {"fond": "nebuleuse", "noms": False, "veille": "geler", "theme": "constellation",
                   "fond_windows": "floraison", "fond_android": "formes",
                   "sombre_windows": False, "sombre_android": False,
                   "accent_windows": "", "graine_android": "",
                   "teinte_windows": "", "teinte_android": "",
                   "clair_windows": False, "clair_android": False, "ciel_vivant": True}


def charger_reglages():
    reglages = dict(REGLAGES_DEFAUT)
    lus = _lire("reglages.json", {})
    for cle, defaut in REGLAGES_DEFAUT.items():
        if cle in lus and isinstance(lus[cle], type(defaut)):
            reglages[cle] = lus[cle]
    if reglages["theme"] not in THEMES:
        reglages["theme"] = "constellation"
    return reglages


def sauver_reglage(cle, valeur):
    if cle in REGLAGES_DEFAUT:
        reglages = charger_reglages()
        reglages[cle] = valeur
        _ecrire("reglages.json", reglages)


# ── L'inventaire ───────────────────────────────────────────────────────────

def _monde(app):
    cible = (app.get("cible") or "").lower()
    nom = app["nom"].lower()
    if "wsaclient" in cible:
        return "android", "i-tel"
    if "wslg" in cible or nom in ("ubuntu", "wsl", "wsl settings"):
        return "linux", "i-terminal"
    return "windows", "i-fenetre"


def _icone_de_fichier_ico(chemin, png):
    """La plus grande image d'un .ico (Android et Linux en posent un)."""
    if not chemin.lower().endswith(".ico") or not os.path.isfile(chemin):
        return False
    lecteur = QImageReader(chemin)
    meilleure = None
    for i in range(max(1, lecteur.imageCount())):
        lecteur.jumpToImage(i)
        image = lecteur.read()
        if not image.isNull() and (meilleure is None or image.width() > meilleure.width()):
            meilleure = image
    return meilleure is not None and meilleure.save(png, "PNG")


def _recadrer(png):
    """Windows centre les petites icones dans un grand carre vide : on rogne."""
    image = QImage(png)
    if image.isNull() or not image.hasAlphaChannel():
        return
    pleins = [(x, y) for y in range(image.height()) for x in range(image.width())
              if image.pixelColor(x, y).alpha() > 128]
    if not pleins:
        return
    xs, ys = [p[0] for p in pleins], [p[1] for p in pleins]
    largeur, hauteur = max(xs) - min(xs) + 1, max(ys) - min(ys) + 1
    if max(largeur, hauteur) < image.width() * 0.7:
        image.copy(min(xs), min(ys), largeur, hauteur).save(png, "PNG")


def relever():
    """Interroge Windows (quelques secondes) et prepare les icones."""
    global _dernier_releve
    try:
        sortie = subprocess.run(
            ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "RemoteSigned", "-File",
             os.path.join(ICI, "inventaire.ps1")],
            capture_output=True, timeout=90, creationflags=SANS_CONSOLE)
        liste = json.loads(sortie.stdout.decode("utf-8-sig"))
    except (OSError, ValueError, subprocess.SubprocessError) as err:
        print("noyau : inventaire impossible : %s" % err, file=sys.stderr)
        return
    os.makedirs(ICONES, exist_ok=True)
    apps = {}
    for a in liste:
        nom, ident = a.get("nom") or "", a.get("appid") or ""
        if not ident or "Manuals" in nom or "Module Docs" in nom:
            continue
        src, ico = _monde(a)
        png = os.path.join(ICONES, hashlib.sha1(("3" + ident).encode()).hexdigest()[:16] + ".png")
        if not os.path.exists(png):
            try:
                if not _icone_de_fichier_ico(a.get("icone") or "", png):
                    win32.icone("shell:AppsFolder\\" + ident, png)
                _recadrer(png)
            except OSError as err:
                print("noyau : icone de %s : %s" % (nom, err), file=sys.stderr)
        cible = a.get("cible") or (ident if ident.lower().endswith(".exe") else "")
        exe = os.path.basename(cible).lower()
        apps[ident] = {"id": ident, "nom": nom, "src": src, "ico": ico,
                       "txt": {"windows": "Windows", "linux": "Linux", "android": "Android"}[src],
                       "cible": cible, "args": a.get("args") or "",
                       "wmclass": exe if src == "windows" else "",
                       "img": png if os.path.exists(png) else ""}
    with _verrou:
        _apps.clear()
        _apps.update(apps)
        _dernier_releve = time.monotonic()
    _ecrire("apps.json", apps)


def inventaire():
    global _dernier_releve
    with _verrou:
        if not _apps:
            _apps.update(_lire("apps.json", {}))
        copie = dict(_apps)
    # Un programme installe ou retire se voit au plus tard deux minutes apres.
    # Rien a lancer quand l'inventaire est vide : le premier releve est fait par
    # l'appelant, qui l'attend.
    if copie and time.monotonic() - _dernier_releve > 120:
        _dernier_releve = time.monotonic()
        threading.Thread(target=relever, daemon=True).start()
    return copie


def classe_de(fenetre):
    """L'etoile a laquelle appartient une fenetre ouverte, ou "" si aucune."""
    apps = inventaire()
    if fenetre["aumid"] in apps:
        return fenetre["aumid"]
    titre = fenetre["titre"]
    exe = os.path.basename(fenetre["exe"]).lower()
    if exe == "wsaclient.exe":
        return next((i for i, a in apps.items() if a["src"] == "android" and a["nom"] == titre), "")
    if exe == "msrdc.exe":
        for i, a in apps.items():
            court = a["nom"].split(" (")[0]
            if a["src"] == "linux" and court.lower() in titre.lower():
                return i
        return ""
    if exe == "explorer.exe":
        return "Microsoft.Windows.Explorer" if "Microsoft.Windows.Explorer" in apps else ""
    candidats = [a for a in apps.values() if a["wmclass"] == exe]
    if exe == "vivaldi.exe":
        candidats = [a for a in candidats if a["nom"] == "S-Web"] or candidats
    return candidats[0]["id"] if candidats else ""


# Le ciel du premier lancement : un nom, puis sa place (x, y entre 0 et 1).
PREMIER_CIEL = [
    (("S-Web",), 0.36, 0.34), (("Explorateur de fichiers", "File Explorer"), 0.45, 0.47),
    (("F-Droid",), 0.43, 0.20), (("Aurora Store",), 0.50, 0.29),
    (("Mousepad (Ubuntu)",), 0.33, 0.58), (("Ubuntu",), 0.27, 0.72),
    (("Terminal",), 0.41, 0.64), (("Notepad", "Bloc-notes"), 0.58, 0.55),
    (("Paint",), 0.65, 0.42), (("Calculator", "Calculatrice"), 0.62, 0.68),
    (("Paramètres", "Settings"), 0.74, 0.30), (("Claude",), 0.80, 0.16),
    (("Snipping Tool",), 0.73, 0.60),
]
PREMIERE_BARRE = ("S-Web", "Explorateur de fichiers", "File Explorer", "F-Droid",
                  "Mousepad (Ubuntu)", "Terminal", "Paramètres")


def premier_ciel():
    if os.path.exists(os.path.join(ETAT, "placees.json")):
        return
    par_nom = {a["nom"]: a["id"] for a in inventaire().values()}
    placees = {}
    for noms, x, y in PREMIER_CIEL:
        ident = next((par_nom[n] for n in noms if n in par_nom), None)
        if ident:
            placees[ident] = {"x": x, "y": y}
    sauver_placees(placees)
    if charger_epingles() is None:
        sauver_epingles([par_nom[n] for n in PREMIERE_BARRE if n in par_nom])


def _url(chemin):
    return QUrl.fromLocalFile(chemin).toString() if chemin else ""


def _dossier_connu(guid, repli):
    """Le vrai dossier de Windows, meme deplace (OneDrive, autre disque)."""
    chemin = ctypes.c_wchar_p()
    g = (ctypes.c_ubyte * 16).from_buffer_copy(uuid.UUID(guid).bytes_le)
    f = ctypes.windll.shell32.SHGetKnownFolderPath
    f.argtypes = [ctypes.c_void_p, W.DWORD, W.HANDLE, ctypes.POINTER(ctypes.c_wchar_p)]
    if f(ctypes.byref(g), 0, None, ctypes.byref(chemin)) == 0 and chemin.value:
        valeur = chemin.value
        ctypes.windll.ole32.CoTaskMemFree(chemin)
        return valeur.replace("\\", "/")
    return os.path.expanduser(repli).replace("\\", "/")


def dossier_bureau():
    return _dossier_connu("B4BFCC3A-DB2C-424C-B029-7FE99A87C641", "~/Desktop")


def dossier_xdg(cle, defaut):
    if cle == "XDG_PICTURES_DIR":
        return _dossier_connu("33E28130-4E1E-4676-835A-98395C3BC3BB", "~/Pictures")
    return os.path.expanduser(defaut)


def _glyphe_de(chemin):
    if os.path.isdir(chemin):
        return "i-dossier"
    ext = os.path.splitext(chemin)[1].lower()
    if ext in IMAGES:
        return "i-image"
    if ext in (".mp3", ".flac", ".wav", ".ogg", ".m4a"):
        return "i-note-mus"
    if ext in (".mp4", ".mkv", ".avi", ".mov", ".webm"):
        return "i-video"
    return "i-notes" if ext in (".txt", ".md") else "i-doc"


RACCOURCIS = (".lnk", ".url")


def _icone_du_raccourci(chemin):
    try:
        cle = "%s%d" % (chemin, os.path.getmtime(chemin))
        png = os.path.join(ICONES, hashlib.sha1(cle.encode()).hexdigest()[:16] + ".png")
        if not os.path.exists(png):
            os.makedirs(ICONES, exist_ok=True)
            if not win32.icone(os.path.normpath(chemin), png):
                return ""
            _recadrer(png)
        return _url(png)
    except OSError:
        return ""


def _etoile_fichier(chemin, au_bureau, epingle=0):
    nom, img, glyphe = os.path.basename(chemin), "", _glyphe_de(chemin)
    if nom.lower().endswith(RACCOURCIS):
        # Comme Windows : le nom sans extension, et l'icone du programme.
        nom, img, glyphe = os.path.splitext(nom)[0], _icone_du_raccourci(chemin), "i-fenetre"
    return {"id": "fichier:" + chemin, "nom": nom, "src": "fichier", "ico": glyphe,
            "ep": 1, "epingle": epingle, "img": img, "txt": chemin, "compte": 0,
            "chemin": chemin, "dossier": 1 if os.path.isdir(chemin) else 0,
            "bureau": 1 if au_bureau else 0}


def fichiers_bureau():
    """Le bureau de Windows : le votre et celui de tous les comptes."""
    public = _dossier_connu("C4AA340D-F20F-4863-AFEF-F87EF2E6BA25", r"C:\Users\Public\Desktop")
    chemins = []
    for racine in (dossier_bureau(), public):
        try:
            noms = os.listdir(racine)
        except OSError:
            continue
        chemins += [racine + "/" + n for n in noms
                    if not n.startswith(".") and n.lower() != "desktop.ini"]
    chemins.sort(key=lambda c: (not os.path.isdir(c), os.path.basename(c).lower()))
    return [_etoile_fichier(c, True) for c in chemins]


# Les outils de Windows : hors de la liste du menu, mais la recherche les trouve.
OUTILS = frozenset("""accès vocal|actions par clic|analyseur de performances|clavier visuel
configuration du système|connexion bureau à distance|constellation
défragmenter et optimiser les lecteurs|diagnostic de mémoire windows|éditeur du registre
enregistreur d'actions utilisateur|exécuter|gestion de l'ordinateur|gestionnaire des tâches
idle (python 3.12 64-bit)|informations système|initiateur iscsi
intel® graphics command center|invite de commandes|lecteur de récupération|loupe
microsoft edge|moniteur de ressources|narrateur|nettoyage de disque|observateur d'événements
outils windows|panneau de configuration
pare-feu windows defender avec fonctions avancées de sécurité|planificateur de tâches
prise en main|python 3.12 (64-bit)|quitter constellation|sauvegarde windows|services
services de composants|sources de données odbc (32 bits)|sources de données odbc (64 bits)
sous-titres en direct|table des caractères|windows media player legacy|windows powershell 5.1
windows powershell 5.1 (x86)|windows powershell ise 5.1|windows powershell ise 5.1 (x86)
windows subsystem for android™|wsl|wsl settings""".replace("\n", "|").split("|"))


def outil_de_windows(nom):
    return nom.lower().replace("’", "'") in OUTILS


def composer_etoiles():
    apps = inventaire()
    usage = charger_usage()
    badges = charger_badges()
    epingles = charger_epingles() or []
    fichiers = fichiers_bureau()
    presents = {f["id"] for f in fichiers}
    for f in fichiers:
        f["epingle"] = 1 if f["id"] in epingles else 0
    for e in epingles:
        if e.startswith("fichier:") and e not in presents and os.path.exists(e[8:]):
            fichiers.append(_etoile_fichier(e[8:], False, 1))
            presents.add(e)
    etoiles = []
    for a in sorted(apps.values(), key=lambda a: (-usage.get(a["id"], 0), a["nom"].lower())):
        compte = usage.get(a["id"], 0)
        etoiles.append({"id": a["id"], "nom": a["nom"], "src": a["src"], "ico": a["ico"],
                        "ep": 1 if compte else 0, "epingle": 1 if a["id"] in epingles else 0,
                        "img": _url(a["img"]), "txt": a["txt"], "compte": compte,
                        "badge": badges.get(a["id"], 0), "wmclass": a["wmclass"],
                        "outil": outil_de_windows(a["nom"])})
    return {"etoiles": etoiles, "usage": usage, "placees": charger_placees(),
            "epingles": [e for e in epingles if e in apps or e in presents],
            "fichiers": fichiers}


# ── Ouvrir, lancer ─────────────────────────────────────────────────────────

def _demarrer(argv):
    subprocess.Popen(argv, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def _shell(fichier, parametres=None, verbe=None):
    code = ctypes.windll.shell32.ShellExecuteW(None, verbe, fichier, parametres, None, 1)
    return (True, os.path.basename(fichier)) if code > 32 else (False, "Windows a refuse")


def lancer(entree):
    try:
        _demarrer(["explorer.exe", "shell:AppsFolder\\" + entree["id"]])
        return True, entree["nom"]
    except (OSError, KeyError) as err:
        return False, str(err)


def lancer_en_root(entree):
    cible = entree.get("cible")
    if not cible or entree["src"] != "windows":
        return False, "pas disponible pour cette application"
    return _shell(cible, entree.get("args"), "runas")


def desinstallable(entree):
    return False


def desinstaller(entree):
    return _shell("ms-settings:appsfeatures")


def ouvrir_fichier(chemin):
    try:
        os.startfile(os.path.normpath(chemin))
        return True, os.path.basename(chemin)
    except OSError as err:
        return False, str(err)


def ouvrir_url(url):
    if not url.startswith(("http://", "https://")):
        return False, "adresse refusee"
    os.startfile(url)
    return True, url


def rechercher_web(terme):
    terme = terme.strip()
    if not terme:
        return False, "rien a chercher"
    return ouvrir_url("https://www.google.com/search?q=" + urllib.parse.quote_plus(terme))


def executer_commande(cmd, en_root=False, dans_terminal=True):
    cmd = cmd.lstrip("#$> ").strip()
    if cmd.startswith("sudo "):
        cmd, en_root = cmd[5:], True
    if not cmd:
        return False, "commande vide"
    arguments = subprocess.list2cmdline(["-NoExit", "-Command", cmd])
    return _shell("powershell.exe", arguments, "runas" if en_root else None)


def applications_pour_type(chemin):
    return [{"nom": "Choisir avec Windows…", "fichier": "openas", "img": ""}]


def ouvrir_avec(chemin, fichier):
    _demarrer(["rundll32.exe", "shell32.dll,OpenAs_RunDLL", os.path.normpath(chemin)])
    return True, "choix de l'application"


_dernier_depot = ("", 0.0)


def vient_de_deposer(chemin):
    """Ce fichier vient-il d'etre lache sur une icone de la barre ?"""
    return bool(chemin) and (os.path.normcase(os.path.normpath(chemin)) == _dernier_depot[0]
                             and time.monotonic() - _dernier_depot[1] < 5)


def deposer(ident, chemin):
    global _dernier_depot
    if chemin.startswith("file:"):
        chemin = QUrl(chemin).toLocalFile()
    if not chemin or not os.path.exists(chemin):
        return False, "ce fichier n'existe plus"
    _dernier_depot = (os.path.normcase(os.path.normpath(chemin)), time.monotonic())
    app = inventaire().get(ident)
    if app:
        return glisser.vers(app, chemin, lancer, terminal_ici)
    return ouvrir_fichier(chemin)


# ── Les gestes de fichiers ─────────────────────────────────────────────────

def proprietes_fichier(chemin):
    class Info(ctypes.Structure):
        _fields_ = [("cbSize", W.DWORD), ("fMask", ctypes.c_ulong), ("hwnd", W.HWND),
                    ("lpVerb", W.LPCWSTR), ("lpFile", W.LPCWSTR), ("lpParameters", W.LPCWSTR),
                    ("lpDirectory", W.LPCWSTR), ("nShow", ctypes.c_int), ("hInstApp", W.HINSTANCE),
                    ("lpIDList", ctypes.c_void_p), ("lpClass", W.LPCWSTR), ("hkeyClass", W.HKEY),
                    ("dwHotKey", W.DWORD), ("hIcon", W.HANDLE), ("hProcess", W.HANDLE)]
    i = Info(cbSize=ctypes.sizeof(Info), fMask=0x0C, lpVerb="properties",
             lpFile=os.path.normpath(chemin), nShow=1)
    ok = ctypes.windll.shell32.ShellExecuteExW(ctypes.byref(i))
    return bool(ok), "proprietes" if ok else "Windows a refuse"


def corbeille(chemin):
    class Operation(ctypes.Structure):
        _fields_ = [("hwnd", W.HWND), ("wFunc", W.UINT), ("pFrom", W.LPCWSTR), ("pTo", W.LPCWSTR),
                    ("fFlags", W.WORD), ("annule", W.BOOL), ("noms", ctypes.c_void_p),
                    ("titre", W.LPCWSTR)]
    # FO_DELETE avec FOF_ALLOWUNDO : la corbeille, jamais une suppression seche.
    source = ctypes.create_unicode_buffer(os.path.normpath(chemin) + "\0")
    op = Operation(wFunc=3, pFrom=ctypes.cast(source, W.LPCWSTR), fFlags=0x40 | 0x10 | 0x400)
    code = ctypes.windll.shell32.SHFileOperationW(ctypes.byref(op))
    nom = os.path.basename(chemin)
    return (True, nom) if code == 0 and not op.annule else (False, "impossible de jeter " + nom)


def renommer(chemin, nom):
    nom = nom.strip()
    if not nom or any(c in nom for c in '\\/:*?"<>|'):
        return False, "nom refuse"
    ext = os.path.splitext(chemin)[1]
    if ext.lower() in RACCOURCIS and not nom.lower().endswith(ext.lower()):
        nom += ext                               # l'extension n'est pas montree
    neuf = os.path.join(os.path.dirname(chemin), nom)
    if os.path.exists(neuf):
        return False, "ce nom est deja pris"
    try:
        os.rename(chemin, neuf)
    except OSError as err:
        return False, str(err)
    return True, nom


def _libre(chemin):
    """Un nom qui n'ecrase rien."""
    base, ext = os.path.splitext(chemin)
    n, essai = 1, chemin
    while os.path.exists(essai):
        n += 1
        essai = "%s (%d)%s" % (base, n, ext)
    return essai


def compresser(chemins):
    cible = _libre(chemins[0] + ".zip")
    try:
        with zipfile.ZipFile(cible, "w", zipfile.ZIP_DEFLATED) as z:
            for chemin in chemins:
                if os.path.isdir(chemin):
                    parent = os.path.dirname(chemin)
                    for dossier, _, noms in os.walk(chemin):
                        for n in noms:
                            p = os.path.join(dossier, n)
                            z.write(p, os.path.relpath(p, parent))
                else:
                    z.write(chemin, os.path.basename(chemin))
    except OSError as err:
        return False, str(err)
    return True, os.path.basename(cible) + " cree"


def terminal_ici(chemin):
    if shutil.which("wt.exe"):
        _demarrer(["wt.exe", "-d", os.path.normpath(chemin)])
    else:
        _shell("powershell.exe", subprocess.list2cmdline(
            ["-NoExit", "-Command", "Set-Location -LiteralPath '%s'" % chemin.replace("'", "''")]))
    return True, "terminal ouvert"


def coller(chemin, dossier, couper):
    if not os.path.exists(chemin):
        return False, "le fichier n'existe plus"
    cible = _libre(os.path.join(dossier, os.path.basename(chemin)))
    try:
        if couper:
            shutil.move(chemin, cible)
        elif os.path.isdir(chemin):
            shutil.copytree(chemin, cible)
        else:
            shutil.copy2(chemin, cible)
    except (OSError, shutil.Error) as err:
        return False, str(err)
    return True, os.path.basename(cible) + " colle"


def creer(dossier, nom, est_dossier):
    nom = nom.strip()
    if not nom or any(c in nom for c in '\\/:*?"<>|'):
        return False, "nom refuse"
    chemin = os.path.join(dossier, nom)
    try:
        if est_dossier:
            os.mkdir(chemin)
        else:
            open(chemin, "x").close()
    except OSError as err:
        return False, str(err)
    return True, nom


# ── La session et la machine ───────────────────────────────────────────────

def geste_session(action):
    if action == "verrouiller":
        win32.LockWorkStation()
        return True, action
    options = {"deconnecter": ["/l"], "redemarrer": ["/r", "/t", "0"], "eteindre": ["/s", "/t", "0"]}
    if action not in options:
        return False, "geste inconnu"
    _demarrer(["shutdown.exe"] + options[action])
    return True, action


_temps = None


def pouls_systeme():
    global _temps
    a, b, c = W.FILETIME(), W.FILETIME(), W.FILETIME()
    win32.GetSystemTimes(ctypes.byref(a), ctypes.byref(b), ctypes.byref(c))
    v = [(t.dwHighDateTime << 32) | t.dwLowDateTime for t in (a, b, c)]
    charge = 0.0
    if _temps:
        oisif, noyau_, util = (v[i] - _temps[i] for i in range(3))
        if noyau_ + util:
            charge = max(0.0, min(1.0, 1.0 - oisif / (noyau_ + util)))
    _temps = v
    return {"charge": charge, "reseau": 0.0}


def _chaine_du_raccourci(octets, decalage, en_unicode):
    """Une chaine terminee par zero, dans un .lnk."""
    if decalage <= 0 or decalage >= len(octets):
        return ""
    if en_unicode:
        fin = decalage
        while fin + 1 < len(octets) and octets[fin:fin + 2] != b"\0\0":
            fin += 2
        return octets[decalage:fin].decode("utf-16-le", "replace")
    fin = octets.find(b"\0", decalage)
    brut = octets[decalage:fin if fin >= 0 else len(octets)]
    try:
        return brut.decode("mbcs")
    except UnicodeDecodeError:
        return brut.decode("latin-1")


def _cible_du_raccourci(chemin):
    """Ce que vise un .lnk, lu dans le fichier (format MS-SHLLINK) sans rien lancer.

    On lit le « LinkInfo » : le chemin local que Windows y ecrit pour tout
    fichier d'un disque. Un raccourci qui n'en a pas (reseau, appareil, element
    virtuel) rend une chaine vide — on ne le montre pas plutot que de deviner.
    """
    try:
        with open(chemin, "rb") as f:
            d = f.read(65536)
    except OSError:
        return ""
    try:
        if len(d) < 76 or struct.unpack_from("<I", d, 0)[0] != 0x4C:
            return ""
        drapeaux = struct.unpack_from("<I", d, 20)[0]
        pos = 76
        if drapeaux & 1:                                   # liste d'identifiants
            pos += 2 + struct.unpack_from("<H", d, pos)[0]
        if not drapeaux & 2:                               # pas de « LinkInfo »
            return ""
        taille, entete, fanions, _, base, _, suffixe = struct.unpack_from("<7I", d, pos)
        if not fanions & 1:                                # pas un chemin local
            return ""
        info = d[pos:pos + taille]
        base_u = suffixe_u = 0
        if entete >= 0x24:
            base_u, suffixe_u = struct.unpack_from("<2I", info, 28)
        cible = (_chaine_du_raccourci(info, base_u, True) if base_u
                 else _chaine_du_raccourci(info, base, False))
        reste = (_chaine_du_raccourci(info, suffixe_u, True) if suffixe_u
                 else _chaine_du_raccourci(info, suffixe, False))
        return os.path.join(cible, reste) if cible and reste else cible
    except struct.error:
        return ""


def _il_y_a(epoque):
    """« il y a 5 min », « hier », « 12 oct. »."""
    secondes = time.time() - epoque
    if secondes < 60:
        return "a l'instant"
    if secondes < 3600:
        return "il y a %d min" % (secondes // 60)
    if secondes < 86400:
        return "il y a %d h" % (secondes // 3600)
    if secondes < 2 * 86400:
        return "hier"
    if secondes < 7 * 86400:
        return "il y a %d jours" % (secondes // 86400)
    mois = ["janv.", "fevr.", "mars", "avr.", "mai", "juin", "juil.", "aout",
            "sept.", "oct.", "nov.", "dec."]
    local = time.localtime(epoque)
    return "%d %s" % (local.tm_mday, mois[local.tm_mon - 1])


# Les types dont l'icone change d'un fichier a l'autre ; pour les autres, une
# icone par extension suffit (Windows en montre une par extension).
_ICONE_PAR_FICHIER = (".exe", ".ico", ".lnk", ".url", ".scr", ".cur", ".ani", "")


def _icone_de_recent(chemin, mtime):
    ext = os.path.splitext(chemin)[1].lower()
    cle = "%s%d" % (chemin, mtime) if ext in _ICONE_PAR_FICHIER else ext
    png = os.path.join(ICONES, "recent-" + hashlib.sha1(cle.encode()).hexdigest()[:16] + ".png")
    try:
        if not os.path.exists(png):
            os.makedirs(ICONES, exist_ok=True)
            if not win32.icone(os.path.normpath(chemin), png):
                return ""
        return _url(png)
    except OSError:
        return ""


def fichiers_recents(nombre=6):
    """Les derniers fichiers ouverts — les « Recommandes » du menu.

    ON NE TIENT AUCUN JOURNAL ICI : Windows range deja un raccourci par fichier
    ouvert dans « Recent » (la date du raccourci est celle de la derniere
    ouverture). On les lit du plus recent au plus ancien, jusqu'a en avoir
    assez. Comme le menu de Windows : des fichiers, pas des dossiers ; un
    fichier qui n'existe plus n'est pas montre ; un disque reseau non plus
    (le tester peut bloquer plusieurs secondes).
    """
    nombre = max(0, int(nombre))
    dossier = os.path.join(os.environ.get("APPDATA", ""), "Microsoft", "Windows", "Recent")
    try:
        raccourcis = [(e.stat().st_mtime, e.path) for e in os.scandir(dossier)
                      if e.name.lower().endswith(".lnk")]
    except OSError:
        return []
    raccourcis.sort(reverse=True)
    sortie, vus = [], set()
    for quand, raccourci in raccourcis:
        if len(sortie) >= nombre:
            break
        cible = _cible_du_raccourci(raccourci)
        if len(cible) < 4 or cible[1:3] != ":\\":
            continue
        if ctypes.windll.kernel32.GetDriveTypeW(cible[:3]) not in (2, 3):
            continue
        cle = cible.lower()
        if cle in vus:
            continue
        vus.add(cle)
        try:
            etat = os.stat(cible)
        except OSError:
            continue
        if os.path.isdir(cible):
            continue
        chemin = cible.replace("\\", "/")
        sortie.append({
            "id": "fichier:" + chemin,
            "nom": os.path.basename(chemin),
            "src": "fichier",
            "ico": _glyphe_de(chemin),
            "ep": 1,
            "epingle": 0,
            "img": _icone_de_recent(cible, int(etat.st_mtime)),
            "txt": chemin,
            "compte": 0,
            "chemin": chemin,
            "dossier": 0,
            "detail": _il_y_a(quand),
        })
    return sortie


def images_utilisateur(nombre=10):
    racine = dossier_xdg("XDG_PICTURES_DIR", "~/Pictures")
    trouvees = []
    for dossier, sous, noms in os.walk(racine):
        if dossier[len(racine):].count(os.sep) >= 1:
            sous[:] = []
        for n in noms:
            chemin = os.path.join(dossier, n).replace("\\", "/")
            if n.lower().endswith(IMAGES) and os.path.getsize(chemin) >= 20 * 1024:
                trouvees.append((os.path.getmtime(chemin), chemin, n))
    trouvees.sort(reverse=True)
    return [{"chemin": c, "nom": n} for _, c, n in trouvees[:max(0, int(nombre))]]
