// Le rapporteur de fenetres — charge dans kwin, il dit a Constellation ce qui
// est ouvert.
//
// POURQUOI PASSER PAR UN SCRIPT DE KWIN. Une barre des taches a besoin de la
// liste des fenetres et du droit d'en activer une. Sous Wayland, aucun client
// ne peut avoir ca : c'est le compositeur qui sait, et il ne le dit qu'a qui il
// veut. Releve sur la machine le 2026-08-25, la liste des protocoles annonces
// par kwin :
//
//   org_kde_plasma_window_management  ABSENT
//   zwlr_foreign_toplevel_manager_v1  ABSENT
//
// Les deux protocoles qui auraient servi ne sont pas la. Ce n'est pas un
// manque de kwin : c'est une decision de securite, et elle est juste — une
// application qui peut enumerer les fenetres des autres peut les espionner.
//
// Reste l'interface que kwin ouvre volontairement : ses scripts. Ils tournent
// DANS le compositeur, donc ils savent tout, et « callDBus » leur permet de le
// dire au dehors. C'est la porte prevue, pas une porte forcee.
//
// CE QUI SORT D'ICI EST DELIBEREMENT PAUVRE : un identifiant, une classe, un
// titre, deux etats. Pas de capture, pas de contenu, pas de geometrie.

// ═══ LA PLACE DE LA BARRE, RESERVEE A LA MAIN ═══════════════════════════════
//
// CE QUI MANQUE, ET POURQUOI ON EN EST LA. Un client Wayland ne reserve pas
// d'espace a l'ecran : cela demande zwlr_layer_shell_v1 ou org_kde_plasma_shell,
// que kwin annonce mais qu'aucune liaison Python de cette image ne sait parler.
// Une Konsole maximisee passait donc SOUS la barre, sa ligne de saisie cachee —
// c'est-a-dire inutilisable.
//
// CE SCRIPT TOURNE DEJA DANS LE COMPOSITEUR, ET LUI PEUT DEPLACER LES FENETRES.
// Il ne reserve pas l'espace au sens du protocole : il rattrape, apres coup,
// toute fenetre qui deborde sur les 52 derniers pixels. La difference se voit
// une fois, au moment de la maximisation, et jamais ensuite.
//
// LE VRAI PLEIN ECRAN N'EST PAS TOUCHE. Une video, un jeu, un diaporama
// prennent l'ecran entier — et une barre par-dessus un film serait pire que le
// defaut qu'on repare.
var HAUTEUR_BARRE = 52;
var enTrainDeBorner = false;

// LES SURFACES DE COUCHE DU CHROME (barre, barre laterale, bulle) NE SONT PAS
// DES FENETRES ORDINAIRES. Mesure du 2026-11-17 : kwin les expose comme des
// fenetres « normalWindow » de classe « python3.15 » (le nom du processus), a
// titre VIDE, sur la couche 3 — et borner() les rognait a la zone utile : la
// barre, posee par le compositeur tout en bas, etait remontee de 52 pixels et
// laissait un grand vide dessous. Elles se placent seules : on n'y touche pas.
function estSurfaceDeCouche(f) {
    return String(f.caption || "") === "" && f.layer >= 3;
}

// LE BAS UTILE, QUE LA BARRE AIT RESERVE SA PLACE OU NON.
//
// Depuis le 2026-11-19 la barre porte une zone d'exclusion (Barre.qml) : kwin
// retire lui-meme ses 52 pixels de la zone de maximisation et de placement.
// Mesure sur kwin 6.8.3 (kwin virtuel 1920x1080) :
//
//                        sans zone   avec zone = 52
//   zone de maximisation   1080         1028
//   plein ecran            1080         1080
//
// Retrancher HAUTEUR_BARRE de la zone de maximisation REDUIRAIT donc DEUX FOIS
// (976) : chaque fenetre laisserait une bande vide de 52 pixels au-dessus de la
// barre. On ne retranche que si la zone de maximisation est encore egale au
// plein ecran — chrome pas encore lance, chrome tombe, ou ancienne image.
function basUtile(f) {
    var z = null;
    try {
        z = workspace.clientArea(KWin.MaximizeArea, f);
    } catch (e) {
        z = null;
    }
    var plein = null;
    try {
        plein = workspace.clientArea(KWin.FullScreenArea, f);
    } catch (e1) {
        plein = null;
    }
    if (!z) {
        z = plein;
        if (!z) return -1;
    }
    var bas = z.y + z.height;
    if (plein && Math.round(bas) >= Math.round(plein.y + plein.height))
        bas -= HAUTEUR_BARRE;
    return bas;
}

function borner(f) {
    if (enTrainDeBorner) return;
    if (!f) return;
    // LA BARRE NE SE BORNE PAS ELLE-MEME. Mesure du 2026-08-25 : la premiere
    // version l'a remontee de 52 pixels, puisque son bas depassait la limite
    // qu'elle venait de poser. Un garde-fou qui s'applique a son propre garde
    // se mord la queue — et la barre flottait au-dessus du vide.
    if (String(f.resourceClass) === "s-constellation") return;
    if (estSurfaceDeCouche(f)) return;
    // « normalWindow » est faux pour certaines fenetres de Waydroid, qui
    // n'annoncent pas de type xdg standard. On borne donc tout ce qui n'est ni
    // menu, ni infobulle, ni notification — releve sur la machine, ou YouTube
    // Android echappait au bornage.
    if (f.popupWindow || f.tooltip || f.notification || f.dock ||
        f.splash || f.utility) return;
    if (f.fullScreen) return;
    if (f.minimized) return;
    // Une fenêtre maximisée est gérée par le compositeur lui-même.
    // Modifier frameGeometry sur une fenêtre maximisée annule la maximisation dans KWin.
    if (f.maximized || f.maximizeMode > 0) return;
    var bas = basUtile(f);
    if (bas < 0) return;
    var g = f.frameGeometry;
    if (!g || g.y + g.height <= bas) return;
    // CE QUI NE SE REDIMENSIONNE PAS SE DEPLACE (2026-11-27). Raccourcir une
    // fenetre a taille fixe ne change pas ce que le programme dessine : Wine
    // coupe simplement le bas — la rangee de boutons d'un assistant, la ou
    // vivent « Suivant » et « Terminer ». Avant ce correctif, un assistant de
    // 500x400 ne a y=800 ressortait en 500x228, ses boutons perdus. On le
    // remonte, entier ; s'il est plus haut que la zone, on garde son HAUT
    // visible (son titre), puisque rien ne peut tout montrer.
    if (f.resizeable === false || f.dialog || f.modal) {
        var zt = cibleUtile(f);
        if (!zt) return;
        var ny = Math.max(zt.y, bas - g.height);
        var nx = g.x;
        if (nx + g.width > zt.x + zt.width) nx = Math.max(zt.x, zt.x + zt.width - g.width);
        if (ny === g.y && nx === g.x) return;
        enTrainDeBorner = true;
        try {
            f.frameGeometry = { x: nx, y: ny, width: g.width, height: g.height };
        } finally {
            enTrainDeBorner = false;
        }
        return;
    }
    var hauteur = bas - g.y;
    // UNE FENETRE POSEE TRES BAS NE SE RACCOURCIT PAS A RIEN : on la remonte
    // plutot que de la reduire a un bandeau de titre.
    var y = g.y;
    if (hauteur < 120) {
        y = Math.max(0, bas - Math.min(g.height, 120));
        hauteur = bas - y;
    }
    if (hauteur <= 0) return;
    // Le drapeau evite la reentrance : changer la geometrie rappelle ce meme
    // gestionnaire, et sans lui kwin et ce script se renverraient la fenetre.
    enTrainDeBorner = true;
    f.frameGeometry = { x: g.x, y: y, width: g.width, height: hauteur };
    enTrainDeBorner = false;
}

// ═══ LE VRAI PLEIN ECRAN NE S'ARRETE PAS A basUtile() ═══════════════════════
//
// BOGUE RAPPORTE PAR L'UTILISATEUR, capture d'ecran a l'appui : une video en
// plein ecran (xdg_toplevel::set_fullscreen, f.fullScreen === true) restait
// cadree a basUtile() — letterboxing visible, controles du lecteur visibles
// en bas. « borner() » s'exclut deja quand f.fullScreen est vrai (ligne 74),
// mais rien ne DECLAMPE une fenetre deja clampee AVANT que fullScreen ne
// bascule a vrai. Le coupable le plus probable est « reagir() » plus bas :
// une fois « essaisRestants » epuise (toute fenetre qui vit depuis plus de
// trois changements de geometrie — donc toute fenetre de navigateur deja
// ouverte), son « else » appelle « borner(f) » sur CHAQUE
// frameGeometryChanged, y compris celui qui amene la fenetre a 1080px juste
// avant que kwin ne marque f.fullScreen a vrai — meme course que celle deja
// documentee plus bas pour la NAISSANCE d'une fenetre, jamais couverte pour
// une fenetre existante qui passe plein ecran en cours de vie.
//
// PLUTOT QUE DE DEVINER LEQUEL DES CHEMINS EST FAUTIF, ON RATTRAPE A LA
// SORTIE DE LA COURSE : des que f.fullScreen devient vrai, on remet la
// fenetre a la zone plein ecran COMPLETE, quel que soit ce qui a pu la
// clamper juste avant. C'est le meme geste que fait le script « videowall »
// livre par kwin lui-meme (/usr/share/kwin-wayland/scripts/videowall/
// contents/code/main.js) pour le meme probleme.
function remplirPleinEcran(f) {
    if (enTrainDeBorner) return;
    if (!f || !f.fullScreen) return;
    if (String(f.resourceClass) === "s-constellation") return;
    var z = null;
    try {
        z = workspace.clientArea(KWin.FullScreenArea, f);
    } catch (e) {
        return;
    }
    if (!z) return;
    var g = f.frameGeometry;
    if (g && g.x === z.x && g.y === z.y && g.width === z.width && g.height === z.height) return;
    enTrainDeBorner = true;
    f.frameGeometry = { x: z.x, y: z.y, width: z.width, height: z.height };
    enTrainDeBorner = false;
}

// ═══ UNE FENETRE NEUVE S'OUVRE EN GRAND, PAS PETITE DANS UN COIN ═══════════
//
// Demande de l'utilisateur, 2026-08-29 : Vivaldi et VS Code, entre autres,
// ouvraient une fenetre neuve toute petite, coincee en bas a droite. Ce
// n'est pas kwin qui decide cette position : chaque application garde SA
// PROPRE geometrie souvenue (Vivaldi dans ses Preferences, VS Code dans son
// storage), et elle la redemande a chaque nouvelle fenetre — y compris
// quand cette geometrie date d'un autre ecran ou d'un vieux glissement
// accidentel vers un coin. Le compositeur n'a pas a corriger cette memoire
// pour que S se comporte comme l'utilisateur le veut : il agit une fois,
// a la naissance de la fenetre, comme « borner » le fait deja pour
// l'inverse (une fenetre trop grande).
//
// CE QUI EST EXCLU, ET POURQUOI. Les trois fenetres de Constellation ont
// deja leur position et leur taille FORCEES par kwinrulesrc (voir
// regles-kwin.py) — les toucher ici referait un travail deja fait, pour le
// meme resultat. Les fenetres Android (« waydroid.* ») ont une taille
// choisie exprès par regles-kwin.py::taille_android — un rapport
// long/court precis, mesure le 2026-08-25/26, qui evite le mode Android
// « une seule colonne ». Les maximiser ecraserait ce choix. La fenetre
// systeme « Waydroid » est deja geree par cacherAndroidSysteme ci-dessus.
function estAgrandissable(f) {
    if (!f) return false;
    if (!f.normalWindow) return false;
    if (estSurfaceDeCouche(f)) return false;
    if (f.dialog || f.modal || f.popupWindow || f.tooltip ||
        f.notification || f.dock || f.splash || f.utility) return false;
    if (f.fullScreen) return false;
    // UNE FENETRE A TAILLE FIXE GARDE SA TAILLE — mesure du 2026-11-27. Le
    // client de patch de Flyff (MFC, sous Wine) declare une fenetre principale
    // non redimensionnable ; agrandir() l'a portee a 1920x1028 contre ses
    // propres indications (min = max), et Wine n'a rien repeint dans la place
    // qu'on lui imposait : bande blanche, puis l'image de la fenetre d'en
    // dessous a travers. Le banc kwin du 2026-11-19 l'avait deja releve sans
    // que personne le lise : sa fenetre fixe de 1000x1040 ressortait en
    // 1920x1028. Une taille fixe est une decision du programme, pas un oubli.
    if (f.resizeable === false) return false;
    var classe = String(f.resourceClass || "");
    if (classe === "s-constellation") return false;
    if (classe === "Waydroid") return false;
    if (classe.indexOf("waydroid.") === 0) return false;
    return true;
}

function egal(a, b) {
    return !!a && !!b &&
        Math.round(a.x) === Math.round(b.x) && Math.round(a.y) === Math.round(b.y) &&
        Math.round(a.width) === Math.round(b.width) && Math.round(a.height) === Math.round(b.height);
}

// La zone que S veut donner a une fenetre « en grand » : l'ecran, moins la barre.
function cibleUtile(f) {
    var bas = basUtile(f);
    if (bas < 0) return null;
    var z = null;
    try {
        z = workspace.clientArea(KWin.FullScreenArea, f);
    } catch (e) {
        return null;
    }
    if (!z) return null;
    return { x: z.x, y: z.y, width: z.width, height: bas - z.y };
}

// Le drapeau retombe MEME si l'ecriture leve : reste a vrai, il rendrait muets
// borner(), agrandir() et reparerIncoherence() jusqu'au prochain rechargement.
function poserGeometrie(f, r) {
    enTrainDeBorner = true;
    try {
        f.frameGeometry = r;
    } finally {
        enTrainDeBorner = false;
    }
}

function agrandir(f) {
    if (!estAgrandissable(f)) return;
    var r = cibleUtile(f);
    if (!r) return;
    // « f.setMaximize(true, true) » A ETE ESSAYE ICI, ET C'EST UN NO-OP
    // SILENCIEUX — MESURE EN DIRECT LE 2026-09-11, sur une vraie fenetre
    // (Dolphin) : appele sans lever d'exception, maximizeMode et la
    // geometrie restent IDENTIQUES avant et apres. Comme aucune exception
    // n'est levee, le filet de secours (try/catch) ne se declenchait
    // jamais : chaque nouvelle fenetre restait clouee a sa petite taille
    // flottante, jamais agrandie. Meme famille que le no-op deja
    // documente le 2026-09-03 (ecrire frameGeometry apres coup sur une
    // fenetre deja passee plein ecran).
    //
    // On revient donc au calcul direct, seule forme eprouvee sur cette
    // machine : remplir la zone utile via frameGeometry, jamais via une
    // API de maximisation qui n'agit pas.
    poserGeometrie(f, r);
}

// UNE FENETRE « MAXIMISEE » DONT LA GEOMETRIE N'EST PAS CELLE D'UNE MAXIMISEE.
//
// MESURE LE 2026-09-18, SUR LA MACHINE, apres le redemarrage (S Web ouvert
// depuis une etoile) — kwin, interroge par le temoin D-Bus :
//
//     classe=vivaldi-stable  frame=960,540 1920x488  maximizeMode=3
//     zoneMax=0,0 1920x1080
//
// Mode 3 (maximisee en plein), et pourtant coin haut-gauche au CENTRE de
// l'ecran, largeur pleine, hauteur rognee par borner() (1028 - 540) : les trois
// quarts de la fenetre etaient hors ecran. Vivaldi enregistre « maximise »
// dans son profil ET dans sa session (0,0 1920x905, etat 3, relu) : c'est lui
// qui demande la maximisation. Ce que kwin ne fait pas seul, c'est la ramener
// a sa zone. L'ordre exact des evenements a la naissance n'est PAS mesure
// (un kwin virtuel avec les seules preferences ne reproduit pas l'ecart), donc
// la correction ne depend d'aucun ordre : quel que soit l'evenement qui arrive
// ensuite, une maximisee dont la geometrie n'est NI la zone de maximisation
// NI la zone utile est ramenee a la zone utile.
//
// UNE VRAIE MAXIMISATION N'EST JAMAIS TOUCHEE : sa geometrie EST la zone de
// maximisation, et borner() l'exclut deja pour la meme raison. Seul le mode 3
// est vise — une maximisation verticale ou horizontale seule a legitimement
// une geometrie qui n'est pas celle de la zone.
function reparerIncoherence(f) {
    if (enTrainDeBorner) return;
    if (!estAgrandissable(f)) return;
    if (f.maximizeMode !== 3) return;
    var g = f.frameGeometry;
    var cible = cibleUtile(f);
    if (!g || !cible || egal(g, cible)) return;
    var zm = null;
    try {
        zm = workspace.clientArea(KWin.MaximizeArea, f);
    } catch (e) {
        zm = null;
    }
    if (zm && egal(g, zm)) return;
    poserGeometrie(f, cible);
}

function suivreGeometrie(f) {
    if (!f) return;
    // « reagir » surveille les changements de géométrie pour empêcher une fenêtre
    // normale non maximisée de déborder sous la barre des tâches. Il ne doit JAMAIS
    // ré-appeler « agrandir() », ce qui interdisait à l'utilisateur de rétrécir la fenêtre.
    var reagir = function () {
        if (enTrainDeBorner) return;
        if (f.maximizeMode === 3) {
            reparerIncoherence(f);
            return;
        }
        if (f.maximized || f.maximizeMode > 0) return;
        var g = f.frameGeometry;
        var z = null;
        try { z = workspace.clientArea(KWin.FullScreenArea, f); } catch (e1) { }
        if ((f.noBorder || f.fullScreen) && z && g && g.width >= z.width - 4 && g.height >= z.height - 4) {
            return;
        }
        borner(f);
    };
    try {
        f.frameGeometryChanged.connect(reagir);
    } catch (e) {
    }
    try {
        f.maximizedChanged.connect(function () {
            if (f.maximizeMode === 3) {
                reparerIncoherence(f);
                return;
            }
            // Une fenêtre maximisée ne doit pas être bornée, sinon l'écriture de
            // frameGeometry annule son état maximisé dans KWin.
            if (f.maximized || f.maximizeMode > 0) return;
            var gm = f.frameGeometry;
            var zm = null;
            try { zm = workspace.clientArea(KWin.FullScreenArea, f); } catch (em) { }
            if ((f.noBorder || f.fullScreen) && zm && gm && gm.width >= zm.width - 4 && gm.height >= zm.height - 4) return;
            borner(f);
        });
    } catch (e2) {
    }
    try {
        f.fullScreenChanged.connect(function () {
            if (f.fullScreen) {
                remplirPleinEcran(f);
            } else {
                // Clampage MESURE, pas anticipe : « borner() » ne fait rien
                // si la geometrie tient deja sous la limite (ligne 79). Ne
                // pas retirer cet appel sans avoir mesure, sur cette
                // machine, que frameGeometryChanged rattrape bien la
                // geometrie finale a chaque sortie — le retirer a l'aveugle
                // reintroduirait le bogue original du 2026-08-25 (fenetre
                // sous la barre) si ce chemin s'averait peu fiable ici.
                borner(f);
                // LA FENETRE NE SE REMET PAS AU PREMIER PLAN TOUTE SEULE.
                //
                // RAPPORTE PAR L'UTILISATEUR, MESURE EN DIRECT LE 2026-09-03 :
                // en sortant du plein ecran, la fenetre perd « active »
                // (confirme au temoin D-Bus, a chaque fois) et RIEN ne la
                // reactive ni ne la remonte — les deux fenetres « au-dessus »
                // de S (barre laterale, barre) sont brievement activees par
                // kwin lui-meme en reasseyant sa pile (comportement natif,
                // pas du code de S), et comme aucune vraie fenetre n'est
                // relevee entre-temps, c'est LE BUREAU — toujours tout en
                // bas de la pile — qui reste visible. « J'atterris sur
                // Constellation », mot pour mot. Ce n'est jamais une
                // minimisation ni un ecran blanc : rien dans
                // « f.minimized » ne bouge, mesure a chaque cycle. Le
                // symptome se resorbe tout seul apres quelques secondes
                // (8 a 11 s mesures), probablement au premier evenement qui
                // redonne le focus au navigateur par un autre chemin — trop
                // lent pour etre acceptable.
                //
                // Le correctif est direct : la fenetre qui VIENT de quitter
                // le plein ecran est, par construction, celle que
                // l'utilisateur regardait — on la remet devant et on lui
                // rend le focus nous-memes, plutot que d'attendre que kwin
                // s'en charge.
                try {
                    workspace.activeWindow = f;
                    workspace.raiseWindow(f);
                } catch (eReprise) {
                }
                // Cette assignation declenche « windowActivated(f) » tout de
                // suite (JS est mono-thread, le gestionnaire plus bas tourne
                // avant la ligne suivante) : « derniereFenetreReelle » vaut
                // deja « f » au moment ou kwin reasseoit sa pile juste apres.
                // Le rattrapage general de « windowActivated » (plus bas)
                // s'en sert directement — plus besoin d'un marqueur a part.
            }
            envoyer();
        });
    } catch (e3) {
    }
    borner(f);
    remplirPleinEcran(f);
}

function estPleinEcran(f) {
    if (!f) return false;
    if (f.fullScreen === true) return true;
    // Une fenetre avec barre de titre ou bordures n'est JAMAIS un plein ecran :
    // c'est une fenetre normale maximisee ou de grande taille (ex: OfficeSetup,
    // installateurs, navigateurs). Seule une fenetre SANS bordure (f.noBorder === true)
    // qui couvre tout l'ecran est un vrai plein ecran (ex: jeux « borderless »).
    if (f.noBorder === true && f.normalWindow && !f.minimized && String(f.resourceClass) !== "s-constellation") {
        var z = null;
        try { z = workspace.clientArea(KWin.FullScreenArea, f); } catch (e0) { }
        var g = f.frameGeometry;
        if (z && g && g.x <= z.x && g.y <= z.y && g.width >= z.width - 2 && g.height >= z.height - 2) {
            return true;
        }
    }
    return false;
}

function estMontrable(f) {
    if (!f) return false;
    if (!f.normalWindow) return false;
    if (f.skipTaskbar) return false;
    // Le bureau lui-meme n'a rien a faire dans sa propre barre des taches.
    if (String(f.resourceClass) === "s-constellation") return false;
    return true;
}

function decrire(f, montrable) {
    return {
        id: String(f.internalId),
        // CE QUE LA BARRE MONTRE, ET CE QUE LA VEILLE DOIT VOIR, NE SONT PAS
        // LA MEME LISTE. Le rapporteur n'envoyait que le montrable, et la
        // veille se retrouvait aveugle aux fenetres ecartees — mini-lecteur,
        // panneau utilitaire, surface au type inhabituel. Or elles partagent
        // la portee cgroup de la fenetre principale : geler celle-ci figeait
        // a l'ecran une surface visible que plus aucun clic ne reveillait. On
        // envoie donc tout, avec l'etiquette, et le tri se fait cote Python.
        montrable: (montrable === true),
        classe: String(f.resourceClass || ""),
        titre: String(f.caption || ""),
        active: (workspace.activeWindow === f),
        reduite: (f.minimized === true),
        // LE PID SORT D'ICI POUR LA VEILLE, ET LUI SEUL PEUT LE DIRE. Pour
        // endormir le programme d'une fenetre rangee, il faut remonter de la
        // fenetre au processus, puis du processus a sa portee cgroup. Le
        // premier pas n'appartient qu'au compositeur : un client Wayland ne
        // sait meme pas que les fenetres des autres existent.
        //
        // IL VAUT ZERO PLUS SOUVENT QU'ON NE CROIT, et le code qui le lit doit
        // le supporter : une fenetre X11 sans _NET_WM_PID, une surface posee
        // par un intermediaire. Zero veut dire « on ne sait pas », donc « on
        // n'y touche pas » — jamais « c'est le processus 0 ».
        pid: (f.pid || 0),
        // LE PLEIN ECRAN SORT D'ICI PARCE QUE PERSONNE D'AUTRE NE PEUT LE
        // SAVOIR. Un client Wayland ne voit pas l'etat des fenetres des
        // autres — c'est la raison meme de ce script. La barre et la barre
        // laterale s'en servent pour s'effacer completement pendant une
        // video ou un jeu en plein ecran (Vivaldi, YouTube, jeux).
        plein: estPleinEcran(f)
    };
}

function envoyer() {
    var liste = workspace.windowList();
    var vues = [];
    for (var i = 0; i < liste.length; i++) {
        vues.push(decrire(liste[i], estMontrable(liste[i])));
    }
    callDBus("org.s.Constellation", "/fenetres", "org.s.Constellation",
             "Fenetres", JSON.stringify(vues));
}

// LA FENETRE SYSTEME D'ANDROID, MINIMISEE DES SA NAISSANCE — AJOUTE LE
// 2026-08-29 AU SOIR, PARCE QUE LA REGLE PERSISTANTE (kwinrulesrc,
// « minimize »/« minimizerule ») N'A PAS SUFFI. Mesure sur cette machine :
// la regle est bien ecrite et rechargee (reconfigure), et la fenetre
// « Waydroid » — celle que hwcomposer.waydroid.so cree TOUJOURS au
// demarrage, en reecrivant lui-meme « waydroid.active_apps » a « Waydroid »
// quel que soit ce que S avait pose avant (chaine trouvee en dur dans le
// binaire vendor, extrait de vendor.img par debugfs — rien cote S ne peut
// gagner cette course contre un binaire ferme) — reste PLEINE au premier
// demarrage silencieux, capture d'ecran a l'appui : la regle passive
// n'agit pas assez tot sur le tout premier rendu. Un script kwin, lui,
// AGIT plutot que de decrire une intention : « f.minimized = true », pose
// des l'evenement « windowAdded » — le tout premier instant ou kwin
// connait la fenetre — l'a fait disparaitre du rendu (verifie deux fois de
// suite par capture d'ecran complete). La regle kwinrulesrc reste posee en
// filet (skiptaskbar/skippager/skipswitcher fonctionnent, eux, par regle).
function cacherAndroidSysteme(f) {
    if (!f) return;
    if (String(f.resourceClass) !== "Waydroid") return;
    if (f.minimized) return;
    try {
        f.minimized = true;
    } catch (e) {
    }
}

// UN TITRE QUI CHANGE EST UN EVENEMENT DE BARRE DES TACHES : un navigateur qui
// change d'onglet ne cree pas de fenetre, il renomme la sienne. Sans ce
// branchement, la barre afficherait le titre de la premiere page pour toujours.
function suivre(f, nouvelle) {
    if (!f) return;
    cacherAndroidSysteme(f);
    if (nouvelle === true) {
        agrandir(f);
    } else {
        // Une fenetre deja la au chargement du script — apres un redemarrage de
        // la coquille, ou un rechargement a chaud — peut deja etre dans l'etat
        // incoherent que reparerIncoherence() ramene.
        reparerIncoherence(f);
    }
    suivreGeometrie(f);
    try {
        // Un navigateur renomme sa fenetre a chaque page : c'est un rendez-vous
        // regulier ou rattraper un etat incoherent que rien d'autre n'aurait
        // signale. Sans effet quand la geometrie est deja bonne.
        f.captionChanged.connect(function () { reparerIncoherence(f); });
        f.captionChanged.connect(envoyer);
        f.minimizedChanged.connect(function () {
            if (f.minimized && derniereFenetreReelle === f) {
                derniereFenetreReelle = null;
            }
            envoyer();
        });
        if (f.closed) {
            f.closed.connect(function () {
                if (derniereFenetreReelle === f) {
                    derniereFenetreReelle = null;
                }
                envoyer();
            });
        }
        f.skipTaskbarChanged.connect(envoyer);
        f.fullScreenChanged.connect(envoyer);
        if (f.noBorderChanged) f.noBorderChanged.connect(envoyer);
        if (f.decorationChanged) f.decorationChanged.connect(envoyer);
    } catch (e) {
        // Une propriete absente dans une version de kwin ne doit pas emporter
        // le reste du branchement : on garde ce qui a marche.
    }
}

var deja = workspace.windowList();
for (var i = 0; i < deja.length; i++) suivre(deja[i], false);

workspace.windowAdded.connect(function (f) { suivre(f, true); envoyer(); });
workspace.windowRemoved.connect(function (f) {
    if (derniereFenetreReelle === f) {
        derniereFenetreReelle = null;
    }
    envoyer();
});

// LA BULLE VOLE L'ACTIVATION, MALGRE « Qt.WindowDoesNotAcceptFocus ». Mesure
// sur cette machine le 2026-08-30, avant/apres, VS Code deja actif :
//
//   avant notify-send :  activeWindow = code
//   1 s apres          :  activeWindow = s-constellation (la bulle)
//
// Le drapeau Qt empeche le vrai focus CLAVIER ; il n'empeche pas kwin de
// considerer la bulle comme la « fenetre activee » au sens du scripting —
// et c'est CE sens-la que la barre lit pour savoir qui surligner
// (« decrire() », plus haut : active = workspace.activeWindow === f). Chaque
// notification effacait donc le surlignage de la vraie fenetre en cours,
// et l'utilisateur la voyait « descendre » dans la barre.
//
// On ne corrige pas la bulle elle-meme — son drapeau est deja le bon geste,
// et Constellation n'a pas d'autre levier sur ce que kwin appelle
// « activee ». On rattrape ici : des que la fenetre qui vient de s'activer
// appartient a Constellation (bulle, bureau ou barre — aucune n'est une
// application), l'activation repart vers la derniere VRAIE fenetre.
var derniereFenetreReelle = null;

function estConstellation(f) {
    return !!f && String(f.resourceClass) === "s-constellation";
}

// SEULE LA BULLE VOLE LE FOCUS, PAS LES AUTRES FENETRES DE CONSTELLATION —
// ET LES CONFONDRE ETAIT LE BOGUE, TROUVE LE 2026-08-30 EN REJOUANT LE
// SCRIPT EN DIRECT SUR CETTE MACHINE, PAS EN RELISANT LE CODE.
//
// « estConstellation(f) » seul matche AUSSI le bureau, la barre et la barre
// laterale — les quatre fenetres partagent le meme resourceClass
// « s-constellation ». Le titre les distingue ; « TITRE_BULLE » dans
// regles-kwin.py est la meme chaine, recopiee ici a la main puisque deux
// scripts kwin independants (l'un en Python, l'autre en JS) ne partagent
// rien.
//
// LE TITRE COMMENCE PAR « S - notification » DEPUIS LE 2026-10-20 : la bulle
// change de titre avec le theme (« (bas) » pour Windows, « (haut) » pour
// Android), c'est ce qui la fait changer de place — voir regles-kwin.py.
// Comparer au titre exact rendrait ces deux-la invisibles a cette garde.
function estBulleNotification(f) {
    return estConstellation(f) && String(f.caption).indexOf("S - notification") === 0;
}

// LA BARRE ET LA BARRE LATERALE NE DOIVENT JAMAIS GARDER L'ACTIVATION —
// TOUJOURS, PAS SEULEMENT APRES UNE SORTIE DE PLEIN ECRAN.
//
// CE QUE CE DEPOT CROYAIT LE 2026-09-03 : seule une sortie de plein ecran
// declenchait le vol de focus de kwin, donc un rattrapage borne a une
// fenetre de 600 ms apres cet evenement suffisait. FAUX, mesure en direct
// le 2026-09-05 avec le meme temoin D-Bus, sur un signalement de
// l'utilisateur (« les fenetres descendent quand ca leur tente, pas fluide
// du tout ») : le meme vol de focus se produit sur TOUT clic sur la barre,
// systematiquement, temoin a l'appui —
//
//   windowActivated(S - barre)          T+0
//   windowActivated(<vraie cible>)      T + 80 a 680 ms selon le cas
//
// — malgre « Qt.WindowDoesNotAcceptFocus », deja pose sur Barre.qml, exacte-
// ment le meme defaut que celui deja mesure sur la bulle. Et un clic sur un
// reglage de la barre laterale (elle n'avait meme pas ce drapeau — corrige
// le meme jour dans BarreLaterale.qml) laissait « S - barre laterale »
// activee POUR DE BON : aucun rattrapage n'existait hors de la fenetre de
// 600 ms, donc la vraie fenetre restait « inactive » aux yeux de
// « decrire() » jusqu'au prochain evenement fortuit — plusieurs secondes
// plus tard dans le releve, potentiellement jamais.
//
// LA REGLE GENERALE, PLUTOT QU'UNE FENETRE DE TEMPS A DEVINER : ni la barre
// ni la barre laterale n'ont de raison legitime de garder l'activation —
// aucune des deux n'accepte le clavier, et le menu Demarrer vit dans la
// fenetre « Constellation » elle-meme (jamais dans la barre), donc jamais
// capture par ce garde. On rattrape donc les DEUX, tout le temps, comme la
// bulle l'est deja — voir « estChromeS » et le gestionnaire plus bas.
function estBarreOuLaterale(f) {
    if (!estConstellation(f)) return false;
    var t = String(f.caption);
    return t === "S - barre" || t === "S - barre laterale";
}

// La bulle, la barre et la barre laterale : les trois fenetres de chrome de
// Constellation qui ne doivent jamais garder l'activation reelle.
function estChromeS(f) {
    return estBulleNotification(f) || estBarreOuLaterale(f);
}

workspace.windowActivated.connect(function (f) {
    // AVANT CE SOIR, LE GARDE PORTAIT SUR « estConstellation », PAS SUR LA
    // BULLE SEULE. Consequence mesuree en direct : « activerBureau() »
    // (le geste « montrer le bureau », et le menu Demarrer qui en depend)
    // pose « workspace.activeWindow = bureau », ce qui declenche CE MEME
    // gestionnaire avec f = le bureau — matche par « estConstellation »,
    // annule aussitot vers « derniereFenetreReelle ». Le bureau redevenait
    // donc inactif dans l'instant meme ou on demandait de l'activer :
    // « impossible d'aller sur la Constellation ».
    //
    // MEME MECANISME POUR LES FENETRES QUI NE SE MINIMISENT PLUS. Reduire la
    // fenetre active fait parfois transiter l'activation par le bureau, le
    // temps que kwin choisisse la suivante — un instant assez court pour ne
    // rien montrer a l'ecran, assez long pour que ce gestionnaire le voie et
    // rebascule vers « derniereFenetreReelle », c'est-a-dire la fenetre
    // qu'on venait justement de demander de ranger. Vu sur cette machine :
    // « avant=false » puis « apres=false » sur une demande de minimiser,
    // alors que le meme script rejoue seul, sans ce gestionnaire, minimise
    // pour de vrai.
    //
    // REPRODUIT LE MEME SOIR AVEC « estChromeS » ELARGI A LA BARRE ET LA
    // BARRE LATERALE (2026-09-05) : cliquer sur la fenetre DEJA active pour
    // la ranger passe par « S - barre », qui se fait activer par kwin comme
    // n'importe quel clic dessus (mesure plus haut) — et ce rattrapage
    // reactivait alors la fenetre qu'on venait tout juste de demander de
    // minimiser, avant meme que le script Python de « activer() » n'ait eu
    // le temps de poser « minimized = true ». La garde exacte de l'epoque
    // (restreindre a la bulle seule) aurait refait disparaitre le
    // rattrapage general qu'on vient d'etablir ; le bon garde est plus
    // etroit et plus juste : ON NE RATTRAPE JAMAIS VERS UNE FENETRE DEJA
    // MINIMISEE — lue en direct sur l'objet a cet instant, jamais sur un
    // etat souvenu, puisque c'est exactement l'etat qui vient de changer.
    if (estChromeS(f)) {
        if (derniereFenetreReelle && !derniereFenetreReelle.minimized) {
            try {
                workspace.activeWindow = derniereFenetreReelle;
                workspace.raiseWindow(derniereFenetreReelle);
            } catch (e) {
                // La fenetre remembree a pu fermer entre-temps : rien a
                // rattraper, la prochaine vraie activation la remplacera.
            }
        }
        return;
    }
    // « derniereFenetreReelle » NE DOIT JAMAIS POINTER SUR UNE FENETRE DE
    // CONSTELLATION — sinon le jour ou la bulle ou la barre volent le focus,
    // on les rebasculerait vers le bureau plutot que vers une vraie
    // application. Le bureau, lui, garde le droit d'etre active (le menu
    // Demarrer y vit) ; on laisse simplement passer l'evenement sans le
    // retenir comme « derniere fenetre reelle ».
    if (!estConstellation(f)) {
        derniereFenetreReelle = f;
    }
    envoyer();
});

// ═══ UN DEBRANCHEMENT D'ECRAN NE CASSE PAS LA COQUILLE ═══════════════════════
//
// BOGUE RAPPORTE PAR L'UTILISATEUR LE 2026-11-14 : debrancher le HDMI laissait
// Constellation « en fenetre » — le bureau redevenu une fenetre ordinaire — et
// la barre des raccourcis « nowhere », posee au milieu de l'ecran restant.
// CONSTELLATION N'EST PAS UNE PAGE, C'EST L'OS : le bureau ne quitte jamais le
// plein ecran, et son chrome ne quitte jamais les bords de l'ecran qui le
// porte.
//
// LE CHROME N'A PLUS BESOIN DE CE RATTRAPAGE DEPUIS LE 2026-11-14. La barre,
// la barre laterale et la bulle sont devenues des surfaces de couche
// (zwlr_layer_shell_v1, processus s-chrome) : c'est le compositeur qui les
// ancre, et il les re-ancre lui-meme quand un ecran change. Reste ici le seul
// morceau qui ne peut pas etre une surface de couche — le bureau, qui doit
// rester une fenetre ordinaire, et qui peut perdre son plein ecran quand kwin
// le deplace vers l'ecran restant.
//
// « screensChanged » est le signal que kwin emet quand un ecran est ajoute,
// retire ou change de geometrie — verifie dans workspace_wrapper.h de kwin
// 6.8 (NOTIFY screensChanged, alimente par Workspace::outputsChanged).

function estBureau(f) {
    return estConstellation(f) && String(f.caption) === "Constellation";
}

function zoneDuBureau() {
    // La zone plein ecran de l'ecran qui porte le bureau — l'ancrage des
    // regles Android, reposees plus bas pour la nouvelle taille.
    var liste = workspace.windowList();
    for (var i = 0; i < liste.length; i++) {
        if (estBureau(liste[i])) {
            try {
                var z = workspace.clientArea(KWin.FullScreenArea, liste[i]);
                if (z) return z;
            } catch (e) {
            }
        }
    }
    return null;
}

function reposerChrome() {
    var z = zoneDuBureau();
    var liste = workspace.windowList();
    for (var i = 0; i < liste.length; i++) {
        var f = liste[i];
        // LE BUREAU EST L'OS : jamais en fenetre, jamais ailleurs qu'a plein
        // ecran. « fullScreen » est inscriptible depuis un script kwin
        // (Q_PROPERTY WRITE setFullScreen, window.h de kwin 6.8) : le poser a
        // vrai fait repartir kwin ET le client vers l'etat plein ecran. Si
        // l'ecriture ne prend pas (version de kwin plus stricte), le filet
        // est de remplir la zone de l'ecran. Le chrome, lui, n'apparait pas
        // ici : surfaces de couche, le compositeur le re-ancre tout seul.
        if (!estBureau(f)) continue;
        if (!f.fullScreen) {
            try {
                f.fullScreen = true;
            } catch (e3) {
            }
        }
        if (!f.fullScreen && z) {
            poserGeometrie(f, { x: z.x, y: z.y, width: z.width, height: z.height });
        }
    }
    // LES REGLES kwinrulesrc PORTENT ENCORE LES COORDONNEES DE L'ANCIEN ECRAN.
    // Le chrome n'en a plus besoin (surfaces de couche), mais la fenetre
    // Android est centree par regle : le pont les repose pour la nouvelle
    // taille (regles-kwin.py, qui fait relire kwin).
    if (z) {
        callDBus("org.s.Constellation", "/fenetres", "org.s.Constellation",
                 "Ecran", JSON.stringify({ largeur: z.width, hauteur: z.height }));
    }
    envoyer();
}

try {
    workspace.screensChanged.connect(reposerChrome);
} catch (eEcran) {
    // Un kwin trop vieux pour le signal : les regles posees au demarrage
    // gardent leur role, et la barre garde son rapporteur — on ne laisse pas
    // un branchement manque emporter le script entier.
}

envoyer();
