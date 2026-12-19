#!/usr/bin/python3
# -*- coding: utf-8 -*-
"""Charger la scene de Constellation pendant la construction, et echouer si elle
ne tient pas debout.

POURQUOI CE CONTROLE EXISTE. Une faute dans un fichier QML ne se voit pas a la
construction : QML n'est pas compile, il est lu au moment ou la scene s'ouvre.
Une virgule de trop, une propriete mal nommee, un type absent — et le defaut
n'apparait qu'a la premiere connexion de l'utilisateur, sur un ecran noir, sur
une machine ou il n'a pas de seconde machine pour se depanner.

Le carnet a un nom pour ce genre de piege, et ce depot se l'interdit. On charge
donc la scene ICI, dans le conteneur, sans ecran et sans GPU, et la construction
s'arrete si le moteur QML sort le moindre avertissement.

LE PONT EST REMPLACE PAR UN LEURRE : le vrai lit les .desktop de la machine, et
le conteneur de construction n'est pas la machine. Le leurre rend des donnees de
la meme forme — c'est la scene qu'on verifie, pas l'inventaire.
"""

import faulthandler
import io
import json
import os
import subprocess
import sys

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("QT_QUICK_BACKEND", "software")

from PySide6.QtCore import (QObject, QTimer, QUrl, Signal, Slot, QMetaObject,
                            Q_ARG, Q_RETURN_ARG, Qt)
from PySide6.QtGui import QGuiApplication, QWindow
from PySide6.QtQml import QQmlApplicationEngine

QML = sys.argv[1] if len(sys.argv) > 1 else "/usr/share/s/constellation/qml"

# LE CHEMIN S'AFFICHE, ET CE N'EST PAS DECORATIF. Le defaut vise /usr/share,
# ce qui est juste PENDANT la construction — « COPY files/ / » a deja eu lieu.
# Lance a la main sur la machine, sans argument, il verifie donc l'IMAGE
# INSTALLEE et non le depot qu'on vient de modifier : le controle rend alors un
# verdict sur un fichier qu'on n'a pas ecrit. Une heure a ete perdue ainsi le
# 2026-08-26, a comparer deux scenes differentes en les croyant identiques.
print("  scene verifiee : " + QML)

# LE THEME VERIFIE — ajoute le 2026-10-20 avec les themes. Sans variable, le
# controle se relance lui-meme une fois par theme (voir main) : chaque theme
# charge ses propres pieces (sa barre, son menu, son panneau de reglages), et
# une faute dans l'une d'elles ne se verrait qu'en ouvrant CE theme-la.
THEMES = ("constellation", "windows", "android", "arcade")
THEME = os.environ.get("S_VERIF_THEME", "")

FAUSSES = [
    {"id": "a", "nom": "Une application", "src": "linux", "ico": "i-globe",
     "ep": 1, "epingle": 1, "img": "", "txt": "essai", "compte": 3, "badge": 2},
    {"id": "b", "nom": "Une autre", "src": "windows", "ico": "i-manette",
     "ep": 0, "epingle": 0, "img": "", "txt": "essai", "compte": 0, "badge": 0},
    {"id": "c", "nom": "Une troisieme", "src": "android", "ico": "i-tel",
     "ep": 1, "epingle": 1, "img": "", "txt": "essai", "compte": 1, "badge": 0},
]

# LES ETOILES JAUNES DOIVENT ETRE DANS LE LEURRE, SINON LE CONTROLE NE LES
# EXERCE PAS. La scene protege ses acces par « donnees.fichiers || [] » : sans
# ces entrees, elle chargerait sans un avertissement et le controle rendrait 0
# en n'ayant jamais instancie une seule etoile jaune. Un banc qui ne peut pas
# echouer ne mesure rien.
#
# Les trois cas qui comptent y sont : un dossier, un fichier ordinaire, et un
# fichier DEJA PLACE a la main — celui-la verifie qu'il n'est pas dessine deux
# fois, une fois par la boucle des placees et une fois par celle des fichiers.
FAUX_FICHIERS = [
    {"id": "fichier:/tmp/s-essai/Dossier", "nom": "Dossier", "src": "fichier",
     "ico": "i-dossier", "ep": 1, "epingle": 0, "img": "",
     "txt": "/tmp/s-essai/Dossier", "compte": 0,
     "chemin": "/tmp/s-essai/Dossier", "dossier": 1, "bureau": 1},
    {"id": "fichier:/tmp/s-essai/note.txt", "nom": "note.txt", "src": "fichier",
     "ico": "i-notes", "ep": 1, "epingle": 0, "img": "",
     "txt": "/tmp/s-essai/note.txt", "compte": 0,
     "chemin": "/tmp/s-essai/note.txt", "dossier": 0, "bureau": 1},
    {"id": "fichier:/tmp/s-essai/place.png", "nom": "place.png", "src": "fichier",
     "ico": "i-image", "ep": 1, "epingle": 0, "img": "",
     "txt": "/tmp/s-essai/place.png", "compte": 0,
     "chemin": "/tmp/s-essai/place.png", "dossier": 0, "bureau": 1},
    # UN FICHIER EPINGLE DEPUIS UN AUTRE DOSSIER. Il est dans la liste pour que
    # la barre le retrouve par son identifiant, et il ne doit PAS monter au
    # ciel — sinon epingler un fichier de Documents le ferait apparaitre sur le
    # bureau, ou il n'a jamais ete.
    {"id": "fichier:/tmp/s-ailleurs/loin.txt", "nom": "loin.txt", "src": "fichier",
     "ico": "i-notes", "ep": 1, "epingle": 1, "img": "",
     "txt": "/tmp/s-ailleurs/loin.txt", "compte": 0,
     "chemin": "/tmp/s-ailleurs/loin.txt", "dossier": 0, "bureau": 0},
]


# LES TROIS FORMES DE REGLAGE SONT TOUTES REPRESENTEES. Une barre qui ne
# recoit que des bascules ne prouve rien sur les glissieres ni sur les choix —
# et ce sont eux qui portent le plus de QML.
FAUX_REGLAGES = [
    {"cle": "volume", "nom": "Volume", "ico": "i-son", "type": "glissiere",
     "valeur": 62, "max": 150, "actif": True, "detail": "62 %"},
    {"cle": "luminosite", "nom": "Luminosite", "ico": "i-ecran",
     "type": "glissiere", "valeur": 60, "max": 100, "actif": True,
     "detail": "60 %"},
    # VERROUILLE DANS LE LEURRE, parce que c'est le cas REEL de cette machine :
    # le Wi-Fi y est la seule voie vers le reseau. Un leurre qui ne montrerait
    # que des reglages libres n'exercerait jamais cette branche.
    {"cle": "wifi", "nom": "Wi-Fi", "ico": "i-reseau", "type": "bascule",
     "actif": True, "verrouille": True, "detail": "Net gigi"},
    # LE SEUL « CHOIX » QUI RESTE DANS LA VRAIE BARRE, et seulement quand un
    # projet de ~/Projets porte un .s-dev.json. « Energie », « Mode S » et
    # « Android : affichage » l'ont quittee le 2026-09-20 ; sans celui-ci, le
    # panneau « choix » de la barre ne serait plus exerce du tout par la scene.
    {"cle": "dev-pont", "nom": "Pont dev", "ico": "i-code", "type": "choix",
     "valeur": "", "actif": True, "detail": "2 projet(s)",
     "choix": [{"cle": "alpha", "nom": "alpha"},
               {"cle": "beta", "nom": "beta"}]},
    {"cle": "capture", "nom": "Capturer", "ico": "i-image", "type": "action",
     "actif": True, "detail": "selection"},
]


class PontLeurre(QObject):
    @Slot(result="QVariant")
    def etoiles(self):
        return {"etoiles": FAUSSES, "usage": {"a": 3, "c": 1},
                "placees": {"a": {"x": 0.3, "y": 0.3}, "c": {"x": 0.6, "y": 0.5},
                            "fichier:/tmp/s-essai/place.png": {"x": 0.8, "y": 0.2}},
                "epingles": ["a", "c", "fichier:/tmp/s-ailleurs/loin.txt"],
                "fichiers": FAUX_FICHIERS}

    @Slot(result="QVariant")
    def dossiers(self):
        return [{"nom": "Dossier personnel", "chemin": "/root",
                 "ico": "i-maison", "detail": ""}]

    # LES LANCEMENTS SONT GARDES : le theme Arcade se verifie en TIRANT sur une
    # etoile, et c'est ici qu'on voit si le tir a bien ouvert le programme.
    lances = []

    @Slot(str, result=str)
    def lancer(self, ident):
        PontLeurre.lances.append(ident)
        return ident

    @Slot(str, bool)
    def epingler(self, ident, oui):
        pass

    @Slot(str)
    def incrementerBadge(self, ident):
        pass

    @Slot(str)
    def effacerBadge(self, ident):
        pass

    @Slot(result="QVariant")
    def pouls(self):
        return {"charge": 0.35, "reseau": 0.10}

    @Slot(str, result=str)
    def lancerEnRoot(self, ident):
        return ident

    @Slot(str, result=bool)
    def desinstallable(self, ident):
        return False

    @Slot(str, result=str)
    def desinstaller(self, ident):
        return ident

    @Slot(str, float, float)
    def placer(self, ident, x, y):
        pass

    @Slot(str)
    def retirerDuBureau(self, ident):
        pass

    @Slot(str, result=str)
    def session(self, action):
        return action

    @Slot(result="QVariant")
    def reglages(self):
        return {"fond": "nebuleuse", "noms": False,
                "theme": THEME or "constellation"}

    @Slot(str, "QVariant")
    def reglerFond(self, cle, valeur):
        pass

    @Slot(str, result=str)
    def ouvrirDossier(self, chemin):
        return chemin

    # LES GESTES DE FICHIERS SONT DANS LE LEURRE MEME S'ILS NE SONT PAS
    # APPELES ICI. Un slot absent du pont ne fait rien echouer au chargement :
    # il echoue AU CLIC, c'est-a-dire chez l'utilisateur et jamais en
    # construction. Le controle de concordance plus bas les compare un a un.
    @Slot(str, result=str)
    def proprietes(self, ident):
        return ident

    @Slot(str, result=str)
    def corbeille(self, ident):
        return ident

    @Slot(str, str, result=str)
    def renommer(self, ident, nom):
        return nom

    @Slot(str, result=str)
    def compresser(self, ident):
        return ident

    @Slot(str, result=str)
    def terminalIci(self, ident):
        return ident

    @Slot(str, bool)
    def marquerPressePapiers(self, ident, couper):
        pass

    @Slot(result=bool)
    def pressePapiersActif(self):
        return False

    @Slot(result=str)
    def coller(self):
        return "colle"

    @Slot(str, result="QVariant")
    def applicationsPour(self, ident):
        return []

    @Slot(str, str, result=str)
    def ouvrirAvec(self, ident, fichier_desktop):
        return ident

    @Slot(str, str, result=str)
    def deposer(self, ident, chemin):
        return "depot simule"

    @Slot(str, bool, result=str)
    def creerSurLeBureau(self, nom, est_dossier):
        return nom

    @Slot(str, result=str)
    def cheminDe(self, ident):
        return ident

    @Slot(result=str)
    def dossierBureau(self):
        return "/tmp/s-essai"

    reglagesPrets = Signal(str)

    @Slot()
    def rafraichirReglages(self):
        # Le leurre repond TOUT DE SUITE et sans fil : le but du controle est
        # d'instancier la barre laterale avec des reglages des trois formes,
        # pas de mesurer la machine.
        self.reglagesPrets.emit(json.dumps(FAUX_REGLAGES))

    # Le vrai pont rend « en cours » pour un reglage lent et emet cette phrase
    # a la fin ; Constellation.qml l'ecoute. Sans ce signal, la Connections
    # avertit — et le controle echoue, comme il doit.
    reglageFait = Signal(str)

    @Slot(str, "QVariant", result=str)
    def reglerRapide(self, cle, valeur):
        return cle

    @Slot(QWindow, int)
    def bornerBarre(self, fenetre, sensible):
        # Meme raison que bornerLaterale : le leurre ne masque rien, il DECLARE.
        pass

    @Slot(QWindow, bool)
    def bornerLaterale(self, fenetre, deploye):
        # Le leurre ne borne rien : le controle n'a pas de compositeur a qui
        # parler. Il doit seulement DECLARER le slot, sinon la barre laterale
        # appellerait dans le vide — au clic, chez l'utilisateur.
        pass

    @Slot(str, result=str)
    def rechercherWeb(self, requete):
        return requete

    @Slot(str, bool, bool, result=str)
    def executerCommande(self, cmd, en_root=False, dans_terminal=True):
        return cmd

    # CE QUE LES THEMES WINDOWS ET ANDROID MONTRENT EN PLUS. Des recents et des
    # images, pour que leurs delegues soient instancies par le controle.
    @Slot(int, result="QVariant")
    def recents(self, nombre):
        return [{"id": "fichier:/tmp/s-essai/note.txt", "nom": "note.txt",
                 "src": "fichier", "ico": "i-notes", "img": "",
                 "chemin": "/tmp/s-essai/note.txt", "dossier": 0,
                 "detail": "il y a 5 min", "ep": 1, "epingle": 0, "compte": 0,
                 "txt": "/tmp/s-essai/note.txt"}][:max(0, nombre)]

    @Slot(int, result="QVariant")
    def images(self, nombre):
        return [{"chemin": "/tmp/s-essai/place.png", "nom": "place.png"}][:max(0, nombre)]

    @Slot(result="QVariant")
    def utilisateur(self):
        return {"nom": "Essai", "avatar": ""}

    @Slot(str, result="QVariant")
    def analyserImage(self, chemin):
        return {"teinte": "#3366cc", "clair": False}

    # Le vrai pont repond par ce signal ; Constellation.qml l'ecoute — sans
    # lui, la Connections avertirait, et le controle echouerait comme il doit.
    imageChoisie = Signal(str)

    @Slot()
    def choisirImage(self):
        pass


def concordance_des_slots():
    """Le leurre declare-t-il tout ce que le vrai pont declare ?

    POURQUOI CE CONTROLE EXISTE. Le leurre remplace le pont pendant la
    verification. Un slot present dans le pont mais ABSENT du leurre ne fait
    rien echouer : la scene charge, le menu s'ouvre, tout parait sain — et
    l'appel meurt AU CLIC, chez l'utilisateur, des mois plus tard. Mesure le
    2026-08-26 : sept gestes de fichiers etaient dans ce cas.

    On lit les decorateurs plutot que d'importer : importer le pont ferait
    tourner son code, et il ouvre un service D-Bus.
    """
    import re
    ici = os.path.dirname(os.path.abspath(__file__))
    candidats = [os.path.join(ici, "..", "files", "usr", "bin", "s-constellation"),
                 "/usr/bin/s-constellation"]
    pont = next((c for c in candidats if os.path.isfile(c)), None)
    if not pont:
        print("  slots         : pont introuvable, controle saute")
        return []
    motif = re.compile(r"@Slot\([^)]*\)\s*\n\s*def (\w+)")
    with io.open(pont, encoding="utf-8") as f:
        vrais = set(motif.findall(f.read()))
    with io.open(os.path.abspath(__file__), encoding="utf-8") as f:
        faux = set(motif.findall(f.read()))
    manquants = sorted(vrais - faux)
    if manquants:
        print("ECHEC : le leurre ne declare pas %d slot(s) du pont : %s"
              % (len(manquants), ", ".join(manquants)), file=sys.stderr)
    else:
        print("  slots         : %d au pont, tous declares par le leurre" % len(vrais))
    return manquants


def concordance_du_pont_fenetres():
    """Chaque « fenetres.machin(...) » du QML existe-t-il sur Fenetres ?

    POURQUOI UN SECOND CONTROLE PLUTOT QU'UN ELARGISSEMENT DU PREMIER. Il y a
    DEUX ponts vers QML : « pont » (s-constellation) et « fenetres »
    (fenetres.py). Le premier a un leurre, donc on compare deux declarations.
    Le second n'en a pas — la verification lui donne None, parce que
    l'instancier ouvrirait un service D-Bus — donc aucun de ses appels n'est
    exerce et une faute de frappe passerait verte jusqu'au clic. On compare
    donc les appels ECRITS DANS LE QML aux slots declares dans fenetres.py.

    C'est exactement le defaut que le premier controle reproche a l'absence de
    leurre : « il echoue AU CLIC, c'est-a-dire chez l'utilisateur et jamais en
    construction ».
    """
    import re
    ici = os.path.dirname(os.path.abspath(__file__))
    candidats = [os.path.join(ici, "..", "files", "usr", "lib", "s", "fenetres.py"),
                 "/usr/lib/s/fenetres.py"]
    source = next((c for c in candidats if os.path.isfile(c)), None)
    if not source:
        print("  pont fenetres : fenetres.py introuvable, controle saute")
        return []
    with io.open(source, encoding="utf-8") as f:
        declares = set(re.findall(r"@Slot\([^)]*\)\s*\n\s*def (\w+)", f.read()))
    appeles = set()
    for nom in sorted(os.listdir(QML)):
        if not nom.endswith(".qml"):
            continue
        with io.open(os.path.join(QML, nom), encoding="utf-8") as f:
            for appel in re.findall(r"\bfenetres\.(\w+)\s*\(", f.read()):
                appeles.add(appel)
    inconnus = sorted(appeles - declares)
    if inconnus:
        print("ECHEC : le QML appelle %d methode(s) que Fenetres ne declare "
              "pas : %s" % (len(inconnus), ", ".join(inconnus)), file=sys.stderr)
    else:
        print("  pont fenetres : %d appel(s) QML, tous declares sur Fenetres"
              % len(appeles))
    return inconnus


def rendre_la_main(limite=120):
    """Une erreur imprevue, ou un controle trop long, finit en ECHEC.

    Ces controles se deroulent dans des minuteurs, et Qt ne s'arrete pas quand
    l'un d'eux leve une erreur : il l'affiche et continue d'attendre. Le pas
    suivant n'est jamais programme, app.exec() ne rend jamais la main, et la
    construction reste bloquee des heures sans dire pourquoi (constate le
    2026-12-19 en provoquant l'erreur). Un controle dure quelques secondes ; la
    limite est large pour une machine chargee.

    os._exit, PAS app.exit : le code de sortie ne doit dependre de rien
    d'autre, et surtout pas d'un « code » encore a zero.
    """
    def erreur(genre, valeur, trace):
        sys.__excepthook__(genre, valeur, trace)
        print("ECHEC : erreur imprevue dans le controle (voir ci-dessus).",
              file=sys.stderr)
        sys.stdout.flush()
        sys.stderr.flush()
        os._exit(1)

    sys.excepthook = erreur
    # Compte hors de Python : sort avec le code 1 meme si la scene tourne en
    # rond, et affiche ou le controle en etait.
    faulthandler.dump_traceback_later(limite, exit=True)


def main():
    # SANS THEME DONNE, UN PASSAGE PAR THEME, chacun dans son propre
    # processus : un moteur QML neuf, comme a l'ouverture d'une session.
    if not THEME:
        codes = []
        for theme in THEMES:
            print("  --- theme %s" % theme)
            sys.stdout.flush()
            env = dict(os.environ, S_VERIF_THEME=theme)
            codes.append(subprocess.run([sys.executable, os.path.abspath(__file__), QML],
                                        env=env).returncode)
        return 0 if all(c == 0 for c in codes) else 1
    return verifier_un_theme()


def verifier_un_theme():
    rendre_la_main()
    app = QGuiApplication(sys.argv[:1])
    # L'IMAGE QUE LE LEURRE PROPOSE COMME FOND DOIT EXISTER : la boite de
    # personnalisation en fait une miniature, et une image introuvable est un
    # avertissement — donc un echec, a juste titre, pour une vraie image.
    from PySide6.QtGui import QImage, QColor
    os.makedirs("/tmp/s-essai", exist_ok=True)
    temoin = QImage(16, 9, QImage.Format_RGB32)
    temoin.fill(QColor("#3366cc"))
    temoin.save("/tmp/s-essai/place.png")
    moteur = QQmlApplicationEngine()
    plaintes = []
    moteur.warnings.connect(
        lambda ws: plaintes.extend(w.toString() for w in ws))
    manquants = concordance_des_slots() + concordance_du_pont_fenetres()
    pont = PontLeurre()
    moteur.rootContext().setContextProperty("pont", pont)
    # LE SERVICE DE NOTIFICATIONS EST NUL ICI, ET C'EST UN CAS REEL : la
    # coquille pose la meme valeur quand le nom du bus est deja pris. La scene
    # doit charger sans bulles comme elle charge avec.
    moteur.rootContext().setContextProperty("notifications", None)
    moteur.rootContext().setContextProperty("fenetres", None)
    moteur.load(QUrl.fromLocalFile(os.path.join(QML, "Constellation.qml")))

    if not moteur.rootObjects():
        print("ECHEC : la scene de Constellation n'a pas charge.", file=sys.stderr)
        for p in dict.fromkeys(plaintes):
            print("   " + p, file=sys.stderr)
        return 1

    racine = moteur.rootObjects()[0]
    racine.setProperty("visibility", 2)
    racine.setWidth(1600)
    racine.setHeight(900)

    # On ouvre le menu Demarrer : la moitie de la scene ne s'instancie qu'a ce
    # moment-la, et une faute qui n'y serait que la passerait sinon inapercue.
    # LE MENU DU CLIC DROIT DE LA BARRE N'EST PLUS ICI : il se verifie dans
    # verifier-chrome.py, qui charge la scene du chrome (Chrome.qml).

    def ouvrir():
        # LA BARRE LATERALE N'EST PLUS DANS CETTE SCENE (elle vit dans
        # s-chrome depuis le 2026-11-14) : son panneau de reglages et le menu
        # du clic droit de la barre se verifient desormais dans
        # verifier-chrome.py, qui charge Chrome.qml. Ici ne s'ouvrent que les
        # pieces du bureau : le menu Demarrer et la boite de personnalisation.
        pont.rafraichirReglages()
        for enfant in racine.findChildren(QObject):
            try:
                if enfant.objectName() in ("menuDemarrer", "personnaliser"):
                    enfant.setProperty("visible", True)
            except (RuntimeError, AttributeError):
                pass
        QTimer.singleShot(700, fini)

    code = {"valeur": 0}

    # ── ARCADE : LE JEU SE JOUE, IL NE SE CONTENTE PAS DE CHARGER ────────────
    # Un vaisseau qui s'affiche sans que ses tirs ouvrent quoi que ce soit
    # chargerait sans un avertissement. On tire donc pour de vrai : sur
    # l'etoile « a », qui doit partir au pont comme un double-clic, puis sur
    # la planete S, qui doit ouvrir le menu Demarrer. AVANT d'ouvrir les menus
    # du controle : un menu ouvert met le jeu en pause, et c'est voulu.
    def trouver(nom):
        return next((o for o in racine.findChildren(QObject)
                     if o.objectName() == nom), None)

    def tir(jeu, x, y):
        QMetaObject.invokeMethod(jeu, "tirerVers", Qt.DirectConnection,
                                 Q_ARG("QVariant", float(x)), Q_ARG("QVariant", float(y)))

    # ON ATTEND LE RESULTAT, PAS UN DELAI. Une balle met de 0,5 a 0,9 s a
    # traverser l'ecran ; sous le rendu logiciel d'une construction chargee,
    # les images sont plus lentes et le temps du jeu avec (une image ne compte
    # jamais plus de 50 ms). On regarde toutes les 100 ms, 5 s au plus.
    #
    # ET LA FENETRE DU CONTROLE CHANGE DE TAILLE QUAND ELLE VEUT. Mesure du
    # 2026-11-30 : elle passe parfois de 1600x900 a 1920x1080 APRES le
    # chargement (Constellation.qml repasse en plein ecran quand l'ecran est
    # attribue). La planete suit le bas du ciel ; une balle tiree avant le
    # changement passait donc a cote, une fois sur deux. On ne tire qu'une
    # fois la taille stable, et on retire si elle change pendant le vol.
    def taille():
        return (racine.width(), racine.height())

    def stable(ensuite, vue=None, fois=0, reste=40):
        t = taille()
        fois = fois + 1 if t == vue else 0
        if fois >= 3 or reste <= 0:
            ensuite()
        else:
            QTimer.singleShot(100, lambda: stable(ensuite, t, fois, reste - 1))

    def viser(viseur, condition, ensuite, reste=50, visee=None):
        if condition():
            ensuite()
            return
        if reste <= 0:
            ensuite()
            return
        if visee != taille():
            viseur()
            visee = taille()
        QTimer.singleShot(100, lambda: viser(viseur, condition, ensuite, reste - 1, visee))

    def arcade_etoile():
        jeu = trouver("arcade")
        if jeu is None:
            plaintes.append("Arcade : le vaisseau (objectName « arcade ») est introuvable")
            QTimer.singleShot(0, ouvrir)
            return
        PontLeurre.lances.clear()
        # On vise la VRAIE etoile « a », demandee au jeu : en Windows et en
        # Android elle est aimantee a une case de grille, pas a (0.3, 0.3).
        def viser_a():
            centre = QMetaObject.invokeMethod(jeu, "centreDe", Qt.DirectConnection,
                                              Q_RETURN_ARG("QVariant"),
                                              Q_ARG("QVariant", "a"))
            # Un tableau JS revient en QJSValue : on le convertit d'abord.
            if hasattr(centre, "toVariant"):
                centre = centre.toVariant()
            try:
                x, y = float(centre[0]), float(centre[1])
            except (TypeError, IndexError, ValueError):
                plaintes.append("Arcade : l'etoile « a » est introuvable au ciel")
                return
            tir(jeu, x, y)
        stable(lambda: viser(
            viser_a,
            lambda: "a" in PontLeurre.lances,
            lambda: arcade_planete(jeu)))

    def menu_ouvert():
        menu = trouver("menuDemarrer")
        return menu is not None and menu.property("visible") is True

    def arcade_planete(jeu):
        if "a" not in PontLeurre.lances:
            plaintes.append("Arcade : le tir sur l'etoile « a » n'a rien ouvert "
                            "(lancements : %s)" % PontLeurre.lances)
        else:
            print("  arcade        : un tir sur une etoile l'ouvre (%s)"
                  % ", ".join(PontLeurre.lances))
        viser(lambda: tir(jeu, 70, float(jeu.property("basCiel")) - 70),
              menu_ouvert, arcade_menu)

    def arcade_menu():
        if not menu_ouvert():
            plaintes.append("Arcade : le tir sur la planete S n'a pas ouvert le menu")
        else:
            print("  arcade        : un tir sur la planete S ouvre le menu")
            trouver("menuDemarrer").setProperty("visible", False)
        QTimer.singleShot(200, ouvrir)

    def fini():
        # COMPTER LES ASTRES, PARCE QUE « AUCUN AVERTISSEMENT » N'EST PAS
        # « QUELQUE CHOSE S'EST DESSINE ». La scene chargeait deja sans une
        # plainte quand le pont ne rendait aucun fichier — le controle rendait
        # 0 en n'ayant instancie aucune etoile jaune. Ici on compte.
        #
        # DEUX applications placees + TROIS fichiers du bureau = CINQ.
        #   Six  -> le fichier deja place est dessine deux fois, une fois par la
        #           boucle des placees et une fois par celle des fichiers ;
        #   Six  -> ou bien le fichier epingle depuis un AUTRE dossier est monte
        #           au ciel, alors qu'il n'y a jamais ete.
        # UN CONTROLE QUI NE TROUVE PAS SA CIBLE REND VERT SANS RIEN MESURER,
        # et c'est la faute que ce fichier reproche deja au compteur d'astres.
        attendu = 5
        # ON DEMANDE AU REPEATER, PAS A L'ARBRE D'OBJETS. Compter les enfants
        # par leur objectName rendait ZERO alors que le modele en portait cinq :
        # findChildren ne descend pas dans les delegues instancies par un
        # Repeater. Le compteur mentait, pas le ciel — et sans cette
        # verification le controle aurait fait echouer une scene correcte.
        vus = -1
        for enfant in racine.findChildren(QObject):
            try:
                if enfant.objectName() == "repeaterCiel":
                    vus = int(enfant.property("count"))
                    break
            except (RuntimeError, AttributeError, TypeError, ValueError):
                pass
        if vus < 0:
            plaintes.append("le Repeater du ciel est introuvable")
            vus = 0
        if vus != attendu:
            print("ECHEC : %d etoiles au ciel, %d attendues." % (vus, attendu),
                  file=sys.stderr)
            plaintes.append("compte d'etoiles : %d au lieu de %d" % (vus, attendu))

        # LE PANNEAU DE REGLAGES VIT DESORMAIS DANS LE CHROME (s-chrome) :
        # ses etoiles se verifient dans verifier-chrome.py.

        # LES PIECES PROPRES AU THEME, COMPTEES COMME LE RESTE. Chaque menu
        # du bureau doit avoir instancie sa grille : un menu qui charge sans
        # rien montrer charge sans un mot. Les groupes de la barre
        # (« groupesBarre ») se verifient cote chrome.
        theme_ici = THEME or "constellation"
        attendus_theme = {"constellation": [("grilleAppsConstellation", 3)],
                          "windows": [("epinglesDemarrer", 3)],
                          "android": [("grilleTiroir", 3)],
                          # Arcade porte le menu de Constellation : le meme.
                          "arcade": [("grilleAppsConstellation", 3)]}
        for nom_obj, attendu_obj in attendus_theme[theme_ici]:
            vu_obj = -1
            for enfant in racine.findChildren(QObject):
                try:
                    if enfant.objectName() == nom_obj:
                        vu_obj = int(enfant.property("count"))
                        break
                except (RuntimeError, AttributeError, TypeError, ValueError):
                    pass
            if vu_obj != attendu_obj:
                print("ECHEC : %s porte %d element(s), %d attendus (theme %s)."
                      % (nom_obj, vu_obj, attendu_obj, theme_ici), file=sys.stderr)
                plaintes.append("%s : %d au lieu de %d" % (nom_obj, vu_obj, attendu_obj))
            else:
                print("  %-13s : %d elements" % (nom_obj[:13], vu_obj))

        # LA ZONE DE RÉCEPTION DES DÉPÔTS — le glisser-déposer inter-mondes
        # commence ici. Un DropArea absent, ou qui n'accepte plus les fichiers,
        # chargerait sans un mot : le contrôle nomme la cible au lieu de la
        # supposer (même raison que « repeaterCiel » ci-dessus).
        depot_ok = False
        for enfant in racine.findChildren(QObject):
            try:
                if enfant.objectName() == "depot":
                    depot_ok = "text/uri-list" in (enfant.property("keys") or [])
                    break
            except (RuntimeError, AttributeError, TypeError, ValueError):
                pass
        if not depot_ok:
            print("ECHEC : la zone de depot « depot » est introuvable ou "
                  "n'accepte plus text/uri-list.", file=sys.stderr)
            plaintes.append("zone de depot absente ou mauvaise clef")
        else:
            print("  depot         : zone de reception text/uri-list")

        # ET PAS DE VAISSEAU EN CONSTELLATION — c'est la regle de l'utilisateur
        # (« sur tous les themes sauf Constellation »), donc elle se verifie.
        if (THEME or "constellation") == "constellation" and trouver("arcade") is not None:
            plaintes.append("un vaisseau vole en Constellation, ou il ne doit pas")
        elif (THEME or "constellation") == "constellation":
            print("  vaisseau      : absent, comme voulu en Constellation")

        for m in manquants:
            plaintes.append("slot absent du leurre : " + m)

        # LE CHANGEMENT DE THEME EN DIRECT. C'est le geste de l'utilisateur :
        # un clic, et la barre, le menu, le panneau et le bureau se remplacent
        # dans la session ouverte. Chaque Loader detruit l'ancienne piece et
        # charge la nouvelle — une faute qui ne se verrait qu'au changement,
        # pas au demarrage, se voit ici.
        theme_ici = THEME or "constellation"
        for autre in [t for t in THEMES if t != theme_ici] + [theme_ici]:
            QMetaObject.invokeMethod(racine, "appliquerTheme", Qt.DirectConnection,
                                     Q_ARG("QVariant", autre))
            app.processEvents()
        print("  changement    : %s, en direct, sans redemarrer"
              % " -> ".join([theme_ici] + [t for t in THEMES if t != theme_ici] + [theme_ici]))

        uniques = list(dict.fromkeys(plaintes))
        if uniques:
            print("ECHEC : le moteur QML se plaint (%d)." % len(uniques),
                  file=sys.stderr)
            for p in uniques:
                print("   " + p, file=sys.stderr)
            code["valeur"] = 1
        else:
            print("  scene QML     : chargee (theme %s), menu ouvert, aucun "
                  "avertissement" % (THEME or "constellation"))
            print("  ciel          : %d etoiles instanciees, dont 3 jaunes" % vus)
        app.quit()

    # LE VAISSEAU VOLE EN ARCADE, WINDOWS ET ANDROID (Theme.avecVaisseau) : il
    # se joue dans les trois. Constellation n'en a pas.
    QTimer.singleShot(900, arcade_etoile if THEME in ("arcade", "windows", "android")
                      else ouvrir)
    app.exec()
    return code["valeur"]


if __name__ == "__main__":
    sys.exit(main())
