# -*- coding: utf-8 -*-
"""Liberer la memoire : eteint Linux (WSL) et Android (WSA) et la rend a Windows.

POURQUOI. Linux et Android tournent chacun dans une machine virtuelle qui garde
sa memoire tant qu'elle est allumee, meme quand plus aucune fenetre n'est
ouverte. Mesure sur cette machine (8 Go) : Linux au repos 0,5 a 1,1 Go, Android
1,7 Go — a deux, la memoire libre tombe sous 400 Mo. Eteindre les deux la
rend d'un coup ; le prochain lancement les rallume, ce qui prend quelques
secondes (Linux) a une demi-minute (Android).

CE QUE CA FAIT : « WsaClient /shutdown » puis « wsl --shutdown ». Rien d'autre :
Windows, ses programmes et Constellation ne sont pas touches.

CE QUE CA NE FAIT PAS SANS DEMANDER. Eteindre une machine virtuelle ferme les
fenetres qu'elle porte, et ce qui n'y est pas enregistre est perdu. Si une
fenetre Linux ou Android est ouverte, une boite de Windows le dit et demande ;
« Non » est le choix par defaut. Rien d'ouvert : aucune question.
  --oui        ne pose pas la question (a n'utiliser que sachant ce qu'on ferme)
  --verifier   dit ce qui serait fait, ne change rien

RESULTAT. La memoire rendue est mesuree (avant / apres) et dite dans la bulle
de Constellation (messages_s) ; sans Constellation, dans une boite de Windows.
Lancee depuis une console, elle ecrit aussi sur la console.

Ne depend que de la bibliotheque standard.
"""

import ctypes
import os
import subprocess
import sys
import time
from ctypes import wintypes as W

import messages_s

K = ctypes.windll.kernel32
U = ctypes.windll.user32


# ---- ce que Windows dit ---------------------------------------------------------

class _MEMOIRE(ctypes.Structure):
    _fields_ = [("taille", W.DWORD), ("charge", W.DWORD), ("totale", ctypes.c_ulonglong),
                ("libre", ctypes.c_ulonglong), ("echange_total", ctypes.c_ulonglong),
                ("echange_libre", ctypes.c_ulonglong), ("virtuelle_totale", ctypes.c_ulonglong),
                ("virtuelle_libre", ctypes.c_ulonglong), ("etendue", ctypes.c_ulonglong)]


def memoire_libre_mo():
    m = _MEMOIRE()
    m.taille = ctypes.sizeof(m)
    K.GlobalMemoryStatusEx(ctypes.byref(m))
    return int(m.libre // (1024 * 1024))


class _ENTREE(ctypes.Structure):
    _fields_ = [("taille", W.DWORD), ("usage", W.DWORD), ("pid", W.DWORD),
                ("tas", ctypes.c_size_t), ("module", W.DWORD), ("fils", W.DWORD),
                ("parent", W.DWORD), ("priorite", ctypes.c_long), ("drapeaux", W.DWORD),
                ("nom", ctypes.c_wchar * 260)]


def processus():
    """{nom en minuscules, sans « .exe » : nombre} des programmes qui tournent.

    Sans « .exe » : les processus des machines virtuelles (vmmemWSL, vmmemWSA)
    n'en portent pas dans la liste de Windows, les autres oui.
    """
    K.CreateToolhelp32Snapshot.restype = ctypes.c_void_p
    K.CreateToolhelp32Snapshot.argtypes = [W.DWORD, W.DWORD]
    K.Process32FirstW.argtypes = K.Process32NextW.argtypes = [ctypes.c_void_p, ctypes.POINTER(_ENTREE)]
    K.CloseHandle.argtypes = [ctypes.c_void_p]
    vus = {}
    cliche = K.CreateToolhelp32Snapshot(0x2, 0)
    if not cliche or cliche == ctypes.c_void_p(-1).value:
        return vus
    try:
        e = _ENTREE()
        e.taille = ctypes.sizeof(e)
        ok = K.Process32FirstW(cliche, ctypes.byref(e))
        while ok:
            nom = e.nom.lower()
            nom = nom[:-4] if nom.endswith(".exe") else nom
            vus[nom] = vus.get(nom, 0) + 1
            ok = K.Process32NextW(cliche, ctypes.byref(e))
    finally:
        K.CloseHandle(cliche)
    return vus


def constellation_tourne():
    K.OpenMutexW.restype = ctypes.c_void_p
    K.OpenMutexW.argtypes = [W.DWORD, W.BOOL, W.LPCWSTR]
    poignee = K.OpenMutexW(0x00100000, False, "S.Constellation")      # SYNCHRONIZE
    if poignee:
        K.CloseHandle(poignee)
        return True
    return False


def boite(texte, titre="Libérer la mémoire", question=False):
    """Une boite de Windows. Pour une question : vrai seulement si l'on repond Oui."""
    # MB_YESNO | MB_ICONQUESTION | MB_DEFBUTTON2 (« Non ») | MB_TOPMOST  /  MB_OK | MB_ICONINFORMATION | MB_TOPMOST
    drapeaux = (0x4 | 0x20 | 0x100 | 0x40000) if question else (0x0 | 0x40 | 0x40000)
    reponse = U.MessageBoxW(None, texte, titre, drapeaux)
    return reponse == 6                                              # IDYES


# ---- ce qui tourne ----------------------------------------------------------------

def etat():
    """Ce qui tourne, et ce qui a une fenetre ou une session ouverte."""
    vus = processus()
    linux = "vmmemwsl" in vus
    android = "vmmemwsa" in vus or "wsaservice" in vus
    return {
        "linux": linux,
        "android": android,
        # Une fenetre Linux (WSLg) vit dans msrdc.exe ; un terminal ou un
        # programme lance par Constellation, dans un wsl.exe.
        "linux_ouvert": linux and ("msrdc" in vus or "wsl" in vus),
        # WsaClient.exe porte les fenetres des applications Android.
        "android_ouvert": android and "wsaclient" in vus,
    }


def _wsa_client():
    chemin = os.path.join(os.environ.get("LOCALAPPDATA", ""), "Microsoft", "WindowsApps", "WsaClient.exe")
    return chemin if os.path.exists(chemin) else None


def eteindre(avec_android, avec_linux):
    """Lance les deux arrets ensemble et attend leur fin (jamais plus de 60 s)."""
    sans_fenetre = subprocess.CREATE_NO_WINDOW
    enfants = []
    wsa = _wsa_client()
    if avec_android and wsa:
        enfants.append(subprocess.Popen([wsa, "/shutdown"], creationflags=sans_fenetre,
                                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
    if avec_linux:
        enfants.append(subprocess.Popen(["wsl.exe", "--shutdown"], creationflags=sans_fenetre,
                                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
    fin = time.monotonic() + 60
    for e in enfants:
        try:
            e.wait(timeout=max(1, fin - time.monotonic()))
        except subprocess.TimeoutExpired:
            e.kill()
    # Windows rend la memoire un peu apres l'arret : on attend que les processus
    # des machines virtuelles aient disparu (45 s au plus : vu une fois, la VM de Linux a
    # mis plus de 25 s a disparaitre apres un arret propre, d'ou un faux "ne s'eteint pas").
    limite = time.monotonic() + 45
    while time.monotonic() < limite:
        e = etat()
        if not (avec_linux and e["linux"]) and not (avec_android and e["android"]):
            break
        time.sleep(1)
    time.sleep(2)


def en_go(mo):
    return ("%.1f Go" % (mo / 1024)).replace(".", ",") if mo >= 1024 else "%d Mo" % mo


def main(argv):
    oui, verifier = "--oui" in argv, "--verifier" in argv
    console = sys.stdout is not None and sys.stdout.isatty()

    def dire(titre, corps=""):
        if console or verifier:
            print(titre + ("\n" + corps if corps else ""))
        if verifier:
            return
        if constellation_tourne():
            messages_s.deposer(titre, corps, app="Libérer la mémoire")
        elif not console:
            boite(titre + ("\n\n" + corps if corps else ""))

    avant = etat()
    if not avant["linux"] and not avant["android"]:
        dire("Rien à libérer", "Linux et Android sont déjà éteints.")
        return 0

    quoi = [nom for nom, vrai in (("Linux", avant["linux"]), ("Android", avant["android"])) if vrai]
    ouverts = [nom for nom, vrai in (("Linux", avant["linux_ouvert"]), ("Android", avant["android_ouvert"])) if vrai]

    if verifier:
        print("Éteindrait : " + ", ".join(quoi))
        print("Fenêtres ou sessions ouvertes : " + (", ".join(ouverts) if ouverts else "aucune"))
        print("Mémoire libre : " + en_go(memoire_libre_mo()))
        return 0

    if ouverts and not oui:
        if not boite("%s %s encore ouvert%s.\n\nL'éteindre ferme ses fenêtres : ce qui n'y est pas "
                     "enregistré sera perdu.\n\nL'éteindre quand même ?"
                     % (" et ".join(ouverts), "sont" if len(ouverts) > 1 else "est", "s" if len(ouverts) > 1 else ""),
                     question=True):
            dire("Rien n'a été éteint", "Fermez vos fenêtres Linux et Android, puis recommencez.")
            return 1

    libre_avant = memoire_libre_mo()
    eteindre(avant["android"], avant["linux"])
    apres = etat()
    libre_apres = memoire_libre_mo()

    restes = [nom for nom, vrai in (("Linux", apres["linux"]), ("Android", apres["android"])) if vrai]
    rendu = max(0, libre_apres - libre_avant)
    if restes:
        dire("%s ne s'éteint pas" % " et ".join(restes),
             "Mémoire libre : %s. Réessayez dans un instant." % en_go(libre_apres))
        return 2
    dire("Mémoire libérée : %s" % en_go(rendu),
         "%s %s. Il reste %s de mémoire libre."
         % (" et ".join(quoi), "éteints" if len(quoi) > 1 else "éteint", en_go(libre_apres)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
