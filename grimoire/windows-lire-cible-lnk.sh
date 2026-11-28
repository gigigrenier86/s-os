#!/usr/bin/bash
# GRIMOIRE — lire la cible d'un raccourci Windows (.lnk) sans bibliothèque
# PREUVE : 2026-08-23. Banc sur trois fichiers : un .lnk portant le chemin en
#          ANSI et en UTF-16 (rendu correct), un ne le portant qu'en UTF-16
#          (rendu correct — c'est le cas que le seul motif ANSI manquerait),
#          un fichier de 200 octets nuls (rien rendu, aucune erreur).
# PREUVE : 2026-11-27, sur `s`, les 13 raccourcis REELS du Windows de S. La
#          version d'avant ignorait celui de Flyff, sans un mot ; celle-ci le
#          resout en C:\FlyffUS\Flyff.exe, et rend les memes cibles que
#          l'ancienne pour les 12 autres (programmes presents ou desinstalles).
# POUR   : moissonner ce qu'un installateur Windows a posé, quand on ne peut
#          pas compter sur winemenubuilder — Proton le désactive couramment,
#          et alors applications/wine/ reste vide.
#
# POURQUOI ON NE PARSE PAS LE FORMAT
# « Shell Link (.LNK) » a une demi-douzaine de structures optionnelles, chaînées
# par un champ de drapeaux : LinkTargetIDList, LinkInfo, StringData, ExtraData.
# La cible peut vivre dans LinkInfo.LocalBasePath, dans sa variante Unicode, ou
# seulement dans une liste d'identifiants de shell qu'il faudrait interpréter.
# Écrire tout cela pour en tirer un chemin serait beaucoup de code, et du code
# qui casse sur la variante qu'on n'avait pas prévue.
#
# CE QU'ON FAIT À LA PLACE, ET CE QUE ÇA VAUT
# On relève dans les octets bruts TOUS les chemins absolus, dans les deux
# encodages, du plus long au plus court, et on garde le premier qui désigne un
# vrai .exe sur le disque. Ce n'est pas exact au sens du format, c'est exact au
# sens du résultat sur ce que produisent de vrais installateurs.
#
# LE PIÈGE PAYÉ LE 2026-11-27 : UNE CIBLE SANS EXTENSION
# L'installateur de Flyff (Inno Setup 5.2.3) écrit « C:\FlyffUS\Flyff » — sans
# « .exe ». Windows le lance quand même : CreateProcess ajoute « .exe » à un nom
# qui n'a AUCUNE extension. La première version exigeait « .exe » dans le
# motif : le raccourci était ignoré, et Flyff (5,2 Go installés) n'apparaissait
# nulle part. winemenubuilder, lui, avait créé le dossier « Programs/FlyffUS »
# et rien dedans — Wine avait buté au même endroit. resoudre_exe_wine fait ce
# que fait CreateProcess, casse ignorée comme sous Windows.
#
# LA LIMITE, NOMMÉE : un .lnk dont la cible n'existerait QUE sous forme de
# LinkTargetIDList ne rendra rien. Le geste appelant doit donc compter ce qu'il
# a ignoré et le dire, jamais se taire — c'est le silence, pas l'échec, qui a
# rendu la panne de VLC introuvable, puis celle de Flyff.
#
# EMPLOI
#   while IFS= read -r c; do
#       exe="$(resoudre_exe_wine "$(vers_linux_wine "$WINEPREFIX" "$c")")" && break
#   done < <(lire_cibles_lnk "fichier.lnk")

lire_cibles_lnk() {
    python3 - "$1" <<'PY' 2>/dev/null
import re
import sys

try:
    donnees = open(sys.argv[1], "rb").read()
except OSError:
    sys.exit(0)

trouves = set()

# Au moins un element apres la lettre de lecteur : « C:\ » seul n'est pas une
# cible.
motif = rb'[A-Za-z]:\\(?:[^\x00-\x1f\\/:*?"<>|]+\\)*[^\x00-\x1f\\/:*?"<>|]+'
for m in re.finditer(motif, donnees):
    trouves.add(m.group().decode("latin-1"))

# La meme chose en UTF-16LE : un octet nul apres chaque caractere.
motif16 = rb'[A-Za-z]\x00:\x00\\\x00(?:[^\x00\x01-\x1f]\x00)+'
for m in re.finditer(motif16, donnees):
    try:
        trouves.add(m.group().decode("utf-16-le"))
    except (UnicodeDecodeError, ValueError):
        pass

for t in sorted(trouves, key=len, reverse=True):
    print(t.rstrip("\\"))
PY
}

# Un chemin Linux candidat -> le .exe qu'il désigne, comme CreateProcess : tel
# quel s'il finit par .exe, sinon nom + « .exe » quand le nom n'a AUCUNE
# extension. La casse ne compte pas, comme sous Windows.
resoudre_exe_wine() {
    local p="$1" base dossier
    [ -n "$p" ] || return 1
    base="$(basename "$p")"
    dossier="$(dirname "$p")"
    case "${base,,}" in
        *.exe) [ -f "$p" ] && { printf '%s\n' "$p"; return 0; }; return 1 ;;
        *.*)   return 1 ;;
    esac
    [ -d "$dossier" ] || return 1
    p="$(find "$dossier" -maxdepth 1 -type f -iname "$base.exe" -print -quit 2>/dev/null)"
    [ -n "$p" ] && { printf '%s\n' "$p"; return 0; }
    return 1
}

# Chemin Windows -> chemin Linux, par la table que Wine tient lui-même. Vaut
# pour TOUS les lecteurs mappés, pas seulement C:.
#   BARRE=$(printf '\134\134')   # doublée : « tr » interprète les échappements
vers_linux_wine() {
    local prefixe="$1" win="$2" lettre reste barre
    barre=$(printf '\134\134')
    lettre="$(printf '%s' "${win:0:1}" | tr 'A-Z' 'a-z')"
    reste="$(printf '%s' "${win:3}" | tr "$barre" '/')"
    printf '%s/dosdevices/%s:/%s' "$prefixe" "$lettre" "$reste"
}
