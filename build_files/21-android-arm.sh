#!/usr/bin/bash
# Verifier que libhoudini (traduction ARM d'Android) est ENCORE telechargeable,
# et qu'il vaut toujours le condensat que S a releve.
#
# CHANGE LE 2026-12-06 : L'ARCHIVE N'ENTRE PLUS DANS L'IMAGE. Elle y etait
# depuis le 2026-08-30 (69 Mo, recopies depuis la cle a CHAQUE installation,
# pour un usage qui n'arrive que si l'utilisateur veut des applications
# Android qui n'existent qu'en ARM). Le geste « s-android --traduction-arm »
# la telecharge maintenant lui-meme, avec le MEME condensat — voir
# s_android_traduction_arm_installer (partage-android.sh). Ce script ne garde
# que la moitie qui protege : si l'amont retirait le fichier ou le changeait,
# c'est la CONSTRUCTION qui echouerait, pas l'utilisateur un soir au hasard.
#
# CODE NOIR ASSUME, PAS CACHE — voir CLAUDE.md, 2026-08-30. Ce binaire est
# proprietaire (vendor Intel, republie par un mainteneur communautaire —
# supremegamers — sans licence documentee), verifie par MD5 seul : c'est le
# seul controle que l'amont lui-meme applique (ublue-os/waydroid_script,
# stuff/houdini.py, releve mot pour mot le 2026-08-30). Decision prise avec
# l'utilisateur : S ne le distribue plus dans son image, mais l'installation
# reste a un geste, avec un mot de passe, a la demande.
#
# L'installation elle-meme (extraction dans /var/lib/waydroid/overlay/system,
# houdini.rc, proprietes Android) reste un GESTE : /var/lib/waydroid n'existe
# pas a la construction.
#
# SEULE LA VERSION ANDROID 13 EST CABLEE : c'est celle de S (LineageOS
# 20.0, sdk 33 — mesure par android_plateforme.py le 2026-08-30). L'URL et
# l'empreinte sont EXACTEMENT celles que porte stuff/houdini.py chez
# l'amont pour cette version, extraites par ast.literal_eval, jamais
# devinees. Elles sont aussi ecrites dans partage-android.sh (S_HOUDINI_URL,
# S_HOUDINI_MD5) : 40-coutures.sh verifie que les deux endroits concordent.
set -euxo pipefail

TRAVAIL=/tmp/houdini-precuisson
mkdir -p "$TRAVAIL"

URL="https://github.com/supremegamers/vendor_intel_proprietary_houdini/archive/7e21ea3f63bd89e9e8af54e32da41bd8b65c93a1.zip"
MD5_ATTENDU="f8cf5db10e5fdb9b77e98e515a9b08c9"

curl -fsSL --retry 3 -o "$TRAVAIL/libhoudini.zip" "$URL"

# LE CONDENSAT PUBLIE PAR L'AMONT FAIT FOI, MEME DISCIPLINE QU'AVANT :
# jamais un octet installe sans qu'il corresponde. MD5 seul est le controle
# que l'amont applique lui-meme — pas mieux, pas moins, verifie mot pour mot.
MD5_OBTENU="$(md5sum "$TRAVAIL/libhoudini.zip" | cut -d' ' -f1)"
if [ "$MD5_ATTENDU" != "$MD5_OBTENU" ]; then
    echo "ECHEC : le condensat de libhoudini ne correspond pas." >&2
    echo "  attendu $MD5_ATTENDU" >&2
    echo "  obtenu  $MD5_OBTENU" >&2
    exit 1
fi

rm -rf "$TRAVAIL"

set +x
echo "libhoudini : source verifiee (Android 13, Intel), NON pre-cuite dans l'image"
echo "=== 21-android-arm : fait ==="
