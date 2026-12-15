# -*- coding: utf-8 -*-
"""Le pont des fenetres : memes noms que celui de S, pour Barre.qml."""

import json
import time

from PySide6.QtCore import Property, QObject, QTimer, Signal, Slot

import noyau
import veille
import win32


class Fenetres(QObject):
    changees = Signal(str)
    modeChange = Signal(str)
    vuesChangees = Signal()
    inactivesChange = Signal()
    pleinChange = Signal()

    def __init__(self, gardien, parent=None):
        super().__init__(parent)
        self._gardien = gardien
        self._liste = "[]"
        self._plein = False
        self._inactives = 0
        self._vues = {}
        self._veille = veille.Veille()
        self._mode = noyau.charger_reglages()["veille"]
        self._veille.actif = self._mode == "geler"
        self._garde = QTimer(self)
        self._garde.setInterval(150)
        self._garde.timeout.connect(lambda: self._veille.surveiller(win32.IsIconic))
        self._garde.start()
        self._montre = QTimer(self)
        self._montre.setInterval(800)
        self._montre.timeout.connect(self.relever)
        self._montre.start()

    @Slot()
    def relever(self):
        maintenant = time.time()
        sortie = []
        liste = win32.fenetres()
        self._veille.faire_le_tour(liste)
        for f in liste:
            if f["active"] or f["hwnd"] not in self._vues:
                self._vues[f["hwnd"]] = maintenant
            sortie.append({"id": str(f["hwnd"]), "classe": noyau.classe_de(f), "titre": f["titre"],
                           "active": f["active"], "reduite": f["reduite"],
                           "gelee": self._veille.est_gelee(f["pid"])})
        # L'ordre des tuiles est celui de l'apparition, pas celui de la pile.
        sortie.sort(key=lambda s: int(s["id"]))
        texte = json.dumps(sortie)
        if texte != self._liste:
            self._liste = texte
            self.changees.emit(texte)
        plein = win32.plein_ecran()
        if plein != self._plein:
            self._plein = plein
            self.pleinChange.emit()

    plein = Property(bool, lambda self: self._plein, notify=pleinChange)
    mode = Property(str, lambda self: self._mode, notify=modeChange)

    def fin(self):
        """A la sortie : rien ne doit rester fige."""
        self._garde.stop()
        self._veille.tout_reveiller()
    inactives = Property(int, lambda self: self._inactives, notify=inactivesChange)

    @Slot(str, bool)
    def activer(self, ident, est_active):
        hwnd = int(ident)
        if est_active:
            win32.reduire(hwnd)
        else:
            # Reveiller AVANT de rouvrir : un programme fige ne dessine rien.
            self._veille.reveiller(win32._pid(hwnd))
            self._gardien.placer(False)
            win32.activer(hwnd)

    @Slot(str)
    def fermer(self, ident):
        win32.fermer(int(ident))

    @Slot(str)
    def forcerFermeture(self, ident):
        win32.forcer(int(ident))

    @Slot(str)
    def endormir(self, ident):
        """Ranger et arreter tout de suite, sans attendre le delai."""
        win32.reduire(int(ident))
        if self._mode == "geler":
            self._veille.sur_demande(win32._pid(int(ident)))

    @Slot()
    def activerBureau(self):
        """Le ciel passe devant les fenetres, le temps qu'on s'en serve."""
        self._gardien.placer(True)

    @Slot(str, result=str)
    def reglerMode(self, mode):
        if mode not in ("non", "geler"):
            return "mode de veille inconnu : %s" % mode
        self._mode = mode
        self._veille.actif = mode == "geler"
        noyau.sauver_reglage("veille", mode)
        if mode != "geler":
            self._veille.tout_reveiller()
        self.modeChange.emit(mode)
        return {"non": "Veille des fenetres desactivee",
                "geler": "Veille : les fenetres rangees s'arretent"}[mode]

    def _vieilles(self, jours):
        limite = time.time() - max(0, jours) * 86400
        return [f["hwnd"] for f in win32.fenetres()
                if self._vues.get(f["hwnd"], time.time()) < limite]

    @Slot(int)
    def inactivesDepuis(self, jours):
        self._inactives = len(self._vieilles(jours))
        self.inactivesChange.emit()

    @Slot(int, result=str)
    def fermerInactives(self, jours):
        vieilles = self._vieilles(jours)
        for hwnd in vieilles:
            win32.fermer(hwnd)
        return "%d fenetre(s) fermee(s)" % len(vieilles)
