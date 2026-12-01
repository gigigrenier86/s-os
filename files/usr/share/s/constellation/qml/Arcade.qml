import QtQuick

// ═══════════════════════════════════════════════════════════════════════════
// ARCADE — le quatrieme theme de S, demande le 2026-11-30 : « pourquoi un OS
// ne serait pas un jeu, ou tout ce que tu fais c'est sauter sur les programmes,
// lancer une pomme sur un point qui ouvre le menu, tirer avec un vaisseau sur
// ce que tu veux ». Le ciel est celui de Constellation, au pixel pres (Theme :
// estConstellation reste vrai) ; ce fichier pose PAR-DESSUS un vaisseau.
//
//   fleches gauche/droite  pivoter          fleche haut   avancer
//   fleche bas             freiner          Espace        tirer (tenir = rafale)
//   Entree                 ouvrir l'etoile ou la planete sous le vaisseau
//   clic sur le vide       le vaisseau se tourne et tire la
//
// UN TIR QUI TOUCHE UNE ETOILE L'OUVRE ; un tir sur la planete S ouvre le menu.
// C'est EXACTEMENT le meme chemin qu'un double-clic (Astre.ouvrir), donc le
// meme compte d'usage, la meme phrase, le meme relire().
//
// IL VOLE AUSSI SUR WINDOWS ET ANDROID (Theme.avecVaisseau, 2026-11-30). La
// une « etoile » est une case de la grille ; sa moitie de largeur sert de
// rayon. Ces deux themes ont des fonds CLAIRS : le viseur, les balles et les
// noms prennent la couleur du texte du bureau (Theme.texteBureau), qui suit
// la clarte du fond, au lieu d'un blanc qu'on n'y verrait pas.
//
// LE JEU S'AJOUTE, IL NE REMPLACE RIEN. Le double-clic, le menu, le clavier et
// la recherche marchent comme en Constellation : un vaisseau qui serait le
// SEUL chemin vers un programme ferait d'un systeme un parcours d'obstacles.
//
// CE QU'IL COUTE. Le ciel ne se redessine pas au repos (premiere regle de la
// page d'origine), et le vaisseau non plus : la boucle (FrameAnimation) ne
// tourne QUE tant que quelque chose bouge — une touche tenue, une vitesse, une
// balle en vol — et seulement si le bureau est regarde (« actif » est
// bureau.vivant : une fenetre devant, et tout s'arrete). Le vaisseau et la
// planete sont peints UNE fois (Canvas) puis seulement deplaces et tournes,
// ce que le GPU compose sans repeindre.
// ═══════════════════════════════════════════════════════════════════════════

Item {
    id: jeu

    // ── CE QUE LE BUREAU LUI DONNE ─────────────────────────────────────────
    // L'Item qui porte les etoiles (le « ciel » de Constellation.qml). On le
    // relit a chaque tir : le Repeater du ciel recree ses etoiles a chaque
    // relecture, une liste gardee contiendrait des etoiles detruites.
    property Item porteur: null
    // Faux des qu'une fenetre cache le bureau ou qu'un menu est ouvert.
    property bool actif: true
    // Le bas du ciel : la barre des taches commence la, on n'y vole pas.
    property real basCiel: height

    signal menuDemande()

    // ── LE VAISSEAU ────────────────────────────────────────────────────────
    property real px: 0
    property real py: 0
    property real vx: 0
    property real vy: 0
    // En degres, 0 = le nez vers le haut, comme « rotation » en QML.
    property real angle: 0
    property bool pose: false

    property bool gauche: false
    property bool droite: false
    property bool pousse: false
    property bool frein: false
    property bool feu: false
    property real recharge: 0
    property real flamme: 0
    property int ballesVivantes: 0
    // L'aide s'efface au premier geste de jeu, et ne revient pas de la session.
    property bool apprivoise: false

    // L'etoile — ou la planete — sous le vaisseau : Entree l'ouvre.
    property Item cible: null

    // Les dernieres ouvertures par le tir, par identifiant : une rafale qui
    // traverse une etoile ne doit pas ouvrir le programme cinq fois.
    property var derniers: ({})
    readonly property int delaiReouverture: 1800

    readonly property bool enMouvement: gauche || droite || pousse || frein || feu
                                        || vx !== 0 || vy !== 0 || ballesVivantes > 0

    readonly property real vitesseRotation: 260   // degres par seconde
    readonly property real poussee: 560           // pixels par seconde carree
    readonly property real vitesseMax: 620
    readonly property real vitesseBalle: 900
    // UNE BALLE VOLE JUSQU'AU BORD DE L'ECRAN. La premiere version la faisait
    // mourir a 0,95 s, soit 850 pixels : depuis sa pose de depart sur un ecran
    // 1920x1080, la planete S est a 890 pixels, et un clic sur une etoile
    // lointaine tirait une balle qui s'eteignait avant d'arriver. Trouve par
    // le controle de construction le 2026-11-30, qui reussissait ou non selon
    // le rythme des images. 2,6 s couvrent la diagonale (2 180 px) ; le bord,
    // lui, l'eteint de toute facon.
    readonly property real vieBalle: 2.6
    readonly property real cadence: 0.2           // secondes entre deux tirs tenus

    // ── LA POSE DE DEPART : en bas, au milieu, le nez vers le ciel ─────────
    function poser() {
        if (width <= 0 || basCiel <= 0) return;
        px = width / 2;
        py = Math.max(40, basCiel - 120);
        vx = 0; vy = 0; angle = 0;
        pose = true;
        // Les etoiles se replacent APRES nous quand la fenetre change de
        // taille (leur position suit la largeur du ciel) : le viseur se
        // calcule une fois tout pose, pas sur des positions perimees.
        Qt.callLater(reviser);
    }
    function reviser() { majCible(listerAstres()); }

    // LA FENETRE NAIT PETITE, PUIS PASSE EN PLEIN ECRAN. Vu le 2026-11-30 sur
    // la fenetre d'essai : le vaisseau se posait au centre de la PREMIERE
    // taille, et restait a gauche une fois la fenetre agrandie. Tant qu'on n'a
    // pas joue, il se repose a chaque changement de taille ; ensuite, on le
    // ramene seulement dans l'ecran (un ecran debranche l'aurait laisse dehors).
    function retailler() {
        if (!apprivoise || !pose) { poser(); return; }
        px = enrouler(px, width);
        py = enrouler(py, basCiel);
        Qt.callLater(reviser);
    }
    onWidthChanged: retailler()
    onBasCielChanged: retailler()
    Component.onCompleted: poser()

    // ── LE CLAVIER — appele par le ciel, qui a le focus ────────────────────
    // Rend vrai si la touche appartient au jeu (le ciel ne la passe alors pas
    // a la recherche) ; Entree n'est au jeu que s'il y a une cible.
    function touche(evenement, enfonce) {
        var k = evenement.key;
        var duJeu = k === Qt.Key_Left || k === Qt.Key_Right || k === Qt.Key_Up
                    || k === Qt.Key_Down || k === Qt.Key_Space;
        if ((k === Qt.Key_Return || k === Qt.Key_Enter) && enfonce && !evenement.isAutoRepeat)
            return atterrir();
        if (!duJeu) return false;
        if (evenement.isAutoRepeat) return true;
        if (k === Qt.Key_Left) gauche = enfonce;
        else if (k === Qt.Key_Right) droite = enfonce;
        else if (k === Qt.Key_Up) pousse = enfonce;
        else if (k === Qt.Key_Down) frein = enfonce;
        else if (k === Qt.Key_Space) {
            feu = enfonce;
            if (enfonce) tirer(false);
        }
        if (enfonce) apprivoise = true;
        return true;
    }

    // Le focus parti (menu ouvert, autre fenetre), plus aucun relachement
    // n'arrivera : sans ceci le vaisseau tournerait sans fin.
    function relacher() {
        gauche = false; droite = false; pousse = false; frein = false; feu = false;
    }
    // LES BALLES EN VOL S'ETEIGNENT AUSSI. Un tir qui ouvre un programme
    // cache le bureau, et la boucle s'arrete : les balles restees en l'air
    // repartiraient au retour sur le bureau et ouvriraient ce qu'elles
    // trouvent, longtemps apres le geste.
    function eteindreBalles() {
        for (var i = 0; i < balles.count; i++) {
            var b = balles.itemAt(i);
            if (b) b.vivant = false;
        }
        ballesVivantes = 0;
    }
    onActifChanged: if (!actif) { relacher(); eteindreBalles(); }

    // Un clic sur la planete ouvre le menu par SON gestionnaire ; le ciel,
    // dessous, recoit le meme clic et ne doit pas y tirer en plus.
    function surPlanete(x, y) {
        var dx = x - planete.centreX, dy = y - planete.centreY;
        return dx * dx + dy * dy < (planete.rayon + 8) * (planete.rayon + 8);
    }

    // ── LA SOURIS : un clic sur le vide, et le vaisseau tire la ────────────
    function tirerVers(x, y) {
        if (!pose) poser();
        angle = (Math.atan2(x - px, -(y - py)) * 180 / Math.PI + 360) % 360;
        apprivoise = true;
        tirer(true);
    }

    function enrouler(v, max) {
        if (max <= 0) return v;
        v = v % max;
        return v < 0 ? v + max : v;
    }

    function tirer(force) {
        if (!force && recharge > 0) return;
        var b = null;
        for (var i = 0; i < balles.count; i++) {
            var c = balles.itemAt(i);
            if (c && !c.vivant) { b = c; break; }
        }
        if (!b) return;
        var rad = angle * Math.PI / 180;
        var ax = Math.sin(rad), ay = -Math.cos(rad);
        b.x = px + ax * 22;
        b.y = py + ay * 22;
        b.bvx = ax * vitesseBalle + vx;
        b.bvy = ay * vitesseBalle + vy;
        b.vie = vieBalle;
        b.rotation = angle;
        b.vivant = true;
        recharge = cadence;
        ballesVivantes += 1;
    }

    // Les etoiles du ciel, avec leur centre et leur rayon a l'ecran.
    function listerAstres() {
        var liste = [];
        if (!porteur) return liste;
        var enfants = porteur.children;
        for (var i = 0; i < enfants.length; i++) {
            var c = enfants[i];
            if (c.app === undefined || !c.visible) continue;
            liste.push({ item: c, x: c.x + c.width / 2, y: c.y + c.height / 2,
                         r: c.width / 2 * c.scale });
        }
        return liste;
    }

    // Le centre a l'ecran de l'etoile « ident », ou une liste vide. Le
    // controle de construction vise ainsi la VRAIE case d'une grille (Windows,
    // Android) au lieu de refaire le calcul d'aimantage du bureau.
    function centreDe(ident) {
        var l = listerAstres();
        for (var i = 0; i < l.length; i++)
            if (l[i].item.app && l[i].item.app.id === ident) return [l[i].x, l[i].y];
        return [];
    }

    // Ouvre une etoile — le meme geste qu'un double-clic. La position et le
    // nom se relevent AVANT : ouvrir relit le ciel, et le Repeater detruit
    // alors cette etoile pour en recreer une autre.
    function ouvrirAstre(a, x, y) {
        var app = a.app || {};
        var id = app.id || "";
        var maintenant = Date.now();
        if (derniers[id] && maintenant - derniers[id] < delaiReouverture) {
            eclater(x, y, a.teinte, "", true);
            return;
        }
        derniers[id] = maintenant;
        eclater(x, y, a.teinte, app.nom || "", false);
        a.lance();
        a.ouvrir();
    }

    function ouvrirMenu() {
        eclater(planete.centreX, planete.centreY, planete.couleur, "Menu", false);
        jeu.menuDemande();
    }

    // Entree : ouvrir ce que le vaisseau survole.
    function atterrir() {
        if (!cible) return false;
        apprivoise = true;
        if (cible === planete) {
            ouvrirMenu();
        } else {
            ouvrirAstre(cible, cible.x + cible.width / 2, cible.y + cible.height / 2);
        }
        return true;
    }

    function majCible(liste) {
        var meilleur = null, dmin = Infinity;
        var dxp = px - planete.centreX, dyp = py - planete.centreY;
        var dp = Math.sqrt(dxp * dxp + dyp * dyp);
        if (dp < planete.rayon + 46) { meilleur = planete; dmin = dp - planete.rayon; }
        for (var i = 0; i < liste.length; i++) {
            var a = liste[i];
            var dx = px - a.x, dy = py - a.y;
            var d = Math.sqrt(dx * dx + dy * dy) - a.r;
            if (d < 46 && d < dmin) { dmin = d; meilleur = a.item; }
        }
        if (cible !== meilleur) cible = meilleur;
    }

    // ── LA BOUCLE ──────────────────────────────────────────────────────────
    function avancer(dt) {
        var tour = (droite ? 1 : 0) - (gauche ? 1 : 0);
        if (tour !== 0) angle = enrouler(angle + tour * vitesseRotation * dt, 360);
        var rad = angle * Math.PI / 180;
        var ax = Math.sin(rad), ay = -Math.cos(rad);
        if (pousse) {
            vx += ax * poussee * dt;
            vy += ay * poussee * dt;
            flamme = 10 + Math.random() * 10;
        } else if (flamme !== 0) {
            flamme = 0;
        }
        // Un vaisseau de bureau, pas de vide spatial : il ralentit seul, et
        // franchement quand on freine. Arrete net sous six pixels par seconde,
        // sinon la boucle tournerait des minutes pour un demi-pixel.
        var f = Math.exp(-(frein ? 3.2 : 0.9) * dt);
        vx *= f; vy *= f;
        var v = Math.sqrt(vx * vx + vy * vy);
        if (v > vitesseMax) { vx *= vitesseMax / v; vy *= vitesseMax / v; }
        if (!pousse && v < 6) { vx = 0; vy = 0; }
        var bouge = vx !== 0 || vy !== 0;
        if (bouge) {
            px = enrouler(px + vx * dt, width);
            py = enrouler(py + vy * dt, basCiel);
        }

        recharge = Math.max(0, recharge - dt);
        if (feu && recharge === 0) tirer(false);

        var liste = null;
        var vivantes = 0;
        for (var i = 0; i < balles.count; i++) {
            var b = balles.itemAt(i);
            if (!b || !b.vivant) continue;
            b.x += b.bvx * dt;
            b.y += b.bvy * dt;
            b.vie -= dt;
            if (b.vie <= 0 || b.x < -20 || b.x > width + 20 || b.y < -20 || b.y > basCiel) {
                b.vivant = false;
                continue;
            }
            var dxp = b.x - planete.centreX, dyp = b.y - planete.centreY;
            if (dxp * dxp + dyp * dyp < planete.rayon * planete.rayon) {
                b.vivant = false;
                ouvrirMenu();
                continue;
            }
            if (!liste) liste = listerAstres();
            for (var j = 0; j < liste.length; j++) {
                var a = liste[j];
                var dx = b.x - a.x, dy = b.y - a.y;
                if (dx * dx + dy * dy < (a.r + 4) * (a.r + 4)) {
                    b.vivant = false;
                    ouvrirAstre(a.item, a.x, a.y);
                    // Le ciel vient peut-etre d'etre reconstruit : la liste
                    // tiendrait des etoiles detruites.
                    liste = null;
                    break;
                }
            }
            if (b.vivant) vivantes += 1;
        }
        ballesVivantes = vivantes;

        if (bouge || tour !== 0) majCible(liste || listerAstres());
    }

    FrameAnimation {
        id: boucle
        running: jeu.actif && jeu.pose && jeu.enMouvement
        // Une image manquee (le bureau qui revient au premier plan) ne doit pas
        // faire traverser l'ecran au vaisseau d'un seul bond.
        onTriggered: jeu.avancer(Math.min(frameTime, 0.05))
    }

    // ── LA PLANETE S — le menu Demarrer, en cible ──────────────────────────
    // En bas a gauche, juste au-dessus du bouton Demarrer de la barre : c'est
    // la meme porte, en version a atteindre.
    Item {
        id: planete
        readonly property real rayon: 24
        readonly property real centreX: 70
        readonly property real centreY: Math.max(rayon, jeu.basCiel - 70)
        readonly property color couleur: "#b9a6ff"
        x: centreX - width / 2
        y: centreY - height / 2
        width: 90
        height: 90
        scale: survolPlanete.hovered ? 1.08 : 1.0
        Behavior on scale { NumberAnimation { duration: Theme.dureeRapide; easing.type: Easing.OutCubic } }

        Rectangle {
            anchors.centerIn: parent
            width: 78; height: 78; radius: 39
            color: planete.couleur
            opacity: 0.10
        }
        Rectangle {
            id: corps
            anchors.centerIn: parent
            width: planete.rayon * 2; height: width; radius: width / 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#6a5ccf" }
                GradientStop { position: 1.0; color: "#1a1540" }
            }
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.35)
            antialiasing: true
        }
        Canvas {
            anchors.centerIn: parent
            width: 26; height: 26
            onPaint: {
                var g = getContext("2d");
                g.reset();
                var e = width / 24;
                g.scale(e, e);
                g.strokeStyle = "#ffffff";
                g.lineWidth = 3.1;
                g.lineCap = "round";
                g.lineJoin = "round";
                g.beginPath();
                g.moveTo(17.4, 6.9);
                g.bezierCurveTo(16.1, 5.0, 14.2, 4.2, 12.0, 4.2);
                g.bezierCurveTo(8.9, 4.2, 6.9, 5.9, 6.9, 8.3);
                g.bezierCurveTo(6.9, 10.9, 9.4, 11.6, 12.0, 12.2);
                g.bezierCurveTo(14.8, 12.8, 17.3, 13.8, 17.3, 16.4);
                g.bezierCurveTo(17.3, 18.7, 15.1, 20.0, 12.0, 20.0);
                g.bezierCurveTo(9.6, 20.0, 7.6, 19.0, 6.6, 17.2);
                g.stroke();
            }
        }
        // L'anneau : une ellipse aplatie, posee une fois.
        Rectangle {
            anchors.centerIn: parent
            width: 74; height: 74; radius: 37
            color: "transparent"
            border.width: 2
            border.color: Qt.rgba(185 / 255, 166 / 255, 1, 0.55)
            transform: [
                Scale { origin.x: 37; origin.y: 37; yScale: 0.26 },
                Rotation { origin.x: 37; origin.y: 37; angle: -18 }
            ]
        }

        // Le clic reste un clic : la planete ouvre le menu sans qu'on vise.
        HoverHandler { id: survolPlanete; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: jeu.ouvrirMenu() }
    }

    // ── LE VISEUR — sur ce que le vaisseau survole ─────────────────────────
    Item {
        id: viseur
        visible: jeu.cible !== null
        readonly property real cx: jeu.cible ? jeu.cible.x + jeu.cible.width / 2 : 0
        readonly property real cy: jeu.cible ? jeu.cible.y + jeu.cible.height / 2 : 0
        readonly property real cote: jeu.cible
                                     ? (jeu.cible === planete ? planete.rayon * 2 : jeu.cible.width * jeu.cible.scale) + 18
                                     : 0
        x: cx - cote / 2
        y: cy - cote / 2
        width: cote
        height: cote

        Repeater {
            model: 4
            delegate: Item {
                required property int index
                readonly property bool droiteC: index === 1 || index === 2
                readonly property bool basC: index >= 2
                x: droiteC ? viseur.width - 10 : 0
                y: basC ? viseur.height - 10 : 0
                width: 10; height: 10
                Rectangle { x: droiteC ? 8 : 0; width: 2; height: 10; color: Theme.texteBureau; opacity: 0.85 }
                Rectangle { y: basC ? 8 : 0; width: 10; height: 2; color: Theme.texteBureau; opacity: 0.85 }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.top
            anchors.bottomMargin: 6
            text: !jeu.cible ? ""
                  : (jeu.cible === planete ? "Entrée : menu"
                     : "Entrée : " + ((jeu.cible.app && jeu.cible.app.nom) || "ouvrir"))
            color: Theme.texteBureau
            font.family: Theme.policeMono
            font.pixelSize: 11
            style: Text.Outline
            styleColor: Theme.ombreTexteBureau
        }
    }

    // ── LES BALLES — huit, reutilisees : rien ne se cree pendant le jeu ────
    Repeater {
        id: balles
        model: 8
        delegate: Item {
            property bool vivant: false
            property real bvx: 0
            property real bvy: 0
            property real vie: 0
            visible: vivant
            width: 0
            height: 0
            Rectangle { x: -6; y: -13; width: 12; height: 26; radius: 6; color: Theme.fondClair ? Theme.windows : "#7fd4ff"; opacity: 0.30 }
            Rectangle { x: -2; y: -9; width: 4; height: 18; radius: 2; color: Theme.fondClair ? Theme.windows : "#ffffff" }
        }
    }

    // ── LE VAISSEAU — aux quatre couleurs de S ─────────────────────────────
    // Ailes rouge (Linux) et bleue (Windows), verriere verte (Android), et le
    // jaune des fichiers dans la flamme : les quatre mondes dans un seul
    // engin, et toujours rien d'emprunte a un jeu existant.
    Item {
        id: vaisseau
        visible: jeu.pose
        width: 36
        height: 44
        x: jeu.px - width / 2
        y: jeu.py - height / 2
        rotation: jeu.angle
        // Un peu plus grand que nature : a 1920 pixels, 36 se perdait entre
        // des etoiles de 40 a 60. Le choc se calcule sur px/py, pas sur l'echelle.
        scale: 1.15

        // Un halo a peine visible : a 10 %, le rendu du 2026-11-30 le montrait
        // comme un disque gris, un bouton plutot qu'une lueur.
        Rectangle {
            anchors.centerIn: parent
            width: 58; height: 58; radius: 29
            color: "#7fd4ff"
            opacity: 0.05
            antialiasing: true
        }
        Rectangle {
            visible: jeu.flamme > 0
            x: 18 - width / 2
            y: 31
            width: 8
            height: jeu.flamme
            radius: 4
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#ffffff" }
                GradientStop { position: 0.35; color: Theme.fichier }
                GradientStop { position: 1.0; color: Qt.rgba(1, 0.4, 0.1, 0) }
            }
        }
        Canvas {
            anchors.fill: parent
            onPaint: {
                var g = getContext("2d");
                g.reset();
                g.beginPath();
                g.moveTo(18, 1); g.lineTo(33, 39); g.lineTo(18, 31); g.lineTo(3, 39);
                g.closePath();
                var d = g.createLinearGradient(0, 1, 0, 39);
                d.addColorStop(0, "#ffffff");
                d.addColorStop(1, "#9aa3bf");
                g.fillStyle = d;
                g.fill();
                g.lineWidth = 1.2;
                g.strokeStyle = "rgba(5,5,16,0.9)";
                g.stroke();
                g.beginPath();
                g.moveTo(3, 39); g.lineTo(8.9, 24); g.lineTo(12, 34.2); g.closePath();
                g.fillStyle = String(Theme.linux);
                g.fill();
                g.beginPath();
                g.moveTo(33, 39); g.lineTo(27.1, 24); g.lineTo(24, 34.2); g.closePath();
                g.fillStyle = String(Theme.windows);
                g.fill();
                g.beginPath();
                g.arc(18, 17, 3.4, 0, 6.2832);
                g.fillStyle = String(Theme.android);
                g.fill();
            }
        }
    }

    // ── L'ECLAT — un anneau, dix etincelles, le nom qui monte ──────────────
    function eclater(x, y, couleur, nom, petit) {
        eclat.createObject(jeu, { x: x, y: y, couleur: couleur, nom: nom,
                                  ampleur: petit ? 0.45 : 1.0 });
    }
    Component {
        id: eclat
        Item {
            id: e
            property color couleur: "#ffffff"
            property string nom: ""
            property real ampleur: 1.0
            property real avance: 0
            width: 0
            height: 0
            Rectangle {
                anchors.centerIn: parent
                width: 44; height: 44; radius: 22
                color: "transparent"
                border.width: 2
                border.color: e.couleur
                antialiasing: true
                scale: (0.3 + e.avance * 1.9) * e.ampleur
                opacity: 1 - e.avance
            }
            Repeater {
                model: 10
                delegate: Rectangle {
                    required property int index
                    readonly property real a: index / 10 * 6.2832 + 0.3
                    readonly property real portee: (40 + (index % 3) * 14) * e.ampleur
                    width: 4; height: 4; radius: 2
                    color: e.couleur
                    x: -2 + Math.cos(a) * e.avance * portee
                    y: -2 + Math.sin(a) * e.avance * portee
                    opacity: 1 - e.avance
                }
            }
            Text {
                visible: e.nom !== ""
                anchors.horizontalCenter: parent.horizontalCenter
                y: -44 - e.avance * 30
                text: e.nom
                color: Theme.texteBureau
                font.family: Theme.police
                font.pixelSize: 13
                font.weight: Font.DemiBold
                style: Text.Outline
                styleColor: Theme.ombreTexteBureau
                opacity: 1 - e.avance * 0.9
            }
            NumberAnimation on avance {
                from: 0; to: 1; duration: 650; easing.type: Easing.OutCubic
                onFinished: e.destroy()
            }
        }
    }

    // ── L'AIDE — en haut, une fois, jusqu'au premier geste de jeu ──────────
    Rectangle {
        id: aide
        anchors.horizontalCenter: parent.horizontalCenter
        y: 18
        width: texteAide.implicitWidth + 28
        height: texteAide.implicitHeight + 14
        radius: 7
        color: Theme.verre
        border.width: 1
        border.color: Theme.bord
        opacity: (jeu.apprivoise || !jeu.actif) ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 400 } }
        Text {
            id: texteAide
            anchors.centerIn: parent
            text: "← →  pivoter     ↑  avancer     ↓  freiner     Espace  tirer"
                  + "     Entrée  ouvrir ce qu'on survole     clic sur le vide  tirer là"
            color: Theme.texte2
            font.family: Theme.policeMono
            font.pixelSize: 11
        }
    }
}
