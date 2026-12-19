# -*- coding: utf-8 -*-
# bandeaux_windows.rendre() contre s-garde, dans DEUX cles d'essai du registre
# (HKCU\Software\S-essai\garde-py et garde-rs) : la vraie cle des notifications
# et la barre ne sont jamais touchees. Usage :
#     python -X utf8 -I cas_bandeaux.py <bandeaux_windows.py> <s-garde.exe> [nombre]
import importlib.util
import json
import os
import random
import subprocess
import sys
import tempfile
import winreg

sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("bandeaux_windows", sys.argv[1])
bandeaux = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bandeaux)
EXE = sys.argv[2]
NOMBRE = int(sys.argv[3]) if len(sys.argv) > 3 else 600
HKCU = winreg.HKEY_CURRENT_USER
BASE = r"Software\S-essai"
PY = BASE + r"\garde-py\Settings"
RS = BASE + r"\garde-rs\Settings"
assert bandeaux.RACINE.startswith("Software\\Microsoft\\")      # la vraie, qu'on ne touche pas


def supprimer_arbre(chemin):
    try:
        cle = winreg.OpenKey(HKCU, chemin, 0, winreg.KEY_READ)
    except OSError:
        return
    with cle:
        noms = []
        i = 0
        while True:
            try:
                noms.append(winreg.EnumKey(cle, i))
            except OSError:
                break
            i += 1
    for nom in noms:
        supprimer_arbre(chemin + "\\" + nom)
    winreg.DeleteKey(HKCU, chemin)


def creer(chemin, valeurs):
    with winreg.CreateKeyEx(HKCU, chemin, 0, winreg.KEY_SET_VALUE) as cle:
        for nom, v in valeurs.items():
            winreg.SetValueEx(cle, nom, 0, winreg.REG_DWORD, v)


def dump(racine):
    """Toutes les cles sous `racine`, avec leurs valeurs : chemin relatif -> [(nom, genre, donnee)]."""
    sortie = {}

    def parcourir(chemin, relatif):
        try:
            cle = winreg.OpenKey(HKCU, chemin, 0, winreg.KEY_READ)
        except OSError:
            return
        with cle:
            sous, vals, _ = winreg.QueryInfoKey(cle)
            sortie[relatif] = sorted((n, t, d) for n, d, t in
                                     (winreg.EnumValue(cle, i) for i in range(vals)))
            noms = [winreg.EnumKey(cle, i) for i in range(sous)]
        for nom in noms:
            parcourir(chemin + "\\" + nom, (relatif + "\\" + nom) if relatif else nom)

    parcourir(racine, "")
    return sortie


IDENTS = ["App1", "App2", "App3", "Fam\\Sub", "Fam\\Autre", "Fam", "Caf\u00e9", "\u65e5\u672c\u8a9e",
          "Deep\\A\\B\\C", "Deep\\A", "Avec Espace", "x" * 200, "Microsoft.Store_8weky!App",
          "A.B\\C.D", "\u00e9\\\u00e8"]
VALEURS_V = [None, None, 0, 1, 1, 2, 5, 4294967295, "3", True, False, 2.9, 1.0, " 7 ", "1_0"]
VALEURS_ETRANGES = [-1, 4294967296, "x", "", [1], {"a": 1}, 1e999, -0.5, 99999999999999999999]


def prefixes(ident):
    morceaux = ident.split("\\")
    return ["\\".join(morceaux[:i]) for i in range(1, len(morceaux) + 1)]


def scenario(rng):
    choisis = rng.sample(IDENTS, rng.randint(0, 7))
    registre = {}                       # ident -> (valeurs de la cle, sous-cle en plus ?)
    for ident in choisis:
        if rng.random() < 0.75:
            valeurs = {}
            if rng.random() < 0.85:
                valeurs["ShowBanner"] = rng.choice([0, 0, 0, 1, 2])
            if rng.random() < 0.3:
                valeurs["LastNotification"] = rng.randint(1, 99)
            registre[ident] = (valeurs, rng.random() < 0.15)
    memoire = {}
    for ident in choisis:
        v = rng.choice(VALEURS_V) if rng.random() > 0.06 else rng.choice(VALEURS_ETRANGES)
        c = []
        if rng.random() < 0.6:
            c = prefixes(ident)
            if rng.random() < 0.3:
                c = c[::-1]
            if rng.random() < 0.2:
                c = c[: rng.randint(0, len(c))]
            if rng.random() < 0.05:
                c = rng.choice([c + [7], "ab", 5, {"Fam": 1}, "", None, False])
        forme = rng.random()
        if forme < 0.15:
            memoire[ident] = v                              # ancien format : la valeur seule
        else:
            entree = {"v": v, "c": c}
            if rng.random() < 0.05:
                entree = {"c": c}                           # sans "v"
            memoire[ident] = entree
    texte = json.dumps(memoire)
    forme = rng.random()
    if forme < 0.04:
        texte = rng.choice(["", "pas du json", "[1, 2]", "null", "{", "[]", "\ufeff{}", "{\"a\": }",
                            '{"App1": {"v": 1}} x', '{"App1": {"v": 1,}}'])
    elif forme < 0.08:
        texte = json.dumps(memoire, indent=2)
    elif forme < 0.10 and memoire:
        # une cle repetee : la derniere gagne, a la place de la premiere
        premiere = next(iter(memoire))
        texte = texte[:-1] + ", " + json.dumps(premiere) + ": " + json.dumps(rng.choice(VALEURS_V)) + "}"
    return registre, texte, rng.random() < 0.04            # le dernier : memoire absente


def installer(racine, registre):
    supprimer_arbre(racine.rsplit("\\", 1)[0])
    creer(racine, {})
    for ident, (valeurs, sous) in registre.items():
        creer(racine + "\\" + ident, valeurs)
        if sous:
            creer(racine + "\\" + ident + "\\Sous", {})


def main():
    rng = random.Random(2026)
    dossier = tempfile.mkdtemp(prefix="s-garde-bandeaux-")
    inexistant = os.path.join(dossier, "pas-de-memoire-de-barre")
    differences, memoire_gardee, memoire_effacee, py_exceptions = [], 0, 0, 0
    try:
        for n in range(NOMBRE):
            registre, texte, sans_fichier = scenario(rng)
            installer(PY, registre)
            installer(RS, registre)
            m_py, m_rs = os.path.join(dossier, "py.json"), os.path.join(dossier, "rs.json")
            for m in (m_py, m_rs):
                if os.path.exists(m):
                    os.remove(m)
                if not sans_fichier:
                    with open(m, "w", encoding="utf-8", newline="") as f:
                        f.write(texte)
            bandeaux.RACINE = PY
            try:
                bandeaux.rendre(m_py)
            except Exception:
                py_exceptions += 1
            env = dict(os.environ, S_GARDE_RACINE=RS)
            r = subprocess.run([EXE, "--rendre-maintenant", "--meme-si-ouvert", inexistant, m_rs],
                               env=env, capture_output=True, timeout=60)
            attendu, obtenu = dump(PY), dump(RS)
            lu = lambda m: open(m, "rb").read() if os.path.exists(m) else None
            if attendu != obtenu or lu(m_py) != lu(m_rs) or r.returncode != 0 \
                    or os.path.exists(m_rs + ".neuf"):
                differences.append((n, texte, attendu, obtenu, lu(m_py), lu(m_rs), r.returncode))
            if lu(m_py) is None:
                memoire_effacee += 1
            else:
                memoire_gardee += 1
    finally:
        supprimer_arbre(BASE)
    print("%d scenarios ; memoire effacee %d, gardee %d (arret de Python : %d) ; differences : %d"
          % (NOMBRE, memoire_effacee, memoire_gardee, py_exceptions, len(differences)))
    for n, texte, attendu, obtenu, a, b, code in differences[:3]:
        print("--- scenario", n, "code", code)
        print("memoire :", texte[:300])
        print("python  :", attendu)
        print("rust    :", obtenu)
        print("fichiers:", a, b)
    return 1 if differences else 0


if __name__ == "__main__":
    sys.exit(main())
