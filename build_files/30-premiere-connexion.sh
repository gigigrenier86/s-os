#!/usr/bin/bash
set -euxo pipefail

# ==========================================================================
# Les coutures — ce qui fait qu'un compte neuf est pret a la seconde ou il
# s'ouvre
# ==========================================================================
# Poser les logiciels dans l'image ne suffit pas : les extensions d'un
# editeur vivent dans le dossier personnel.
#
# D'ou « /etc/skel », le squelette recopie dans le dossier de CHAQUE compte
# cree. Et il se trouve que /etc est le bon endroit pour ca : contrairement a
# /opt, /home ou /usr/local, ce n'est PAS un lien vers /var — verifie sur le
# systeme installe. Il est stocke dans le commit sous /usr/etc puis fusionne
# au deploiement. C'est donc durable.
#
# LIMITE A CONNAITRE : /etc/skel ne sert que les comptes crees APRES le
# deploiement. Un compte deja existant ne recevra rien.

SKEL=/etc/skel/.vscode
install -d -m 0755 "${SKEL}"

# LES EXTENSIONS NE SONT PLUS DANS L'IMAGE depuis le 2026-12-12 (« que tous
# les natifs soient des options ») : /etc/skel/.vscode pesait 429 Mo dans
# l'image, pour ne servir qu'aux comptes crees APRES le deploiement — un
# compte deja existant n'en recevait rien. Claude Code et le pack francais se
# posent desormais par « Options de S » (code --install-extension, dans le
# dossier de l'utilisateur), et VS Code les tient ensuite a jour lui-meme.
#
# Ce qui reste ici est minuscule : l'editeur s'ouvre en francais sans qu'on
# ait a le lui demander. VS Code n'ecrase jamais un argv.json deja present :
# l'utilisateur garde la main.
printf '{\n\t"locale": "fr"\n}\n' > "${SKEL}/argv.json"
chmod -R a+rX "${SKEL}"
test ! -e "${SKEL}/extensions" \
    || { echo "ECHEC : des extensions VS Code sont revenues dans /etc/skel." >&2; exit 1; }
echo "  /etc/skel/.vscode : argv.json seul ($(du -sh "${SKEL}" | cut -f1)) — extensions par « Options de S »"

# --------------------------------------------------------------------------
# Ce qui reste a faire ici, et qui n'est pas oublie
# --------------------------------------------------------------------------
# Les vraies coutures entre les trois mondes attendent le jalon 5 :
#   1. un seul menu, ou un .exe, un .apk et une application native se rangent
#      ensemble deliberement ;
#   2. un seul dossier personnel, vu depuis Z:\ sous Wine et depuis
#      /storage/emulated/0 sous Android ;
#   3. un seul presse-papiers — Waydroid le fait mal, ce sera du vrai travail ;
#   4. un seul jeu d'associations de fichiers.
echo "Coutures inter-mondes : jalon 5, rien a poser encore."
