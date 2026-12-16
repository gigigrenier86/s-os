# -*- coding: utf-8 -*-
"""Le medaillon de S, decoupe de l'image d'origine.

Memes mesures que galerie/logo-s-os/graver.py (centre et rayon releves sur
l'image). Sort logo.png (transparent autour du cercle) et logo.ico.
"""

import math
import os
import sys

from PySide6.QtCore import QPointF, QRectF, Qt
from PySide6.QtGui import (QBrush, QColor, QGuiApplication, QImage, QPainter, QPainterPath, QPen,
                           QPolygonF, QRadialGradient)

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


def _fleche(p, centre, rayon, depart, etendue, couleur, epaisseur):
    """Un arc de cercle avec sa pointe. Angles de Qt : 0 = 3 h, positif = sens inverse des aiguilles."""
    boite = QRectF(centre.x() - rayon, centre.y() - rayon, 2 * rayon, 2 * rayon)
    chemin = QPainterPath()
    chemin.arcMoveTo(boite, depart)
    chemin.arcTo(boite, depart, etendue)
    p.setPen(QPen(couleur, epaisseur, Qt.SolidLine, Qt.RoundCap))
    p.setBrush(Qt.NoBrush)
    p.drawPath(chemin)
    # La pointe : au bout de l'arc, dans le sens du trace (la tangente), un peu plus large que le trait.
    a = math.radians(depart + etendue)
    bout = QPointF(centre.x() + rayon * math.cos(a), centre.y() - rayon * math.sin(a))
    tangente = QPointF(-math.sin(a), -math.cos(a))
    normale = QPointF(math.cos(a), -math.sin(a))
    large, long_ = epaisseur * 1.55, epaisseur * 2.1
    pointe = QPolygonF([
        QPointF(bout.x() + tangente.x() * long_, bout.y() + tangente.y() * long_),
        QPointF(bout.x() + normale.x() * large, bout.y() + normale.y() * large),
        QPointF(bout.x() - normale.x() * large, bout.y() - normale.y() * large)])
    p.setPen(Qt.NoPen)
    p.setBrush(QBrush(couleur))
    p.drawPolygon(pointe)


def icone_maj(etat):
    """L'icone « Update PC » : deux fleches en rond sur le ciel de S. Rend (png, ico), refaites a chaque fois."""
    cote = 512
    image = QImage(cote, cote, QImage.Format_ARGB32_Premultiplied)
    image.fill(Qt.transparent)
    p = QPainter(image)
    p.setRenderHint(QPainter.Antialiasing)
    c = QPointF(cote / 2, cote / 2)
    # Le ciel : un disque bleu nuit, plus clair vers le haut a gauche.
    ciel = QRadialGradient(QPointF(c.x() - 90, c.y() - 110), cote * 0.75)
    ciel.setColorAt(0.0, QColor("#2c3b86"))
    ciel.setColorAt(1.0, QColor("#0a0e22"))
    p.setPen(QPen(QColor(90, 210, 255, 170), 8))
    p.setBrush(QBrush(ciel))
    p.drawEllipse(QRectF(10, 10, cote - 20, cote - 20))
    # Quelques etoiles, comme sur le bureau de S.
    p.setPen(Qt.NoPen)
    for x, y, r, alpha in ((120, 120, 7, 230), (392, 150, 5, 200), (140, 395, 5, 190),
                           (385, 380, 8, 230), (256, 78, 4, 170), (258, 436, 4, 170)):
        p.setBrush(QColor(255, 255, 255, alpha))
        p.drawEllipse(QPointF(x, y), r, r)
    # Les deux fleches : l'une cyan (en haut), l'autre violette (en bas).
    _fleche(p, c, 132, 25, 135, QColor("#5ad2ff"), 40)
    _fleche(p, c, 132, 205, 135, QColor("#c08bff"), 40)
    p.end()
    png, ico = os.path.join(etat, "maj.png"), os.path.join(etat, "maj.ico")
    if not (image.save(png)
            and image.scaled(256, 256, Qt.IgnoreAspectRatio, Qt.SmoothTransformation).save(ico)):
        raise OSError("l'icone Update PC n'a pas pu etre ecrite")
    return png, ico


if __name__ == "__main__":
    app = QGuiApplication(sys.argv)
    etat = os.path.join(os.environ["LOCALAPPDATA"], "S", "constellation")
    os.makedirs(etat, exist_ok=True)
    print("logo :", preparer(etat)[0])
    print("icone Update PC :", icone_maj(etat)[1])
