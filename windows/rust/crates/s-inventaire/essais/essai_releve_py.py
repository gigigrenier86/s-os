# -*- coding: utf-8 -*-
"""Verifie windows/constellation/releve.py : qui donne la liste, et qui prend le relais.

    python -X utf8 -I essai_releve_py.py <dossier windows\\constellation>

`run` est remplace par un faux qui note la commande ; seul le cas 8 laisse Windows
refuser un vrai fichier qui n'est pas un programme. PowerShell n'est jamais lance.
"""
import contextlib
import importlib.util
import io
import json
import os
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
constellation = os.path.abspath(sys.argv[1])
spec = importlib.util.spec_from_file_location("releve", os.path.join(constellation, "releve.py"))
releve = importlib.util.module_from_spec(spec)
spec.loader.exec_module(releve)

PS = [{"nom": "Été", "appid": "ps", "cible": None, "args": None, "icone": None}]
RUST = [{"nom": "日本", "appid": "rust", "cible": "C:\\x.exe", "args": "", "icone": ""}]
resultats = []


def verifier(nom, ok):
    resultats.append(bool(ok))
    print(("OK   " if ok else "FAUX ") + nom)


class Sortie:
    def __init__(self, texte, code=0):
        self.stdout, self.returncode = texte, code


def octets(liste, marque=b""):
    return marque + json.dumps(liste, ensure_ascii=False).encode("utf-8")


def faux_run(rust, ps=None):
    """Rend (run, journal). Une exception donnee a la place d'une sortie est levee."""
    journal = []

    def run(commande, **options):
        journal.append((commande, options))
        r = rust if commande[0].endswith(releve.EXE) else (ps or Sortie(octets(PS, b"\xef\xbb\xbf")))
        if isinstance(r, Exception):
            raise r
        return r
    return run, journal


def essayer(ici, rust, ps=None):
    releve._plainte_faite = False
    run, journal = faux_run(rust, ps)
    dit = io.StringIO()
    with contextlib.redirect_stderr(dit):
        liste, qui = releve.lire(ici, run=run)
    return liste, qui, journal, dit.getvalue()


with tempfile.TemporaryDirectory(prefix="s-releve-py-") as ici:
    attendu = ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "RemoteSigned", "-File",
               os.path.join(ici, "inventaire.ps1")]

    liste, qui, j, dit = essayer(ici, OSError("ne doit pas servir"))
    verifier("1. sans exe : le script, la meme commande qu'avant",
             (liste, qui, dit) == (PS, "powershell", "") and [c for c, _ in j] == [attendu]
             and j[0][1] == {"capture_output": True, "timeout": 90, "creationflags": 0x08000000})

    exe = os.path.join(ici, releve.EXE)
    open(exe, "wb").close()
    liste, qui, j, dit = essayer(ici, Sortie(octets(RUST)))
    verifier("2. avec l'exe : le Rust seul, sans console",
             (liste, qui, dit) == (RUST, "rust", "") and [c for c, _ in j] == [[exe]]
             and j[0][1]["creationflags"] == 0x08000000)

    for numero, (quoi, rate) in enumerate((
            ("l'exe echoue", Sortie(octets(RUST), 1)),
            ("l'exe est bloque", OSError("bloque")),
            ("l'exe ne finit pas", subprocess.TimeoutExpired(releve.EXE, 20)),
            ("l'exe rend autre chose qu'une liste", [Sortie(b""), Sortie(b"[]"), Sortie(b"{}"), Sortie(b"[1]"),
                                                     Sortie(b'[{"nom":"x"}]'), Sortie(b'[{"nom":null,"appid":"x"}]'),
                                                     Sortie(b"\xff\xfe"), Sortie(octets(RUST)[:-4])])), 3):
        bons = [essayer(ici, r) for r in (rate if isinstance(rate, list) else [rate])]
        verifier("%d. %s : le script prend le relais, et on le dit" % (numero, quoi),
                 all(li == PS and q == "powershell" and len(j) == 2 and j[1][0] == attendu
                     and d.count("prend le relais") == 1 for li, q, j, d in bons))

    run, j = faux_run(OSError("bloque"))
    releve._plainte_faite = False
    dit = io.StringIO()
    with contextlib.redirect_stderr(dit):
        for _ in range(5):
            releve.lire(ici, run=run)
    verifier("7. cinq echecs de suite : une seule plainte au journal", dit.getvalue().count("\n") == 1 and len(j) == 10)

    def run_reel(commande, **options):
        return subprocess.run(commande, **options) if commande[0] == exe else Sortie(octets(PS))
    with open(exe, "wb") as f:
        f.write(b"pas un programme")
    with contextlib.redirect_stderr(io.StringIO()):
        verifier("8. un vrai fichier qui n'est pas un programme : le script",
                 releve.lire(ici, run=run_reel) == (PS, "powershell"))

    for rate in (OSError("absent"), Sortie(b"pas du json"), subprocess.TimeoutExpired("powershell", 90)):
        try:
            essayer(ici, OSError("bloque"), rate)
            leve = False
        except releve.ERREURS:
            leve = True
        verifier("9. les deux echouent (%s) : une erreur que noyau.py connait" % type(rate).__name__, leve)

with open(os.path.join(constellation, "noyau.py"), encoding="utf-8") as f:
    texte = f.read()
verifier("10. noyau.py passe par releve.py, et par lui seul",
         "releve.lire(ICI)" in texte and "except releve.ERREURS as err:" in texte and "inventaire.ps1" not in texte)

print("ESSAI FINI : %d ecart(s)" % resultats.count(False))
sys.exit(0 if all(resultats) else 1)
