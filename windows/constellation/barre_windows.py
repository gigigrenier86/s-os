# -*- coding: utf-8 -*-
"""Cacher la barre des taches de Windows, et toujours la rendre.

Lance seul, ce fichier est le garde : il attend la fin de Constellation,
quelle qu'en soit la cause (plantage compris), puis rend la barre.

    pythonw barre_windows.py <pid> <fichier memoire> [<memoire des bandeaux>]

Le troisieme argument, s'il est la, fait aussi rendre les bandeaux de
notification de Windows (bandeaux_windows.py).

Que la bibliotheque standard : le garde doit peser le moins possible.
"""

import ctypes
import os
import sys
from ctypes import wintypes as W

user32 = ctypes.WinDLL("user32")
shell32 = ctypes.WinDLL("shell32")
kernel32 = ctypes.WinDLL("kernel32")


class _APPBARDATA(ctypes.Structure):
    _fields_ = [("cbSize", W.DWORD), ("hWnd", W.HWND), ("uCallbackMessage", W.UINT),
                ("uEdge", W.UINT), ("rc", W.RECT), ("lParam", W.LPARAM)]


user32.FindWindowExW.restype = W.HWND
user32.FindWindowExW.argtypes = [W.HWND, W.HWND, W.LPCWSTR, W.LPCWSTR]
user32.ShowWindowAsync.argtypes = [W.HWND, ctypes.c_int]
user32.IsWindowVisible.argtypes = [W.HWND]
shell32.SHAppBarMessage.restype = ctypes.c_size_t
shell32.SHAppBarMessage.argtypes = [W.DWORD, ctypes.POINTER(_APPBARDATA)]
kernel32.OpenProcess.restype = W.HANDLE
kernel32.OpenProcess.argtypes = [W.DWORD, W.BOOL, W.DWORD]
kernel32.WaitForSingleObject.argtypes = [W.HANDLE, W.DWORD]

MASQUAGE_AUTOMATIQUE = 1


def _barres():
    for classe in ("Shell_TrayWnd", "Shell_SecondaryTrayWnd"):
        h = None
        while True:
            h = user32.FindWindowExW(None, h, classe, None)
            if not h:
                break
            yield h


def _message(numero, etat=0):
    d = _APPBARDATA(cbSize=ctypes.sizeof(_APPBARDATA),
                    hWnd=user32.FindWindowExW(None, None, "Shell_TrayWnd", None), lParam=etat)
    return shell32.SHAppBarMessage(numero, ctypes.byref(d))


def _vue_du_bureau():
    """La fenetre qui porte les icones : sous Progman, ou sous un WorkerW."""
    for classe in ("Progman", "WorkerW"):
        h = None
        while True:
            h = user32.FindWindowExW(None, h, classe, None)
            if not h:
                break
            vue = user32.FindWindowExW(h, None, "SHELLDLL_DefView", None)
            if vue:
                return vue
    return None


def icones_visibles():
    vue = _vue_du_bureau()
    liste = vue and user32.FindWindowExW(vue, None, "SysListView32", None)
    return bool(liste and user32.IsWindowVisible(liste))


def montrer_icones(oui):
    """« Afficher les icones du Bureau » du clic droit, qu'Explorer retient."""
    vue = _vue_du_bureau()
    if vue and icones_visibles() != oui:
        resultat = ctypes.c_size_t()
        user32.SendMessageTimeoutW(vue, 0x111, 0x7402, 0, 2, 3000, ctypes.byref(resultat))


def cacher(memoire):
    """La barre et les icones de Windows s'effacent."""
    # L'etat d'origine ne se note qu'une fois : apres un arret brutal ou une
    # extinction, il ne faut pas prendre « cache » pour le reglage d'origine.
    if not os.path.exists(memoire):
        with open(memoire, "w") as f:                       # ABM_GETSTATE
            f.write("%d %d" % (_message(4), icones_visibles()))
    _message(10, MASQUAGE_AUTOMATIQUE)                      # ABM_SETSTATE
    montrer_icones(False)
    garder_cachee()


def garder_cachee():
    """Explorer la remontre de lui-meme (menu Demarrer, alerte) : on insiste."""
    for h in _barres():
        if user32.IsWindowVisible(h):
            user32.ShowWindowAsync(h, 0)                    # SW_HIDE


def rendre(memoire):
    """Remet la barre et les icones. Sans effet si on ne les a pas cachees.

    Jamais pendant une extinction : Explorer retient les deux reglages, et le
    demarrage suivant ne doit montrer ni l'une ni les autres.
    """
    if user32.GetSystemMetrics(0x2000):                     # SM_SHUTTINGDOWN
        return
    try:
        with open(memoire) as f:
            mots = f.read().split()
        etat = int(mots[0])
        icones = len(mots) < 2 or mots[1] == "1"
    except (OSError, ValueError, IndexError):
        return
    for h in _barres():
        user32.ShowWindowAsync(h, 8)                        # SW_SHOWNA
    _message(10, etat)
    montrer_icones(icones)
    try:
        os.remove(memoire)
    except OSError:
        pass


def visible():
    return any(user32.IsWindowVisible(h) for h in _barres())


if __name__ == "__main__":
    processus = kernel32.OpenProcess(0x00100000, False, int(sys.argv[1]))     # SYNCHRONIZE
    if processus:
        kernel32.WaitForSingleObject(processus, 0xFFFFFFFF)
    rendre(sys.argv[2])
    if len(sys.argv) > 3:                       # les bandeaux de notification de Windows
        try:
            import bandeaux_windows
            bandeaux_windows.rendre(sys.argv[3])
        except Exception:
            pass
