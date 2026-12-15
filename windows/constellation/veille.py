# -*- coding: utf-8 -*-
"""La veille des fenetres : arreter le programme dont la fenetre est rangee.

Reduire une fenetre ne coute rien au programme : il continue de tourner. Ici,
un programme dont TOUTES les fenetres sont reduites depuis quelques secondes est
suspendu (NtSuspendProcess, le geste du Gestionnaire des taches) et repart
instantanement des qu'une de ses fenetres revient. Meme idee que « veille.py »
de S, qui gele un cgroup.

CE QU'ON NE GELE JAMAIS, ET LA LISTE EST COURTE A DESSEIN :
  - ce qui vit dans le dossier de Windows (explorateur, services, shell) ;
  - Claude, Python (Constellation en est un), les consoles et terminaux, WSL,
    WSLg, Android : les geler figerait l'outil qui nous pilote ou tous les
    programmes Linux / Android d'un coup (le wineserver de S, ici msrdc) ;
  - les applications du Store hebergees par ApplicationFrameHost : Windows les
    suspend lui-meme ;
  - un programme qui a lance autre chose que ses propres aides (un terminal,
    une compilation) : il travaille peut-etre ;
  - un programme dont un son sort en ce moment (lecteur de musique, appel).

CE QU'ON NOTE SUR DISQUE. Une suspension survit a la mort de celui qui l'a posee :
si Constellation est tue net, le programme reste fige et rien a l'ecran ne dit
pourquoi. La liste des processus suspendus (avec leur heure de naissance, pour ne
jamais toucher un numero reutilise) est donc ecrite a chaque changement, et
relue au demarrage pour tout relacher.
"""

import ctypes
import os
import time
from ctypes import wintypes as W

import materiel
import noyau

_k = ctypes.WinDLL("kernel32", use_last_error=True)
_nt = ctypes.WinDLL("ntdll")

_k.OpenProcess.restype = W.HANDLE
_k.OpenProcess.argtypes = [W.DWORD, W.BOOL, W.DWORD]
_k.CloseHandle.argtypes = [W.HANDLE]
_k.GetProcessTimes.argtypes = [W.HANDLE] + [ctypes.POINTER(W.FILETIME)] * 4
_k.CreateToolhelp32Snapshot.restype = W.HANDLE
_k.CreateToolhelp32Snapshot.argtypes = [W.DWORD, W.DWORD]
_nt.NtSuspendProcess.restype = ctypes.c_long
_nt.NtSuspendProcess.argtypes = [W.HANDLE]
_nt.NtResumeProcess.restype = ctypes.c_long
_nt.NtResumeProcess.argtypes = [W.HANDLE]

SUSPENDRE_REPRENDRE, LIRE = 0x0800, 0x1000
FICHIER = "gelees.json"
DELAI = 3.0                    # secondes de fenetre rangee avant de geler
ATTENTE_APRES_REFUS = 60.0

INTERDITS = {
    "explorer.exe", "claude.exe", "python.exe", "pythonw.exe", "windowsterminal.exe",
    "openconsole.exe", "conhost.exe", "cmd.exe", "powershell.exe", "pwsh.exe",
    "wsl.exe", "wslg.exe", "wslhost.exe", "msrdc.exe", "wsaclient.exe", "vmmemwsa.exe",
    "vmmemwsl.exe", "vmwp.exe", "vmconnect.exe", "applicationframehost.exe",
}
# Les aides qu'un programme lance sans « travailler » : gelees avec lui.
AIDES = {"conhost.exe", "crashpad_handler.exe", "msedgewebview2.exe", "werfault.exe"}
WINDIR = os.environ.get("WINDIR", r"C:\Windows").lower().rstrip("\\") + "\\"


class _ENTREE(ctypes.Structure):
    _fields_ = [("taille", W.DWORD), ("usage", W.DWORD), ("pid", W.DWORD),
                ("tas", ctypes.c_size_t), ("module", W.DWORD), ("fils", W.DWORD),
                ("parent", W.DWORD), ("priorite", W.LONG), ("drapeaux", W.DWORD),
                ("exe", ctypes.c_wchar * 260)]


def table_des_processus():
    """{pid: (pid du parent, nom de l'executable en minuscules)}."""
    table = {}
    cliche = _k.CreateToolhelp32Snapshot(2, 0)
    if cliche in (None, ctypes.c_void_p(-1).value):
        return table
    try:
        entree = _ENTREE()
        entree.taille = ctypes.sizeof(_ENTREE)
        ok = _k.Process32FirstW(W.HANDLE(cliche), ctypes.byref(entree))
        while ok:
            table[entree.pid] = (entree.parent, entree.exe.lower())
            ok = _k.Process32NextW(W.HANDLE(cliche), ctypes.byref(entree))
    finally:
        _k.CloseHandle(cliche)
    return table


def naissance(pid):
    """L'heure de naissance du processus (FILETIME en entier), ou 0."""
    h = _k.OpenProcess(LIRE, False, pid)
    if not h:
        return 0
    try:
        a, b, c, d = W.FILETIME(), W.FILETIME(), W.FILETIME(), W.FILETIME()
        if not _k.GetProcessTimes(h, ctypes.byref(a), ctypes.byref(b),
                                  ctypes.byref(c), ctypes.byref(d)):
            return 0
        return (a.dwHighDateTime << 32) | a.dwLowDateTime
    finally:
        _k.CloseHandle(h)


def _geste(pid, fonction):
    h = _k.OpenProcess(SUSPENDRE_REPRENDRE, False, pid)
    if not h:
        return False
    try:
        return fonction(h) >= 0
    finally:
        _k.CloseHandle(h)


def suspendre(pid):
    return _geste(pid, _nt.NtSuspendProcess)


def reprendre(pid):
    return _geste(pid, _nt.NtResumeProcess)


_k.Process32FirstW.argtypes = [W.HANDLE, ctypes.POINTER(_ENTREE)]
_k.Process32NextW.argtypes = [W.HANDLE, ctypes.POINTER(_ENTREE)]


def _lignee_de_moi(table):
    """Moi et mes ancetres : jamais touches."""
    gens, pid = set(), os.getpid()
    while pid and pid not in gens:
        gens.add(pid)
        pid = table.get(pid, (0, ""))[0]
    return gens


class Veille:
    def __init__(self):
        self.actif = False
        self._gelees = {}        # pid de la fenetre -> {"membres": [(pid, naissance)], "hwnds": [...]}
        self._depuis = {}        # pid -> premier instant ou toutes ses fenetres etaient rangees
        self._refus = {}         # pid -> instant avant lequel on ne reessaie pas
        self.rattraper()

    # ── ce qui reste d'une session morte ───────────────────────────────────
    def rattraper(self):
        for pid, ne in noyau._lire(FICHIER, []):
            if naissance(pid) == ne:
                reprendre(pid)
        noyau._ecrire(FICHIER, [])

    def _noter(self):
        noyau._ecrire(FICHIER, [list(m) for g in self._gelees.values() for m in g["membres"]])

    # ── l'etat ─────────────────────────────────────────────────────────────
    def est_gelee(self, pid):
        return pid in self._gelees

    def reveiller(self, pid):
        groupe = self._gelees.pop(pid, None)
        self._depuis.pop(pid, None)
        if not groupe:
            return False
        for membre, ne in reversed(groupe["membres"]):
            if naissance(membre) == ne:
                reprendre(membre)
        self._noter()
        return True

    def tout_reveiller(self):
        for pid in list(self._gelees):
            self.reveiller(pid)

    def surveiller(self, est_reduite):
        """Appele souvent : relache d'abord un programme dont la fenetre revient
        (Alt+Tab, clic ailleurs que sur notre barre). « est_reduite(hwnd) »."""
        for pid, groupe in list(self._gelees.items()):
            if any(not est_reduite(h) for h in groupe["hwnds"]):
                self.reveiller(pid)

    def sur_demande(self, pid):
        """Un geste a la main (« Endormir ») : pas besoin d'attendre le delai."""
        if pid:
            self._depuis[pid] = time.monotonic() - DELAI
            self._refus.pop(pid, None)

    # ── le tour de la liste ────────────────────────────────────────────────
    def faire_le_tour(self, fenetres):
        par_pid = {}
        for f in fenetres:
            if f.get("pid"):
                par_pid.setdefault(f["pid"], []).append(f)
        for pid in list(self._gelees):
            fs = par_pid.get(pid)
            if not fs or any(not f["reduite"] or f["active"] for f in fs):
                self.reveiller(pid)
        for pid in list(self._depuis):
            if pid not in par_pid:
                del self._depuis[pid]
        if not self.actif:
            return
        maintenant = time.monotonic()
        for pid, fs in par_pid.items():
            if pid in self._gelees:
                continue
            if not all(f["reduite"] and not f["active"] for f in fs):
                self._depuis.pop(pid, None)
                continue
            depuis = self._depuis.setdefault(pid, maintenant)
            if maintenant - depuis >= DELAI and self._refus.get(pid, 0) <= maintenant:
                self._essayer(pid, fs)

    def _essayer(self, pid, fenetres):
        exe = (fenetres[0].get("exe") or "").lower()
        nom = os.path.basename(exe)
        if not exe or exe.startswith(WINDIR) or nom in INTERDITS:
            self._refus[pid] = float("inf")
            return
        table = table_des_processus()
        if pid not in table or pid in _lignee_de_moi(table):
            self._refus[pid] = float("inf")
            return
        membres = [pid]
        file = [pid]
        while file:
            courant = file.pop()
            for enfant, (parent, nom_enfant) in table.items():
                if parent != courant or enfant in membres:
                    continue
                if nom_enfant == nom or nom_enfant in AIDES:
                    membres.append(enfant)
                    file.append(enfant)
                else:
                    # Il a lance autre chose : il travaille peut-etre.
                    self._refus[pid] = time.monotonic() + ATTENTE_APRES_REFUS
                    return
        jouent = materiel.programmes_qui_jouent()
        if jouent and jouent & set(membres):         # None : pas de sortie son
            self._refus[pid] = time.monotonic() + 5.0
            return
        faits = []
        for membre in membres:
            ne = naissance(membre)
            if ne and suspendre(membre):
                faits.append((membre, ne))
            elif membre == pid:
                break
        if not faits or faits[0][0] != pid:
            for membre, _ in reversed(faits):
                reprendre(membre)
            self._refus[pid] = time.monotonic() + ATTENTE_APRES_REFUS
            return
        self._gelees[pid] = {"membres": faits, "hwnds": [f["hwnd"] for f in fenetres]}
        self._noter()
