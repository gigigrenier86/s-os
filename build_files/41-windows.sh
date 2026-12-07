#!/usr/bin/bash
# Pre-cuire le monde Windows, pour que le premier double-clic ne coute pas
# une attente de plusieurs minutes.
#
# CE QUI NE MARCHE PAS, et qu il a fallu essayer pour le savoir : poser Proton
# deplie dans /usr et y pointer PROTONPATH. Pressure-vessel — le bac a sable de
# Steam qu umu utilise — RESERVE /usr et refuse de le partager dans son
# conteneur : « Not sharing path STEAM_COMPAT_MOUNTS=/usr/lib/s/proton because
# /usr is reserved by the container framework », puis « exec: proton: not
# found ». Meme famille que le piege /opt d ostree : un chemin qui semble libre
# ne l est pas.
#
# D ou la forme retenue : l archive se deplie dans le dossier personnel, que
# pressure-vessel partage volontiers. Elle ENTRAIT dans l image jusqu au
# 2026-12-06 (571 Mo, recopies depuis la cle a chaque installation) ; elle se
# TELECHARGE maintenant au premier usage, verifiee par le meme sha512 — voir
# s_windows_deplier (windows.sh) et la fin de ce script.
set -euxo pipefail

DEST=/usr/lib/s/windows
TRAVAIL=/tmp/proton
mkdir -p "$DEST" "$TRAVAIL"

# LA DERNIERE VERSION PUBLIEE PAR GLORIOUSEGGROLL (GE-PROTON), PAS umu-proton.
#
# CHANGE LE 2026-08-29, ET C'EST UNE DECISION PRISE AVEC L'UTILISATEUR, PAS
# DEVINEE. umu-proton (Open-Wine-Components) reste coince sur wine-10.0 —
# verifie en direct ce soir-la, meme requete que ci-dessous, meme reponse
# (« UMU-Proton-10.0-4 ») : rien a esperer d'une simple reconstruction
# d'image. GE-Proton, lui, est deja a wine-11 (« GE-Proton11-6 », publie le
# 28 aout 2026) — la base minimale pour le support ntsync stable (voir
# CLAUDE.md). Le format d'assets differe d'un seul detail, verifie en
# direct : GE-Proton suffixe l'architecture (« ${TAG}-x86_64.tar.gz »), la
# ou umu-proton ne le faisait pas.
#
# MEME DISCIPLINE QU'AVANT, AU MOT PRES : le condensat publie par l'amont
# fait foi, jamais un octet installe sans qu'il corresponde.
# LA VERSION SE LIT SUR LA REDIRECTION WEB, PAS SUR L'API — CORRIGE LE 2026-11-20
# APRES DEUX CONSTRUCTIONS MORTES EN CODE 22 (run 44632941464, deux tentatives).
# L'appel anonyme a api.github.com/.../releases/latest a recu un 403 : l'API
# limite les appels sans jeton par adresse, et les machines de GitHub Actions se
# partagent leurs adresses. « curl --retry » ne rejoue PAS un 403 (il ne juge
# « transitoires » que les delais et les 5xx), donc rien ne rattrapait. Le meme
# script avait pourtant passe a 14 h 38 UTC le meme jour : une panne qui tombe
# un matin au hasard, sans qu'un seul fichier du depot ait change.
#
# « github.com/<depot>/releases/latest » est une page web, pas l'API : elle
# redirige vers « .../releases/tag/<version> », et la derniere composante du
# chemin final EST la version. Mesure du 2026-11-20 : « GE-Proton11-12 », la
# meme valeur que « tag_name » dans l'API, sans aucun jeton. Les telechargements
# plus bas passent deja par github.com/.../releases/download, jamais par l'API.
# Pas de tube ici : aucun risque de SIGPIPE (voir le defaut du 2026-09-21).
PAGE_FINALE="$(curl -fsSIL --retry 5 --retry-delay 5 --retry-all-errors \
    -o /dev/null -w '%{url_effective}' \
    https://github.com/GloriousEggroll/proton-ge-custom/releases/latest)"
TAG="${PAGE_FINALE##*/}"
# On ne bati pas une adresse de telechargement sur une redirection inattendue
# (page de connexion, de limite de debit...) : le format du tag est verifie.
case "$TAG" in
    GE-Proton[0-9]*) ;;
    *) echo "ECHEC : la redirection de GE-Proton ne donne pas une version : '$PAGE_FINALE'" >&2; exit 1 ;;
esac
URL="https://github.com/GloriousEggroll/proton-ge-custom/releases/download/${TAG}"

curl -fsSL --retry 3 -o "$TRAVAIL/proton.tar.gz" "${URL}/${TAG}-x86_64.tar.gz"
curl -fsSL --retry 3 -o "$TRAVAIL/proton.sha512sum" "${URL}/${TAG}-x86_64.sha512sum"

# Le condensat publie fait foi. Un paquet de 468 Mo qu on deplie ensuite dans le
# dossier personnel merite exactement le meme controle qu un binaire pose.
ATTENDU="$(cut -d' ' -f1 < "$TRAVAIL/proton.sha512sum")"
OBTENU="$(sha512sum "$TRAVAIL/proton.tar.gz" | cut -d' ' -f1)"
if [ "$ATTENDU" != "$OBTENU" ]; then
    echo "ECHEC : le condensat de Proton ne correspond pas." >&2
    echo "  attendu $ATTENDU" >&2
    echo "  obtenu  $OBTENU" >&2
    exit 1
fi

# LE TAG N'EST PAS TOUJOURS LE DOSSIER — ON LE VERIFIE, ON NE LE SUPPOSE PAS.
# Piege trouve le 2026-08-29 en testant en direct sur la machine, avant
# qu'il ne casse une vraie construction : l'archive GE-Proton se deplie en
# « ${TAG}-x86_64 », pas en « ${TAG} » tout court — contrairement a
# umu-proton, ou les deux coincidaient exactement. « proton.version » doit
# porter le VRAI nom du dossier de premier niveau dans l'archive : c'est lui
# que s_windows_proton() recompose en chemin, et un mauvais nom casserait
# tout le monde Windows au premier lancement suivant la construction — en
# silence, puisque rien n'echouerait avant ce moment-la.
# « || true » A LA FIN, PAS PAR PARESSE : « head -1 » ferme son entree des
# la premiere ligne lue, et tar — qui continuerait a ecrire les milliers de
# lignes suivantes — recoit SIGPIPE. Avec « set -o pipefail » (ligne 16), ce
# SIGPIPE fait echouer tout le pipeline (141 = 128+13), et « set -e » arrete
# le script net, SANS LE MOINDRE MESSAGE — mesure en local le 2026-08-30,
# reproduction fidele de l'echec de construction #33317639535 : le script
# meurt exactement apres cette ligne, code de sortie 141. La valeur de
# DOSSIER_ARCHIVE est deja correcte au moment ou tar recoit son signal —
# c'est cut qui a fini d'ecrire avant que tar ne finisse d'echouer — donc
# neutraliser l'echec du pipeline ici est sur, pas un pansement sur une
# vraie erreur.
DOSSIER_ARCHIVE="$(tar tzf "$TRAVAIL/proton.tar.gz" | head -1 | cut -d/ -f1 || true)"
[ -n "$DOSSIER_ARCHIVE" ] || { echo "ECHEC : impossible de lire le nom du dossier dans l'archive Proton." >&2; exit 1; }

# « files/bin/wineserver » EST LE TEMOIN DE COMPLETUDE du depliage
# (s_windows_deplier, windows.sh) : un dossier qui ne le porte pas est pris pour
# un depliage interrompu et refait. Si un futur GE-Proton changeait sa mise en
# page, le depliage echouerait sur toute machine neuve — il vaut mieux que ce
# soit ICI, a la construction, que chez l'utilisateur. Le comptage lit toute la
# liste (« grep -c » ne ferme jamais son entree en avance) : pas de SIGPIPE
# sous « pipefail ».
[ "$(tar tzf "$TRAVAIL/proton.tar.gz" | grep -cx "$DOSSIER_ARCHIVE/files/bin/wineserver")" = "1" ] \
    || { echo "ECHEC : l'archive Proton ne contient pas $DOSSIER_ARCHIVE/files/bin/wineserver — s_windows_deplier ne saurait pas la juger complete." >&2; exit 1; }

# L'ARCHIVE N'ENTRE PLUS DANS L'IMAGE — CHANGE LE 2026-12-06. Elle pesait
# 571 Mo compresses dans l'image publiee, donc dans CHAQUE installation (copiee
# depuis la cle a 2-3 Mo/s), pour un usage qui n'arrive qu'au premier .exe.
# Tout ce qui precede ce paragraphe tourne quand meme, A LA CONSTRUCTION : la
# version existe, l'archive se telecharge, son sha512 colle, sa mise en page
# porte le temoin de completude. Si GitHub retirait cette version, c'est la
# CONSTRUCTION qui echouerait, pas l'utilisateur au premier double-clic.
#
# Ce que l'image garde : les trois petits fichiers dont s_windows_deplier a
# besoin pour retelecharger la MEME archive, verifiee par le MEME condensat.
#   proton.version  le nom du dossier (verite unique, lue par tout le monde)
#   proton.url      ou la prendre
#   proton.sha512   ce qu'elle doit valoir — jamais un octet sans cela
printf '%s\n' "$DOSSIER_ARCHIVE" > "$DEST/proton.version"
printf '%s\n' "${URL}/${TAG}-x86_64.tar.gz" > "$DEST/proton.url"
printf '%s\n' "$ATTENDU" > "$DEST/proton.sha512"
rm -rf "$TRAVAIL"

set +x
echo "Proton : $TAG (verifie, NON pre-cuit — telecharge au premier usage)" || true
ls -la "$DEST" || true

# ---------------------------------------------------------------------------
# icoutils : wrestool et icotool sortent l icone d un binaire Windows de sa
# section de ressources, pour que chaque programme porte la sienne au menu.
#
# IL ETAIT DEJA LA, MAIS PAR ACCIDENT — aucun paquet ne le demandait, aucune
# ligne de ce depot ne le nommait. Un jour il aurait disparu et les icones
# seraient redevenues grises sans que personne comprenne pourquoi.
#
# CE FICHIER TOURNE AVANT « COPY files/ / » (ligne 63 contre ligne 84 du
# Containerfile) : il ne peut donc RIEN verifier des gestes de S, qui n existent
# pas encore a cette etape. Les controles du Windows resident vivent dans
# 40-coutures.sh, qui passe apres les COPY. C est la cause exacte de l echec de
# construction du 2026-08-26 a 03 h 37 — les verifications etaient ici.
dnf5 install -y --setopt=install_weak_deps=False icoutils
command -v wrestool >/dev/null || { echo "ECHEC : wrestool absent." >&2; exit 1; }
command -v icotool  >/dev/null || { echo "ECHEC : icotool absent." >&2; exit 1; }

set +x
echo "  icoutils       : wrestool et icotool poses"
echo "=== 41-windows : fait ==="
