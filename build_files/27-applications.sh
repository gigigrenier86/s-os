#!/usr/bin/bash
set -euxo pipefail
source /ctx/build_files/lib-opt.sh

# ==========================================================================
# Les applications : emulation et visioconference
# ==========================================================================

# ------------------------------------------------------------- RetroArch --
# SORTI DE L'IMAGE le 2026-12-12, a la demande de l'utilisateur (« que tous
# les natifs soient des options »). Il pesait 230 Mo en 17 paquets (retroarch,
# ses assets, ses filtres et quatorze coeurs) et n'avait ete lance que 7 fois
# depuis aout. Il se pose desormais par « Options de S », en Flatpak officiel
# de libretro (org.libretro.RetroArch) — meme identifiant d'application que
# le paquet Fedora, donc l'etoile et l'epingle survivent. Le Flatpak garde son
# telechargeur de coeurs en marche, ce que la construction Fedora coupait.
# « Retro rapide » (s-retro-rapide) lance le Flatpak.

# ---------------------------------------------------- Lecteur video : VLC --
# Pose jusqu'au 2026-12-12 par 29-iptv.sh, pour le lecteur IPTV de S, retire
# ce jour-la (« enleve l'iptv »). VLC reste parce que c'est le seul lecteur
# video de la machine et l'ouvreur par defaut des videos — sans lui, un
# double-clic sur une video n'ouvrirait plus rien. vlc-libs est deja dans la
# base (tire par phonon) ; on ajoute l'interface.
dnf5 install -y --setopt=install_weak_deps=False vlc
if rpm -ql vlc 2>/dev/null | grep -E '^/(var|opt)/|^/usr/local/'; then
    echo "ECHEC : vlc a pose des fichiers hors de /usr et /etc." >&2
    exit 1
fi

# ------------------------------------------------------- Archives : Ark ---
# DEMANDE EXPLICITE DE L'UTILISATEUR (« incorpore 7zip a S »). VERIFIE AVANT
# D'AGIR, PAS SUPPOSE : « ark » et « 7zip » sont deja dans l'image de base
# « ghcr.io/ublue-os/bazzite:stable » — rejoue le 2026-09-22 dans un conteneur
# jetable, tout neuf, jamais touche par cette machine : « dnf5 install ark
# 7zip » y repond « Package … is already installed » pour les DEUX, avant
# meme que ce script n'existe. Rien n'y etait donc casse ni absent ; les deux
# etaient deja herites, et le geste « Compresser » du clic droit
# (« noyau.py::compresser() », qui appelle « ark » depuis le 2026-08-26)
# fonctionnait deja sans que ce depot le sache.
#
# Ce qui est ecrit ici n'est donc pas un correctif : c'est une DECLARATION
# explicite d'une dependance dont S se sert deja, pour ne plus en dependre
# par accident. « rpm -q --whatrequires ark/7zip » rend vide sur cette
# machine : rien ne les REQUIERT, l'amont les pose par choix de paquetage —
# un choix qu'il pourrait un jour changer sans avertir. Meme regle que
# « waydroid-launcher » dans 20-android.sh : on verifie que l'amont fournit
# toujours ce qu'on suppose, on ne le devine pas.
#
# CE QUE CA N'EST PAS : un gain de vitesse. Mesure sur cette machine avant
# d'ecrire cette ligne : compresser 269 Mio de contenu realiste (80 Mio de
# binaire deja compresse + du texte tres compressible) prend 18 s avec
# « zip », 79 s avec « 7z a » par defaut — 7-Zip est plus LENT a compresser
# ici, son reglage par defaut (LZMA2) visant le taux de compression et non la
# vitesse (87,6 Mio contre 143,0 Mio, pas plus vite). Ce que 7-Zip apporte
# reellement est le format .7z lui-meme, que rien d'autre ne sait ouvrir, via
# le plugin « cli7z » d'Ark deja present (kerfuffle_cli7z.so) mais inerte
# sans le binaire « 7z ».
dnf5 install -y --setopt=install_weak_deps=False ark 7zip

# ---------------------------------------------------------- Verification --
# RetroArch ne doit plus etre dans l'image, meme si la base venait un jour a
# le poser : on le retire s'il est la, puis on le verifie.
if rpm -q retroarch >/dev/null 2>&1; then
    dnf5 remove -y 'retroarch*' 'libretro-*'
fi
if rpm -q retroarch >/dev/null 2>&1 || [[ -e /usr/bin/retroarch ]]; then
    echo "ECHEC : RetroArch est encore dans l'image — il est passe en option." >&2
    exit 1
fi
[[ -x /usr/bin/ark ]] || { echo "ABSENT : /usr/bin/ark" >&2; exit 1; }

# Rapport non bloquant : voir la note de 26-outils.sh.
echo "Applications posees : ark, 7zip ; RetroArch passe dans « Options de S »."
