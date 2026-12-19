# -*- coding: utf-8 -*-
# Des scenarios pour comparer main() de liberer_memoire.py et celui de s-memoire.
# Python joue chacun contre un FAUX Windows (processus, memoire, boites, arrets) :
# rien n'est eteint, rien n'est affiche pour de vrai. On ecrit les appels qu'il fait.
#     python -X utf8 -I cas_memoire.py <dossier windows\constellation> <sortie>
import importlib.util
import os
import random
import sys
import types

sys.dont_write_bytecode = True
ici = os.path.abspath(sys.argv[1])
sys.path.insert(0, ici)                      # liberer_memoire importe messages_s
spec = importlib.util.spec_from_file_location("liberer_memoire", os.path.join(ici, "liberer_memoire.py"))
lm = importlib.util.module_from_spec(spec)
spec.loader.exec_module(lm)


def esc(t):
    return (t.replace("\\", "\\\\").replace("\n", "\\n").replace("\t", "\\t")
            .replace("|", "\\p").replace("/", "\\s"))


class Sortie:
    def __init__(self, tty):
        self.tty = tty

    def isatty(self):
        return self.tty


def jouer(sc):
    trace, etat = [], {"eteint": False}
    libres = list(sc["libres"])

    def processus():
        trace.append("processus")
        vus = {}
        for n in (sc["apres"] if etat["eteint"] else sc["avant"]):
            nom = n.lower()
            nom = nom[:-4] if nom.endswith(".exe") else nom
            vus[nom] = vus.get(nom, 0) + 1
        return vus

    def memoire_libre_mo():
        trace.append("libre")
        return libres.pop(0)

    def constellation_tourne():
        trace.append("constellation")
        return sc["const"]

    def boite(texte, titre="", question=False):
        trace.append("boite %s %s" % ("q" if question else "i", esc(texte)))
        return sc["reponse"] if question else False

    def deposer(titre, corps="", app="S", **autres):
        if app != "Libérer la mémoire":
            trace.append("APP-INATTENDUE " + app)
        trace.append("deposer %s/%s" % (esc(titre), esc(corps)))
        return True

    def eteindre(avec_android, avec_linux):
        trace.append("eteindre a=%d l=%d" % (avec_android, avec_linux))
        etat["eteint"] = True

    def ecrire(*args, **kw):
        trace.append("print " + esc(" ".join(str(a) for a in args)))

    lm.processus, lm.memoire_libre_mo, lm.constellation_tourne = processus, memoire_libre_mo, constellation_tourne
    lm.boite, lm.eteindre, lm.print = boite, eteindre, ecrire
    lm.messages_s.deposer = deposer
    lm.sys = types.SimpleNamespace(stdout=Sortie(sc["console"]))
    argv = (["--oui"] if sc["oui"] else []) + (["--verifier"] if sc["verifier"] else [])
    try:
        code = lm.main(argv)
    except Exception as e:                           # ex. plus assez de valeurs de memoire
        trace.append("exception %s" % type(e).__name__)
        code = -1
    trace.append("code %d" % code)
    return "|".join(trace)


POOL = ["vmmemWSL", "vmmemWSA", "WsaService.exe", "msrdc.exe", "wsl.exe", "WsaClient.exe", "explorer.exe",
        "VMMEMWSL.EXE", "wslservice.exe", "vmmem", "MsRdc", "wsl", "wsaclient.EXE", "x.exe.exe"]
VM = {"vmmemWSL", "vmmemWSA", "WsaService.exe", "VMMEMWSL.EXE"}


def ligne(sc):
    b = lambda v: "1" if v else "0"
    return "\t".join(["S", ",".join(sc["avant"]), ",".join(sc["apres"]), ",".join(str(v) for v in sc["libres"]),
                      b(sc["const"]), b(sc["console"]), b(sc["oui"]), b(sc["verifier"]), b(sc["reponse"]),
                      jouer(sc)])


def hasard(rng):
    avant = rng.sample(POOL, rng.randint(0, 7))
    garde = rng.choice([0.0, 0.0, 0.3, 1.0])
    apres = [n for n in avant if n not in VM or rng.random() < garde]
    plage = rng.choice([(0, 64), (500, 2000), (0, 40000), (1000, 1100)])
    return {"avant": avant, "apres": apres, "libres": [rng.randint(*plage) for _ in range(3)],
            "const": rng.random() < 0.5, "console": rng.random() < 0.4, "oui": rng.random() < 0.25,
            "verifier": rng.random() < 0.15, "reponse": rng.random() < 0.5}


if __name__ == "__main__":
    rng = random.Random(2026)
    n = 0
    with open(sys.argv[2], "w", encoding="utf-8", newline="\n") as sortie:
        for _ in range(6000):
            sortie.write(ligne(hasard(rng)) + "\n")
            n += 1
        # Toutes les combinaisons des six noms qui comptent, avec tous les drapeaux.
        noms = ["vmmemWSL", "msrdc.exe", "wsl.exe", "WsaService.exe", "vmmemWSA", "WsaClient.exe"]
        for masque in range(64):
            avant = [noms[i] for i in range(6) if masque >> i & 1]
            for apres in (avant, [x for x in avant if x not in VM]):
                for drapeaux in range(32):
                    sc = {"avant": avant, "apres": apres, "libres": [800, 2300, 5],
                          "const": bool(drapeaux & 1), "console": bool(drapeaux & 2), "oui": bool(drapeaux & 4),
                          "verifier": bool(drapeaux & 8), "reponse": bool(drapeaux & 16)}
                    sortie.write(ligne(sc) + "\n")
                    n += 1
        # La mise en forme des Mo : tous les petits nombres, puis des grands.
        for mo in list(range(0, 200001)) + [rng.randint(0, 2 ** 40) for _ in range(5000)] + [2 ** 53 + 1, 2 ** 63]:
            t = ("%.1f Go" % (mo / 1024)).replace(".", ",") if mo >= 1024 else "%d Mo" % mo
            assert lm.en_go(mo) == t
            sortie.write("G\t%d\t%s\n" % (mo, lm.en_go(mo)))
    print(n, "scenarios")
