#!/usr/bin/bash
# LE WINDOWS DE S EST UNE SESSION, PAS UN LANCEUR.
#
# CE QUI ETAIT FAUX, ET LA MESURE QUI L'A DIT (2026-08-26, sur cette machine) :
#
#   umu-run cmd /c exit   1er : 6,65 s   2e : 5,06 s   3e : 5,13 s
#
# Un programme qui ne fait RIEN coutait cinq secondes, et le deuxieme lancement
# coutait autant que le premier. Il n'y avait aucun chemin chaud : chaque
# double-clic faisait renaitre un Windows entier — conteneur pressure-vessel,
# runtime sniper de 797 Mo, wineserver, session Windows — puis le detruisait.
# s-ouvrir-exe appelait meme « umu-run wineserver -w » ensuite, ce qui montait
# un SECOND conteneur complet pour attendre quelque chose qui n'existait plus :
# 3,97 s de plus, et il sortait en code 1.
#
# Windows ne fait pas ca. Windows demarre UNE fois, et les programmes entrent
# dans un systeme deja vivant.
#
#   wine direct sur l'hote, serveur froid     1,66 s
#   wine direct + wineserver resident         0,24 s
#
# Vingt fois plus rapide que le chemin actuel, et c'est la meme machine, le
# meme Proton, le meme prefixe.
#
# CE QUE LE CONTENEUR SERT VRAIMENT A FAIRE, ET C'EST LA CLE DE VOUTE :
# pressure-vessel existe pour donner a un jeu Steam un environnement de
# bibliotheques stable. Il ne sert PAS a executer le programme — il sert a
# CONSTRUIRE le prefixe. C'est le script « proton » qui, a la creation, copie
# DXVK et VKD3D-Proton dans system32 et compose les surcharges de DLL.
#
#   proton CONSTRUIT le Windows.  wine le FAIT TOURNER.
#
# Verifie sur cette machine : drive_c/windows/system32/d3d11.dll fait 3,9 Mo et
# porte la signature DXVK ; ce n'est pas un lien vers Proton, c'est un vrai
# fichier depose dans le prefixe. Le prefixe est donc autonome.
#
# LE PIEGE QUI RESTAIT, ET IL EST SERIEUX : les surcharges qui font PREFERER ce
# DXVK au d3d11 interne de Wine ne sont PAS dans le registre. Elles vivent dans
# WINEDLLOVERRIDES, une variable d'environnement que « proton » compose a
# chaque lancement. Sans elle, Wine ignore le DXVK pose a cote et retombe sur
# son propre rendu OpenGL. Le chemin rapide serait alors rapide et laid.
#
# ON NE RECOPIE PAS CETTE LISTE. C'est exactement la faute que ce projet a
# payee cinq jours sur s-android — reecrire une ligne de l'amont en laissant
# tomber des arguments. On la LUI DEMANDE :
#
#   umu-run cmd /c 'set > C:\capture-env.txt'
#
# Proton compose son environnement, le passe a Wine, Wine le passe au processus
# Windows, et cmd l'ecrit dans un fichier DEPUIS L'INTERIEUR. Aucun correctif
# applique a Proton, aucune liste devinee : sa propre decision, relue sur le
# disque. Une capture par version de Proton, et elle se refait toute seule
# quand la version change.
#
# CE QUI RESTE HORS DE PORTEE, ET POURQUOI CE N'EST PAS UN OUBLI : un vrai
# pilote NT en anneau 0 (anti-cheat kernel-mode, pilote materiel reel) ne
# tournera jamais sous Wine — mur structurel, pas une lacune de maturite.
# Voir CLAUDE.md, « Limites, connues d'avance », point 1.

# ---------------------------------------------------------------------------
# Chemins
# ---------------------------------------------------------------------------
# Proton fabrique le VRAI prefixe dans « pfx/ » a l'interieur de ce qu'on lui
# donne — meme correction que dans s-partage et s-lien-windows, meme raison.
# ATTENTION : « pfx » est un LIEN VERS LE DOSSIER LUI-MEME (pfx -> .), pose par
# umu. Les deux chemins designent donc le meme prefixe, et un processus peut
# porter l'un ou l'autre dans son environnement selon qui l'a lance. Tout ce qui
# COMPARE des chemins ici doit accepter les deux, sinon la comparaison echoue
# sans bruit — et une comparaison qui echoue sans bruit est exactement ce que ce
# projet appelle un succes silencieux.
S_WIN_PFX="$S_PREFIXE/pfx"
S_WIN_ENV="$S_ETAT/windows-env"           # la capture, une par version
S_WIN_VERSION="$S_ETAT/windows-proton"    # la version qui l'a produite
S_WIN_CACHE="$S_DATA/windows-cache"       # caches de shaders, hors du prefixe

# Les processus que Windows tient EN PERMANENCE. Ils ne comptent pas quand on
# demande « est-ce que le programme a fini ». Sous Windows ce sont des
# services ; ici ce sont des processus Linux ordinaires, et c'est ce qui rend
# la question repondable du dehors.
S_WIN_SERVICES="services.exe explorer.exe rpcss.exe winedevice.exe plugplay.exe svchost.exe wineserver tabtip.exe conhost.exe start.exe winemenubuilder.exe"

# ---------------------------------------------------------------------------
# UN VERROU QUI SUPPORTE D'ETRE REPRIS PAR UN ENFANT
# ---------------------------------------------------------------------------
# LE BLOCAGE QUE CECI EVITE, ET IL AURAIT FRAPPE LA MACHINE NEUVE EN PREMIER.
#
# s-ouvrir-exe prend le verrou, constate que le Windows de S n'existe pas
# encore, et appelle « s-windows --preparer » — qui prend LE MEME verrou. Le
# parent le tient, l'enfant l'attend : « flock -w 600 » et dix minutes de
# silence sur le tout premier double-clic d'une machine fraiche.
#
# flock ne compte pas les prises par processus : deux ouvertures du meme
# fichier sont deux verrous concurrents, meme entre parent et enfant. On porte
# donc l'information dans l'environnement, que l'enfant herite.
s_windows_verrou() {
    [ -n "${S_VERROU_WINDOWS:-}" ] && return 0
    s_verrou windows
    export S_VERROU_WINDOWS=1
}

# Rendre le verrou : fermer le descripteur relache le flock — « flock -u »
# exigerait le meme descripteur, et on ne l'a plus sous la main ici.
s_windows_deverrouiller() {
    [ -n "${S_VERROU_WINDOWS:-}" ] || return 0
    exec 9>&- 2>/dev/null || true
    unset S_VERROU_WINDOWS
}

# ---------------------------------------------------------------------------
# Quelle version de Proton, et ou est-elle depliee
# ---------------------------------------------------------------------------
s_windows_version() {
    # « S_WIN_VERSION_FORCE » n'existe que pour essayer un autre Proton
    # depuis le depot, avant une construction — meme principe que
    # S_BIN/S_LIB partout ailleurs dans ce projet. /usr/lib/s/windows/
    # proton.version reste la seule verite sur une machine normale.
    [ -n "${S_WIN_VERSION_FORCE:-}" ] && { printf '%s' "$S_WIN_VERSION_FORCE"; return; }
    cat /usr/lib/s/windows/proton.version 2>/dev/null || echo inconnue
}

s_windows_proton() {
    printf '%s/%s' "$S_PROTON_RACINE" "$(s_windows_version)"
}

# LE BINAIRE « wine » DE CE PROTON — UN SEUL ENDROIT, PARCE QUE TROIS AUTRES
# LE DEVINAIENT MAL.
#
# « wine64 » d'abord : sur l'arbre classique (UMU-Proton), « files/bin/wine » est
# le loader 32 BITS SEUL — le prendre par defaut casserait tout logiciel 64
# bits. « wine64 » n'existe PAS DU TOUT sur un Proton unifie (GE-Proton11 et
# plus) : un seul « files/bin/wine », qui heberge les deux architectures.
#
# CE QUI A ETE TROUVE LE 2026-09-18 EN AUDITANT : trois appels figeaient
# « files/bin/wine64 » en dur — la bascule de rendu materiel/logiciel
# (s_windows_rendu_pose), la declaration des polices (s-windows --polices) et
# winetricks (s-windows --fondations). Le 2026-08-29, la correction n'avait
# atteint que s_windows_pret et s_windows_charger. Sur GE-Proton, ces trois
# appels echouaient EN SILENCE — « >/dev/null 2>&1 » — et le premier ecrivait
# meme son marqueur « mode pose » apres coup. PURPLE, qui exige le rendu
# logiciel, aurait ouvert une fenetre noire sur toute machine neuve, sans un
# message, et le marqueur aurait continue de dire que tout allait bien.
#
# Rend le chemin sur la sortie standard, ou echoue sans rien afficher.
s_windows_wine() {
    local racine essai
    racine="$(s_windows_proton)/files/bin"
    for essai in "$racine/wine64" "$racine/wine"; do
        [ -x "$essai" ] && { printf '%s' "$essai"; return 0; }
    done
    return 1
}

# ---------------------------------------------------------------------------
# Le Windows de S est-il construit, et a jour ?
# ---------------------------------------------------------------------------
# Quatre conditions, et il faut les quatre. Une capture qui a survecu a une mise
# a jour de Proton est pire qu'une capture absente : elle pointerait vers un
# dossier qui n'existe plus, et wine echouerait sans dire pourquoi.
#
# C'EST AUSSI LA CONDITION DE DEMARRAGE DU SERVEUR RESIDENT (« s-windows
# --pret », lu par ExecCondition). Sans elle, une mise a jour d'image qui
# change la version de Proton laissait s-windows.service dans une boucle de
# redemarrage — 62 tours en 16 minutes le 2026-09-18, un toutes les treize
# secondes — jusqu'au premier double-clic sur un .exe, seul geste qui
# redeplie le nouveau Proton. Une unite « activating » n'apparait pas dans
# « systemctl --failed » : la boucle etait invisible aux controles habituels.
s_windows_pret() {
    [ -d "$S_WIN_PFX/drive_c" ]                      || return 1
    [ -s "$S_WIN_ENV" ]                              || return 1
    # « wine64 » OU « wine » — voir s_windows_wine. Verifie le 2026-08-29 : un
    # test qui ne visait que wine64 rendait « pret() » faux en permanence sur
    # GE-Proton11, et s-ouvrir-exe repartait dans un --preparer complet a
    # chaque lancement au lieu d'utiliser le serveur deja construit.
    s_windows_wine >/dev/null                        || return 1
    [ "$(cat "$S_WIN_VERSION" 2>/dev/null)" = "$(s_windows_version)" ] || return 1
    return 0
}

# ---------------------------------------------------------------------------
# Deplier Proton depuis l'image
# ---------------------------------------------------------------------------
#
# LE DEPLIAGE SE FAIT A COTE, PUIS S'ECHANGE D'UN COUP — trouve le 2026-09-18.
# La version d'avant depliait DIRECTEMENT dans le dossier final. Or le depliage
# dure de trente secondes a une minute (468 Mo compresses, 1,4 Go a l'arrivee),
# et cette machine redemarre souvent : un depliage coupe laissait un dossier
# PARTIEL, que « [ -d "$dest" ] && return 0 » prenait ensuite pour un Proton
# valide. Chaque lancement echouait alors sans que rien ne dise pourquoi, jusqu'a
# ce que quelqu'un efface le dossier a la main. Reproduit avec une archive
# tronquee : le second essai, avec l'archive complete, rendait 0 et ne reparait
# rien.
#
# Un dossier n'existe donc sous son vrai nom que s'il est ENTIER : on depile
# ailleurs (meme systeme de fichiers, donc « mv » est un simple renommage,
# atomique), et « wineserver » sert de temoin de completude. Un dossier partiel
# d'une version anterieure de ce code est remplace au lieu d'etre cru.
# L'ARCHIVE N'EST PLUS DANS L'IMAGE (2026-12-06) : /usr/lib/s/windows ne porte
# que proton.version, proton.url et proton.sha512. Elle se telecharge ici, dans
# le dossier de depliage — meme disque que la destination, donc le mv final
# reste un renommage — et ne se deplie QUE si son sha512 colle a celui que la
# construction a verifie. Si une archive est deja posee (image plus ancienne,
# ou S_PROTON_ARCHIVE pointe sur un essai), elle prime : aucun reseau.
#
# Rend 0 si Proton est la, 1 sinon. Le pourquoi d'un echec est ecrit dans
# $S_PROTON_RACINE/.dernier-echec — l'appelant (s-windows) le cite, puisque
# cette fonction n'a pas le droit de parler a l'ecran.
s_windows_telecharger_proton() {
    local url attendu obtenu
    # S_WIN_META : meme principe que S_BIN/S_LIB — n'existe que pour essayer ce
    # chemin avec une fausse archive, sans toucher a /usr (lecture seule).
    local meta="${S_WIN_META:-/usr/lib/s/windows}"
    url="$(cat "$meta/proton.url" 2>/dev/null)" || true
    attendu="$(cat "$meta/proton.sha512" 2>/dev/null)" || true
    if [ -z "$url" ] || [ -z "$attendu" ]; then
        echo "l'image ne porte ni proton.url ni proton.sha512" > "$S_PROTON_RACINE/.dernier-echec"
        return 1
    fi
    # --retry-all-errors : un reseau qui tousse ne doit pas perdre 600 Mo deja
    # tires. -C - reprend un telechargement coupe au meme endroit.
    if ! curl -fsSL --retry 5 --retry-delay 5 --retry-all-errors -C - \
            -o "$1" "$url" 2>"$S_PROTON_RACINE/.dernier-echec"; then
        return 1
    fi
    obtenu="$(sha512sum "$1" | cut -d' ' -f1)"
    if [ "$obtenu" != "$attendu" ]; then
        printf 'sha512 different de celui verifie a la construction\n  attendu %s\n  obtenu  %s\n' \
            "$attendu" "$obtenu" > "$S_PROTON_RACINE/.dernier-echec"
        rm -f "$1"
        return 1
    fi
    return 0
}

s_windows_deplier() {
    local version dest tmp archive
    version="$(s_windows_version)"
    dest="$S_PROTON_RACINE/$version"
    [ -x "$dest/files/bin/wineserver" ] && return 0
    mkdir -p "$S_PROTON_RACINE"
    tmp="$(mktemp -d "$S_PROTON_RACINE/.depliage-XXXXXX")" || return 1
    archive="$S_PROTON_ARCHIVE"
    if [ ! -f "$archive" ]; then
        archive="$tmp/proton.tar.gz"
        s_windows_telecharger_proton "$archive" || { rm -rf "$tmp"; return 1; }
    fi
    if tar xzf "$archive" -C "$tmp" \
       && [ -x "$tmp/$version/files/bin/wineserver" ]; then
        rm -rf "$dest"
        mv "$tmp/$version" "$dest" && rm -rf "$tmp"
        return $?
    fi
    rm -rf "$tmp"
    return 1
}

# ---------------------------------------------------------------------------
# LA CAPTURE — demander a Proton ce qu'il a decide
# ---------------------------------------------------------------------------
# On ne lit pas la sortie standard : pressure-vessel ne la fait pas remonter de
# facon fiable (mesure du 2026-08-26 : « umu-run /usr/bin/env » rend zero ligne
# avec un code 0, ce qui est le succes silencieux dans sa forme pure). On passe
# donc par un FICHIER, ecrit depuis l'interieur de Windows, dans le prefixe.
s_windows_capturer() {
    local brut="$S_WIN_PFX/drive_c/capture-env.txt" reprise
    rm -f "$brut"
    reprise="$(s_windows_pause)"

    # PROTON_USE_WOW64 : ON LUI DEMANDE L'ARBRE UNIFIE, MEME PRINCIPE QUE LE
    # RESTE DE CETTE FONCTION — pas une supposition, une decision de Proton.
    # Le tarball deja installe porte les deux arbres (files/bin/wine64, le
    # classique double 32+64 bits, ET files/bin-wow64/wine, un seul processus
    # 64 bits qui heberge le code Windows des deux architectures) : rien a
    # telecharger, juste un choix a lui faire dire. Mesure du 2026-08-29 sur
    # cette machine : WINELOADER *est* dans la capture reelle (« set » a
    # l'interieur du prefixe l'expose), donc ce drapeau se propage tout seul
    # jusqu'a s_windows_charger sans marqueur separe a inventer.
    #
    # EPROUVE SUR TROIS DES QUATRE LOGICIELS REELS DE CETTE MACHINE la meme
    # nuit : PURPLE (CefSharp, 32 bits), Ibo Player Pro (32 bits) et CAP
    # Player (32 bits) s'ouvrent et peignent normalement sous cet arbre.
    #
    # LE QUATRIEME, CURSOR, PLANTE — MAIS PAS A CAUSE DE CE DRAPEAU. Premiere
    # mesure sous wow64 : EXCEPTION_WINE_ASSERTION avant la moindre fenetre.
    # Hypothese ecrite trop vite : « wow64 est encore experimental sur ce
    # Proton ». REFUTEE dans la meme nuit — le MEME plantage, mot pour mot,
    # se reproduit sur l'arbre CLASSIQUE, drapeau absent :
    #
    #   0518:warn:seh:dispatch_exception EXCEPTION_WINE_ASSERTION …
    #   0518:err:seh:call_seh_handlers invalid frame …
    #   0518:err:seh:NtRaiseException Exception frame is not in stack limits
    #
    # Cursor sur ce Proton est donc casse independamment de wow64 — un
    # defaut preexistant, jamais vu avant faute d'avoir jamais ete lance
    # pour de vrai sur cette machine. Rien a faire ici pour ca ce soir ;
    # voir CLAUDE.md pour ce que ca ouvre comme chantier a part.
    # PROTON_USE_NTSYNC : demande la meme facon, pour le meme principe.
    # Sans effet si le Proton en place n'a pas le code ntsync (verifie sur
    # UMU-Proton-10.0-4 : aucune trace dans wineserver/ntdll.so) — mais
    # eprouve reel avec un Proton qui l'a : « ntsync: up and running. »
    # dans le journal, et wineserver/services.exe/svchost.exe avec de vrais
    # descripteurs ouverts sur /dev/ntsync (lsof), pas seulement le message.
    WINEPREFIX="$S_PREFIXE" \
    GAMEID="${GAMEID:-umu-0}" \
    UMU_LOG="${UMU_LOG:-warn}" \
    PROTONPATH="$(s_windows_proton)" \
    PROTON_USE_WOW64=1 \
    PROTON_USE_NTSYNC=1 \
        umu-run "$S_WIN_PFX/drive_c/windows/system32/cmd.exe" \
                /c 'set > C:\capture-env.txt' >/dev/null 2>&1

    s_windows_reprendre "$reprise"
    [ -s "$brut" ] || return 1

    # LE FILTRAGE N'EST PAS UNE PRECAUTION, C'EST UNE NECESSITE, et deux pieges
    # l'imposent — tous deux mesures sur la capture reelle du 2026-08-26 :
    #
    #   1. « set » vide l'environnement de WINDOWS, pas celui d'Unix. Le PATH
    #      qu'on y lit vaut « C:\windows\system32;C:\windows;... ». Le rejouer
    #      cote Linux remplacerait le PATH du systeme par un chemin Windows :
    #      plus aucune commande ne repondrait.
    #
    #   2. LD_LIBRARY_PATH contient des chemins qui N'EXISTENT QUE DANS LE
    #      CONTENEUR — /usr/lib/pressure-vessel/overrides/..., /ubuntu12_64/.
    #      Hors du conteneur ils ne designent rien.
    #
    # D'ou une liste blanche par prefixe de nom, et un nettoyage de
    # LD_LIBRARY_PATH qui ne garde que les dossiers qui existent vraiment.
    tr -d '\r' < "$brut" | awk -F= '
        /^(WINE|PROTON|DXVK_|VKD3D|MEDIACONV_|GST_)/ && $1 != "PATH" {
            nom = $1
            sub(/^[^=]*=/, "")
            if (nom == "LD_LIBRARY_PATH") next
            print nom "=" $0
        }
        /^LD_LIBRARY_PATH=/ {
            sub(/^LD_LIBRARY_PATH=/, "")
            n = split($0, morceaux, ":")
            garde = ""
            for (i = 1; i <= n; i++) {
                cmd = "test -d \"" morceaux[i] "\""
                if (system(cmd) == 0) garde = garde (garde == "" ? "" : ":") morceaux[i]
            }
            if (garde != "") print "LD_LIBRARY_PATH=" garde
        }
    ' > "$S_WIN_ENV"

    rm -f "$brut"
    # Sans la surcharge des DLL, la capture ne vaut rien : c'est ELLE qui fait
    # preferer DXVK au rendu interne de Wine. Une capture sans elle est une
    # capture ratee, et il vaut mieux le dire que la garder.
    grep -q '^WINEDLLOVERRIDES=' "$S_WIN_ENV" || { rm -f "$S_WIN_ENV"; return 1; }
    s_windows_version > "$S_WIN_VERSION"
    return 0
}

# ---------------------------------------------------------------------------
# Charger l'environnement capture
# ---------------------------------------------------------------------------
s_windows_charger() {
    local ligne nom
    [ -s "$S_WIN_ENV" ] || return 1
    while IFS= read -r ligne; do
        nom="${ligne%%=*}"
        [ -n "$nom" ] || continue
        export "$nom=${ligne#*=}"
    done < "$S_WIN_ENV"

    # Ce que la capture ne peut pas donner, parce que ca ne depend pas de
    # Proton mais de la facon dont on l'appelle.
    export WINEPREFIX="$S_WIN_PFX"

    # ELECTRON_RUN_AS_NODE — LE MYSTERE DE CURSOR, ET IL N'EN ETAIT PAS UN.
    #
    # MESURE SUR CETTE MACHINE, LE 2026-08-30 : Cursor.exe ne montrait jamais
    # de fenetre, sans une seule erreur, code de sortie 0, zero appel
    # CreateWindowEx/CreateProcess dans un journal WINEDEBUG complet. La
    # cause n'etait pas Wine, pas Proton, pas Cursor : c'est cette variable,
    # heritee de la session Claude Code elle-meme (VS Code, un Electron, la
    # pose pour ses propres sous-processus Node) qui faisait tourner
    # Cursor.exe comme un simple interprete Node — jamais l'application.
    #
    # « unset -u ELECTRON_RUN_AS_NODE » sur wine seul n'aurait pas suffi :
    # c'est ICI, au moment de composer l'environnement de TOUT lancement
    # Windows, qu'il faut la retirer — pas seulement pour Cursor, pour
    # n'importe quel futur logiciel Electron pose dans ce Windows, et pour
    # n'importe quelle session future qui testerait depuis un terminal
    # Claude Code plutot que depuis un vrai clic.
    unset ELECTRON_RUN_AS_NODE NODE_OPTIONS

    # WINELOADER VIENT DE LA CAPTURE, ET IL NE FAUT PLUS L'ECRASER.
    #
    # CE QUI ETAIT FAUX AVANT CE SOIR : ces deux lignes forcaient en dur
    # l'arbre classique (files/bin/wine64), APRES avoir charge la capture —
    # donc meme si Proton avait choisi l'arbre wow64 unifie pendant la
    # capture (voir PROTON_USE_WOW64 dans s_windows_capturer), ce chargement
    # l'ecrasait en silence. Le drapeau n'aurait jamais rien change a l'ecran.
    #
    # MESURE SUR CETTE MACHINE, PAS SUPPOSE : « set » a l'interieur du prefixe
    # expose bien WINELOADER (Proton le pose pour que Wine se retrouve
    # lui-meme), et le filtre de s_windows_capturer le garde deja (il
    # commence par « WINE »). Il ne reste donc a fournir que le repli, pour
    # une capture plus ancienne qui ne l'aurait pas.
    #
    # WINESERVER, LUI, N'EST JAMAIS DANS LA CAPTURE — mesure le 2026-08-29 :
    # « set » a l'interieur du prefixe ne l'expose pas, contrairement a
    # WINELOADER. On le derive donc du MEME dossier que WINELOADER, plutot
    # que de le figer separement sur l'arbre classique : les deux binaires
    # vivent toujours cote a cote, dans l'un ou l'autre arbre.
    #
    # « NON VIDE » NE SUFFIT PAS, ET C'EST UN DEUXIEME PIEGE TROUVE LA MEME
    # NUIT, en testant GE-Proton (wine-11) pour la piste ntsync. Sa capture
    # PORTE bien une ligne WINELOADER, mais sous forme d'un chemin NT
    # (« \??\X:\... ») — la « game drive » que Proton construit pour les
    # jeux Steam echoue a se batir hors d'une bibliotheque Steam
    # (« unable to use parent for game drive »), benin en soi, mais qui
    # laisse WINELOADER dans un format que bash ne peut pas executer. Un
    # simple test de vide l'aurait laisse passer tel quel. On verifie
    # maintenant qu'il s'agit d'un vrai fichier executable ; sinon, repli sur
    # s_windows_wine (« wine64 » d'abord, puis « wine » — voir sa note).
    #
    # ET SI RIEN N'EXISTE, ON ECHOUE — TROISIEME PIEGE, TROUVE LE 2026-09-18.
    # La version d'avant laissait WINELOADER vide et exportait quand meme
    # WINESERVER="$(dirname '')/wineserver", soit « ./wineserver » : le dossier
    # courant, ici le dossier personnel. Le serveur residant executait donc
    # /var/home/RyuRex/wineserver, code 127, et systemd le relancait sans fin —
    # exactement le cas d'une mise a jour d'image qui change la version de
    # Proton avant que quiconque ait redeplie la nouvelle. Un chemin fabrique a
    # partir d'une variable vide est le succes silencieux sous sa forme la plus
    # banale : il a l'air d'un chemin.
    if [ -z "${WINELOADER:-}" ] || [ ! -x "$WINELOADER" ]; then
        WINELOADER="$(s_windows_wine)" || { unset WINELOADER; return 1; }
        export WINELOADER
    fi
    export WINESERVER="$(dirname "$WINELOADER")/wineserver"
    export WINEDEBUG="${WINEDEBUG:--all}"

    # AUDIO VIA PIPEWIRE, PAS ALSA — et voici pourquoi cette ligne est ici.
    #
    # Wine choisit son pilote audio par WINEDLLOVERRIDES. Sans surcharge
    # explicite, il prend winealsa.drv — qui bypasse PipeWire et crée un flux
    # audio invisible au mixeur de S. L'utilisateur ne peut pas régler le volume
    # de chaque programme Windows indépendamment.
    #
    # GE-Proton11 porte winepulse.drv (mesuré : present dans files/lib/wine/
    # i386-windows/ ET x86_64-windows/). PipeWire expose une compatibilité
    # PulseAudio complète via /run/user/1000/pulse/native — aucun paquet
    # supplémentaire requis.
    #
    # On n'écrase pas WINEDLLOVERRIDES : la capture Proton la pose déjà avec
    # les surcharges DXVK/VKD3D. On ajoute en tête plutôt qu'écraser.
    #
    # PULSE_LATENCY_MSEC=60 : valeur mesurée sur le i5-8400T. En dessous de 60,
    # winepulse produit des craquements sur ce matériel ; au-dessus de 120, le
    # décalage audio devient perceptible dans les vidéos.
    if [ -S "${PULSE_RUNTIME_PATH:-/run/user/${UID:-1000}/pulse}/native" ] || \
       [ -S "/run/user/${UID:-1000}/pulse/native" ]; then
        local _dllo="${WINEDLLOVERRIDES:-}"
        if [[ "$_dllo" != *"winepulse"* ]]; then
            export WINEDLLOVERRIDES="winepulse.drv=b${_dllo:+;$_dllo}"
        fi
        export PULSE_LATENCY_MSEC="${PULSE_LATENCY_MSEC:-60}"
    fi

    # LE CACHE DE SHADERS, ET C'EST LA MOITIE DU MOT « BROUILLON ».
    # Sans cache persistant, DXVK recompile ses pipelines a chaque lancement :
    # l'image saccade les premieres secondes, a CHAQUE fois, et l'utilisateur
    # appelle ca « ca marche a moitie ». Le cache le paie une fois.
    mkdir -p "$S_WIN_CACHE/dxvk" "$S_WIN_CACHE/mesa"
    export DXVK_STATE_CACHE_PATH="$S_WIN_CACHE/dxvk"
    export MESA_SHADER_CACHE_DIR="$S_WIN_CACHE/mesa"
    export MESA_SHADER_CACHE_MAX_SIZE="${MESA_SHADER_CACHE_MAX_SIZE:-2G}"
    return 0
}

# ---------------------------------------------------------------------------
# LE RENDU DE WPF — et pourquoi il n'y a pas de bon reglage global
# ---------------------------------------------------------------------------
# LA DECOUVERTE DU 2026-08-26, ET ELLE COUPE DANS LES DEUX SENS.
#
# WPF dessine par Direct3D 9 (milcore). Quand ce chemin echoue sous Wine, la
# fenetre existe, elle a la bonne taille, et elle est NOIRE. WPF porte un
# interrupteur pour retomber en rendu logiciel :
#
#   HKCU\SOFTWARE\Microsoft\Avalon.Graphics  "DisableHWAcceleration" = 1
#
# Mesure, en comptant les couleurs distinctes d'une capture faite par kwin :
#
#                        materiel    logiciel
#   PURPLE (CefSharp)     1 couleur   3133 couleurs
#   PcBoostApp (WPF)      6426        17 couleurs   <-- POSE TROP COURTE, voir plus bas
#
# LA LIGNE DE PcBoostApp A ETE REPRISE LE 2026-08-26 AU MATIN, ET ELLE NE DIT
# PLUS CA. Meme programme, meme prefixe, capture a TRENTE secondes au lieu de
# cinq, fenetre de 1028x733 :
#
#                        total       zone centrale
#   rendu logiciel        8888        3308 couleurs
#   rendu materiel        9735        3492 couleurs
#
# La zone centrale PEINT en rendu logiciel. Le « 17 » etait une fenetre qui
# n'avait pas fini de se dessiner, pas un rendu qui echoue.
#
# CE QUI RESTE VRAI : PURPLE ne peint qu'en rendu logiciel, et ca n'a pas ete
# repris. Le reglage par programme garde donc son utilite pour lui. CE QUI
# N'EST PLUS ETABLI : qu'un reglage global casserait PcBoostApp. Les deux
# series n'ont pas ete prises sur la meme fenetre, leurs totaux ne se comparent
# pas ligne a ligne — la mesure qui trancherait est les deux modes a 5 s puis a
# 30 s dans une seule serie.
#
# Ce n'est pas DXVK non plus : force en WineD3D, PURPLE reste noir. C'est bien
# le chemin materiel de WPF lui-meme.
#
# La cle est globale a l'utilisateur — WPF ne connait pas de reglage par
# programme. On la pose donc JUSTE AVANT le lancement, selon ce que
# l'utilisateur a retenu pour ce programme-la. Deux programmes de modes
# differents lances a la meme seconde peuvent se marcher dessus ; c'est un cas
# rare, et le dire vaut mieux que le cacher.
S_WIN_RENDU="$S_ETAT/windows-rendu"

# CE QUI EST POSE EN CE MOMENT DANS LE REGISTRE. On le retient a cote, parce
# que relire le registre de Wine coute plus cher que de l'ecrire, et que ce
# chemin est celui de chaque lancement.
S_WIN_RENDU_ACTUEL="$S_ETAT/windows-rendu-actuel"

s_windows_rendu_pose() {
    local mode="$1" reg
    # ON N'ECRIT QUE SI CA CHANGE, MAIS ON COMPARE AU REGISTRE, PAS AU DEFAUT.
    #
    # LE DEFAUT QUE CECI CORRIGE : la premiere version n'ecrivait que si le mode
    # du programme differait de « materiel ». Or la cle est GLOBALE et garde ce
    # que le programme precedent y a laisse — apres PURPLE, qui demande le rendu
    # logiciel, PcBoostApp tournait en logiciel sans l'avoir demande. Vu sur la
    # machine le 2026-08-26 : sa zone centrale ne peignait pas.
    [ "$(cat "$S_WIN_RENDU_ACTUEL" 2>/dev/null)" = "$mode" ] && return 0

    # LE MARQUEUR NE SE POSE QUE SI L'ECRITURE A REUSSI — trouve le 2026-09-18.
    # La version d'avant ecrivait « mode pose » sans regarder le code de sortie
    # de regedit, alors que regedit tournait avec « >/dev/null 2>&1 » sur un
    # « wine64 » qui n'existe pas dans GE-Proton. Le registre ne changeait
    # jamais, le marqueur mentait a chaque lancement, et comme il ne differe
    # plus de la demande, plus rien ne retentait : la panne devenait permanente
    # et muette. Un marqueur qui affirme un etat doit etre ecrit APRES l'avoir
    # obtenu, jamais a cote.
    local wine
    wine="$(s_windows_wine)" || return 1
    reg="$(mktemp)" || return 1
    printf 'REGEDIT4

[HKEY_CURRENT_USER\\SOFTWARE\\Microsoft\\Avalon.Graphics]
"DisableHWAcceleration"=dword:0000000%s
' \
        "$([ "$mode" = logiciel ] && echo 1 || echo 0)" > "$reg"
    if WINEPREFIX="$S_WIN_PFX" WINEDEBUG=-all "$wine" regedit "$reg" >/dev/null 2>&1; then
        rm -f "$reg"
        printf '%s' "$mode" > "$S_WIN_RENDU_ACTUEL"
        return 0
    fi
    rm -f "$reg"
    echo "$(date -Is) rendu « $mode » : regedit a echoue ($wine)" \
        >> "${S_ETAT:-/tmp}/windows-repli.log" 2>/dev/null
    return 1
}

# Le mode retenu pour un programme donne, « materiel » par defaut.
s_windows_rendu_de() {
    local ident="$1"
    [ -f "$S_WIN_RENDU/$ident" ] && cat "$S_WIN_RENDU/$ident" || echo materiel
}

s_windows_rendu_retenir() {
    mkdir -p "$S_WIN_RENDU"
    printf '%s' "$2" > "$S_WIN_RENDU/$1"
}

# Un identifiant stable pour un programme, le meme que celui des lanceurs.
s_windows_ident() {
    printf 's-windows-%s' "$(printf '%s' "$1" | sha256sum | cut -c1-12)"
}

# ---------------------------------------------------------------------------
# Le serveur resident
# ---------------------------------------------------------------------------
# On demande a systemd plutot que de lancer le serveur nous-memes, et ce n'est
# pas de la ceremonie : un wineserver demarre depuis un script meurt avec le
# groupe de processus de ce script. Mesure du 2026-08-26 : lance a la main avec
# « -p », il servait trois lancements a 0,24 s puis disparaissait entre deux
# commandes. Une unite utilisateur, elle, survit a son lanceur — c'est la seule
# facon d'obtenir un serveur qui tient toute la session.
s_windows_serveur_vivant() {
    pgrep -u "$(id -u)" -x wineserver >/dev/null 2>&1
}

# LE CONTENEUR ET LE SERVEUR RESIDENT NE PEUVENT PAS COHABITER.
#
# MESURE DU 2026-08-26, ET ELLE A FAILLI PASSER INAPERCUE. PcBoostApp lance par
# umu-run pendant que le serveur resident tournait : AUCUNE FENETRE apres
# soixante secondes, aucun message d'erreur, et un code de sortie qui ne dit
# rien. Le meme lancement, serveur arrete, ouvre sa fenetre en cinq secondes.
#
# La cause est le verrou : Proton prend « pfx.lock » et suppose qu'il possede
# le prefixe. Un wineserver deja en place le lui refuse, et il abandonne en
# silence.
#
# CE QUE CA AURAIT COUTE SANS CETTE MESURE : le filet de secours de
# s-ouvrir-exe — celui qui rejoue par umu-run quand le chemin direct echoue —
# aurait echoue lui aussi, en silence, exactement dans le cas ou l'utilisateur
# compte dessus. Un filet qui ne rattrape rien est pire qu'aucun filet : il
# donne l'illusion d'un recours.
#
# D'ou cette paire. Tout ce qui passe par umu-run l'encadre.
s_windows_pause() {
    # « activating » COMPTE COMME ACTIVE. « systemctl is-active --quiet » ne
    # rend 0 que pour « active » : une unite en plein demarrage — ou coincee
    # dans sa boucle de redemarrage, comme le 2026-09-18 — passait pour arretee,
    # et umu-run partait alors pendant qu'elle tentait encore de tenir le
    # prefixe. Le meme verrou « pfx.lock » que ce bloc existe pour eviter.
    case "$(systemctl --user is-active s-windows.service 2>/dev/null)" in
        active|activating|reloading)
            systemctl --user stop s-windows.service 2>/dev/null
            printf '1'
            ;;
        *)
            s_windows_serveur_vivant && { "${WINESERVER:-$(s_windows_proton)/files/bin/wineserver}" -k 2>/dev/null; printf '1'; return; }
            printf '0'
            ;;
    esac
    # Le serveur ecrit le registre en sortant : sans cette attente, la capture
    # ou l'installation qui suit lirait un registre d'avant.
    local i
    for i in $(seq 20); do s_windows_serveur_vivant || break; sleep 0.25; done
}

s_windows_reprendre() {
    [ "${1:-0}" = "1" ] || return 0
    systemctl --user start s-windows.service 2>/dev/null || true
}

s_windows_serveur() {
    s_windows_serveur_vivant && return 0
    systemctl --user start s-windows.service 2>/dev/null || return 1
    # Le serveur repond en moins d'une seconde ; on lui en laisse dix, et on
    # VERIFIE au lieu de dormir un temps fixe en esperant.
    local i
    for i in $(seq 40); do
        s_windows_serveur_vivant && return 0
        sleep 0.25
    done
    return 1
}

# ---------------------------------------------------------------------------
# « Est-ce que Windows s'est calme ? » — ce qui remplace wineserver -w
# ---------------------------------------------------------------------------
# ON NE PEUT PLUS APPELER « wineserver -w » : il attend que le SERVEUR sorte, et
# le notre est fait pour ne jamais sortir. L'appeler ici bloquerait pour
# toujours — le correctif aurait cree une panne pire que celle qu'il repare.
#
# La vraie question n'a jamais ete « le serveur est-il sorti » mais « le
# programme a-t-il fini d'ecrire ». Un installateur Windows pose ses raccourcis
# dans ses dernieres secondes, apres que son processus principal est sorti :
# c'est pour ca que VLC, installe le 2026-08-23, n'apparaissait nulle part.
#
# On compte donc les processus du prefixe qui ne sont PAS des services
# permanents. Sous Wine, un programme Windows est un processus Linux ordinaire
# dont l'environnement porte WINEPREFIX : la question se repond du dehors, sans
# rien demander a Wine.
s_windows_calme() {
    local pid comm reste=0
    for pid in $(pgrep -u "$(id -u)" . 2>/dev/null); do
        [ -r "/proc/$pid/environ" ] || continue
        grep -qz -e "^WINEPREFIX=$S_WIN_PFX" -e "^WINEPREFIX=$S_PREFIXE" \
             "/proc/$pid/environ" 2>/dev/null || continue
        comm="$(cat "/proc/$pid/comm" 2>/dev/null)"
        case " $S_WIN_SERVICES " in
            *" $comm "*) continue ;;
        esac
        reste=1
        break
    done
    [ "$reste" -eq 0 ]
}

s_windows_attendre_calme() {
    local limite="${1:-25}" i
    for i in $(seq "$((limite * 2))"); do
        s_windows_calme && return 0
        sleep 0.5
    done
    return 1
}
