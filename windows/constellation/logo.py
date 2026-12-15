# -*- coding: utf-8 -*-
"""Le medaillon de S, decoupe de l'image d'origine.

Memes mesures que galerie/logo-s-os/graver.py (centre et rayon releves sur
l'image). Sort logo.png (transparent autour du cercle) et logo.ico.
"""

import os
import sys

from PySide6.QtCore import QRectF, Qt
from PySide6.QtGui import QBrush, QGuiApplication, QImage, QPainter

ICI = os.path.dirname(os.path.abspath(__file__))
SOURCES = (os.path.join(ICI, "logo-s.jpg"),
           os.path.join(ICI, "..", "..", "galerie", "logo-s-os", "logo-s-os-source.jpg"))
CX, CY, RAYON, MARGE = 1408, 768, 710, 6
TAILLE = 640


def preparer(etat):
    """Rend (png, ico), en les fabriquant au besoin."""
    png, ico = os.path.join(etat, "logo.png"), os.path.join(etat, "logo.ico")
    if os.path.exists(png) and os.path.exists(ico):
        return png, ico
    source = next(s for s in SOURCES if os.path.exists(s))
    cote = 2 * (RAYON + MARGE)
    carre = QImage(source).copy(CX - cote // 2, CY - cote // 2, cote, cote)
    reduit = carre.scaled(TAILLE, TAILLE, Qt.IgnoreAspectRatio, Qt.SmoothTransformation)
    sortie = QImage(TAILLE, TAILLE, QImage.Format_ARGB32_Premultiplied)
    sortie.fill(Qt.transparent)
    bord = MARGE * TAILLE / cote
    p = QPainter(sortie)
    p.setRenderHint(QPainter.Antialiasing)
    p.setPen(Qt.NoPen)
    p.setBrush(QBrush(reduit))
    p.drawEllipse(QRectF(bord, bord, TAILLE - 2 * bord, TAILLE - 2 * bord))
    p.end()
    if not (sortie.save(png)
            and sortie.scaled(256, 256, Qt.IgnoreAspectRatio, Qt.SmoothTransformation).save(ico)):
        raise OSError("le logo n'a pas pu etre ecrit")
    return png, ico


if __name__ == "__main__":
    app = QGuiApplication(sys.argv)
    etat = os.path.join(os.environ["LOCALAPPDATA"], "S", "constellation")
    os.makedirs(etat, exist_ok=True)
    print("logo :", preparer(etat)[0])
