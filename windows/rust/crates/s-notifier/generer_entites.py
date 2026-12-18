#!/usr/bin/python3
"""Ecrit src/entites.rs depuis le module html de Python, celui dont se sert
s-notifier.py. A lancer dans Ubuntu :  python3 -I -B generer_entites.py src/entites.rs
"""

import html
import sys


def rust(texte):
    return '"%s"' % "".join("\\u{%x}" % ord(c) for c in texte)


entites = sorted(html.entities.html5.items())
remplacees = sorted(html._invalid_charrefs.items())
interdites = sorted(html._invalid_codepoints)

lignes = [
    "//! Genere par ../generer_entites.py depuis `html` de Python (table HTML5 du",
    "//! W3C). Ne pas modifier a la main.",
    "",
    "/// Les noms qui suivent le signe &, tries.",
    "#[rustfmt::skip]",
    "pub static ENTITES: [(&str, &str); %d] = [" % len(entites),
]
lignes += ['    ("%s", %s),' % (nom, rust(valeur)) for nom, valeur in entites]
lignes += [
    "];",
    "",
    "/// Les numeros que HTML5 remplace par un autre caractere, tries.",
    "#[rustfmt::skip]",
    "pub const REMPLACES: [(u32, &str); %d] = [" % len(remplacees),
]
lignes += ["    (0x%x, %s)," % (n, rust(v)) for n, v in remplacees]
lignes += [
    "];",
    "",
    "/// Les numeros qui ne donnent rien du tout, tries.",
    "#[rustfmt::skip]",
    "pub const INTERDITS: [u32; %d] = [" % len(interdites),
]
lignes += ["    0x%x," % n for n in interdites]
lignes += ["];"]

with open(sys.argv[1], "w", encoding="ascii", newline="\n") as f:
    f.write("\n".join(lignes) + "\n")
print(len(entites), len(remplacees), len(interdites))
