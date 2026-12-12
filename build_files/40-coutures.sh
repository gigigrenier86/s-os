#!/usr/bin/bash
# Les coutures : ce qui relie un double-clic au monde qui sait l'ouvrir.
#
# Aucun moteur n'est ajoute ici — umu-run, distrobox, flatpak et waydroid sont
# deja dans la base. Ce qui manquait, ce sont les gestes : quatre formats de
# fichier n'avaient AUCUN gestionnaire, et le .deb s'ouvrait dans l'archiveur.
set -euo pipefail
echo "=== 40-coutures : les gestes qui manquaient ==="

# Le bit d'execution ne survit pas a un depot clone sous Windows. On le repose
# ici plutot que de dependre de ce que git a bien voulu enregistrer.
chmod 0755 /usr/bin/s-monde /usr/bin/s-ouvrir-* /usr/bin/s-menu-windows \
           /usr/bin/s-android /usr/bin/s-android-lancer /usr/bin/s-play-store \
           /usr/bin/s-diagnostic /usr/bin/s-nettoyer \
           /usr/bin/s-magasin-android /usr/bin/s-web /usr/bin/s-iptv

# --- Un magasin de secours, a provenance certaine ---------------------------
# Le Play Store arrive avec l'image GAPPS de Waydroid, telechargee au premier
# usage. F-Droid est pose en plus : c'est la seule boutique Android dont l'APK
# ait une URL stable et verifiable, et elle sert si Google refuse l'appareil.
#
# ON ENUMERE LES NOEUDS, ON NE TIRE PAS AU SORT. Releve le 2026-08-28 : une
# construction a echoue sur « SSL certificate has expired », l'horloge de la
# machine etant saine (NTP) — f-droid.org repond derriere SIX adresses (trois
# v4, trois v6), et ce jour-la UNE SEULE portait un certificat a jour. Deux
# correctifs plus faibles ont ete mesures et rejetes avant celui-ci :
#
#   1. « --retry-all-errors » etend le retry de curl aux echecs TLS — sans
#      lui, l'echec de verification n'est meme pas rejoue. NECESSAIRE, pas
#      suffisant : neuf tentatives D'UN MEME appel curl ont toutes echoue
#      IDENTIQUEMENT en onze secondes, preuve qu'un seul processus garde sa
#      resolution pour toute la duree de ses propres retries.
#   2. Une boucle de VINGT PROCESSUS SEPARES, chacun forcant une resolution
#      neuve — mieux, mais toujours un tirage au sort : dix-sept echecs de
#      suite mesures dans la foulee, avec un seul noeud bon sur six, cela
#      reste possible (0,83^17 ≈ 5 %) et ferait echouer la construction pour
#      rien.
#
# Enumerer avec « getent ahosts » et essayer CHAQUE adresse une fois avec
# « --resolve » ne laisse rien au hasard : si un noeud a jour existe parmi
# les resolus, cette fonction le trouve — les noeuds injoignables ou au
# certificat perime echouent en quelques secondes, mesure a l'appui. LE
# NOEUD SAIN, LUI, PEUT ETRE LENT : mesure le meme jour, 12,4 Mo en deux
# minutes sur le seul noeud a jour trouve. « --max-time » est donc large —
# il borne un noeud mort, pas un noeud qui livre juste doucement.
telecharger_avec_reprises() {
    local url="$1" sortie="$2" hote ip
    hote="$(printf '%s' "$url" | sed -E 's#^[a-z]+://([^/]+)/.*#\1#')"
    for ip in $(getent ahosts "$hote" 2>/dev/null | awk '{print $1}' | sort -u); do
        if curl -fsSL --max-time 240 --resolve "${hote}:443:${ip}" -o "$sortie" "$url" 2>/dev/null; then
            echo "  $hote : recupere via $ip"
            return 0
        fi
    done
    # Aucune des adresses enumerees n'a repondu : un dernier essai ordinaire,
    # au cas ou le DNS aurait deja change depuis le premier « getent ».
    curl -fsSL --max-time 240 -o "$sortie" "$url"
}

install -d /usr/share/s/apk
telecharger_avec_reprises https://f-droid.org/F-Droid.apk /usr/share/s/apk/fdroid.apk \
    || { echo "ECHEC : F-Droid.apk injoignable apres vingt tentatives" >&2; exit 1; }

# ET ON VERIFIE LA SIGNATURE, PARCE QUE « TEST -S » N'EN EST PAS UNE.
#
# CE QUE CETTE LIGNE REPARE, RELEVE LE 2026-08-26. Jusqu'ici ce fichier se
# contentait de « test -s » — non vide. Vingt lignes plus loin, dans le meme
# depot, 41-windows.sh verifie le sha512 de Proton et SORT EN ECHEC s'il
# differe. Deux telechargements, deux poids et mesures, et le commentaire de
# celui-ci affirmait que l'URL etait « verifiable » alors que rien ne la
# verifiait. La provenance n'est pas la signature.
#
# CE QU'ON VERIFIE, ET AVEC QUOI. F-Droid publie une signature PGP detachee a
# cote de son APK, et documente ses empreintes :
#
#   https://f-droid.org/en/docs/Release_Channels_and_Signing_Keys/
#     cle primaire  37D2 C987 89D8 3119 4839 4E3E 41E7 044E 1DBA 2E89
#     sous-cle      802A 9799 0161 1234 6E1F EFF4 7A02 9E54 DD5D CE7A
#
# C'est la SOUS-CLE qui signe l'APK — verifie le 2026-08-26 en lisant les
# paquets de la signature elle-meme. La cle publique est POSEE DANS LE DEPOT
# (build_files/cles/f-droid.asc), pas telechargee : une cle prise sur le meme
# hote que le fichier qu'elle valide ne prouve rien de plus que l'hote.
# Recuperee de keys.openpgp.org et confrontee aux empreintes ci-dessus.
#
# gpgv plutot que gpg : il ne fait QUE verifier, ne cree aucun trousseau, et
# n'a aucune notion de confiance a configurer. Il vient de « gnupg2-verify »,
# present dans l'image de base — S ne l'installe pas.
#
# EPROUVE DANS LES DEUX SENS le 2026-08-26 : signature valide -> code 0 ; un
# seul octet change dans l'APK -> code 1. Un controle qui ne sait pas echouer
# n'est pas un controle.
CLE_FDROID_ATTENDUE=802A9799016112346E1FEFF47A029E54DD5DCE7A
telecharger_avec_reprises https://f-droid.org/F-Droid.apk.asc /tmp/fdroid.apk.asc \
    || { echo "ECHEC : F-Droid.apk.asc injoignable apres vingt tentatives" >&2; exit 1; }

# AUCUN APPEL A « gpg » ICI, ET C'EST UNE CORRECTION PAYEE PAR UNE CONSTRUCTION.
#
# La premiere version de ce controle appelait « gpg --dearmor » et
# « gpg --show-keys ». La construction a echoue a 426 s sur 517 — pile sur cette
# couche, la derniere. La cause n'etait pas la verification : c'est que gpg cree
# son dossier « ~/.gnupg » au premier appel, que « /root » est un LIEN vers
# « var/roothome » sur un systeme ostree, et que ce RUN se termine par
# « ostree container commit », qui refuse du contenu dans /var.
#
# Un outil parfaitement innocent, une verification juste, et une image qui ne se
# construit plus — parce qu'un dossier de travail est tombe dans le seul endroit
# que cette couche doit laisser vide.
#
# gpgv suffit et ne cree rien : il ne fait QUE verifier, avec le trousseau
# qu'on lui donne. Le trousseau est donc pose dans le depot en forme BINAIRE
# (build_files/cles/f-droid.gpg), ce qui supprime le « --dearmor ». GNUPGHOME
# est malgre tout deroute vers /tmp — monte en tmpfs pour ce RUN, donc jamais
# dans l'image — au cas ou une version future de gpgv voudrait ecrire.
#
# Pour relire ou refaire ce trousseau, sur une machine de travail et non ici :
#   gpg --show-keys build_files/cles/f-droid.gpg
#   curl -fsSL 'https://keys.openpgp.org/vks/v1/by-fingerprint/37D2C98789D8311948394E3E41E7044E1DBA2E89' \
#     | gpg --dearmor > build_files/cles/f-droid.gpg
export GNUPGHOME=/tmp/gnupg
install -d -m 700 "$GNUPGHOME"

# L'EMPREINTE EST VERIFIEE SUR LA SORTIE DE gpgv LUI-MEME, et pas a cote : une
# signature valide faite par une AUTRE cle passerait un controle qui se
# contenterait du code de retour. On exige les deux.
if ! gpgv --keyring /ctx/build_files/cles/f-droid.gpg \
          /tmp/fdroid.apk.asc /usr/share/s/apk/fdroid.apk > /tmp/fdroid-verdict 2>&1; then
    cat /tmp/fdroid-verdict >&2
    echo "ECHEC : la signature de F-Droid.apk ne verifie pas." >&2
    exit 1
fi
if ! grep -q "key ${CLE_FDROID_ATTENDUE}" /tmp/fdroid-verdict; then
    cat /tmp/fdroid-verdict >&2
    echo "ECHEC : signature valide, mais faite par une autre cle que celle attendue." >&2
    exit 1
fi
rm -rf /tmp/fdroid.apk.asc /tmp/fdroid-verdict "$GNUPGHOME"
unset GNUPGHOME
echo "  F-Droid : $(stat -c%s /usr/share/s/apk/fdroid.apk) octets, signature verifiee"

# --- Les types que Windows connait et que Linux ignore ----------------------
# .AppImage et .msi n'ont pas de type declare sur une Fedora nue : sans cela,
# aucune association n'est possible et le double-clic ne peut rien faire.
# Le fichier de types (files/usr/share/mime/packages/s-formats.xml) est pose
# par COPY. On ne fait ici que reconstruire les index qui en dependent.
test -s /usr/share/mime/packages/s-formats.xml || { echo "ECHEC : s-formats.xml absent." >&2; exit 1; }

# --- Qui ouvre quoi ---------------------------------------------------------
# /etc/xdg vaut pour tous les comptes et se laisse surcharger par l'utilisateur :
# c'est le bon etage pour un defaut, et le seul qui survive a une mise a jour.
# Les associations elles-memes sont un fichier statique, pose par COPY :
# files/etc/xdg/mimeapps.list. Un defaut est de la donnee, pas du code.
test -s /etc/xdg/mimeapps.list || { echo "ECHEC : mimeapps.list absent." >&2; exit 1; }

# --- Telechargements de S Web — video, acceleration, torrent ---------------
# 2026-09-18. Voir build_files/51-telechargements.sh pour le pourquoi des
# trois outils. Ici, seulement ce que ce fichier-ci peut verifier : ce que
# COPY files/ / a depose, apres que 51-telechargements.sh (qui tourne AVANT
# le COPY) a pose les paquets eux-memes.
test -s /usr/bin/s-telecharger \
    || { echo "ECHEC : s-telecharger absent — le signet de S Web n'ouvrirait rien." >&2; exit 1; }
test -x /usr/bin/s-telecharger \
    || { echo "ECHEC : s-telecharger n'est pas executable." >&2; exit 1; }
bash -n /usr/bin/s-telecharger \
    || { echo "ECHEC : s-telecharger contient une erreur de syntaxe." >&2; exit 1; }
test -s /usr/share/applications/s-telecharger.desktop \
    || { echo "ECHEC : s-telecharger.desktop absent." >&2; exit 1; }
grep -q '^MimeType=x-scheme-handler/s-telecharger;$' /usr/share/applications/s-telecharger.desktop \
    || { echo "ECHEC : s-telecharger.desktop ne declare plus son propre protocole." >&2; exit 1; }
grep -q '^x-scheme-handler/s-telecharger=s-telecharger.desktop$' /etc/xdg/mimeapps.list \
    || { echo "ECHEC : le signet de telechargement n'est plus associe." >&2; exit 1; }
grep -q '^x-scheme-handler/magnet=org.qbittorrent.qBittorrent.desktop$' /etc/xdg/mimeapps.list \
    || { echo "ECHEC : les liens magnet ne sont plus associes a qBittorrent." >&2; exit 1; }
grep -q '^application/x-bittorrent=org.qbittorrent.qBittorrent.desktop$' /etc/xdg/mimeapps.list \
    || { echo "ECHEC : les .torrent ne sont plus associes a qBittorrent." >&2; exit 1; }
grep -q "s-telecharger:" /usr/share/s/web/demarrage.html \
    || { echo "ECHEC : le signet a disparu de la page de demarrage de S Web." >&2; exit 1; }
echo "  telechargements : s-telecharger pose, magnet/.torrent vers qBittorrent"

update-mime-database /usr/share/mime >/dev/null 2>&1 || true
update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
# Le logo s-logo entre par COPY dans hicolor, et os-release y fait reference
# depuis 35-identite.sh — qui tourne AVANT le COPY et ne peut donc pas le
# verifier lui-meme. L'assertion vit ici. Sans cache reconstruit, une icone
# nouvelle peut rester invisible jusqu'a la prochaine reindexation.
test -s /usr/share/icons/hicolor/256x256/apps/s-logo.png || { echo "ECHEC : s-logo.png absent." >&2; exit 1; }
# Le filigrane de l'ecran d'amorcage (816 px, halo inclus) est un fichier a
# part de l'icone 256 px depuis le 2026-08-30 — voir 43-amorcage.sh. Meme
# raison de le verifier ici : 43-amorcage.sh tourne avant le COPY.
test -s /usr/share/s/marque/s-logo-amorcage.png || { echo "ECHEC : le filigrane d'amorcage est absent." >&2; exit 1; }
# Meme raison pour le fond d'ecran : 35-identite.sh le declare par defaut
# avant que le COPY ne le pose — c'est ici qu'on verifie qu'il est bien la.
test -s /usr/share/wallpapers/FoudreGelee/contents/images/3840x2160.png || { echo "ECHEC : Foudre gelee absente." >&2; exit 1; }
test -s /usr/share/wallpapers/FoudreGelee/metadata.json || { echo "ECHEC : metadata.json de Foudre gelee absent." >&2; exit 1; }
gtk-update-icon-cache -f /usr/share/icons/hicolor >/dev/null 2>&1 || true

# --- Controle : rien ne doit avoir atterri hors de /usr et /etc -------------
# Sur un systeme ostree, /var et /opt ne sont PAS transportes par l'image :
# un fichier pose la disparait, et l'image part vide sans que rien n'echoue.
if find /var /opt -maxdepth 3 -name 's-*' -o -maxdepth 3 -name 'fdroid.apk' 2>/dev/null | grep -q .; then
    echo "ECHEC : une couture a ete posee hors de /usr et /etc." >&2; exit 1
fi

echo "  associations posees : $(grep -c '=' /etc/xdg/mimeapps.list) types"

# --- LE DOSSIER PARTAGE : la couture que le carnet reclamait -----------------
# « Les coutures n'existent pas : menu unique, dossier partage entre les trois
# mondes, presse-papiers commun. C'est ce qui ferait de S autre chose qu'une
# Bazzite avec des logiciels en plus. » — LISEZ-MOI.md, depuis le 2026-08-20.
#
# Le menu unique existait deja (Constellation, plus s-menu-windows et les
# .desktop que Waydroid pose pour ses applications). Le dossier partage, non.
# Il existe maintenant : un seul dossier, trois noms.
chmod 0755 /usr/bin/s-partage
bash -n /usr/bin/s-partage
echo "  s-partage     : syntaxe analysee"

test -s /usr/lib/systemd/system/s-partage.service \
    || { echo "ECHEC : s-partage.service absent." >&2; exit 1; }
systemctl enable s-partage.service
systemctl is-enabled s-partage.service >/dev/null \
    || { echo "ECHEC : s-partage.service n'est pas active." >&2; exit 1; }
echo "  s-partage     : service active (apres le conteneur Android)"

# LA LETTRE P: A DEMENAGE, ET CETTE VERIFICATION AVEC ELLE — 2026-08-26.
#
# La creation du prefixe est passee de s-ouvrir-exe a « s-windows --preparer »
# quand le Windows de S est devenu une session residente. Le controle qui vivait
# ici cherchait « s-partage » dans s-ouvrir-exe ; il aurait CONTINUE DE PASSER,
# parce qu'il reste une phrase de commentaire qui nomme s-partage dans ce
# fichier — sans qu'aucun appel n'y soit plus.
#
# C'est le meme piege que le garde-fou de plasma_waitforname, ecrit la veille :
# une verification qui lit de la documentation et croit lire du code. Elle est
# donc reecrite dans 41-windows.sh, ancree sur l'APPEL et non sur le mot.


# --- LES LIENS QUE WINDOWS ENREGISTRE ---------------------------------------
# Un logiciel Windows moderne se connecte en renvoyant vers
# « monappli://callback?token=... ». Il inscrit ce protocole dans le registre
# DU PREFIXE ; Linux ne le lit pas, et le retour de connexion tombe dans le
# vide. Mesure du 2026-08-24 : c'est ce qui rendait Cursor inutilisable — on
# cliquait « Login », il ne se passait rien, et le journal repetait
# « Authorization omitted: no access token » toutes les trente secondes.
chmod 0755 /usr/bin/s-lien-windows
bash -n /usr/bin/s-lien-windows
python3 -m py_compile /usr/lib/s/registre.py
rm -rf /usr/lib/s/__pycache__ 2>/dev/null || true
echo "  s-lien-windows : syntaxe analysee"

# Le lecteur de registre a deja echoue deux fois sur l'echappement de Wine :
# on l'eprouve sur un registre fabrique plutot que d'esperer.
python3 - <<'ESSAI'
import sys, tempfile, os
sys.path.insert(0, "/usr/lib/s")
import registre
d = tempfile.mkdtemp()
open(os.path.join(d, "user.reg"), "w", encoding="utf-8").write(
    '[Software\\\\Classes\\\\essai] 1787620468\n'
    '@="URL:essai"\n'
    '"URL Protocol"=""\n\n'
    '[Software\\\\Classes\\\\essai\\\\shell\\\\open\\\\command] 1787620468\n'
    '@="\\"C:\\\\Program Files\\\\App\\\\App.exe\\" --open-url -- \\"%1\\""\n\n'
    '[Software\\\\Classes\\\\App.txt] 1787620447\n'
    '@="Fichier texte"\n'
)
p = registre.protocoles(d)
assert list(p) == ["essai"], "protocoles trouves : %r" % p
assert p["essai"] == '"C:\\Program Files\\App\\App.exe" --open-url -- "%1"', p["essai"]
print("  registre.py    : protocole extrait, type de fichier ecarte")
ESSAI

test -s /usr/lib/systemd/user/s-session.target \
    || { echo "ECHEC : s-session.target absente — le portail XDG ne demarrerait jamais." >&2; exit 1; }
grep -q 'BindsTo=graphical-session.target' /usr/lib/systemd/user/s-session.target \
    || { echo "ECHEC : s-session.target ne tire pas graphical-session.target." >&2; exit 1; }
grep -q 's-session.target' /usr/bin/s-coquille \
    || { echo "ECHEC : la coquille ne leve pas la session graphique." >&2; exit 1; }
grep -qF 'KDE_SESSION_VERSION' /usr/bin/s-session \
    || { echo "ECHEC : s-session ne pose pas KDE_SESSION_VERSION — xdg-open ouvrirait les liens des programmes Windows dans le vide (kfmclient absent)." >&2; exit 1; }
grep -qF 'KDE_SESSION_VERSION' /usr/bin/s-coquille \
    || { echo "ECHEC : s-coquille ne transmet pas KDE_SESSION_VERSION a systemd." >&2; exit 1; }
test -x /usr/bin/kde-open \
    || { echo "ECHEC : kde-open absent — c'est lui qu'xdg-open appelle avec KDE_SESSION_VERSION=6." >&2; exit 1; }
echo "  session systemd : s-session.target -> graphical-session.target -> portail XDG"

# RecompLauncher natif (54-recomplauncher.sh) : posé AVANT les scripts qui effacent
# ou masquent des lanceurs (37, 53) — on verifie ici, en fin de construction, qu'aucun
# ne l'a emporte, et que son lanceur n'est pas dedouble par celui du .deb.
test -x /usr/bin/recomplauncher \
    || { echo "ECHEC : /usr/bin/recomplauncher absent en fin de construction." >&2; exit 1; }
test -s /usr/share/applications/recomplauncher.desktop \
    || { echo "ECHEC : lanceur de RecompLauncher absent en fin de construction." >&2; exit 1; }
test ! -e /usr/share/applications/RecompLauncher.desktop \
    || { echo "ECHEC : deux lanceurs RecompLauncher (celui du .deb n'aurait pas du etre pose)." >&2; exit 1; }
grep -qF 'RecompLauncher (Windows)' /usr/bin/s-menu-windows \
    || { echo "ECHEC : s-menu-windows ne distingue plus RecompLauncher (Windows) du natif — deux entrees identiques au menu." >&2; exit 1; }
echo "  RecompLauncher  : natif, un seul lanceur"

# LE MOTIF A DU SUIVRE L'APPEL, ET NE PAS L'AVOIR FAIT A COUTE UNE CONSTRUCTION.
#
# Ce controle cherchait « s-lien-windows --recenser ». Le geste reecrit appelle
# desormais « "$S_GESTES/s-lien-windows" --recenser » — avec un GUILLEMET
# FERMANT entre le nom et l'option. La sous-chaine n'existe plus, et la
# construction du 2026-08-26 a 03 h 56 est tombee la.
#
# J'avais raisonne que le motif matcherait quand meme. C'est une supposition,
# pas une mesure, et c'est precisement ce que ce carnet interdit. Le rejeu qui
# aurait du l'attraper ne rejouait que le bloc AJOUTE, jamais le fichier entier.
#
# D'ou grimoire/construction-eprouver-les-motifs.sh : il rejoue TOUS les
# controles par motif de TOUS les scripts contre les fichiers que l'image
# livrera vraiment. Deux secondes, au lieu de quarante minutes de construction.
grep -qE '^\s*"\$S_GESTES/s-lien-windows" --recenser' /usr/bin/s-ouvrir-exe \
    || { echo "ECHEC : s-ouvrir-exe ne recense pas les protocoles." >&2; exit 1; }
echo "  s-ouvrir-exe    : recense les protocoles apres chaque execution"

# LES PROGRAMMES TAURI / WEBVIEW2 S'OUVRENT, OU NON, SELON UN SEUL APPEL.
# Mesure du 2026-11-03 : RecompLauncher sortait en « code 5 » treize fois sur
# treize — wry appelle RevokeDragDrop sur des fenetres du processus de WebView2,
# Wine ne refuse pas comme Windows et plante sur un pointeur etranger.
# corriger_webview2.py neutralise cet appel dans le programme, a chaque
# lancement. Sans ce controle, le geste pourrait disparaitre de s-ouvrir-exe sans
# qu'aucune construction ne le dise — et la panne reviendrait muette.
python3 -m py_compile /usr/lib/s/corriger_webview2.py
rm -rf /usr/lib/s/__pycache__ 2>/dev/null || true
grep -qE '^\s*_w_dit="\$\(python3 -I "\$_w_py/corriger_webview2.py"' /usr/bin/s-ouvrir-exe \
    || { echo "ECHEC : s-ouvrir-exe n'appelle plus corriger_webview2.py." >&2; exit 1; }
python3 -I /ctx/build_files/verifier-webview2.py /usr/lib/s/corriger_webview2.py >/dev/null
echo "  s-ouvrir-exe    : corrige RevokeDragDrop des programmes WebView2 (verifie sur un PE fabrique)"

# ---------------------------------------------------------------------------
# LE WINDOWS DE S EST UNE SESSION, PAS UN LANCEUR — 2026-08-26
# ---------------------------------------------------------------------------
# Mesure sur la machine de l'utilisateur, avec preuve d'ecriture a chaque coup :
#
#   « cmd /c exit » par umu-run            4,53 a 5,12 s, A CHAQUE FOIS
#   wine direct, 1er de la session         1,37 s
#   wine direct, lancements suivants       0,109 s  (huit mesures, ecart 0,004)
#
# CES CONTROLES SONT ICI ET NON DANS 41-windows.sh, ET C'EST UN CORRECTIF.
# Ils y etaient, et la construction du 2026-08-26 a 03 h 37 a echoue pour ca :
# 41-windows.sh tourne a la ligne 63 du Containerfile, « COPY files/ / » a la
# ligne 84. Aucun geste de S n'existe encore a cette etape — le chmod echouait
# sur un fichier absent. Une verification doit s'executer APRES ce qu'elle
# verifie, et c'est exactement ce que dit le commentaire de 36-constellation.
chmod 0755 /usr/bin/s-windows /usr/bin/s-ouvrir-exe /usr/bin/s-menu-windows
bash -n /usr/bin/s-windows
bash -n /usr/bin/s-ouvrir-exe
bash -n /usr/bin/s-menu-windows
bash -n /usr/lib/s/windows.sh
bash -n /usr/lib/s/icone-exe.sh
python3 -m py_compile /usr/lib/s/polices.py
rm -rf /usr/lib/s/__pycache__ 2>/dev/null || true
echo "  s-windows      : syntaxe analysee"

# --- LE SERVEUR RESIDENT ----------------------------------------------------
test -s /usr/lib/systemd/user/s-windows.service \
    || { echo "ECHEC : s-windows.service absent — le Windows de S renaitrait a chaque .exe." >&2; exit 1; }
systemctl --global enable s-windows.service
test -L /etc/systemd/user/s-session.target.wants/s-windows.service \
    || { echo "ECHEC : s-windows.service n'est pas tire par s-session.target." >&2; exit 1; }
echo "  s-windows.service : resident, tire par s-session.target"
# winebus (le pilote des manettes) ne demarre pas toujours tout seul dans le
# serveur resident (releve du 2026-11-06) : l'amorce doit le demarrer s'il manque.
grep -qF 'sc start winebus' /usr/bin/s-windows \
    || { echo "ECHEC : s-windows --amorcer ne demarre plus winebus — les manettes ne seraient plus vues par Windows." >&2; exit 1; }
echo "  s-windows --amorcer : demarre winebus (manettes) s'il est arrete"

# LES TROIS INVARIANTS DU 2026-09-18 — chacun est une panne muette qui a ete
# vue sur la machine, et qu'aucune construction n'aurait attrapee.
#
# 1. L'unite ne demarre que si le Windows est pret POUR CETTE VERSION de Proton.
#    Sans cette condition, une mise a jour d'image qui change la version faisait
#    redemarrer le serveur a l'infini (62 tours en 16 minutes), invisible dans
#    « systemctl --failed ».
grep -q '^ExecCondition=/usr/bin/s-windows --pret$' /usr/lib/systemd/user/s-windows.service \
    || { echo "ECHEC : s-windows.service ne teste plus « s-windows --pret » — une mise a jour de Proton le ferait boucler." >&2; exit 1; }
grep -q '^if \[ "\${1:-}" = "--pret" \]' /usr/bin/s-windows \
    || { echo "ECHEC : s-windows ne connait plus --pret, que l'unite appelle." >&2; exit 1; }
grep -q '^StartLimitBurst=' /usr/lib/systemd/user/s-windows.service \
    || { echo "ECHEC : s-windows.service n'a plus de limite de redemarrage — une panne persistante tournerait a vide." >&2; exit 1; }
# 2. Le binaire « wine » se cherche par UNE fonction. « wine64 » n'existe pas dans
#    GE-Proton11 : trois appels le figeaient en dur, echouaient en silence, et le
#    premier ecrivait quand meme son marqueur « mode pose ».
grep -q '^s_windows_wine()' /usr/lib/s/windows.sh \
    || { echo "ECHEC : s_windows_wine() a disparu de windows.sh." >&2; exit 1; }
if grep -hv '^[[:space:]]*#' /usr/bin/s-windows /usr/lib/s/windows.sh \
        | grep -q 'files/bin/wine64'; then
    echo "ECHEC : « files/bin/wine64 » est ecrit en dur hors de s_windows_wine — il n'existe pas dans GE-Proton11." >&2
    exit 1
fi
# 3. Le depliage de Proton ne doit jamais laisser un dossier PARTIEL sous son vrai
#    nom : un depliage coupe (redemarrage en cours de route) etait pris pour un
#    Proton valide, et chaque lancement echouait ensuite sans explication.
grep -q '\.depliage-XXXXXX' /usr/lib/s/windows.sh \
    || { echo "ECHEC : s_windows_deplier ne deplie plus a cote avant d'echanger — un depliage coupe laisserait un Proton partiel." >&2; exit 1; }
# 4. Proton ne vit plus dans l'image : elle ne porte que de quoi le retelecharger,
#    et le verifier. Sans proton.url ou proton.sha512, le premier .exe d'une
#    machine neuve n'aurait rien a telecharger ; avec l'archive de retour, on
#    repayerait 570 Mo par installation sans que rien ne le dise.
for f in proton.version proton.url proton.sha512; do
    test -s "/usr/lib/s/windows/$f" \
        || { echo "ECHEC : /usr/lib/s/windows/$f absent — s_windows_deplier ne saurait pas retelecharger Proton." >&2; exit 1; }
done
[ ! -e /usr/lib/s/windows/proton.tar.gz ] \
    || { echo "ECHEC : l'archive de Proton est de retour dans l'image — elle devait se telecharger au premier usage (41-windows.sh)." >&2; exit 1; }
grep -qE '^https://github\.com/GloriousEggroll/proton-ge-custom/releases/download/GE-Proton[0-9]' /usr/lib/s/windows/proton.url \
    || { echo "ECHEC : proton.url ne vise plus une release GE-Proton." >&2; exit 1; }
grep -qE '^[0-9a-f]{128}$' /usr/lib/s/windows/proton.sha512 \
    || { echo "ECHEC : proton.sha512 n'est pas un sha512." >&2; exit 1; }
grep -q 's_windows_telecharger_proton' /usr/lib/s/windows.sh \
    || { echo "ECHEC : s_windows_deplier ne sait plus telecharger Proton." >&2; exit 1; }
echo "  s-windows      : condition de demarrage, limite de redemarrage, binaire wine et depliage controles; Proton se telecharge au premier usage"

# --- L'EGALISEUR RESIDENT — MEME PATRON QUE s-windows.service --------------
# L'etoile « Egaliseur » pilote EasyEffects par sa ligne de commande, qui a
# besoin d'un exemplaire deja en vie pour repondre sans attendre. Voir
# reglages.py::_egaliseur et s-egaliseur.service.
test -s /usr/lib/systemd/user/s-egaliseur.service \
    || { echo "ECHEC : s-egaliseur.service absent — l'etoile Egaliseur n'aurait rien a piloter." >&2; exit 1; }
systemctl --global enable s-egaliseur.service
test -L /etc/systemd/user/s-session.target.wants/s-egaliseur.service \
    || { echo "ECHEC : s-egaliseur.service n'est pas tire par s-session.target." >&2; exit 1; }
echo "  s-egaliseur.service : resident, tire par s-session.target"

# --- LA LETTRE P: A DEMENAGE AVEC LA CREATION DU PREFIXE ---------------------
# On ancre sur l'APPEL et non sur le mot : la version precedente cherchait
# « s-partage » dans s-ouvrir-exe et aurait continue de passer sur une simple
# phrase de commentaire. Meme piege que le garde-fou de plasma_waitforname.
grep -qE '^\s*"\$S_GESTES/s-partage"' /usr/bin/s-windows \
    || { echo "ECHEC : s-windows ne rappelle pas s-partage — la lettre P: ne serait jamais posee." >&2; exit 1; }
echo "  s-windows      : pose la lettre P: apres creation du prefixe"

# --- LE SILENCE NE DOIT PAS DISPARAITRE D'UNE FUTURE REECRITURE -------------
# _dire_windows (2026-08-29) bailonne les bulles en mode --silencieux, sur le
# meme patron que _dire_android. Sans ce controle, une reecriture future
# pourrait rebrancher un s_dire brut sans que rien ne le signale avant qu'une
# bulle resurgisse pendant une ouverture de session censee etre silencieuse.
grep -q '_dire_windows' /usr/bin/s-windows \
    || { echo "ECHEC : s-windows n'a plus de garde silencieuse — un futur appel automatique ferait resurgir des bulles." >&2; exit 1; }
echo "  s-windows      : --silencieux bailonne les bulles (_dire_windows)"

# --- LE NOYAU DISPATCHE LES .exe LUI-MEME, PAS SEULEMENT xdg-mime ------------
# binfmt_misc est deja charge sur cette machine (CONFIG_BINFMT_MISC=m), mais
# rien n'y enregistrait de gestionnaire PE : seul un double-clic passant par
# xdg-mime lancait un .exe, jamais un « ./programme.exe » depuis un terminal
# nu. Les deux couches coexistent sans conflit — xdg-mime gouverne l'icone et
# le clic, binfmt_misc gouverne l'execve() brut — mais celle-ci doit survivre
# a toute reecriture future de la couture Windows.
test -s /usr/lib/binfmt.d/dosw.conf \
    || { echo "ECHEC : dosw.conf absent — un .exe lance en ligne de commande resterait Exec format error." >&2; exit 1; }
grep -q 'MZ' /usr/lib/binfmt.d/dosw.conf \
    || { echo "ECHEC : dosw.conf ne porte pas la signature PE (MZ)." >&2; exit 1; }
grep -q '/usr/bin/s-ouvrir-exe' /usr/lib/binfmt.d/dosw.conf \
    || { echo "ECHEC : dosw.conf ne pointe pas vers s-ouvrir-exe." >&2; exit 1; }
echo "  binfmt_misc    : un .exe execute() directement passe par le noyau vers s-ouvrir-exe"

# --- LE FILET DOIT DESCENDRE LE SERVEUR -------------------------------------
# Mesure du 2026-08-26 : umu-run pendant qu'un wineserver tient le prefixe rend
# AUCUNE FENETRE apres soixante secondes, sans un mot. Un filet qui ne rattrape
# rien tout en ayant l'air de le faire est pire qu'aucun filet.
grep -q 's_windows_pause' /usr/bin/s-ouvrir-exe \
    || { echo "ECHEC : le repli sur umu-run n'arrete pas le serveur resident — il echouerait en silence." >&2; exit 1; }
echo "  s-ouvrir-exe   : le repli arrete le serveur avant de rejouer"

# --- LE VERROU DOIT SUPPORTER D'ETRE REPRIS PAR UN ENFANT --------------------
# s-ouvrir-exe prend le verrou puis appelle « s-windows --preparer », qui prend
# le meme. Sans le garde d'environnement, le tout premier double-clic d'une
# machine neuve attendait dix minutes. Eprouve le 2026-08-26 : l'ancienne forme
# bloque, la nouvelle passe.
grep -q 's_windows_verrou' /usr/bin/s-ouvrir-exe \
    || { echo "ECHEC : s-ouvrir-exe emploie un verrou non reentrant — blocage au premier lancement." >&2; exit 1; }
grep -q 'S_VERROU_WINDOWS' /usr/lib/s/windows.sh \
    || { echo "ECHEC : le verrou de windows.sh n'est pas reentrant." >&2; exit 1; }
echo "  verrou         : reentrant entre s-ouvrir-exe et s-windows"

# --- ELECTRON_RUN_AS_NODE NE DOIT JAMAIS SURVIVRE DANS UN LANCEMENT WINDOWS -
# Mesure le 2026-08-30 : cette variable, heritee d'une session Claude Code
# (VS Code, un Electron, la pose pour ses propres sous-processus), faisait
# tourner Cursor.exe comme un simple interprete Node — zero fenetre, zero
# CreateProcess, code de sortie 0, aucune erreur. Le vrai chemin de lancement
# (un clic depuis Constellation) en etait deja indemne ; ce garde empeche que
# la meme contamination revienne un jour par un autre chemin.
grep -q 'unset ELECTRON_RUN_AS_NODE' /usr/lib/s/windows.sh \
    || { echo "ECHEC : windows.sh ne nettoie plus ELECTRON_RUN_AS_NODE — un futur logiciel Electron pourrait ne jamais montrer sa fenetre." >&2; exit 1; }
echo "  windows.sh     : ELECTRON_RUN_AS_NODE retire avant tout lancement"

# --- LA FENETRE NOIRE -------------------------------------------------------
# WPF dessine par Direct3D 9. Quand ce chemin echoue sous Wine, la fenetre
# existe, elle a la bonne taille, et elle ne contient qu'une couleur.
# L'interrupteur de repli logiciel la repare — mais il casse d'autres
# programmes, mesure a l'appui :
#
#                        materiel    logiciel
#   PURPLE (CefSharp)     1 couleur   3133 couleurs
#   PcBoostApp (WPF)      6426        zone centrale absente
#
# Chacun marche la ou l'autre echoue : le reglage est PAR PROGRAMME, et le
# geste porte le nom du symptome pour etre trouvable.
grep -q -- '--fenetre-noire' /usr/bin/s-windows \
    || { echo "ECHEC : s-windows n'offre pas --fenetre-noire — aucun recours contre une fenetre qui ne peint pas." >&2; exit 1; }
grep -q 's_windows_rendu_pose' /usr/bin/s-ouvrir-exe \
    || { echo "ECHEC : s-ouvrir-exe ne pose pas le mode de rendu retenu pour le programme." >&2; exit 1; }
echo "  rendu WPF      : reglable par programme, pose a chaque lancement"

# --- LE RUNTIME .NET QU'UN PROGRAMME EXIGE SE POSE TOUT SEUL (2026-11-19) -------
# Un programme demandait Microsoft.WindowsDesktop.App 10 ; l'utilisateur avait
# pose le moteur « dotnet-runtime-10 » (sans fenetres) et la boite revenait.
# s-windows --runtime-net lit le catalogue de Microsoft, VERIFIE le sha512, puis
# installe ; s-ouvrir-exe l'appelle des que le cadre lu dans le runtimeconfig.json
# manque. Les deux gardes : la verification d'empreinte, et l'appel automatique.
grep -q -- '--runtime-net' /usr/bin/s-windows \
    || { echo "ECHEC : s-windows n'offre pas --runtime-net." >&2; exit 1; }
grep -q 'sha512sum' /usr/bin/s-windows \
    || { echo "ECHEC : s-windows --runtime-net ne verifie plus l'empreinte de l'installateur." >&2; exit 1; }
grep -qF -- '--runtime-net' /usr/bin/s-ouvrir-exe \
    || { echo "ECHEC : s-ouvrir-exe ne pose plus le runtime .NET manquant." >&2; exit 1; }
echo "  runtime .NET   : pose a la demande, empreinte sha512 verifiee"

# --- L'EXTRACTEUR D'ICONES --------------------------------------------------
command -v wrestool >/dev/null || { echo "ECHEC : wrestool absent." >&2; exit 1; }
command -v icotool  >/dev/null || { echo "ECHEC : icotool absent." >&2; exit 1; }
grep -q 's_icone_exe' /usr/bin/s-menu-windows \
    || { echo "ECHEC : s-menu-windows ne sort pas l'icone des programmes." >&2; exit 1; }
echo "  icones         : wrestool + icotool, branches dans s-menu-windows"
# 2026-11-27 : un raccourci dont la cible n'a pas d'extension (Flyff,
# « C:\FlyffUS\Flyff ») etait ignore sans un mot — Windows ajoute « .exe ».
grep -qF 'resoudre_exe' /usr/bin/s-menu-windows \
    || { echo "ECHEC : s-menu-windows ne resout plus une cible .lnk sans extension — Flyff disparait du menu." >&2; exit 1; }
# Et un programme desinstalle laissait un lanceur mort au menu.
grep -qF 'retirer_les_morts' /usr/bin/s-menu-windows \
    || { echo "ECHEC : s-menu-windows ne retire plus les lanceurs des programmes desinstalles." >&2; exit 1; }
echo "  menu Windows   : cible .lnk sans extension resolue, lanceurs morts retires"

# --- LE LECTEUR DE NOM DE POLICE --------------------------------------------
# Il decide sous quel nom une police est declaree au registre, et ce nom ne se
# deduit PAS du fichier : SegoeIcons.ttf se declare « Segoe Fluent Icons ». On
# l'eprouve sur une police reelle de l'image plutot que d'esperer.
python3 - <<'ESSAI_POLICES'
import glob
import sys
sys.path.insert(0, "/usr/lib/s")
import polices

candidats = sorted(glob.glob("/usr/share/fonts/**/*.ttf", recursive=True))
assert candidats, "aucune police dans l'image pour eprouver le lecteur"
noms = polices.nom_windows(candidats[0])
assert noms and noms[0].strip(), "le lecteur n'a rendu aucun nom pour %s" % candidats[0]
print("  polices.py     : %s -> %r" % (candidats[0].rsplit("/", 1)[-1], noms[0]))
ESSAI_POLICES

# --- LA TRADUCTION ARM : TELECHARGEE AU GESTE, PLUS DANS L'IMAGE ------------
# Mesure du 2026-08-30 : Android n'a aucune traduction ARM sur cette machine
# (ro.product.cpu.abilist = x86_64,x86 seul), et la seule source qui existe
# (celle de l'amont, ublue-os/waydroid_script) est un binaire proprietaire
# sans licence documentee — Code Noir nomme dans CLAUDE.md.
# Du 2026-08-30 au 2026-12-06 l'archive (69 Mo) entrait dans l'image ; elle
# se telecharge maintenant au geste (s-android --traduction-arm), avec le meme
# condensat. 21-android-arm.sh verifie a la construction que la source repond
# encore et vaut ce condensat — ce controle-ci verifie que les DEUX endroits
# ou ce condensat est ecrit concordent, et qu'aucune archive ne s'est glissee
# dans l'image par megarde.
[ ! -e /usr/lib/s/android/libhoudini.zip ] \
    || { echo "ECHEC : libhoudini.zip est de retour dans l'image — il devait se telecharger au geste (21-android-arm.sh)." >&2; exit 1; }
grep -q 's_android_traduction_arm_installer' /usr/lib/s/partage-android.sh \
    || { echo "ECHEC : la fonction de traduction ARM a disparu de partage-android.sh." >&2; exit 1; }
grep -qF 'f8cf5db10e5fdb9b77e98e515a9b08c9' /usr/lib/s/partage-android.sh \
    || { echo "ECHEC : partage-android.sh ne porte plus le condensat de libhoudini attendu." >&2; exit 1; }
grep -qF 'f8cf5db10e5fdb9b77e98e515a9b08c9' /ctx/build_files/21-android-arm.sh \
    || { echo "ECHEC : 21-android-arm.sh et partage-android.sh ne verifient plus le meme condensat." >&2; exit 1; }
grep -q 'S_HOUDINI_URL' /usr/lib/s/partage-android.sh \
    || { echo "ECHEC : le geste ne sait plus telecharger libhoudini." >&2; exit 1; }
grep -q -- '--traduction-arm' /usr/bin/s-android \
    || { echo "ECHEC : s-android ne sait plus reconnaitre --traduction-arm." >&2; exit 1; }
echo "  traduction ARM : telechargee au geste (s-android --traduction-arm), source verifiee a la construction"

# --- LES OPTIONS DE S : CE QUI SE POSE A LA DEMANDE (2026-12-06) ------------
# Proton, la traduction ARM et LibreOffice sont sortis de l'image pour raccourcir
# l'installation. s-options les propose UNE fois a la premiere session et reste
# au menu. Sans lui, LibreOffice — le seul qui n'a pas de declencheur — aurait
# simplement disparu de S sans que rien ne le dise.
test -x /usr/bin/s-options \
    || { echo "ECHEC : s-options absent ou non executable — LibreOffice ne se poserait jamais." >&2; exit 1; }
grep -qF 'org.libreoffice.LibreOffice' /usr/bin/s-options \
    || { echo "ECHEC : s-options ne sait plus poser LibreOffice." >&2; exit 1; }
grep -q 's-windows --preparer' /usr/bin/s-options \
    || { echo "ECHEC : s-options ne sait plus poser Proton." >&2; exit 1; }
grep -q -- '--traduction-arm' /usr/bin/s-options \
    || { echo "ECHEC : s-options ne sait plus poser la traduction ARM." >&2; exit 1; }
# Les natifs sortis de l'image le 2026-12-12 : chacun doit pouvoir revenir par
# s-options, et ne doit plus etre dans l'image.
grep -qF 'https://claude.ai/install.sh' /usr/bin/s-options \
    || { echo "ECHEC : s-options ne sait plus poser Claude Code." >&2; exit 1; }
grep -qF 'anthropic.claude-code' /usr/bin/s-options \
    || { echo "ECHEC : s-options ne sait plus poser les extensions VS Code." >&2; exit 1; }
grep -qF 'org.libretro.RetroArch' /usr/bin/s-options \
    || { echo "ECHEC : s-options ne sait plus poser RetroArch." >&2; exit 1; }
grep -qF 'flatpak run org.libretro.RetroArch' /usr/bin/s-retro-rapide \
    || { echo "ECHEC : Retro rapide ne sait plus lancer RetroArch en Flatpak." >&2; exit 1; }
[ ! -e /usr/bin/claude ] && [ ! -e /usr/bin/retroarch ] && [ ! -e /etc/skel/.vscode/extensions ] \
    || { echo "ECHEC : Claude Code, RetroArch ou les extensions VS Code sont revenus dans l'image." >&2; exit 1; }
grep -q 'Type=simple' /usr/lib/systemd/user/s-options.service \
    || { echo "ECHEC : s-options.service n'est plus Type=simple — une boite qui attend un humain bloquerait la session." >&2; exit 1; }
test -s /usr/share/applications/s-options.desktop \
    || { echo "ECHEC : le lanceur « Options de S » est absent." >&2; exit 1; }
systemctl --global enable s-options.service
test -L /etc/systemd/user/s-session.target.wants/s-options.service \
    || { echo "ECHEC : s-options.service n'est pas tire par s-session.target." >&2; exit 1; }
[ ! -e /usr/lib64/libreoffice ] \
    || { echo "ECHEC : LibreOffice est de retour dans l'image — il devait venir de s-options (Flatpak)." >&2; exit 1; }
echo "  s-options      : Proton, traduction ARM et LibreOffice a la demande, propose une fois a la premiere session"

# --- L'ACCUEIL DE PREMIERE SESSION — COMPTES, PILOTES -----------------------
# Demande du 2026-08-30 : incorporer a l'installateur une creation de compte
# Linux (deja faite par plasma-setup, voir CLAUDE.md 2026-08-20 — rien a
# ecrire ici), une connexion Microsoft et Google, et une recherche de
# pilotes materiels. s-accueil tourne une seule fois par compte, tire par
# s-session.target sur le meme patron que s-egaliseur.service ; s-pilotes le
# sert aussi pour la verification hebdomadaire (s-pilotes.timer).
test -x /usr/bin/s-accueil \
    || { echo "ECHEC : s-accueil absent ou non executable — l'accueil de premiere session n'existerait pas." >&2; exit 1; }
test -x /usr/bin/s-pilotes \
    || { echo "ECHEC : s-pilotes n'est pas executable — ni l'accueil ni la verification hebdomadaire ne pourraient tourner." >&2; exit 1; }
grep -q 'account.microsoft.com' /usr/bin/s-accueil \
    || { echo "ECHEC : s-accueil n'ouvre plus la connexion Microsoft." >&2; exit 1; }
grep -q 'accounts.google.com' /usr/bin/s-accueil \
    || { echo "ECHEC : s-accueil n'ouvre plus la connexion Google." >&2; exit 1; }
grep -q -- '--appliquer' /usr/bin/s-pilotes \
    || { echo "ECHEC : s-pilotes n'a plus de garde --appliquer — une mise a jour firmware pourrait s'ecrire sans geste voulu." >&2; exit 1; }

test -s /usr/lib/systemd/user/s-accueil.service \
    || { echo "ECHEC : s-accueil.service absent." >&2; exit 1; }
systemctl --global enable s-accueil.service
test -L /etc/systemd/user/s-session.target.wants/s-accueil.service \
    || { echo "ECHEC : s-accueil.service n'est pas tire par s-session.target." >&2; exit 1; }
echo "  s-accueil.service : premiere session, tire par s-session.target"

# --- S ANNONCE SES PROPRES MISES A JOUR, TROUVE ABSENT PAR LE PEINTRE -------
# Le fichier de resume doit exister (meme vide, sur une construction locale
# sans --build-arg) : 44-nouveautes.sh le pose toujours, et s-nouveautes le
# lit sans se plaindre s'il est vide.
test -e /usr/share/s/version/resume.txt \
    || { echo "ECHEC : /usr/share/s/version/resume.txt absent — 44-nouveautes.sh a-t-il tourne ?" >&2; exit 1; }
test -x /usr/bin/s-nouveautes \
    || { echo "ECHEC : s-nouveautes absent ou non executable — aucune annonce de mise a jour ne pourrait tourner." >&2; exit 1; }
test -s /usr/lib/systemd/user/s-nouveautes.service \
    || { echo "ECHEC : s-nouveautes.service absent." >&2; exit 1; }
systemctl --global enable s-nouveautes.service
test -L /etc/systemd/user/s-session.target.wants/s-nouveautes.service \
    || { echo "ECHEC : s-nouveautes.service n'est pas tire par s-session.target." >&2; exit 1; }
echo "  s-nouveautes.service : annonce de version, tire par s-session.target"

# --- S WEB — le navigateur de S, sur le profil Vivaldi par defaut -----------
# 2026-10-23 : « S Web ouvre parfois des sessions differentes » — mesure, deux
# profils Vivaldi tournaient en meme temps (defaut + S_WEB), ~3,2 Go RSS cumule.
# S Web rejoint le profil par defaut : un seul moteur, comptes MS/Google
# conserves, et le blocage ne perd rien (s-web.json est une politique machine,
# elle s'applique a tous les profils). Le controle porte sur l'ABSENCE de
# --user-data-dir : un S Web qui reposerait un profil separe recreerait la
# scission qu'on vient de fermer.
test -x /usr/bin/s-web \
    || { echo "ECHEC : s-web absent ou non executable." >&2; exit 1; }
s_web_script=/usr/bin/s-web
if grep -q -- '--user-data-dir' "$s_web_script"; then
    echo "ECHEC : s-web pose encore un profil separe — la scission des sessions reviendrait." >&2; exit 1
fi
test -s /usr/share/applications/s-web.desktop \
    || { echo "ECHEC : s-web.desktop absent — aucune etoile pour S Web." >&2; exit 1; }
test -s /usr/share/icons/hicolor/256x256/apps/s-web.png \
    || { echo "ECHEC : s-web.png absent — l'etoile retomberait sur une icone generique." >&2; exit 1; }
grep -q '^Icon=s-web$' /usr/share/applications/s-web.desktop \
    || { echo "ECHEC : s-web.desktop ne vise plus sa propre icone." >&2; exit 1; }
echo "  s-web : navigateur S, profil Vivaldi par defaut (comptes conserves), icone propre"

# --- S WEB — la politique geree : session restauree, blocage force ----------
# RestoreOnStartup=1 (continuer la ou on etait) vaut desormais pour le profil
# par defaut, le meme que RapidO/Gemini/Office. La page demarrage.html,
# posee au premier lancement de l'ancien profil separe, n'a plus de raison
# d'etre : le profil par defaut a deja son propre accueil. Le fichier reste —
# il porte un signet vers s-telecharger, verifie plus haut dans ce script.
test -s /etc/vivaldi/policies/managed/s-web.json \
    || { echo "ECHEC : la strategie de S Web est absente." >&2; exit 1; }
python3 -c "import json,sys; json.load(open('/etc/vivaldi/policies/managed/s-web.json'))" \
    || { echo "ECHEC : s-web.json (strategie) n'est pas un JSON valide." >&2; exit 1; }
grep -q '"RestoreOnStartup": *1' /etc/vivaldi/policies/managed/s-web.json \
    || { echo "ECHEC : RestoreOnStartup n'est plus a 1 — S Web perdrait la session a chaque fermeture." >&2; exit 1; }
echo "  s-web : session restauree (RestoreOnStartup=1), politique geree"

# --- S WEB — uBlock Origin Lite force-installe, jamais reimplemente --------
# 2026-09-18 : l'utilisateur signale des popups en rafale et des videos qui
# chargent mal. Mesure sur cette machine : ce n'est pas un mauvais reglage,
# c'est l'exposition normale a des reseaux publicitaires agressifs (chaines
# de redirection, regies en temps reel) que les cinq listes de filtres
# posees par defaut dans Vivaldi ne suffisent pas a arreter.
#
# uBlock Origin (la version pleine puissance, Manifest V2) a ete retire du
# Chrome Web Store — Google a coupe les extensions MV2 restantes en 2025.
# uBlock Origin Lite (uBOL), le successeur officiel du meme projet en
# Manifest V3, reste disponible et embarque EasyList/EasyPrivacy/Peter
# Lowe's par defaut — plus large que les cinq sources actives de Vivaldi.
# Force-installee par « ExtensionInstallForcelist », le mecanisme standard
# des politiques Chromium — jamais reimplemente, jamais empaquetee a la
# main : l'URL de mise a jour est celle du Chrome Web Store, la meme que
# tout navigateur Chromium interroge deja.
grep -q '"ExtensionInstallForcelist"' /etc/vivaldi/policies/managed/s-web.json \
    || { echo "ECHEC : uBlock Origin Lite n'est plus force-installe dans S Web." >&2; exit 1; }
grep -q 'ddkjiahejlhfcafbddmgiahcphecmpfh' /etc/vivaldi/policies/managed/s-web.json \
    || { echo "ECHEC : l'identifiant d'uBlock Origin Lite est absent ou faux." >&2; exit 1; }
echo "  s-web : uBlock Origin Lite force-installe par politique geree"

test -s /usr/lib/systemd/user/s-pilotes.timer \
    || { echo "ECHEC : s-pilotes.timer absent." >&2; exit 1; }
test -s /usr/lib/systemd/user/s-pilotes.service \
    || { echo "ECHEC : s-pilotes.service absent — s-pilotes.timer n'aurait rien a declencher." >&2; exit 1; }
systemctl --global enable s-pilotes.timer
test -L /etc/systemd/user/s-session.target.wants/s-pilotes.timer \
    || { echo "ECHEC : s-pilotes.timer n'est pas tire par s-session.target." >&2; exit 1; }
echo "  s-pilotes.timer   : verification hebdomadaire, tire par s-session.target"

test -s /usr/share/applications/s-pilotes.desktop \
    || { echo "ECHEC : le lanceur « S — Pilotes » a disparu." >&2; exit 1; }
echo "  s-pilotes.desktop : lanceur present, applique les mises a jour a la demande"

# --- LE FILET POUR L'ETAT DE LA MACHINE — 2026-09-08 ------------------------
# « bootc rollback » gouverne l'image, jamais les reglages/le ciel/les
# lanceurs poses dans le dossier personnel. s-sauvegarder capture ce qui est
# petit et dur a refaire (jamais le prefixe Windows ni le profil S Web, trop
# lourds pour un filet simple) ; la restauration exige --confirmer, jamais
# silencieuse.
test -x /usr/bin/s-sauvegarder \
    || { echo "ECHEC : s-sauvegarder absent ou non executable." >&2; exit 1; }
grep -q -- '--confirmer' /usr/bin/s-sauvegarder \
    || { echo "ECHEC : s-sauvegarder n'a plus de garde --confirmer — une restauration pourrait ecraser l'etat vivant sans geste voulu." >&2; exit 1; }
test -s /usr/share/applications/s-sauvegarder.desktop \
    || { echo "ECHEC : le lanceur « S — Sauvegarder » a disparu." >&2; exit 1; }
echo "  s-sauvegarder : filet pour reglages/ciel/lanceurs, sur le grand disque si branche"

# --- LECTEUR IPTV NATIF — VLC, jamais un service qui fournit des chaines ---
# Demande de l'utilisateur : un lecteur natif, sur le patron deja etabli
# (build_files/29-iptv.sh installe vlc ; ce fichier depose le programme, le
# QML et le lanceur). Aucune chaine n'est fournie par S : l'utilisateur
# apporte sa propre playlist M3U ou son abonnement Xtream Codes.
test -x /usr/bin/s-iptv \
    || { echo "ECHEC : s-iptv absent ou non executable." >&2; exit 1; }
test -s /usr/lib/s/iptv.py \
    || { echo "ECHEC : iptv.py absent — s-iptv n'aurait rien pour lire une playlist." >&2; exit 1; }
python3 -c "import ast; ast.parse(open('/usr/lib/s/iptv.py').read())" \
    || { echo "ECHEC : iptv.py contient une erreur de syntaxe." >&2; exit 1; }
python3 -c "import ast; ast.parse(open('/usr/bin/s-iptv').read())" \
    || { echo "ECHEC : s-iptv contient une erreur de syntaxe." >&2; exit 1; }
# L'adresse d'un flux vient d'une playlist, souvent prise chez un tiers : sans
# « -- » avant elle, une ligne commencant par « - » serait lue par vlc comme une
# OPTION. Meme garde-fou que mpv portait avant lui (mesure du 2026-09-18).
grep -q '"--", url' /usr/bin/s-iptv \
    || { echo "ECHEC : s-iptv n'isole plus l'adresse du flux par « -- » — une playlist pourrait injecter des options dans vlc." >&2; exit 1; }
# Meme raison que s-constellation : un cache QML perime, laisse par un essai a
# date reelle, serait relu sans verification a la place du QML deploye.
grep -qF 'os.environ["QML_DISK_CACHE"] = "none"' /usr/bin/s-iptv \
    || { echo "ECHEC : s-iptv ne coupe plus le cache disque de QML." >&2; exit 1; }
test -s /usr/share/s/iptv/qml/Principal.qml \
    || { echo "ECHEC : Principal.qml absent — s-iptv n'aurait aucune fenetre." >&2; exit 1; }
python3 /ctx/build_files/verifier-iptv.py /usr/share/s/iptv/qml \
    || { echo "ECHEC : la scene du lecteur IPTV ne charge pas proprement." >&2; exit 1; }
test -s /usr/share/applications/s-iptv.desktop \
    || { echo "ECHEC : s-iptv.desktop absent — aucune etoile pour le lecteur IPTV." >&2; exit 1; }
grep -q '^Exec=/usr/bin/s-iptv$' /usr/share/applications/s-iptv.desktop \
    || { echo "ECHEC : s-iptv.desktop ne pointe plus vers /usr/bin/s-iptv." >&2; exit 1; }
command -v vlc >/dev/null \
    || { echo "ECHEC : vlc absent — le lecteur IPTV n'aurait rien pour decoder un flux." >&2; exit 1; }
echo "  s-iptv : lecteur IPTV natif (vlc), playlists M3U/Xtream Codes fournies par l'utilisateur"

# --- Archives : Ark et 7-Zip, une dependance declaree, pas devinee ----------
# « ark » et « 7zip » sont deja dans l'image de base Bazzite (verifie le
# 2026-09-22 dans un conteneur jetable) — poses explicitement dans
# 27-applications.sh malgre tout, pour ne plus en dependre par accident.
# « noyau.py::compresser() » appelle « ark » depuis le 2026-08-26 (le geste
# « Compresser » du clic droit) : ce garde verifie que le code et la machine
# s'accordent toujours, pas que l'un des deux a jamais manque.
grep -q '_outil("ark")' /usr/lib/s/noyau.py \
    || { echo "ECHEC : noyau.py n'appelle plus ark — ce garde vise le mauvais code." >&2; exit 1; }
command -v ark >/dev/null \
    || { echo "ECHEC : ark absent — le geste « Compresser » du clic droit echouerait en silence." >&2; exit 1; }
command -v 7z >/dev/null \
    || { echo "ECHEC : 7z absent." >&2; exit 1; }
echo "  archives : ark et 7z presents, la couture de compression tient"

# --- Basculer vers Windows par une entree UEFI, un seul demarrage ----------
# Demande de l'utilisateur (2026-09-26) : « je veux un vrai Switch » — pas une
# VM, pas un ecran partage. S doit deja tourner en UEFI pour que ce geste
# fonctionne (chantier a part, voir CLAUDE.md) ; le script lui-meme se tait
# proprement (s_echec) si /sys/firmware/efi n'existe pas, plutot que de
# laisser efibootmgr echouer avec un message cryptique.
test -x /usr/bin/s-demarrer-windows \
    || { echo "ECHEC : s-demarrer-windows absent ou non executable." >&2; exit 1; }
bash -n /usr/bin/s-demarrer-windows \
    || { echo "ECHEC : s-demarrer-windows contient une erreur de syntaxe." >&2; exit 1; }
grep -q '/sys/firmware/efi' /usr/bin/s-demarrer-windows \
    || { echo "ECHEC : s-demarrer-windows ne verifie plus le mode UEFI — echouerait en silence sur une machine encore en BIOS." >&2; exit 1; }
# BootNext, jamais BootOrder : S doit rester l'OS par defaut, meme apres avoir
# bascule une fois — c'est la demande explicite qui a lance ce chantier.
grep -q -- '-n "\$BOOTNUM"' /usr/bin/s-demarrer-windows \
    || { echo "ECHEC : s-demarrer-windows ne pose plus BootNext — Windows pourrait devenir le defaut permanent." >&2; exit 1; }
test -s /usr/share/applications/s-demarrer-windows.desktop \
    || { echo "ECHEC : le lanceur « Demarrer sur Windows » a disparu." >&2; exit 1; }
command -v efibootmgr >/dev/null \
    || { echo "ECHEC : efibootmgr absent — la bascule vers Windows n'aurait aucun outil pour poser l'entree UEFI." >&2; exit 1; }
echo "  s-demarrer-windows : bascule UEFI vers Windows, un seul demarrage (BootNext)"

# --- S Web : le blocage pousse au maximum, et un filet pour les favoris ---
# DEMANDE DE L'UTILISATEUR (2026-10-13) : « accentue le bloqueur de pubs et
# popup, comme si c'etait inexistant ». L'extension deja forcee dans S Web
# depuis le 2026-09-07 (« ddkjiahejlhfcafbddmgiahcphecmpfh », uBlock Origin
# Lite, de Raymond Hill) supporte une configuration administrateur via
# « browser.storage.managed » — lu dans son propre code
# (« js/admin.js::adminReadEx »), pas devine. Les cles reellement supportees
# et leur forme exacte (« rulesets » avec prefixes « +ruleset-id »/« +default »,
# « defaultFiltering » 0-3, « strictBlockMode », « popupBlockMode »,
# « showBlockedCount ») viennent de la lecture de son code source installe,
# pas de la documentation du uBlock Origin classique (MV2), qui est une
# extension differente avec un mecanisme different.
python3 -c "import json; json.load(open('/etc/vivaldi/policies/managed/s-web.json'))" \
    || { echo "ECHEC : s-web.json n'est plus un JSON valide." >&2; exit 1; }
grep -q '"DefaultPopupsSetting": 2' /etc/vivaldi/policies/managed/s-web.json \
    || { echo "ECHEC : le blocage de popups de Vivaldi lui-meme n'est plus force." >&2; exit 1; }
grep -q '"strictBlockMode": true' /etc/vivaldi/policies/managed/s-web.json \
    || { echo "ECHEC : strictBlockMode n'est plus pose pour uBlock Origin Lite." >&2; exit 1; }
grep -q '"+annoyances-cookies"' /etc/vivaldi/policies/managed/s-web.json \
    || { echo "ECHEC : les listes « annoyances » ne sont plus forcees — bannieres cookies, overlays, etc. reviendraient." >&2; exit 1; }
echo "  s-web.json : blocage pousse au maximum (strict, mode complet, listes annoyances forcees)"

# Le verrou de Vivaldi ne se nettoie jamais seul sur cette machine (mesure du
# 2026-10-13, voir l'en-tete de s-web) — Chromium conclut a tort a un crash a
# chaque demarrage. s-web verifie donc lui-meme, avant de lancer.
grep -q 'SingletonLock' /usr/bin/s-web \
    || { echo "ECHEC : s-web ne nettoie plus le verrou perime — exit_type: Crashed reviendrait a chaque fermeture." >&2; exit 1; }

# Le filet pour les favoris : la cause de la perte n'a pas ete retrouvee (voir
# l'en-tete de s-web-sauvegarder), donc ce qui est pose ici ne la corrige
# pas — il la rend sans consequence par une copie reguliere.
test -x /usr/bin/s-web-sauvegarder \
    || { echo "ECHEC : s-web-sauvegarder absent ou non executable." >&2; exit 1; }
bash -n /usr/bin/s-web-sauvegarder \
    || { echo "ECHEC : s-web-sauvegarder contient une erreur de syntaxe." >&2; exit 1; }
test -s /usr/lib/systemd/user/s-web-sauvegarder.timer \
    || { echo "ECHEC : s-web-sauvegarder.timer absent." >&2; exit 1; }
test -s /usr/lib/systemd/user/s-web-sauvegarder.service \
    || { echo "ECHEC : s-web-sauvegarder.service absent — le timer n'aurait rien a declencher." >&2; exit 1; }
systemctl --global enable s-web-sauvegarder.timer
test -L /etc/systemd/user/s-session.target.wants/s-web-sauvegarder.timer \
    || { echo "ECHEC : s-web-sauvegarder.timer n'est pas tire par s-session.target." >&2; exit 1; }
echo "  s-web-sauvegarder.timer : copie horodatee des favoris, une fois par heure si le contenu a change"

echo "=== 40-coutures : fait ==="
