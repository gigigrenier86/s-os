# -*- coding: utf-8 -*-
"""Verifie windows/constellation/garde.py sans lancer le vrai garde ni Constellation.

    python -X utf8 -I essai_garde_py.py <dossier windows\\constellation>

`popen` est remplace par un faux qui note la commande : rien ne demarre, rien ne
touche a la barre. Seuls deux cas lancent un petit processus a eux (un fichier qui
n'est pas un programme, et un programme qui sort tout de suite).
"""
import importlib.util
import os
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
ici_constellation = os.path.abspath(sys.argv[1])
spec = importlib.util.spec_from_file_location("garde", os.path.join(ici_constellation, "garde.py"))
garde = importlib.util.module_from_spec(spec)
spec.loader.exec_module(garde)

MB, MBD = r"C:\x\barre", r"C:\x\bandeaux.json"
resultats = []


def verifier(nom, ok):
    resultats.append((nom, bool(ok)))
    print(("OK   " if ok else "FAUX ") + nom)


class Faux:
    """Un processus de faux : `sort_tout_de_suite` le fait sortir avant le delai."""
    def __init__(self, cmd, sort_tout_de_suite=False):
        self.cmd, self.sort = cmd, sort_tout_de_suite

    def wait(self, timeout=None):
        if self.sort:
            return 1
        raise subprocess.TimeoutExpired(self.cmd, timeout)


def faux_popen(sort=False, echoue=False, journal=None):
    def popen(cmd):
        journal.append(cmd)
        if echoue and cmd[0].lower().endswith(garde.EXE):
            raise OSError("bloque")
        return Faux(cmd, sort and cmd[0].lower().endswith(garde.EXE))
    return popen


with tempfile.TemporaryDirectory(prefix="s-garde-py-") as ici:
    # 1. Pas de s-garde.exe : le garde Python, comme avant le branchement.
    j = []
    p, qui = garde.lancer(ici, 4242, MB, MBD, popen=faux_popen(journal=j))
    attendu = [os.path.join(sys.base_prefix, "pythonw.exe"), os.path.join(ici, "barre_windows.py"),
               "4242", MB, MBD]
    verifier("sans exe : garde Python", qui == "python" and j == [attendu])

    # 2. Avec s-garde.exe : le Rust, memes arguments, et un seul lancement.
    open(os.path.join(ici, garde.EXE), "wb").close()
    j = []
    p, qui = garde.lancer(ici, 4242, MB, MBD, popen=faux_popen(journal=j))
    verifier("avec exe : garde Rust, memes arguments",
             qui == "rust" and j == [[os.path.join(ici, garde.EXE), "4242", MB, MBD]])

    # 3. L'exe ne peut pas demarrer (bloque) : le Python prend le relais.
    j = []
    p, qui = garde.lancer(ici, 4242, MB, MBD, popen=faux_popen(echoue=True, journal=j))
    verifier("exe bloque : repli sur le Python", qui == "python" and len(j) == 2 and j[1] == attendu)

    # 4. L'exe sort tout de suite (il n'a pas pu garder) : le Python prend le relais.
    j = []
    p, qui = garde.lancer(ici, 4242, MB, MBD, popen=faux_popen(sort=True, journal=j))
    verifier("exe sorti aussitot : repli sur le Python", qui == "python" and len(j) == 2)

    # 5. Pour de vrai, sans fausse fonction : un fichier qui n'est pas un programme.
    #    Windows refuse (OSError) et on retombe sur le Python (ici : une commande inoffensive).
    j = []
    vrai = subprocess.Popen

    def popen_reel(cmd):
        j.append(cmd)
        if cmd[0].lower().endswith(garde.EXE):
            return vrai(cmd)                  # le vrai echec de Windows
        return Faux(cmd)                      # le repli : noter, ne rien lancer
    p, qui = garde.lancer(ici, 4242, MB, MBD, popen=popen_reel)
    verifier("fichier qui n'est pas un programme : repli sur le Python", qui == "python")

    # 6. Un programme reel qui sort tout de suite.
    os.remove(os.path.join(ici, garde.EXE))
    import shutil
    shutil.copy(os.path.join(os.environ["SystemRoot"], "System32", "whoami.exe"), os.path.join(ici, garde.EXE))
    j = []

    def popen_reel2(cmd):
        j.append(cmd)
        if cmd[0].lower().endswith(garde.EXE):
            return vrai(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return Faux(cmd)
    garde.ATTENTE_DU_DEMARRAGE = 5
    p, qui = garde.lancer(ici, 4242, MB, MBD, popen=popen_reel2)
    verifier("vrai programme sorti aussitot : repli sur le Python", qui == "python")

# 7. constellation.py n'appelle plus Popen pour le garde et passe par garde.lancer.
with open(os.path.join(ici_constellation, "constellation.py"), encoding="utf-8") as f:
    texte = f.read()
verifier("constellation.py passe par garde.lancer", "garde.lancer(ICI, os.getpid(), memoire_barre, memoire_bandeaux)" in texte)
verifier("constellation.py n'appelle plus barre_windows.py par Popen", 'os.path.join(ICI, "barre_windows.py")' not in texte)

sys.exit(0 if all(ok for _, ok in resultats) else 1)
