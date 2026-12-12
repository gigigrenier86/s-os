#!/usr/bin/bash
# S — ne pas faire tourner des demons pour du materiel qui n'existe pas.
#
# TROIS SYMPTOMES RAPPORTES DU DEMARRAGE REEL, ET TROIS CAUSES DIFFERENTES.
# Ce script n'en traite que deux : la troisieme n'est pas une panne.
#
#   1. « asusd.service — ASUS Notebook Control » en echec, six fois de suite,
#      sur une machine Lenovo. Cause : le portail de la base (« ujust asus »)
#      a superpose asusctl a moitie. CE SCRIPT NE LE RETIRE PAS — il n'est pas
#      dans l'image de S, et le retirer d'ici serait masquer un service que S
#      n'a jamais pose. C'est le geste « s-nettoyer » qui l'enleve, sur la
#      machine. On pose seulement une condition materielle, D'AVANCE, pour que
#      le jour ou quelqu'un reinstalle asusctl sur une machine non-ASUS, le
#      service se taise au lieu d'echouer en boucle.
#
#   2. « cardwired.service — Cardwire Daemon » en echec. Celui-la vient bien de
#      l'image : Bazzite l'a integre le 2026-08-20, en remplacement de
#      switcheroo-control et supergfxctl. C'est un gestionnaire de GPU qui
#      masque une carte aux applications par des crochets eBPF. Sur une machine
#      a GPU integre UNIQUE, il n'a rien a masquer. On le desactive.
#
#   3. « Added device: zram0 » a chaque demarrage. Ce n'est pas une panne, et
#      ce script ne la « repare » donc pas — voir la section zram plus bas, qui
#      explique pourquoi c'est impossible et ce qu'on fait a la place.
set -euo pipefail

echo "=== 39-materiel : des demons pour le materiel present, et lui seul ==="

# ---------------------------------------------------------------------------
# 1. asusd — une condition materielle, posee d'avance
# ---------------------------------------------------------------------------
# POURQUOI UNE CONDITION ET PAS UN MASQUAGE. L'amont d'asusctl a bien prevu le
# probleme : il n'active PAS asusd par un « [Install] », il le fait declencher
# par une regle udev qui exige le vendeur DMI « ASUS* » ET le pilote
# « asus-nb-wmi ». Mais « asus-shutdown.service », lui, porte
# « WantedBy=multi-user.target » ET « Requires=asusd.service » : il tire donc
# asusd a chaque demarrage, meme la ou la regle udev ne l'aurait jamais fait.
# Avec « Restart=on-failure » et « StartLimitBurst=5 », cela donne exactement
# les six lignes en echec vues sur la photo du 2026-08-21.
#
# « ConditionFirmware=smbios-field(...) » lit /sys/class/dmi/id/sys_vendor et
# accepte un motif. C'est la MEME regle que celle d'udev cote amont, exprimee
# la ou elle manque. Une condition non remplie fait SAUTER l'unite en silence,
# sans la mettre en echec — c'est precisement ce qu'on veut.
#
# ATTENTION, PIEGE VERIFIE : dans systemd, plusieurs conditions sont combinees
# en ET, jamais en OU. On n'en pose donc qu'une seule, dont le motif « ASUS* »
# couvre a la fois « ASUS » et « ASUSTeK COMPUTER INC. ». Et on n'ecrit PAS de
# « ConditionFirmware= » vide en tete : cela effacerait toutes les conditions
# de l'unite d'origine, y compris celles que l'amont pourrait ajouter demain.
poser_condition_asus() {
    local unite="$1" racine="$2"
    install -d "${racine}/${unite}.d"
    cat > "${racine}/${unite}.d/10-s-materiel.conf" <<'CONF'
[Unit]
# Pose par S : ne demarrer que sur du vrai materiel ASUS.
# Sur toute autre machine, l'unite est SAUTEE (pas « en echec »).
ConditionFirmware=smbios-field(sys_vendor $= "ASUS*")
CONF
}

for unite in asusd.service asus-shutdown.service; do
    poser_condition_asus "$unite" /usr/lib/systemd/system
done
poser_condition_asus asusd-user.service /usr/lib/systemd/user

# Un « drop-in » qui vise une unite ABSENTE est simplement ignore par systemd.
# On peut donc le poser avant meme que le paquet existe — et c'est tout
# l'interet : il sera deja la si quelqu'un relance « ujust asus ».
echo "  asusd         : condition DMI posee d'avance (l'unite n'est pas dans l'image)"

# ---------------------------------------------------------------------------
# 2. cardwired — desactive, parce qu'il n'a rien a faire ici
# ---------------------------------------------------------------------------
# Il vient de l'image amont et son preset l'active partout, sans regarder le
# materiel. Il refuse par ailleurs de demarrer si /sys/kernel/security/lsm ne
# contient pas « bpf ». Quelle que soit la raison exacte de son echec sur cette
# machine, la conclusion est la meme : un seul GPU, rien a masquer, rien a
# gagner. Il n'existe aucune condition systemd honnete pour « cette machine a
# deux cartes graphiques » — la numerotation de /sys/class/drm n'est pas
# stable — donc on tranche par une desactivation, qui se defait d'une commande.
if [ -f /usr/lib/systemd/system/cardwired.service ]; then
    systemctl disable cardwired.service || true
    echo "  cardwired     : desactive (gestionnaire de GPU, sans objet sur un iGPU unique)"
else
    # S'il disparait de l'amont un jour, on veut le savoir plutot que de
    # laisser une ligne morte dans ce script.
    echo "  cardwired     : ABSENT de l'image amont — plus rien a desactiver"
fi

# ---------------------------------------------------------------------------
# 3. zram — ce qu'on ne repare pas, et pourquoi
# ---------------------------------------------------------------------------
# « Added device: zram0 » a chaque demarrage vient du NOYAU (zram_drv.c), pas
# de systemd. Un peripherique zram est un disque compresse EN MEMOIRE VIVE : il
# n'existe plus quand la machine s'eteint. Il est donc recree a chaque
# demarrage, par construction, et AUCUNE image ne peut le pre-cuire — ce serait
# pre-cuire de la RAM. Le cout est de l'ordre de la milliseconde.
#
# CE QU'ON PEUT FAIRE, ET QU'ON FAIT : que le reglage soit celui de S, decide
# ici, plutot qu'hérité de la base. Detail utile et peu connu : un fragment de
# « zram-generator.conf.d/ » l'emporte sur le fichier principal QUEL QUE SOIT
# son dossier — le .conf principal est lu en premier et a la priorite la plus
# BASSE. On bat donc le /etc/systemd/zram-generator.conf de Bazzite depuis
# /usr, sans jamais toucher a /etc, ce qui est exactement ce qu'il faut sur
# ostree.
#
# Le dimensionnement : toute la memoire, plafonnee a 8 Gio. C'etait la moitie
# jusqu'au 2026-12-12 ; mesure ce jour-la sur l'ASUS Vivo AIO (8 Go, disque
# systeme a plateaux) : zram tenait 3,2 Go de donnees dans 0,8 Go de memoire
# (4 pour 1) et n'avait plus que 0,9 Go de place. Un zram de la taille de la
# memoire ne la consomme pas d'avance — il ne prend que ce qu'il compresse.
# C'est la base (Bazzite) qui pose deja « min(ram, 8192) » ; S l'avait
# divise par deux sans mesure.
# Pour le couper un jour, « zram-size = 0 » suffit : les peripheriques de
# taille finale nulle sont ecartes, et plus aucune unite n'est engendree.
install -d /usr/lib/systemd/zram-generator.conf.d
cat > /usr/lib/systemd/zram-generator.conf.d/90-s-zram.conf <<'CONF'
# Pose par S. Un fragment conf.d l'emporte sur le fichier principal, quel que
# soit son dossier : ceci bat le reglage de la base sans toucher a /etc.
[zram0]
zram-size = min(ram, 8192)
compression-algorithm = zstd
swap-priority = 100
CONF
echo "  zram          : reglage de S pose (min(ram, 8 Gio), zstd) — le peripherique"
echo "                  reste recree a chaque demarrage, c'est de la RAM"

# ---------------------------------------------------------------------------
# 4. La memoire et le disque d'une petite machine — 2026-12-12
# ---------------------------------------------------------------------------
# Mesure sur l'ASUS Vivo AIO (8 Go, S sur un disque de 5400 tr/min) : 10 a
# 30 % du temps bloque sur le disque. Trois pieces, toutes dans files/ :
#   - /etc/sysctl.d/90-s-memoire.conf : compresser plutot que relire le disque
#     (dans /etc, parce que tuned ne relit que /etc/sysctl.d apres un profil) ;
#   - 60-s-lecture-anticipee.rules : la lecture anticipee des disques a
#     plateaux internes, mesuree (voir l'en-tete de la regle) ;
#   - s-filet-memoire.service : un fichier d'echange de secours, sous zram.
# Et mandb sort du demarrage (voir 10-base.sh).
test -s /etc/sysctl.d/90-s-memoire.conf \
    || { echo "ECHEC : 90-s-memoire.conf absent de /etc/sysctl.d." >&2; exit 1; }
grep -qx 'vm.swappiness = 180' /etc/sysctl.d/90-s-memoire.conf \
    || { echo "ECHEC : 90-s-memoire.conf ne pose plus swappiness=180." >&2; exit 1; }
test -s /usr/lib/udev/rules.d/60-s-lecture-anticipee.rules \
    || { echo "ECHEC : la regle de lecture anticipee est absente." >&2; exit 1; }
grep -q 'ATTR{queue/read_ahead_kb}=' /usr/lib/udev/rules.d/60-s-lecture-anticipee.rules \
    || { echo "ECHEC : la regle de lecture anticipee ne pose plus rien." >&2; exit 1; }
chmod 0755 /usr/libexec/s-filet-memoire
bash -n /usr/libexec/s-filet-memoire \
    || { echo "ECHEC : s-filet-memoire contient une erreur de syntaxe." >&2; exit 1; }
grep -q 'swapon --priority 10' /usr/libexec/s-filet-memoire \
    || { echo "ECHEC : le filet ne passe plus apres zram (priorite 10)." >&2; exit 1; }
systemctl enable s-filet-memoire.service
systemctl disable fedora-atomic-desktop-mandb-update.service 2>/dev/null || true
systemctl enable s-mandb-differe.timer
test -L /etc/systemd/system/timers.target.wants/s-mandb-differe.timer \
    || { echo "ECHEC : s-mandb-differe.timer n'est pas active." >&2; exit 1; }
test ! -e /etc/systemd/system/multi-user.target.wants/fedora-atomic-desktop-mandb-update.service \
    || { echo "ECHEC : mandb est encore active au demarrage." >&2; exit 1; }
grep -q '^IOSchedulingClass=idle' /usr/lib/systemd/system/fedora-atomic-desktop-mandb-update.service.d/10-s-limite.conf \
    || { echo "ECHEC : mandb n'est plus en priorite disque idle." >&2; exit 1; }
echo "  memoire       : swappiness 180, filet d'echange sous zram, mandb differe de 15 min"

# ---------------------------------------------------------------------------
# Le controle du carnet : rien hors /usr
# ---------------------------------------------------------------------------
for f in /usr/lib/systemd/system/asusd.service.d/10-s-materiel.conf \
         /usr/lib/systemd/system/asus-shutdown.service.d/10-s-materiel.conf \
         /usr/lib/systemd/user/asusd-user.service.d/10-s-materiel.conf \
         /usr/lib/systemd/zram-generator.conf.d/90-s-zram.conf; do
    test -s "$f" || { echo "ECHEC : $f n'a pas ete pose." >&2; exit 1; }
done

echo "=== 39-materiel : fait ==="
