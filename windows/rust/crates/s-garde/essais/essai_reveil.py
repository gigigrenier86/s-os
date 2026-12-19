# -*- coding: utf-8 -*-
"""Constellation plante alors qu'elle a fige un programme : le garde le reveille-t-il ?

    python -X utf8 essai_reveil.py s-garde.exe
    python -X utf8 essai_reveil.py s-garde-d-avant.exe fige
    python -X utf8 essai_reveil.py barre_windows.py fige s-garde.exe

Le deuxieme mot est ce qu'on attend (par defaut : reveille). « fige » montre le
defaut avec un garde d'avant le 2026-12-18, ou avec le garde Python ; pour ce
dernier, le troisieme argument est l'exe a copier comme programme a figer.

Rien ne touche a la vraie Constellation ni aux programmes ouverts :
  - la fausse Constellation est un Python qui se sert du VRAI veille.py, avec un
    dossier d'etat temporaire (S_ETAT) ; elle est ensuite tuee net ;
  - le programme fige est une copie de l'exe, lancee par cet essai. Elle attend la
    fin d'un petit processus temoin : figee, elle ne la voit pas ; reveillee, elle
    finit toute seule ;
  - la memoire de la barre et des bandeaux n'existe pas dans ce dossier : le garde
    n'y touche donc pas.

A lancer avec le Python de Constellation (veille.py a besoin de PySide6).
"""

import json
import os
import shutil
import subprocess
import sys
import tempfile
import time

ICI = os.path.dirname(os.path.abspath(__file__))
CONSTELLATION = os.path.abspath(os.path.join(ICI, "..", "..", "..", "..", "constellation"))

FAUSSE = """
import os, sys, time
sys.path.insert(0, sys.argv[1])
import veille
v = veille.Veille()
pid = int(sys.argv[2])
v._essayer(pid, [{"exe": sys.argv[3], "hwnd": 0}])
print(os.getpid(), int(v.est_gelee(pid)), flush=True)
time.sleep(60)
"""

TEMOIN = "import time; time.sleep(%s)"


def finit(processus, secondes):
    try:
        processus.wait(timeout=secondes)
        return True
    except subprocess.TimeoutExpired:
        return False


def main():
    garde = os.path.abspath(sys.argv[1])
    attendu = sys.argv[2] if len(sys.argv) > 2 else "reveille"
    if attendu not in ("fige", "reveille"):
        raise SystemExit(__doc__)
    commande = [sys.executable, garde] if garde.endswith(".py") else [garde]
    exe = sys.argv[3] if len(sys.argv) > 3 else garde
    etat = tempfile.mkdtemp(prefix="s-essai-reveil-")
    a_finir, faux = [], 0

    def constat(quoi, bon):
        nonlocal faux
        faux += not bon
        print("%-5s %s" % ("OK" if bon else "FAUX", quoi))

    try:
        # Le programme a figer : une copie de l'exe, qui attend la fin du temoin.
        copie = os.path.join(etat, "s-essai-programme.exe")
        shutil.copyfile(exe, copie)
        temoin = subprocess.Popen([sys.executable, "-c", TEMOIN % 60])
        a_finir.append(temoin)
        rien = os.path.join(etat, "rien", "memoire")
        programme = subprocess.Popen([copie, str(temoin.pid), rien])
        a_finir.append(programme)

        fausse = subprocess.Popen([sys.executable, "-c", FAUSSE, CONSTELLATION, str(programme.pid), copie],
                                  stdout=subprocess.PIPE, text=True, env=dict(os.environ, S_ETAT=etat))
        a_finir.append(fausse)
        pid, figee = fausse.stdout.readline().split()
        pid = int(pid)                  # le vrai Python, pas le lanceur du venv
        constat("le vrai veille.py fige le programme", figee == "1")
        with open(os.path.join(etat, "gelees.json"), encoding="utf-8") as f:
            notes = json.load(f)
        constat("il est note dans gelees.json", [n[0] for n in notes] == [programme.pid])

        g = subprocess.Popen(commande + [str(pid), os.path.join(etat, "barre_windows_d_origine"),
                                         os.path.join(etat, "bandeaux_windows_d_origine.json")])
        a_finir.append(g)
        temoin.kill()                   # reveille, le programme finirait maintenant
        constat("Constellation vivante : le programme reste fige", not finit(programme, 1.5))
        constat("Constellation vivante : le garde attend", g.poll() is None)

        os.kill(pid, 9)                 # le plantage
        constat("Constellation tuee : le garde finit", finit(g, 10))
        reveille = finit(programme, 3)
        constat("Constellation tuee : le programme est %s" % ("reveille" if reveille else "encore fige"),
                reveille == (attendu == "reveille"))
        with open(os.path.join(etat, "gelees.json"), encoding="utf-8") as f:
            constat("gelees.json n'est que lu", json.load(f) == notes)
    finally:
        for p in a_finir:               # un processus fige se laisse tuer
            if p.poll() is None:
                p.kill()
                p.wait()
        shutil.rmtree(etat, ignore_errors=True)
    print("ESSAI FINI : %d ecart(s)" % faux)
    return 1 if faux else 0


if __name__ == "__main__":
    sys.exit(main())
