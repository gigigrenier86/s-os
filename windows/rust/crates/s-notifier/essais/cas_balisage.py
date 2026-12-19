#!/usr/bin/python3
# Des cas pour le nettoyage : l'entree et la reponse de l'ancien script, en
# hexadecimal. Usage : cas_balisage.py <s-notifier.py> <sortie>
import html
import importlib.util
import random
import sys

sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("ancien", sys.argv[1])
ancien = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ancien)

cas = []
for nom in html.entities.html5:
    cas += ["&" + nom, "a&" + nom.rstrip(";") + "xy z", "&" + nom + ";;"]
for n in list(range(0, 0x200)) + [0x2028, 0xD7FF, 0xD800, 0xDFFF, 0xE000, 0xFDD0, 0xFFFE,
                                  0xFFFF, 0x10000, 0x10FFFE, 0x10FFFF, 0x110000, 10 ** 30]:
    cas += ["<%d>&#%d;|&#x%x|&#X%X;" % (n, n, n, n)]

morceaux = ["&", "#", "x", "X", ";", "<", ">", "/", " ", "\t", "\n", "\r", "\x0c", "\x0b",
            "\x00", "\x01", "\x1f", "\x7f", "\x85", "\xa0", "\u2028", "é", "😀", "=", "'", '"',
            "amp", "lt", "gt", "quot", "eacute", "nbsp", "not", "notin", "copy", "b", "i",
            "1", "65", "a", "F", "zz", "\\"]
random.seed(2026)
for _ in range(20000):
    cas.append("".join(random.choice(morceaux) for _ in range(random.randint(0, 40))))
# Des noms plus longs que les 32 caracteres lus.
cas += ["&" + "a" * n + ";" for n in (31, 32, 33, 40)] + ["&amp" + "q" * 40]

with open(sys.argv[2], "w", encoding="ascii", newline="\n") as f:
    for s in cas:
        f.write("%s %s\n" % (s.encode("utf-8").hex(), ancien.nettoyer(s, 1000).encode("utf-8").hex()))
print(len(cas), "cas")
