# -*- coding: utf-8 -*-
"""Les notifications de S, sous Windows : la bulle de S montre ce que Windows recoit.

COMMENT. Sous Linux, S possede « org.freedesktop.Notifications » et les
programmes lui parlent. Windows n'a pas de bus a prendre : une application
« toast » parle a Windows, qui range chaque notification dans sa base
(%LOCALAPPDATA%\\Microsoft\\Windows\\Notifications\\wpndatabase.db). Ici on LIT
cette base, en lecture seule, plusieurs fois par seconde, et chaque nouvelle
notification devient un signal Qt que Chrome.qml envoie a la bulle de S
(Bulle.qml) — le meme chemin que sous Linux, le meme dessin.

POURQUOI PAS L'API OFFICIELLE. UserNotificationListener exige une application a
identite de paquet et une permission accordee dans un dialogue ; Constellation
est un programme ordinaire. La base est lisible par son proprietaire, sans
droit particulier : mesure sur cette machine, une notification posee a la
main y apparait en moins de 1,2 s.

CE QUE WINDOWS MONTRE DE SON COTE (mesure du 2026-12-15). Quand Constellation
est la fenetre active, Windows ne montre aucun bandeau (plein ecran : il les
range au centre de notifications) — sans ce fichier, rien ne se voyait. Mais
des qu'un autre programme est devant, Windows affiche AUSSI son propre bandeau
en bas a droite, qui reste 5 secondes ou plus : la notification se montrerait
deux fois. bandeaux_windows.py cache ces bandeaux pendant que Constellation
tourne (la notification reste dans le centre de notifications de Windows) et
les rend a la sortie.

LES NOTIFICATIONS DE LINUX ET DE S. Un programme Linux (WSL) notifie un bus que
personne n'ecoute sous WSL ; s-notifier (windows/linux, dans Ubuntu) le prend et
depose un petit fichier JSON dans la boite aux lettres de la bulle
(messages_s.py). « Liberer la memoire » et l'entretien y deposent aussi. Ce
module la regarde a chaque tour et montre ce qu'elle contient, par le meme
chemin que les toasts de Windows. ANDROID n'a rien de special : WSA pose ses
notifications dans le centre de notifications de Windows, la base lue plus
haut.

LES 3 SECONDES. La duree est une constante (DUREE), la meme pour toutes les
notifications, urgentes comprises : c'est ce que l'utilisateur a demande. Sous
Linux, S garde l'urgence critique a l'ecran jusqu'au clic ; ici non.

CE QUE CA NE FAIT PAS, ET C'EST DIT :
  - les boutons « Repondre », « Accepter » et les champs de saisie des toasts :
    ils s'activent par COM dans l'application, hors de portee d'un programme
    ordinaire. Seuls les boutons de type « protocol » (un lien a ouvrir) sont
    montres — un bouton qui ne fait rien serait un succes silencieux ;
  - le son, les images en ligne, la barre de progression ;
  - la notification qui existait AVANT le demarrage de Constellation, ou que
    Windows a dejà retiree avant que la base ne soit relue ;
  - « Ne pas deranger » : si Windows ecrit la notification, la bulle la montre.
"""

import os
import re
import sqlite3
import time
import xml.etree.ElementTree as ET

from PySide6.QtCore import QObject, QTimer, Signal, Slot

import messages_s

# Combien de temps une notification reste a l'ecran, en millisecondes.
DUREE = 3000

# Une notification arrivee il y a plus longtemps n'est plus montree : un
# ordinateur sorti de veille ne doit pas rejouer une heure de messages.
AGE_MAX = 15.0

INTERVALLE = 400            # ms entre deux regards
RELECTURE = 4.0             # s : regarder la base meme si ses fichiers n'ont pas bouge
ARRIVEE_DEPUIS_1601 = 11644473600

URGENT = ("urgentmessage", "alarm", "incomingcall", "reminder")


def chemin_de_la_base():
    return os.path.join(os.environ.get("LOCALAPPDATA", ""), "Microsoft", "Windows",
                        "Notifications", "wpndatabase.db")


def _ouvrir(chemin):
    # Lecture seule, et on n'attend pas : si Windows ecrit a cet instant, on
    # reessaie au prochain tour plutot que de geler la scene.
    base = sqlite3.connect("file:" + chemin.replace("\\", "/") + "?mode=ro", uri=True, timeout=0.15)
    base.text_factory = lambda octets: octets.decode("utf-8", "replace")
    return base


def nom_lisible(identifiant, nom_donne=""):
    """Le nom qu'on affiche pour l'application qui parle."""
    if nom_donne:
        return nom_donne
    ident = identifiant or ""
    if "\\" in ident or ident.lower().endswith(".exe"):
        base = os.path.basename(ident.replace("\\", "/"))
        return re.sub(r"\.exe$", "", base, flags=re.I) or "Windows"
    paquet = ident.split("!")[0]
    paquet = paquet.split("_")[0]
    return paquet.split(".")[-1] or "Windows"


def lire_les_textes(racine):
    """Titre et corps d'un toast : les <text> de la liaison ToastGeneric."""
    liaison = None
    for b in racine.iter("binding"):
        if (b.get("template") or "").lower() == "toastgeneric":
            liaison = b
            break
    if liaison is None:
        liaison = next(racine.iter("binding"), None)
    if liaison is None:
        return "", ""
    textes = []
    for t in liaison.iter("text"):
        if (t.get("placement") or "").lower() == "attribution":
            continue
        valeur = "".join(t.itertext()).strip()
        if valeur:
            textes.append(valeur)
    if not textes:
        return "", ""
    return textes[0], "\n".join(textes[1:])


def _lien_sans_danger(adresse):
    """Un « protocol » est un lien : jamais un fichier ni un script."""
    adresse = (adresse or "").strip()
    schema = adresse.split(":", 1)[0].lower() if ":" in adresse else ""
    if len(schema) < 2:                      # « C:\... » n'est pas un protocole
        return False
    return schema not in ("file", "javascript", "vbscript", "data")


def analyser(charge, identifiant):
    """(titre, corps, urgence, actions, defaut) d'un toast, ou None.

    actions : liste de (libelle, lien) des seuls boutons « protocol ».
    defaut  : ce que le clic sur le corps de la bulle ouvre (« » si rien).
    """
    try:
        racine = ET.fromstring(charge.strip().lstrip("\ufeff"))
    except ET.ParseError:
        return None
    titre, corps = lire_les_textes(racine)
    if not titre and not corps:
        return None
    urgence = 2 if (racine.get("scenario") or "").lower() in URGENT else 1

    actions = []
    for a in racine.iter("action"):
        if (a.get("activationType") or "").lower() != "protocol":
            continue
        libelle, lien = (a.get("content") or "").strip(), a.get("arguments") or ""
        if libelle and _lien_sans_danger(lien):
            actions.append((libelle, lien))
        if len(actions) == 3:
            break

    defaut = ""
    lancement = racine.get("launch") or ""
    type_de_lancement = (racine.get("activationType") or "").lower()
    if type_de_lancement == "protocol" and _lien_sans_danger(lancement):
        defaut = lancement
    elif "!" in (identifiant or ""):
        # Foreground / background : l'application a son propre chemin
        # d'activation, qu'on n'atteint pas. On l'ouvre, c'est ce qui se
        # rapproche le plus d'un clic sur le bandeau de Windows.
        defaut = "shell:AppsFolder\\" + identifiant
    return titre, corps, urgence, actions, defaut


class Serveur(QObject):
    """Ce que la scene QML ecoute — memes signaux que le serveur de S."""

    # id, application, titre, corps, duree (ms), urgence 0/1/2, identifiant
    # d'etoile (vide ici), actions (paires {cle, nom})
    montrer = Signal(int, str, str, str, int, int, str, list)
    retirer = Signal(int)

    def __init__(self, parent=None):
        super().__init__(parent)
        self._base = chemin_de_la_base()
        # Les notifications deja vues, par (identifiant, heure d'arrivee) : les
        # identifiants de Windows redescendent quand on vide le centre de
        # notifications, une simple « plus grande valeur » en raterait.
        self._vues = set()
        self.dernier_ennui = ""
        self.bandeaux_memoire = None      # si pose : on cache le bandeau de Windows
        self._amorcer()
        self._suivant = 0
        self._remplacables = {}      # (application, etiquette, groupe) -> id
        self._boite_ident = {}       # (application, numero de l'envoyeur) -> id de la bulle
        self._cibles = {}            # id -> {cle: lien}
        self._empreinte = None
        self._derniere_lecture = 0.0
        self._noms = {}
        self._minuteur = QTimer(self)
        self._minuteur.setInterval(INTERVALLE)
        self._minuteur.timeout.connect(self.regarder)
        self._minuteur.start()

    # ---- la base de Windows ------------------------------------------------

    @staticmethod
    def _seuil():
        """L'heure (au format de Windows) avant laquelle une notification est trop vieille."""
        return int((time.time() - AGE_MAX + ARRIVEE_DEPUIS_1601) * 1e7)

    def _amorcer(self):
        """Ce qui est deja arrive ne sera pas rejoue."""
        try:
            base = _ouvrir(self._base)
            try:
                for ident, arrivee in base.execute(
                        "select Id, ArrivalTime from Notification where ArrivalTime >= ?", (self._seuil(),)):
                    self._vues.add((ident, arrivee))
            finally:
                base.close()
        except sqlite3.Error as erreur:
            self.dernier_ennui = str(erreur)

    def _fichiers_ont_change(self):
        empreinte = []
        for fin in ("", "-wal"):
            try:
                etat = os.stat(self._base + fin)
                empreinte.append((etat.st_mtime_ns, etat.st_size))
            except OSError:
                empreinte.append(None)
        empreinte = tuple(empreinte)
        change = empreinte != self._empreinte
        self._empreinte = empreinte
        return change

    def _regarder_la_boite(self):
        """Les messages de Linux et de S : un petit dossier, vide la plupart du temps."""
        for message in messages_s.prendre():
            application, remplace = message["app"], message["remplace"]
            ident = self._boite_ident.get((application, remplace)) if remplace else None
            if not ident:
                self._suivant += 1
                ident = self._suivant
            if message["id"]:
                self._boite_ident[(application, message["id"])] = ident
                while len(self._boite_ident) > 100:
                    self._boite_ident.pop(next(iter(self._boite_ident)))
            self._cibles[ident] = {}
            self.montrer.emit(ident, application, message["titre"], message["corps"],
                              DUREE, message["urgence"], "", [])

    @Slot()
    def regarder(self):
        try:
            self._regarder_la_boite()
        except Exception as erreur:          # la boite ne doit jamais arreter les toasts de Windows
            self.dernier_ennui = str(erreur)
        maintenant = time.monotonic()
        if not self._fichiers_ont_change() and maintenant - self._derniere_lecture < RELECTURE:
            return
        self._derniere_lecture = maintenant
        try:
            base = _ouvrir(self._base)
        except sqlite3.Error as erreur:
            self.dernier_ennui = str(erreur)
            return
        try:
            seuil = self._seuil()
            lignes = base.execute(
                "select n.Id, n.Type, n.Tag, n.\"Group\", n.ArrivalTime, h.PrimaryId, h.RecordId, "
                "cast(n.Payload as text) "
                "from Notification n join NotificationHandler h on h.RecordId = n.HandlerId "
                "where n.ArrivalTime >= ? order by n.ArrivalTime, n.Id", (seuil,)).fetchall()
            for ligne in lignes:
                cle = (ligne[0], ligne[4])
                if cle in self._vues:
                    continue
                self._vues.add(cle)
                if (ligne[1] or "").lower() != "toast":
                    continue
                if self.bandeaux_memoire:
                    try:
                        import bandeaux_windows
                        bandeaux_windows.cacher_un(self.bandeaux_memoire, ligne[5])
                    except Exception as erreur:
                        self.dernier_ennui = str(erreur)
                nom = self._nom_de(base, ligne[6], ligne[5])
                self._poser(ligne, nom)
            self._vues = {v for v in self._vues if v[1] >= seuil}
        except sqlite3.Error as erreur:
            self.dernier_ennui = str(erreur)
        finally:
            base.close()

    def _nom_de(self, base, handler, identifiant):
        if identifiant in self._noms:
            return self._noms[identifiant]
        nom = ""
        try:
            ligne = base.execute("select AssetValue from HandlerAssets where HandlerId = ? "
                                 "and AssetKey = 'DisplayName'", (handler,)).fetchone()
            nom = ligne[0] if ligne else ""
        except sqlite3.Error:
            pass
        if not nom:
            nom = self._nom_du_registre(identifiant)
        nom = nom_lisible(identifiant, nom)
        self._noms[identifiant] = nom
        return nom

    @staticmethod
    def _nom_du_registre(identifiant):
        try:
            import winreg
            for ruche in (winreg.HKEY_CURRENT_USER, winreg.HKEY_LOCAL_MACHINE):
                try:
                    with winreg.OpenKey(ruche, "Software\\Classes\\AppUserModelId\\" + identifiant) as cle:
                        valeur = winreg.QueryValueEx(cle, "DisplayName")[0]
                        if valeur and not str(valeur).startswith("@"):
                            return str(valeur)
                except OSError:
                    continue
        except ImportError:
            pass
        return ""

    # ---- vers la bulle -----------------------------------------------------

    def _poser(self, ligne, application):
        ident_base, _type, etiquette, groupe, arrivee, identifiant, _h, charge = ligne
        age = time.time() - (arrivee / 1e7 - ARRIVEE_DEPUIS_1601)
        if age > AGE_MAX:
            return
        lu = analyser(charge or "", identifiant)
        if lu is None:
            return
        titre, corps, urgence, actions, defaut = lu

        clef = (identifiant, etiquette or "", groupe or "")
        ident = self._remplacables.get(clef) if (etiquette or groupe) else None
        if not ident:
            self._suivant += 1
            ident = self._suivant
            if etiquette or groupe:
                self._remplacables[clef] = ident

        cibles, paires = {}, []
        for i, (libelle, lien) in enumerate(actions):
            cibles["a%d" % i] = lien
            paires.append({"cle": "a%d" % i, "nom": libelle})
        if defaut:
            cibles["default"] = defaut
            paires.append({"cle": "default", "nom": ""})
        self._cibles[ident] = cibles
        while len(self._cibles) > 60:                    # la memoire ne grandit pas sans fin
            self._cibles.pop(next(iter(self._cibles)))

        self.montrer.emit(ident, application, titre, corps, DUREE, urgence, "", paires)

    @Slot(int, str)
    def agir(self, ident, cle):
        """Un bouton, ou le corps de la bulle, a ete choisi."""
        lien = self._cibles.get(int(ident), {}).get(str(cle), "")
        if lien:
            try:
                os.startfile(lien)
            except OSError as erreur:
                self.dernier_ennui = str(erreur)
        self.retirer.emit(int(ident))

    @Slot(int)
    def fermer(self, ident):
        self.retirer.emit(int(ident))

    def montrer_un_essai(self, titre, corps="", application="S"):
        """Pour les essais : la meme voie que Windows, sans passer par sa base."""
        self._suivant += 1
        self.montrer.emit(self._suivant, application, titre, corps, DUREE, 1, "", [])
        return self._suivant


def publier(application=None, parent=None):
    """(serveur, None) si la base de Windows se lit, (None, phrase) sinon."""
    chemin = chemin_de_la_base()
    if not os.path.exists(chemin):
        return None, "la base de notifications de Windows est introuvable (%s)" % chemin
    serveur = Serveur(parent)
    if serveur.dernier_ennui:
        return None, "la base de notifications ne se lit pas (%s)" % serveur.dernier_ennui
    return serveur, None
