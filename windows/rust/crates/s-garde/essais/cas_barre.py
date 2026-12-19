# -*- coding: utf-8 -*-
# Des scenarios pour comparer rendre() de barre_windows.py et celui de s-garde.
# Python joue chacun contre un FAUX user32/shell32 (la vraie barre n'est jamais
# touchee) et ecrit les appels qu'il a faits. Usage :
#     python -X utf8 -I cas_barre.py <barre_windows.py> <sortie>
import importlib.util
import json
import os
import random
import sys
import tempfile

sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("barre_windows", sys.argv[1])
bw = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bw)
vrai_user32, vrai_shell32 = bw.user32, bw.shell32


class FauxUser32:
    def __init__(self, sc, trace):
        self.sc, self.trace = sc, trace
        self.hauts = sc["hauts"]
        self.enfants = {(p, c): e for p, c, e in sc["enfants"]}
        self.visibles = set(sc["visibles"])

    def FindWindowExW(self, parent, apres, classe, titre):
        parent, apres = parent or 0, apres or 0
        if parent:
            return 0 if apres else self.enfants.get((parent, classe), 0)
        liste = self.hauts.get(classe, [])
        if not apres:
            return liste[0] if liste else 0
        if apres not in liste:
            return 0
        i = liste.index(apres)
        return liste[i + 1] if i + 1 < len(liste) else 0

    def IsWindowVisible(self, h):
        return int((h or 0) in self.visibles)

    def ShowWindowAsync(self, h, commande):
        self.trace.append("show %d %d" % (h, commande))

    def GetSystemMetrics(self, i):
        return self.sc["ext"]

    def SendMessageTimeoutW(self, h, message, wparam, lparam, drapeaux, delai, resultat):
        self.trace.append("send %d %d %d %d %d %d" % (h, message, wparam, lparam, drapeaux, delai))
        return 1


class FauxShell32:
    def __init__(self, trace):
        self.trace = trace

    def SHAppBarMessage(self, numero, pointeur):
        d = pointeur._obj
        self.trace.append("abm %d %d %d" % (numero, d.hWnd or 0, d.lParam))
        return 0


def jouer(sc, dossier):
    trace = []
    bw.user32, bw.shell32 = FauxUser32(sc, trace), FauxShell32(trace)
    memoire = os.path.join(dossier, "memoire")
    if os.path.exists(memoire):
        os.remove(memoire)
    if sc["memoire"] is not None:
        with open(memoire, "w", encoding="utf-8", newline="") as f:
            f.write(sc["memoire"])
    try:
        bw.rendre(memoire)
    except Exception as e:                       # le garde de Python meurt, rien de plus
        trace.append("exception %s" % type(e).__name__)
    trace.append("memoire=" + ("existe" if os.path.exists(memoire) else "absente"))
    return "|".join(trace)


MEMOIRES = [
    None, "0 1", "1 0", "2", "0 0", "1 1\n", "  0   1  ", "abc", "", " \n ", "1 x", "+1 1", "1_0 1",
    "-1 1", "99999999999999999999 1", "18446744073709551617 1", "-18446744073709551617 0",
    "9223372036854775808 0", "9223372036854775807 1", "0 01", "0 1 junk", "0\t1\n",
    "\x1c1 1", "\u00a01 1", "\ufeff0 1", "1 1\r\n", "1_ 1", "_1 1", "1__0 1", "0x1 1", "1.0 1",
    "4 1", "1 2", "1 \u00e9", "\u00e91", "00 1", "-0 0", "+0 1", "1e3 1",
]


def fabriquer(rng):
    n = [10]

    def neuf():
        n[0] += rng.choice([1, 1, 2, 7])
        return n[0]

    hauts = {
        "Shell_TrayWnd": [neuf() for _ in range(rng.choice([0, 1, 1, 1, 2]))],
        "Shell_SecondaryTrayWnd": [neuf() for _ in range(rng.choice([0, 0, 1, 2, 3]))],
        "Progman": [neuf() for _ in range(rng.choice([0, 1, 1, 2]))],
        "WorkerW": [neuf() for _ in range(rng.choice([0, 0, 1, 2, 3]))],
    }
    enfants, visibles = [], set()
    for classe in ("Progman", "WorkerW"):
        for h in hauts[classe]:
            if rng.random() < 0.6:
                vue = neuf()
                enfants.append([h, "SHELLDLL_DefView", vue])
                if rng.random() < 0.8:
                    liste = neuf()
                    enfants.append([vue, "SysListView32", liste])
                    if rng.random() < 0.6:
                        visibles.add(liste)
    for classe in ("Shell_TrayWnd", "Shell_SecondaryTrayWnd"):
        for h in hauts[classe]:
            if rng.random() < 0.5:
                visibles.add(h)
    return {"ext": 1 if rng.random() < 0.1 else 0, "hauts": hauts, "enfants": enfants,
            "visibles": sorted(visibles), "memoire": rng.choice(MEMOIRES)}


if __name__ == "__main__":
    rng = random.Random(2026)
    dossier = tempfile.mkdtemp(prefix="s-garde-cas-")
    n = 0
    with open(sys.argv[2], "w", encoding="utf-8", newline="\n") as sortie:
        for _ in range(3000):
            sc = fabriquer(rng)
            sortie.write(json.dumps(sc) + "\t" + jouer(sc, dossier) + "\n")
            n += 1
        # Chaque memoire contre un bureau complet, pour que les 3 000 ne les noient pas.
        base = {"ext": 0, "hauts": {"Shell_TrayWnd": [11], "Shell_SecondaryTrayWnd": [12],
                                    "Progman": [13], "WorkerW": []},
                "enfants": [[13, "SHELLDLL_DefView", 14], [14, "SysListView32", 15]],
                "visibles": [11], "memoire": None}
        for m in MEMOIRES:
            for icones in (False, True):
                sc = dict(base, memoire=m, visibles=[11, 15] if icones else [11])
                sortie.write(json.dumps(sc) + "\t" + jouer(sc, dossier) + "\n")
                n += 1
    bw.user32, bw.shell32 = vrai_user32, vrai_shell32
    print(n, "cas")
