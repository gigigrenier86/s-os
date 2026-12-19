# -*- coding: utf-8 -*-
# Le garde attend vraiment la fin d'un processus, puis rend, et seulement alors.
# Le processus surveille est un `ping` ; la memoire de la barre n'existe pas (la
# barre n'est donc jamais touchee) ; les bandeaux vont dans une cle d'essai.
#     python -X utf8 -I essai_attente.py <s-garde.exe>
import json
import os
import subprocess
import sys
import tempfile
import time
import winreg

EXE = sys.argv[1]
HKCU = winreg.HKEY_CURRENT_USER
RACINE = r"Software\S-essai\garde-attente\Settings"
dossier = tempfile.mkdtemp(prefix="s-garde-attente-")
sans_barre = os.path.join(dossier, "pas-de-memoire-de-barre")
memoire = os.path.join(dossier, "bandeaux.json")


def valeur():
    try:
        with winreg.OpenKey(HKCU, RACINE + r"\Prog") as c:
            return winreg.QueryValueEx(c, "ShowBanner")[0]
    except OSError:
        return None


def preparer():
    with winreg.CreateKeyEx(HKCU, RACINE + r"\Prog", 0, winreg.KEY_SET_VALUE) as c:
        winreg.SetValueEx(c, "ShowBanner", 0, winreg.REG_DWORD, 0)
    with open(memoire, "w") as f:
        json.dump({"Prog": {"v": 1, "c": []}}, f)


def nettoyer():
    for chemin in (RACINE + r"\Prog", RACINE, r"Software\S-essai\garde-attente", r"Software\S-essai"):
        try:
            winreg.DeleteKey(HKCU, chemin)
        except OSError:
            pass


env = dict(os.environ, S_GARDE_RACINE=RACINE)
resultats = []
try:
    # 1. Un processus qui dure 4 s : le garde ne doit rien rendre avant.
    preparer()
    cible = subprocess.Popen(["ping", "-n", "5", "127.0.0.1"], stdout=subprocess.DEVNULL)
    debut = time.time()
    garde = subprocess.Popen([EXE, str(cible.pid), sans_barre, memoire], env=env)
    time.sleep(2)
    resultats.append(("apres 2 s : garde vivant", garde.poll() is None))
    resultats.append(("apres 2 s : bandeau pas encore rendu", valeur() == 0))
    garde.wait(timeout=30)
    duree = time.time() - debut
    resultats.append(("garde fini apres le processus (%.1f s)" % duree, duree >= 3.5))
    resultats.append(("bandeau rendu a la fin", valeur() == 1))
    resultats.append(("memoire effacee", not os.path.exists(memoire)))
    resultats.append(("code 0", garde.returncode == 0))

    # 2. Un processus qui n'existe plus : on rend tout de suite.
    preparer()
    fini = subprocess.Popen(["ping", "-n", "1", "127.0.0.1"], stdout=subprocess.DEVNULL)
    fini.wait()
    debut = time.time()
    garde = subprocess.run([EXE, str(fini.pid), sans_barre, memoire], env=env, timeout=30)
    resultats.append(("processus deja fini : rendu en %.1f s" % (time.time() - debut),
                      time.time() - debut < 2 and valeur() == 1))

    # 3. Un garde tue avant la fin de sa cible ne rend rien (comme celui de Python).
    preparer()
    cible = subprocess.Popen(["ping", "-n", "4", "127.0.0.1"], stdout=subprocess.DEVNULL)
    garde = subprocess.Popen([EXE, str(cible.pid), sans_barre, memoire], env=env)
    time.sleep(1)
    garde.kill()
    garde.wait()
    cible.wait()
    resultats.append(("garde tue : rien rendu", valeur() == 0))

    # 4. Des arguments faux : un message, et rien d'autre.
    for args in ([], ["abc", "x"], ["1"], ["--inconnu"], ["1", "2", "3", "4"]):
        r = subprocess.run([EXE] + args, env=env, capture_output=True, timeout=30)
        resultats.append(("arguments %r : code %d" % (args, r.returncode), r.returncode == 2))
finally:
    nettoyer()

pas_bon = [n for n, ok in resultats if not ok]
for n, ok in resultats:
    print("OK  " if ok else "FAUX", n)
sys.exit(1 if pas_bon else 0)
