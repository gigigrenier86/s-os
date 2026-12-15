# -*- coding: utf-8 -*-
"""Cacher la barre des taches de Windows, et toujours la rendre.

Lance seul, ce fichier est le garde : il attend la fin de Constellation,
quelle qu'en soit la cause (plantage compris), puis rend la barre.

    pythonw barre_windows.py <pid> <fichier memoire>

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


def cacher(memoire):
    """Masquage automatique (libere la place) puis fenetre retiree de l'ecran."""
    # L'etat d'origine ne se note qu'une fois : apres un arret brutal, il ne
    # faut pas prendre « cachee » pour le reglage de l'utilisateur.
    if not os.path.exists(memoire):
        with open(memoire, "w") as f:
            f.write(str(_message(4)))                       # ABM_GETSTATE
    _message(10, MASQUAGE_AUTOMATIQUE)                      # ABM_SETSTATE
    garder_cachee()


def garder_cachee():
    """Explorer la remontre de lui-meme (menu Demarrer, alerte) : on insiste."""
    for h in _barres():
        if user32.IsWindowVisible(h):
            user32.ShowWindowAsync(h, 0)                    # SW_HIDE


def rendre(memoire):
    """Remet la barre comme elle etait. Sans effet si on ne l'a pas cachee."""
    try:
        with open(memoire) as f:
            etat = int(f.read())
    except (OSError, ValueError):
        return
    for h in _barres():
        user32.ShowWindowAsync(h, 8)                        # SW_SHOWNA
    _message(10, etat)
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
