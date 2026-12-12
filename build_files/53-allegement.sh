#!/usr/bin/bash
set -euxo pipefail

# ==========================================================================
# Allegement — retirer ce qui ne sert pas a S, sans toucher a ses fonctions
# ==========================================================================
# Chaque retrait porte sa raison, et une verification qu'il n'a rien casse.
# Les gains sont mesures sur l'image du 2026-10-23 (audit complet).

# --- locale-archive.real : un doublon de 223 Mo ----------------------------
# Deux fichiers DISTINCTS (2 inodes), 233 Mo chacun, dans /usr/lib/locale.
# Le « .real » est un reliquat ; le vrai est « locale-archive », le chemin
# standard que tout le monde lit. On ne touche qu'au reliquat.
if [ -f /usr/lib/locale/locale-archive ] && [ -f /usr/lib/locale/locale-archive.real ]; then
    rm -f /usr/lib/locale/locale-archive.real
    echo "  locale-archive.real retire (doublon de 223 Mo)"
fi
[ -s /usr/lib/locale/locale-archive ] \
    || { echo "ECHEC : locale-archive a disparu." >&2; exit 1; }

# --- /usr/share/doc : la documentation (207 Mo) ---------------------------
# Les LICENCES vivent dans /usr/share/licenses (garde, obligation legale),
# pas ici. Aucune application ne lit /usr/share/doc pour fonctionner.
rm -rf /usr/share/doc
echo "  /usr/share/doc retire (207 Mo)"

# --- ibus : la pile de saisie CJK, fcitx5 est garde -----------------------
# Deux moteurs de saisie complets cohabitaient. S est KDE : fcitx5 est le
# natif (kcm_fcitx5). ibus et ses moteurs (japonais/coreen/chinois) partent.
#
# CE SCRIPT SUPPOSAIT QUE fcitx5 ETAIT DANS LA BASE, ET C'ETAIT VRAI SOUS
# FEDORA 44. Le 2026-11-04, Bazzite :stable est passe a Fedora 45 : fcitx5 n'y
# est plus (la construction est tombee ici, « fcitx5 a disparu » — le garde-fou
# ci-dessous a fait son travail : retirer ibus sans fcitx5 laissait la machine
# sans aucun moteur de saisie). On installe donc l'ensemble que la machine a
# aujourd'hui sous Fedora 44 (releve par « rpm -qa | grep fcitx »), au lieu de
# le supposer. Sur une base qui l'a deja, « dnf5 install » ne fait rien.
dnf5 install -y \
    fcitx5 fcitx5-chewing fcitx5-chinese-addons fcitx5-hangul fcitx5-lua \
    fcitx5-m17n fcitx5-mozc fcitx5-qt6 fcitx5-table-extra
# Le module de reglages KDE est FACULTATIF : sous Fedora 45 nu, kcm-fcitx5 exige
# libPlasma.so.7 que nul depot ne fournit (probablement ce qui a fait perdre
# fcitx5 a la base). Sans lui la saisie marche, seule la fenetre de reglages
# manque ; un paquet casse d'amont ne doit pas empecher de construire l'image.
dnf5 install -y kcm-fcitx5 \
    || echo "  kcm-fcitx5 non installable ici — saisie operationnelle, reglages KDE absents"
dnf5 remove -y \
    ibus ibus-panel ibus-setup \
    ibus-anthy ibus-anthy-python ibus-hangul ibus-libpinyin \
    ibus-m17n ibus-typing-booster ibus-chewing
command -v fcitx5 >/dev/null \
    || { echo "ECHEC : fcitx5 a disparu — la saisie n'aurait plus de moteur." >&2; exit 1; }
echo "  ibus retire, fcitx5 conserve"

# --- Ce que rien n'utilise dans S — 2026-12-12 (~730 Mo) ------------------
# Releve sur l'ASUS Vivo AIO, paquet par paquet, avec
# « dnf5 repoquery --installed --whatrequires » (qui voit aussi les
# dependances par bibliotheque, contrairement a « rpm -q --whatrequires ») :
# aucun paquet hors de cette liste ne depend de ceux-ci, et ni S ni les
# scripts de Bazzite (/usr/bin, /usr/libexec, /usr/share/ublue-os) ne les
# appellent.
#   fonds d'ecran de KDE    294 Mo  Constellation ne les lit pas, S a les siens
#   theme Oxygen            160 Mo  S utilise Breeze (icones, curseurs, style)
#   Akonadi + MariaDB       ~120 Mo la base de l'agenda et du courriel de KDE ;
#                                   aucune application qui s'en sert
#   boto3 / botocore        ~125 Mo la bibliotheque Amazon Web Services pour Python
# On ne retire que ce qui est la : « dnf5 remove » d'un nom absent peut faire
# echouer toute la transaction, et un « || true » la-dessus laisserait l'image
# lourde sans un mot.
inutiles=$(rpm -q --qf '%{NAME}\n' \
    plasma-workspace-wallpapers \
    plasma-oxygen plasma-oxygen-qt5 plasma-oxygen-qt6 \
    oxygen-cursor-themes oxygen-icon-theme oxygen-sounds \
    akonadi-server akonadi-server-mysql \
    mariadb-server mariadb-backup mariadb-cracklib-password-check mariadb-gssapi-server \
    python3-boto3 python3-botocore python3-s3transfer \
    | grep -v ' is not installed$' || true)
if [ -n "$inutiles" ]; then
    # shellcheck disable=SC2086
    dnf5 remove -y $inutiles
fi
# Le retrait ne doit avoir emporte rien de ce dont S se sert.
for p in plasma-workspace kwin breeze-cursor-theme breeze-icon-theme; do
    rpm -q "$p" >/dev/null 2>&1 \
        || { echo "ECHEC : le retrait a emporte $p." >&2; exit 1; }
done
test -s /usr/share/wallpapers/FoudreGelee/contents/images/3840x2160.png \
    || { echo "ECHEC : le fond de S a disparu avec les fonds de KDE." >&2; exit 1; }
echo "  fonds KDE, Oxygen, Akonadi/MariaDB, boto3 retires"

# --- homebrew.tar.zst : l'archive bootstrap de Bazzite (157 Mo) -----------
# brew vit deja dans /home/linuxbrew ; l'archive n'est jamais re-depliee.
rm -f /usr/share/homebrew.tar.zst /usr/share/applications/bbrew.desktop
echo "  homebrew.tar.zst + bbrew retires (157 Mo)"

# --- Locales : fr + en seulement ------------------------------------------
# Demande de l'utilisateur : garder le francais ET l'anglais, retirer le
# reste. Les applications retombent sur l'anglais pour les langues absentes.
find /usr/share/locale -mindepth 1 -maxdepth 1 -type d \
    ! -name 'fr*' ! -name 'en*' ! -name 'C*' ! -name 'POSIX*' \
    -exec rm -rf {} +
echo "  locales reduites a fr + en"

echo "=== 53-allegement : fait ==="