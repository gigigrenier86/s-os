# -*- coding: utf-8 -*-
"""Le son et la luminosite de la machine, sans droits et sans module a installer.

Le son passe par Core Audio (la sortie par defaut), la luminosite par la dalle
integree (\\\\.\\LCD). Chaque lecture rend None quand le materiel manque : le
panneau n'affiche alors pas le curseur.
"""

import ctypes
import uuid
from ctypes import wintypes as W

_ole = ctypes.windll.ole32


def guid(texte):
    return (ctypes.c_ubyte * 16).from_buffer_copy(uuid.UUID(texte).bytes_le)


_ENUMERATEUR = guid("BCDE0395-E52F-467C-8E3D-C4579291692E")
_I_ENUMERATEUR = guid("A95664D2-9614-4F35-A746-DE8DB63617E6")
_I_VOLUME = guid("5CDF2C82-841E-4546-9722-0CF74078229A")


def methode(objet, rang, *types):
    """La methode numero « rang » d'une interface COM."""
    table = ctypes.cast(objet, ctypes.POINTER(ctypes.POINTER(ctypes.c_void_p)))[0]
    prototype = ctypes.WINFUNCTYPE(ctypes.HRESULT, ctypes.c_void_p, *types)
    fonction = prototype(table[rang])
    return lambda *valeurs: fonction(objet, *valeurs)


def relacher(objet):
    if objet:
        table = ctypes.cast(objet, ctypes.POINTER(ctypes.POINTER(ctypes.c_void_p)))[0]
        ctypes.WINFUNCTYPE(W.ULONG, ctypes.c_void_p)(table[2])(objet)


def _avec_la_sortie(geste):
    """Appelle « geste(volume) » sur la sortie son par defaut. None sans son."""
    # Appelable depuis n'importe quel fil : le panneau se lit hors de Qt.
    ouvert = _ole.CoInitializeEx(None, 0) in (0, 1)
    enumerateur, sortie, volume = ctypes.c_void_p(), ctypes.c_void_p(), ctypes.c_void_p()
    try:
        if _ole.CoCreateInstance(_ENUMERATEUR, None, 1, _I_ENUMERATEUR,
                                 ctypes.byref(enumerateur)) != 0:
            return None
        methode(enumerateur, 4, ctypes.c_int, ctypes.c_int, ctypes.c_void_p)(
            0, 1, ctypes.byref(sortie))
        methode(sortie, 3, ctypes.c_void_p, W.DWORD, ctypes.c_void_p, ctypes.c_void_p)(
            _I_VOLUME, 1, None, ctypes.byref(volume))
        return geste(volume)
    except OSError:
        return None
    finally:
        for objet in (volume, sortie, enumerateur):
            relacher(objet)
        if ouvert:
            _ole.CoUninitialize()


def volume():
    """(pourcentage, muet) de la sortie par defaut, ou None."""
    def lire(v):
        niveau, muet = ctypes.c_float(), W.BOOL()
        methode(v, 9, ctypes.POINTER(ctypes.c_float))(ctypes.byref(niveau))
        methode(v, 15, ctypes.POINTER(W.BOOL))(ctypes.byref(muet))
        return round(niveau.value * 100), bool(muet.value)
    return _avec_la_sortie(lire)


def regler_volume(pourcent):
    valeur = max(0, min(100, int(pourcent))) / 100.0

    def ecrire(v):
        methode(v, 7, ctypes.c_float, ctypes.c_void_p)(valeur, None)
        return True
    return bool(_avec_la_sortie(ecrire))


def couper_le_son(oui):
    def ecrire(v):
        methode(v, 14, W.BOOL, ctypes.c_void_p)(oui, None)
        return True
    return bool(_avec_la_sortie(ecrire))


_I_SESSIONS = guid("77AA99A0-1BD6-484F-8BC7-2C654C9A9B6F")
_I_SESSION2 = guid("BFB7FF88-7239-4FC9-8FA2-07C950BE9C6D")


def programmes_qui_jouent():
    """Les numeros de processus dont un son sort en ce moment, ou None si on
    ne sait pas (pas de sortie son, ou lecture refusee)."""
    ouvert = _ole.CoInitializeEx(None, 0) in (0, 1)
    enumerateur, sortie = ctypes.c_void_p(), ctypes.c_void_p()
    gerant, liste = ctypes.c_void_p(), ctypes.c_void_p()
    jouent = set()
    try:
        if _ole.CoCreateInstance(_ENUMERATEUR, None, 1, _I_ENUMERATEUR,
                                 ctypes.byref(enumerateur)) != 0:
            return None
        methode(enumerateur, 4, ctypes.c_int, ctypes.c_int, ctypes.c_void_p)(
            0, 1, ctypes.byref(sortie))
        methode(sortie, 3, ctypes.c_void_p, W.DWORD, ctypes.c_void_p, ctypes.c_void_p)(
            _I_SESSIONS, 23, None, ctypes.byref(gerant))
        methode(gerant, 5, ctypes.c_void_p)(ctypes.byref(liste))
        combien = ctypes.c_int()
        methode(liste, 3, ctypes.POINTER(ctypes.c_int))(ctypes.byref(combien))
        for i in range(combien.value):
            session, session2 = ctypes.c_void_p(), ctypes.c_void_p()
            try:
                methode(liste, 4, ctypes.c_int, ctypes.c_void_p)(i, ctypes.byref(session))
                methode(session, 0, ctypes.c_void_p, ctypes.c_void_p)(
                    _I_SESSION2, ctypes.byref(session2))
                etat, pid = ctypes.c_int(), W.DWORD()
                methode(session2, 3, ctypes.POINTER(ctypes.c_int))(ctypes.byref(etat))
                methode(session2, 14, ctypes.POINTER(W.DWORD))(ctypes.byref(pid))
                if etat.value == 1 and pid.value:
                    jouent.add(pid.value)
            except OSError:
                pass
            finally:
                relacher(session2)
                relacher(session)
        return jouent
    except OSError:
        return None
    finally:
        for objet in (liste, gerant, sortie, enumerateur):
            relacher(objet)
        if ouvert:
            _ole.CoUninitialize()


_k = ctypes.WinDLL("kernel32", use_last_error=True)
_k.CreateFileW.restype = W.HANDLE
_k.CreateFileW.argtypes = [W.LPCWSTR, W.DWORD, W.DWORD, ctypes.c_void_p, W.DWORD, W.DWORD, W.HANDLE]
_k.DeviceIoControl.argtypes = [W.HANDLE, W.DWORD, ctypes.c_void_p, W.DWORD, ctypes.c_void_p,
                               W.DWORD, ctypes.POINTER(W.DWORD), ctypes.c_void_p]
_k.CloseHandle.argtypes = [W.HANDLE]

_LIRE, _ECRIRE = 0x230498, 0x23049C


def _dalle(code, entree=None, sortie=None):
    poignee = _k.CreateFileW(r"\\.\LCD", 0xC0000000, 3, None, 3, 0, None)
    if poignee in (None, W.HANDLE(-1).value):
        return False
    try:
        rendu = W.DWORD()
        return bool(_k.DeviceIoControl(
            poignee, code, entree, ctypes.sizeof(entree) if entree else 0,
            sortie, ctypes.sizeof(sortie) if sortie else 0, ctypes.byref(rendu), None))
    finally:
        _k.CloseHandle(poignee)


def luminosite():
    """Le pourcentage de la dalle integree (celui du secteur), ou None."""
    lu = (ctypes.c_ubyte * 3)()                 # regle, secteur, batterie
    return lu[1] if _dalle(_LIRE, sortie=lu) else None


def regler_luminosite(pourcent):
    # Jamais sous 10 % : un ecran noir cacherait le curseur qui le rallume.
    valeur = max(10, min(100, int(pourcent)))
    return _dalle(_ECRIRE, entree=(ctypes.c_ubyte * 3)(3, valeur, valeur))
