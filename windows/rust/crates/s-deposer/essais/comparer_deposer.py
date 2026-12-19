"""Compare s-deposer (Rust) a messages_s.deposer (Python), dans des dossiers jetables."""
import json
import os
import shutil
import subprocess
import sys
import tempfile

sys.path.insert(0, sys.argv[1])
import messages_s

EXE = sys.argv[2]

CAS = [
    ("Bonjour", "", "S", 1),
    ("Accents é à ç — 😀", "Corps « français »", "Libérer la mémoire", 1),
    ('Guillemets " et \\ barres', 'C:\\dossier\\ "x" \\', "a\"b", 2),
    ("Lignes", "un\ndeux\r\ntrois\tquatre", "Linux", 1),
    ("Con\x01trô\x1ble\x7f", "a\x0bb\x0cc\x1fd\x85e", "S", 1),
    ("  blancs \xa0\u2003", "\u3000 bords \n\t ", "  ", 1),
    ("t" * 2000, "é" * 2000, "a" * 200, 2),
    ("😀" * 500, '"\n' * 900, "S", 1),
    ("-5 degrés", "--app", "-x", 1),
    ("", "corps seul", "", 1),
    ("", "   ", "S", 1),
]


def essai(ecrire):
    base = tempfile.mkdtemp()
    os.environ["LOCALAPPDATA"] = base
    try:
        code = ecrire()
        place = messages_s.dossier()
        noms = os.listdir(place) if os.path.isdir(place) else []
        brut = []
        for nom in noms:
            with open(os.path.join(place, nom), "rb") as f:
                contenu = json.loads(f.read().decode("utf-8"))
            contenu.pop("quand")
            brut.append(contenu)
        lu = messages_s.prendre()
        return code, noms, brut, lu
    finally:
        shutil.rmtree(base, ignore_errors=True)


ecarts = 0
for i, (titre, corps, app, urgence) in enumerate(CAS):
    _, _, brut_py, lu_py = essai(lambda: messages_s.deposer(titre, corps, app=app, urgence=urgence))
    code, noms, brut_rs, lu_rs = essai(lambda: subprocess.run(
        [EXE, "--app", app, "--urgence", str(urgence), "--", titre, corps],
        capture_output=True).returncode)
    if lu_py:
        pareil = code == 0 and brut_py == brut_rs and lu_py == lu_rs and all(n.endswith(".json") for n in noms)
    else:
        # Rien a montrer : Python ecrit un fichier que le lecteur jette, Rust refuse.
        pareil = code == 2 and not noms and lu_rs == []
    ecarts += not pareil
    print("cas %2d : %s (montre : %s, code %d)" % (i + 1, "pareil" if pareil else "DIFFERENT", bool(lu_py), code))
    if not pareil:
        print("   python", ascii(brut_py), "\n   rust  ", ascii(brut_rs))
print("ecarts : %d sur %d" % (ecarts, len(CAS)))
sys.exit(1 if ecarts else 0)
