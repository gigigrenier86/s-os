# -*- coding: utf-8 -*-
"""Constellation sous Windows.

Les ecrans sont ceux de S, sans une retouche dans le depot : ils sont adaptes a
l'ouverture (voir porter), et la classe « Pont » de s-constellation est reprise
telle quelle par-dessus un noyau ecrit pour Windows.

    pythonw constellation.py                 ouvre le bureau
    python constellation.py --capture x.png  l'ouvre, se photographie, continue
"""

import ctypes
import importlib.machinery
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import time

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)

import bandeaux_windows  # noqa: E402
import barre_windows  # noqa: E402
import demarrage  # noqa: E402
import vivaldi  # noqa: E402


def _source(*chemins):
    """Le premier qui existe : l'installation, puis le depot."""
    for c in chemins:
        if os.path.exists(c):
            return os.path.abspath(c)
    raise SystemExit("introuvable : " + chemins[-1])


QML_DE_S = _source(os.path.join(ICI, "qml"),
                   os.path.join(ICI, "..", "..", "files", "usr", "share", "s", "constellation", "qml"))
PROGRAMME_DE_S = _source(os.path.join(ICI, "s-constellation"),
                         os.path.join(ICI, "..", "..", "files", "usr", "bin", "s-constellation"))


def porter(source, cible):
    """Recopie les QML de S en retirant ce qui n'existe que sous Linux."""
    os.makedirs(cible, exist_ok=True)
    attendus = {"Barre.qml": [
        # Sous S la barre est un autre programme ; ici l'etoile d'un fichier
        # vient du meme, et doit etre acceptee comme les autres depots.
        ("            if (drop.source) return;\n", "\n"),
        ('Session.bureau.dire("reps=" + reps.length + " tuile=" + (tuile ? "oui" : "non"));',
         'Session.bureau.dire("Glissez le fichier sur une icone");')],
        "Constellation.qml": [
        # Un fichier lache sur une icone de la barre est ouvert, pas epingle.
        ('                        pont.epingler(app.id, true);\n'
         '                        bureau.dire((app.nom || "") + " epinglee a la barre");\n',
         '                        if (!pont.vientDeDeposer(app.chemin || "")) {\n'
         '                            pont.epingler(app.id, true);\n'
         '                            bureau.dire((app.nom || "") + " epinglee a la barre");\n'
         '                        }\n'),
        ("    visible: true\n    visibility: Window.FullScreen\n", "    visible: false\n"),
        ("    onScreenChanged: visibility = Window.FullScreen\n", "\n"),
        # Les listes des menus sans les outils de Windows (la recherche les garde).
        ('if (q === "") return bureau.donnees.etoiles;',
         'if (q === "") return bureau.donnees.etoiles.filter(function (e) { return !e.outil; });'),
        ('return bureau.donnees.etoiles.slice().sort(',           # alphabetique()
         'return bureau.donnees.etoiles.filter(function (e) { return !e.outil; }).sort('),
        ('var parUsage = bureau.donnees.etoiles.slice().sort(',   # epinglees()
         'var parUsage = bureau.donnees.etoiles.filter(function (e) { return !e.outil; }).sort(')],
        "Bulle.qml": [
        # Sous Linux le compositeur pose la bulle (surface de couche) ; ici
        # elle se pose elle-meme, aux memes endroits : en haut a droite pour
        # Constellation, en bas a droite au-dessus de la barre pour Windows,
        # en haut au centre pour Android.
        ("    transientParent: null\n",
         "    transientParent: null\n"
         "    x: Theme.estWindows ? Screen.width - width - 12 : (Theme.estAndroid ? (Screen.width - width) / 2 : Screen.width - width - 24)\n"
         "    y: Theme.estWindows ? Screen.height - height - 64 : (Theme.estAndroid ? 12 : 24)\n"),
        # Le texte d'une notification vient de l'exterieur (Windows, Android,
        # Linux) : il s'affiche tel quel. Sans cela, Qt y lit du HTML des qu'il
        # y voit une balise — une image distante, un lien — et le montre.
        ('                        text: (courante.app || "S") + (Theme.estAndroid ? "  •  maintenant" : "")\n',
         '                        text: (courante.app || "S") + (Theme.estAndroid ? "  •  maintenant" : "")\n'
         "                        textFormat: Text.PlainText\n"),
        ("                    text: courante.titre\n",
         "                    text: courante.titre\n                    textFormat: Text.PlainText\n"),
        ("                    text: courante.corps\n",
         "                    text: courante.corps\n                    textFormat: Text.PlainText\n"),
        ("                    text: courante.app\n",
         "                    text: courante.app\n                    textFormat: Text.PlainText\n")]}
    for nom in os.listdir(source):
        with open(os.path.join(source, nom), "r", encoding="utf-8") as f:
            texte = f.read()
        for avant, apres in attendus.get(nom, []):
            if avant not in texte:
                raise SystemExit("%s a change : « %s » introuvable" % (nom, avant.strip()))
            texte = texte.replace(avant, apres, 1)
        texte = texte.replace('"file://" + ', '"file:///" + ')
        lignes, suite = [], False
        for ligne in texte.split("\n"):
            nu = ligne.strip()
            if nu.startswith("import org.kde.layershell"):
                ligne = ""
            elif nu.startswith("LayerShell.Window."):
                ligne, suite = "", True
            elif suite and nu.startswith(("|", "?", ":", "&&", "+")):
                ligne = ""
            else:
                suite = False
            lignes.append(ligne)
        with open(os.path.join(cible, nom), "w", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(lignes))


def main():
    etat = os.path.join(os.environ["LOCALAPPDATA"], "S", "constellation")
    os.makedirs(etat, exist_ok=True)
    demande_de_sortie = os.path.join(etat, "quitter")
    memoire_barre = os.path.join(etat, "barre_windows_d_origine")
    choix_barre = os.path.join(etat, "barre_windows_visible")
    memoire_bandeaux = os.path.join(etat, "bandeaux_windows_d_origine.json")
    choix_bandeaux = os.path.join(etat, "bandeaux_windows_visibles")
    if "--quitter" in sys.argv:
        open(demande_de_sortie, "w").close()

    # Une seule Constellation a la fois.
    verrou = ctypes.windll.kernel32.CreateMutexW(None, False, "S.Constellation")
    deja_ouverte = ctypes.windll.kernel32.GetLastError() == 183
    if "--quitter" in sys.argv:
        if not deja_ouverte:
            barre_windows.rendre(memoire_barre)      # reste d'un arret brutal
            bandeaux_windows.rendre(memoire_bandeaux)
        ctypes.windll.kernel32.CloseHandle(ctypes.c_void_p(verrou))
        return 0
    if deja_ouverte:
        return 0
    if os.path.exists(demande_de_sortie):
        os.remove(demande_de_sortie)
    journal = open(os.path.join(etat, "journal.log"), "w", encoding="utf-8", buffering=1)
    sys.stdout = sys.stderr = journal
    depart = time.monotonic()
    os.environ["QML_DISK_CACHE"] = "none"

    from PySide6.QtCore import (QMetaObject, QObject, QRect, QTimer, QUrl, Signal, Slot,
                                qInstallMessageHandler)
    from PySide6.QtGui import QAction, QIcon, QPainter
    from PySide6.QtQml import QQmlApplicationEngine, QQmlComponent, QQmlEngine
    from PySide6.QtQuick import QQuickWindow  # noqa: F401  (donne grabWindow)
    from PySide6.QtWidgets import QApplication, QMenu, QSystemTrayIcon

    qInstallMessageHandler(lambda genre, contexte, texte: print("qt :", texte, file=journal))

    app = QApplication(sys.argv)
    app.setApplicationName("Constellation")
    app.setQuitOnLastWindowClosed(False)

    # L'ouverture animee du logo, posee avant tout le reste.
    eclosion, rideau, logo_png = None, [], None
    try:
        import logo
        logo_png, logo_ico = logo.preparer(etat)
        app.setWindowIcon(QIcon(logo_ico))
        ciel = os.path.join(etat, "fond.png")
        taille = app.primaryScreen().geometry()
        moteur_du_rideau = QQmlEngine()
        piece = QQmlComponent(moteur_du_rideau,
                              QUrl.fromLocalFile(os.path.join(ICI, "Eclosion.qml")))
        import win32 as fenetrage
        deja_visible = fenetrage.bureau_visible()
        print("bureau visible a l'ouverture :", deja_visible)
        eclosion = piece.createWithInitialProperties({
            "width": taille.width(), "height": taille.height(), "lancee": deja_visible,
            "logo": QUrl.fromLocalFile(logo_png),
            "ciel": QUrl.fromLocalFile(ciel) if os.path.exists(ciel) else QUrl()})
        rideau += [moteur_du_rideau, piece]
        if eclosion is None:
            print("eclosion :", piece.errorString())
        debut = time.monotonic()
        while time.monotonic() - debut < 0.25:      # qu'elle soit a l'ecran
            app.processEvents()
            time.sleep(0.005)
    except Exception as erreur:                     # le bureau s'ouvre sans elle
        print("eclosion :", erreur)
    debut_du_rideau = time.monotonic()

    import noyau
    import reglages
    import win32
    import fenetres

    # Sans cela, s-constellation prendrait les modules Linux du depot.
    os.environ["S_NOYAU"] = ICI
    loader = importlib.machinery.SourceFileLoader("s_constellation", PROGRAMME_DE_S)
    spec = importlib.util.spec_from_file_location("s_constellation", PROGRAMME_DE_S, loader=loader)
    de_s = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(de_s)

    class Pont(de_s.Pont):
        """Les quatre gestes de S qui nomment Linux, redits pour Windows."""

        @Slot(result="QVariant")
        def dossiers(self):
            maison = os.path.expanduser("~").replace("\\", "/")
            candidats = [("Dossier personnel", maison, "i-maison"),
                         ("Documents", maison + "/Documents", "i-doc"),
                         ("Telechargements", maison + "/Downloads", "i-telech"),
                         ("Images", maison + "/Pictures", "i-image"),
                         ("Le grand disque", "D:/", "i-disque")]
            return [{"nom": n, "chemin": c, "ico": i, "detail": ""}
                    for n, c, i in candidats if os.path.isdir(c)]

        @Slot(result="QVariant")
        def utilisateur(self):
            return {"nom": os.environ.get("USERNAME", ""), "avatar": ""}

        @Slot(str, result=bool)
        def vientDeDeposer(self, chemin):
            return noyau.vient_de_deposer(chemin)

        @Slot(str, result=str)
        def ouvrirDossier(self, chemin):
            noyau.ouvrir_fichier(chemin)
            return os.path.basename(chemin) or chemin

        @Slot()
        def choisirImage(self):
            from PySide6.QtWidgets import QFileDialog
            chemin, _ = QFileDialog.getOpenFileName(
                None, "Choisir un fond d'ecran", noyau.dossier_xdg("XDG_PICTURES_DIR", "~"),
                "Images (*.png *.jpg *.jpeg *.webp *.bmp)")
            self.imageChoisie.emit(chemin)

    qml = os.path.join(etat, "qml")
    porter(QML_DE_S, qml)
    # Les QML de S cherchent « ../glyphes ».
    shutil.copytree(_source(os.path.join(ICI, "glyphes"), os.path.join(QML_DE_S, "..", "glyphes")),
                    os.path.join(etat, "glyphes"), dirs_exist_ok=True)
    if not noyau.inventaire():
        noyau.relever()
    noyau.premier_ciel()

    echelle = app.primaryScreen().devicePixelRatio()

    def cacher_la_barre():
        return not os.path.exists(choix_barre)

    def regler_barre_windows():
        if cacher_la_barre():
            barre_windows.cacher(memoire_barre)
        else:
            barre_windows.rendre(memoire_barre)

    def mesurer_la_zone():
        """A appeler AVANT que la barre de S ne reserve la sienne."""
        gauche, haut, droite, bas = win32.zone_de_travail()
        if cacher_la_barre():
            # Explorer met un moment a rendre la place : l'ecran entier.
            haut, bas = 0, win32.GetSystemMetrics(1)
        return QRect(round(gauche / echelle), round(haut / echelle),
                     round((droite - gauche) / echelle), round((bas - haut) / echelle))

    # Le garde rend la barre de Windows meme si Constellation plante.
    subprocess.Popen([os.path.join(sys.base_prefix, "pythonw.exe"),
                      os.path.join(ICI, "barre_windows.py"), str(os.getpid()), memoire_barre,
                      memoire_bandeaux])
    regler_barre_windows()

    def basculer_la_barre():
        if cacher_la_barre():
            open(choix_barre, "w").close()
            return "la barre de Windows revient"
        os.remove(choix_barre)
        return "la barre de Windows se cache"

    def demander_la_sortie():
        open(demande_de_sortie, "w").close()
        return "a bientot"

    reglages.GESTES.update({"barre_windows": basculer_la_barre, "quitter": demander_la_sortie})

    pont = Pont()
    moteur = QQmlApplicationEngine()
    contexte = moteur.rootContext()
    contexte.setContextProperty("pont", pont)
    # Les notifications de Windows, montrees par la bulle de S (3 secondes).
    import notifications
    serveur_de_bulles, ennui = notifications.publier(app)
    if ennui:
        print("pas de bulles :", ennui)
    elif os.path.exists(choix_bandeaux):
        bandeaux_windows.rendre(memoire_bandeaux)       # choix : garder ceux de Windows
    else:
        # La bulle montre deja chaque notification : les bandeaux de Windows,
        # eux, la montreraient une seconde fois. Rendus a la sortie (le garde
        # lance plus haut le fait aussi si Constellation plante).
        bandeaux_windows.cacher(memoire_bandeaux)
        serveur_de_bulles.bandeaux_memoire = memoire_bandeaux
    contexte.setContextProperty("notifications", serveur_de_bulles)

    class Gardien:
        vrai = None

        def placer(self, devant):
            if self.vrai:
                self.vrai.placer(devant)

    gardien = Gardien()
    fen = fenetres.Fenetres(gardien)
    contexte.setContextProperty("fenetres", fen)

    moteur.load(QUrl.fromLocalFile(os.path.join(qml, "Constellation.qml")))
    if not moteur.rootObjects():
        print("la scene n'a pas charge")
        return 1
    bureau = moteur.rootObjects()[0]
    from PySide6.QtCore import Qt
    bureau.setFlags(Qt.Window | Qt.FramelessWindowHint | Qt.Tool)
    bureau.setGeometry(mesurer_la_zone())
    bureau.show()
    hwnd = int(bureau.winId())
    win32.poser_sur_le_bureau(hwnd)
    gardien.vrai = win32.GardienDuFond(hwnd)
    app.installNativeEventFilter(gardien.vrai)
    # Le ciel retourne derriere des qu'on passe a autre chose.
    bureau.activeChanged.connect(lambda: bureau.isActive() or gardien.placer(False))

    contexte.setContextProperty("bureauPont", bureau)
    moteur.load(QUrl.fromLocalFile(os.path.join(qml, "Chrome.qml")))
    pieces = {w.objectName(): w for w in app.allWindows() if w.objectName()}
    barre, laterale = pieces.get("barreTaches"), pieces.get("laterale")
    if not barre:
        print("barre introuvable")
    reservation = []

    def retirer_la_reservation():
        while reservation:
            reservation.pop().retirer()

    def placer_tout():
        zone = mesurer_la_zone()
        bureau.setGeometry(zone)
        if barre:
            barre.setPosition(zone.x(), zone.y() + zone.height() - barre.height())
            reservation.append(win32.Reservation(
                int(barre.winId()), round(int(barre.property("hauteur")) * echelle)))
        if laterale:
            laterale.setGeometry(zone.x() + zone.width() - laterale.width(), zone.y(),
                                 laterale.width(), zone.height())
        print("zone", zone.getRect(), "; barre de Windows cachee :", cacher_la_barre())

    def fin():
        fen.fin()
        retirer_la_reservation()
        barre_windows.rendre(memoire_barre)
        bandeaux_windows.rendre(memoire_bandeaux)

    app.aboutToQuit.connect(fin)
    placer_tout()
    fen.relever()

    # L'icone pres de l'horloge, visible quand la barre de Windows l'est. Sinon :
    # la tuile « Quitter » des reglages, ou le raccourci du menu Demarrer.
    plateau = QSystemTrayIcon(QIcon(logo_png) if logo_png else QIcon())
    menu = QMenu()
    quitter = QAction("Quitter Constellation", menu)
    quitter.triggered.connect(app.quit)
    menu.addAction(quitter)
    plateau.setContextMenu(menu)
    plateau.setToolTip("Constellation")
    plateau.show()

    barre_cachee = [cacher_la_barre()]

    def veiller():
        if os.path.exists(demande_de_sortie):
            app.quit()
        elif cacher_la_barre() != barre_cachee[0]:
            barre_cachee[0] = cacher_la_barre()
            retirer_la_reservation()
            regler_barre_windows()
            QTimer.singleShot(800, placer_tout)
        elif barre_cachee[0]:
            barre_windows.garder_cachee()

    veille = QTimer()
    veille.timeout.connect(veiller)
    veille.start(1000)

    print("ouverte en %.1f s ; echelle %.2f" % (time.monotonic() - depart, echelle))
    guet = QTimer()

    def lever_le_rideau(depuis):
        # Le temps de voir le logo entier, puis le rideau se leve.
        reste = max(0.0, 2.2 - (time.monotonic() - depuis))
        QTimer.singleShot(int(reste * 1000),
                          lambda: QMetaObject.invokeMethod(eclosion, "partir"))

    def guetter_le_bureau():
        if not win32.bureau_visible() and time.monotonic() - depart < 30:
            return
        guet.stop()
        print("bureau visible apres %.1f s" % (time.monotonic() - depart))
        eclosion.raise_()
        eclosion.setProperty("lancee", True)
        lever_le_rideau(time.monotonic())

    if eclosion is not None:
        eclosion.raise_()
        if eclosion.property("lancee"):
            lever_le_rideau(debut_du_rideau)
        else:
            guet.timeout.connect(guetter_le_bureau)
            guet.start(100)

    def lancer_ce_qui_attendait():
        try:
            with open(os.path.join(etat, "habillage_d_origine.json"), encoding="utf-8") as f:
                origine = json.load(f)
        except (OSError, ValueError):
            return
        if demarrage.lancer_differe(origine):
            print("OneDrive lance apres le bureau")

    QTimer.singleShot(90000, lancer_ce_qui_attendait)

    rangement = QTimer()
    rangement.timeout.connect(lambda: vivaldi.ranger(noyau.dossier_bureau(), etat))
    rangement.start(30000)
    QTimer.singleShot(3000, lambda: print(
        "apres 3 s : barre de Windows visible :", barre_windows.visible(),
        "; zone de travail", win32.zone_de_travail()))

    if "--capture" in sys.argv:
        cible = sys.argv[sys.argv.index("--capture") + 1]

        def photographier():
            image = bureau.grabWindow()
            if barre and barre.isVisible():
                bande = barre.grabWindow()
                p = QPainter(image)
                p.drawImage(0, image.height() - bande.height(), bande)
                p.end()
            image.save(cible)
            print("capture :", cible)
            if laterale:
                laterale.setProperty("deploye", True)
                QTimer.singleShot(2500, photographier_le_panneau)

        def photographier_le_panneau():
            laterale.grabWindow().save(cible.replace(".png", "-panneau.png"))
            laterale.setProperty("deploye", False)

        QTimer.singleShot(5000, photographier)

    code = app.exec()
    fin()
    return code


if __name__ == "__main__":
    sys.exit(main())
