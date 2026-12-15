# -*- coding: utf-8 -*-
"""Ce que Constellation demande a Windows, par ctypes, sans dependance."""

import ctypes
import os
from ctypes import wintypes as W

from PySide6.QtCore import QAbstractNativeEventFilter
from PySide6.QtGui import QImage

user32 = ctypes.WinDLL("user32", use_last_error=True)
kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
shell32 = ctypes.WinDLL("shell32", use_last_error=True)
ole32 = ctypes.WinDLL("ole32")
gdi32 = ctypes.WinDLL("gdi32")
dwmapi = ctypes.WinDLL("dwmapi")


def _f(dll, nom, res, *args):
    f = getattr(dll, nom)
    f.restype = res
    f.argtypes = args
    return f


ENUMPROC = ctypes.WINFUNCTYPE(W.BOOL, W.HWND, W.LPARAM)
EnumWindows = _f(user32, "EnumWindows", W.BOOL, ENUMPROC, W.LPARAM)
IsWindowVisible = _f(user32, "IsWindowVisible", W.BOOL, W.HWND)
IsIconic = _f(user32, "IsIconic", W.BOOL, W.HWND)
IsWindow = _f(user32, "IsWindow", W.BOOL, W.HWND)
GetWindowTextW = _f(user32, "GetWindowTextW", ctypes.c_int, W.HWND, W.LPWSTR, ctypes.c_int)
GetClassNameW = _f(user32, "GetClassNameW", ctypes.c_int, W.HWND, W.LPWSTR, ctypes.c_int)
GetWindow = _f(user32, "GetWindow", W.HWND, W.HWND, W.UINT)
GetWindowLongPtrW = _f(user32, "GetWindowLongPtrW", ctypes.c_ssize_t, W.HWND, ctypes.c_int)
SetWindowLongPtrW = _f(user32, "SetWindowLongPtrW", ctypes.c_ssize_t, W.HWND, ctypes.c_int, ctypes.c_ssize_t)
SetWindowPos = _f(user32, "SetWindowPos", W.BOOL, W.HWND, W.HWND, ctypes.c_int, ctypes.c_int,
                  ctypes.c_int, ctypes.c_int, W.UINT)
FindWindowW = _f(user32, "FindWindowW", W.HWND, W.LPCWSTR, W.LPCWSTR)
FindWindowExW = _f(user32, "FindWindowExW", W.HWND, W.HWND, W.HWND, W.LPCWSTR, W.LPCWSTR)
GetForegroundWindow = _f(user32, "GetForegroundWindow", W.HWND)
SetForegroundWindow = _f(user32, "SetForegroundWindow", W.BOOL, W.HWND)
ShowWindowAsync = _f(user32, "ShowWindowAsync", W.BOOL, W.HWND, ctypes.c_int)
PostMessageW = _f(user32, "PostMessageW", W.BOOL, W.HWND, W.UINT, W.WPARAM, W.LPARAM)
GetWindowThreadProcessId = _f(user32, "GetWindowThreadProcessId", W.DWORD, W.HWND, ctypes.POINTER(W.DWORD))
GetWindowRect = _f(user32, "GetWindowRect", W.BOOL, W.HWND, ctypes.POINTER(W.RECT))
GetSystemMetrics = _f(user32, "GetSystemMetrics", ctypes.c_int, ctypes.c_int)
SystemParametersInfoW = _f(user32, "SystemParametersInfoW", W.BOOL, W.UINT, W.UINT, ctypes.c_void_p, W.UINT)
LockWorkStation = _f(user32, "LockWorkStation", W.BOOL)

OpenProcess = _f(kernel32, "OpenProcess", W.HANDLE, W.DWORD, W.BOOL, W.DWORD)
CloseHandle = _f(kernel32, "CloseHandle", W.BOOL, W.HANDLE)
TerminateProcess = _f(kernel32, "TerminateProcess", W.BOOL, W.HANDLE, W.UINT)
QueryFullProcessImageNameW = _f(kernel32, "QueryFullProcessImageNameW", W.BOOL, W.HANDLE, W.DWORD,
                                W.LPWSTR, ctypes.POINTER(W.DWORD))
GetApplicationUserModelId = _f(kernel32, "GetApplicationUserModelId", ctypes.c_long, W.HANDLE,
                               ctypes.POINTER(ctypes.c_uint32), W.LPWSTR)
GetSystemTimes = _f(kernel32, "GetSystemTimes", W.BOOL, ctypes.POINTER(W.FILETIME),
                    ctypes.POINTER(W.FILETIME), ctypes.POINTER(W.FILETIME))
DwmGetWindowAttribute = _f(dwmapi, "DwmGetWindowAttribute", ctypes.c_long, W.HWND, W.DWORD,
                           ctypes.c_void_p, W.DWORD)

GW_OWNER = 4
GWL_EXSTYLE, GWLP_HWNDPARENT = -20, -8
WS_EX_TOOLWINDOW, WS_EX_APPWINDOW = 0x80, 0x40000
SWP_NOSIZE, SWP_NOMOVE, SWP_NOZORDER, SWP_NOACTIVATE = 0x1, 0x2, 0x4, 0x10
HWND_TOP, HWND_BOTTOM = 0, 1
WM_CLOSE, WM_WINDOWPOSCHANGING = 0x10, 0x46
SW_MINIMIZE, SW_RESTORE = 6, 9


# ── La liste des fenetres ──────────────────────────────────────────────────

def _texte(fonction, hwnd):
    tampon = ctypes.create_unicode_buffer(512)
    fonction(hwnd, tampon, 512)
    return tampon.value


def _pid(hwnd):
    pid = W.DWORD()
    GetWindowThreadProcessId(hwnd, ctypes.byref(pid))
    return pid.value


def _processus(pid):
    """(chemin de l'executable, identifiant d'application) du processus."""
    h = OpenProcess(0x1000, False, pid)
    if not h:
        return "", ""
    try:
        tampon = ctypes.create_unicode_buffer(1024)
        taille = W.DWORD(1024)
        exe = tampon.value if QueryFullProcessImageNameW(h, 0, tampon, ctypes.byref(taille)) else ""
        long_ = ctypes.c_uint32(512)
        ident = ctypes.create_unicode_buffer(512)
        aumid = ident.value if GetApplicationUserModelId(h, ctypes.byref(long_), ident) == 0 else ""
        return exe, aumid
    finally:
        CloseHandle(h)


def fenetres():
    """Les fenetres que la barre doit montrer : la regle d'Alt+Tab."""
    sortie = []
    avant = GetForegroundWindow()
    moi = os.getpid()

    def voir(hwnd, _):
        if not IsWindowVisible(hwnd):
            return True
        titre = _texte(GetWindowTextW, hwnd)
        if not titre:
            return True
        ex = GetWindowLongPtrW(hwnd, GWL_EXSTYLE)
        if not ex & WS_EX_APPWINDOW and (ex & WS_EX_TOOLWINDOW or GetWindow(hwnd, GW_OWNER)):
            return True
        cache = W.DWORD()
        DwmGetWindowAttribute(hwnd, 14, ctypes.byref(cache), ctypes.sizeof(cache))
        if cache.value or _texte(GetClassNameW, hwnd) in ("Progman", "WorkerW", "Shell_TrayWnd"):
            return True
        pid = _pid(hwnd)
        if pid == moi:
            return True
        exe, aumid = _processus(pid)
        # Les applications du Store vivent dans ApplicationFrameHost : leur
        # identite est celle de la fenetre fille. Leur « pid » reste 0 : ce
        # processus-la sert toutes ces fenetres, on n'y touche jamais.
        if exe.lower().endswith("applicationframehost.exe"):
            pid = 0
            fille = FindWindowExW(hwnd, None, "Windows.UI.Core.CoreWindow", None)
            if fille:
                exe, aumid = _processus(_pid(fille))
        sortie.append({"hwnd": int(hwnd), "pid": pid, "titre": titre, "exe": exe, "aumid": aumid,
                       "reduite": bool(IsIconic(hwnd)), "active": hwnd == avant})
        return True

    EnumWindows(ENUMPROC(voir), 0)
    return sortie


def activer(hwnd):
    if IsIconic(hwnd):
        ShowWindowAsync(hwnd, SW_RESTORE)
    SetForegroundWindow(hwnd)


def reduire(hwnd):
    ShowWindowAsync(hwnd, SW_MINIMIZE)


def fermer(hwnd):
    PostMessageW(hwnd, WM_CLOSE, 0, 0)


def forcer(hwnd):
    h = OpenProcess(0x0001, False, _pid(hwnd))
    if h:
        TerminateProcess(h, 1)
        CloseHandle(h)


def bureau_visible():
    """Faux tant que l'ecran de connexion ou « Bienvenue » couvre le bureau."""
    u = ctypes.windll.user32
    u.OpenInputDesktop.restype = ctypes.c_void_p
    bureau = u.OpenInputDesktop(0, False, 1)             # DESKTOP_READOBJECTS
    if not bureau:
        return False
    nom = ctypes.create_unicode_buffer(64)
    lu = u.GetUserObjectInformationW(ctypes.c_void_p(bureau), 2, nom, ctypes.sizeof(nom), None)
    u.CloseDesktop(ctypes.c_void_p(bureau))
    return bool(lu) and nom.value == "Default"


def plein_ecran():
    """Vrai si la fenetre au premier plan couvre tout l'ecran (un jeu, un film)."""
    h = GetForegroundWindow()
    if not h or _pid(h) == os.getpid() or _texte(GetClassNameW, h) in ("Progman", "WorkerW"):
        return False
    r = W.RECT()
    GetWindowRect(h, ctypes.byref(r))
    return (r.left <= 0 and r.top <= 0 and r.right >= GetSystemMetrics(0)
            and r.bottom >= GetSystemMetrics(1))


# ── Le bureau ──────────────────────────────────────────────────────────────

def zone_de_travail():
    r = W.RECT()
    SystemParametersInfoW(0x30, 0, ctypes.byref(r), 0)
    return r.left, r.top, r.right, r.bottom


def poser_sur_le_bureau(hwnd):
    """Au-dessus des icones du bureau, sous toutes les fenetres.

    PAS derriere les icones (le « WorkerW ») : les icones y recoivent la souris,
    et une etoile qu'on ne peut pas cliquer ne sert a rien. Donner Progman pour
    proprietaire fait aussi survivre la fenetre a Win+D.
    """
    ex = GetWindowLongPtrW(hwnd, GWL_EXSTYLE)
    SetWindowLongPtrW(hwnd, GWL_EXSTYLE, (ex | WS_EX_TOOLWINDOW) & ~WS_EX_APPWINDOW)
    progman = FindWindowW("Progman", None)
    if progman:
        SetWindowLongPtrW(hwnd, GWLP_HWNDPARENT, progman)
    SetWindowPos(hwnd, HWND_BOTTOM, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE)


class _WINDOWPOS(ctypes.Structure):
    _fields_ = [("hwnd", W.HWND), ("apres", W.HWND), ("x", ctypes.c_int), ("y", ctypes.c_int),
                ("cx", ctypes.c_int), ("cy", ctypes.c_int), ("flags", W.UINT)]


class GardienDuFond(QAbstractNativeEventFilter):
    """Un clic sur le ciel ne doit pas le faire passer devant les fenetres."""

    def __init__(self, hwnd):
        super().__init__()
        self.hwnd = hwnd
        self.libre = False

    def nativeEventFilter(self, genre, message):
        if not self.libre:
            msg = W.MSG.from_address(int(message))
            if msg.message == WM_WINDOWPOSCHANGING and msg.hWnd == self.hwnd:
                _WINDOWPOS.from_address(msg.lParam).flags |= SWP_NOZORDER
        return False, 0

    def placer(self, devant):
        self.libre = True
        try:
            SetWindowPos(self.hwnd, HWND_TOP if devant else HWND_BOTTOM, 0, 0, 0, 0,
                         SWP_NOMOVE | SWP_NOSIZE | (0 if devant else SWP_NOACTIVATE))
            if devant:
                SetForegroundWindow(self.hwnd)
        finally:
            self.libre = False


class _APPBARDATA(ctypes.Structure):
    _fields_ = [("cbSize", W.DWORD), ("hWnd", W.HWND), ("uCallbackMessage", W.UINT),
                ("uEdge", W.UINT), ("rc", W.RECT), ("lParam", W.LPARAM)]


SHAppBarMessage = _f(shell32, "SHAppBarMessage", ctypes.c_size_t, W.DWORD, ctypes.POINTER(_APPBARDATA))


class Reservation:
    """La bande que la barre de S reserve, au-dessus de la barre de Windows."""

    def __init__(self, hwnd, hauteur):
        self.donnees = _APPBARDATA(cbSize=ctypes.sizeof(_APPBARDATA), hWnd=hwnd,
                                   uCallbackMessage=0x8001, uEdge=3)
        SHAppBarMessage(0, ctypes.byref(self.donnees))                    # ABM_NEW
        r = self.donnees.rc
        r.left, r.right, r.top, r.bottom = 0, GetSystemMetrics(0), 0, GetSystemMetrics(1)
        SHAppBarMessage(2, ctypes.byref(self.donnees))                    # ABM_QUERYPOS
        r.top = r.bottom - hauteur
        SHAppBarMessage(3, ctypes.byref(self.donnees))                    # ABM_SETPOS
        self.posee = True

    def retirer(self):
        if self.posee:
            SHAppBarMessage(1, ctypes.byref(self.donnees))                # ABM_REMOVE
            self.posee = False


# ── Les icones ─────────────────────────────────────────────────────────────

class _GUID(ctypes.Structure):
    _fields_ = [("a", W.DWORD), ("b", W.WORD), ("c", W.WORD), ("d", ctypes.c_ubyte * 8)]


class _SIZE(ctypes.Structure):
    _fields_ = [("cx", ctypes.c_long), ("cy", ctypes.c_long)]


class _BITMAP(ctypes.Structure):
    _fields_ = [("type", ctypes.c_long), ("w", ctypes.c_long), ("h", ctypes.c_long),
                ("large", ctypes.c_long), ("plans", W.WORD), ("bits", W.WORD), ("p", ctypes.c_void_p)]


class _ENTETE(ctypes.Structure):
    _fields_ = [("taille", W.DWORD), ("w", ctypes.c_long), ("h", ctypes.c_long), ("plans", W.WORD),
                ("bits", W.WORD), ("compression", W.DWORD), ("image", W.DWORD),
                ("x", ctypes.c_long), ("y", ctypes.c_long), ("utilisees", W.DWORD),
                ("importantes", W.DWORD)]


SHCreateItemFromParsingName = _f(shell32, "SHCreateItemFromParsingName", ctypes.c_long, W.LPCWSTR,
                                 ctypes.c_void_p, ctypes.POINTER(_GUID), ctypes.POINTER(ctypes.c_void_p))
GetObjectW = _f(gdi32, "GetObjectW", ctypes.c_int, W.HANDLE, ctypes.c_int, ctypes.c_void_p)
GetDIBits = _f(gdi32, "GetDIBits", ctypes.c_int, W.HDC, W.HBITMAP, W.UINT, W.UINT, ctypes.c_void_p,
               ctypes.c_void_p, W.UINT)
DeleteObject = _f(gdi32, "DeleteObject", W.BOOL, W.HANDLE)
GetDC = _f(user32, "GetDC", W.HDC, W.HWND)
ReleaseDC = _f(user32, "ReleaseDC", ctypes.c_int, W.HWND, W.HDC)
_IID_FABRIQUE = _GUID(0xBCC18B79, 0xBA16, 0x442F,
                      (ctypes.c_ubyte * 8)(0x80, 0xC4, 0x8A, 0x59, 0xC3, 0x0C, 0x46, 0x3B))
_OBTENIR = ctypes.WINFUNCTYPE(ctypes.c_long, ctypes.c_void_p, _SIZE, ctypes.c_int,
                              ctypes.POINTER(W.HBITMAP))
_LIBERER = ctypes.WINFUNCTYPE(ctypes.c_ulong, ctypes.c_void_p)


def icone(nom_shell, chemin_png, cote=96):
    """L'icone que Windows montre pour cet element, ecrite en PNG."""
    ole32.CoInitialize(None)
    objet = ctypes.c_void_p()
    if SHCreateItemFromParsingName(nom_shell, None, ctypes.byref(_IID_FABRIQUE), ctypes.byref(objet)):
        return False
    table = ctypes.cast(ctypes.cast(objet, ctypes.POINTER(ctypes.c_void_p))[0],
                        ctypes.POINTER(ctypes.c_void_p))
    bitmap = W.HBITMAP()
    try:
        if _OBTENIR(table[3])(objet, _SIZE(cote, cote), 0x4 | 0x1, ctypes.byref(bitmap)):
            return False
    finally:
        _LIBERER(table[2])(objet)
    try:
        infos = _BITMAP()
        GetObjectW(bitmap, ctypes.sizeof(infos), ctypes.byref(infos))
        w, h = infos.w, abs(infos.h)
        if not w or not h:
            return False
        entete = _ENTETE(taille=ctypes.sizeof(_ENTETE), w=w, h=-h, plans=1, bits=32)
        pixels = ctypes.create_string_buffer(w * h * 4)
        dc = GetDC(None)
        GetDIBits(dc, bitmap, 0, h, pixels, ctypes.byref(entete), 0)
        ReleaseDC(None, dc)
        brut = pixels.raw
        # Certaines vieilles icones n'ont aucune transparence : tout a zero.
        forme = (QImage.Format_ARGB32_Premultiplied if any(brut[3::4])
                 else QImage.Format_RGB32)
        return QImage(brut, w, h, w * 4, forme).copy().save(chemin_png, "PNG")
    finally:
        DeleteObject(bitmap)
