#!/bin/sh
# linux/installer-linux.sh, essaye sans toucher au vrai Ubuntu.
#
#   wsl.exe -d Ubuntu -u root --exec sh .../essai-installateur-linux.sh [ANCIEN]
#
# ANCIEN (facultatif) : l'installer-linux.sh d'avant les programmes Rust, pose a cote de
# s-ouvrir-windows et de s-notifier.py. Sans programme compile, le nouveau doit ecrire
# exactement les memes fichiers que lui.
#
# Tout se passe dans un espace de montage prive : /usr et /etc y sont des calques en
# memoire, /run y est vide (le bus de session n'est donc pas joint). Les vrais fichiers
# sont releves avant et apres. Il faut les deux programmes compiles (voir LISEZ-MOI.md).
ici=$(cd "$(dirname "$0")" && pwd)
FICHIERS="/usr/local/bin/s-ouvrir /usr/local/bin/s-ouvrir-windows /usr/local/bin/s-notifier
/usr/local/bin/s-notifier-rust /usr/local/bin/xdg-open /usr/local/bin/wslview
/usr/share/applications/s-ouvrir-windows.desktop /etc/systemd/user/s-notifier.service
/usr/share/dbus-1/services/org.freedesktop.Notifications.service
/etc/xdg/mimeapps.list /etc/profile.d/s-windows.sh"

releve() {
  for f in $FICHIERS /etc/environment; do
    if [ -L "$f" ]; then echo "$f -> $(readlink "$f")"
    elif [ -e "$f" ]; then echo "$f $(stat -c '%a %u:%g' "$f") $(sha256sum < "$f")"
    else echo "$f absent"; fi
  done
}

if [ "$1" != dedans ]; then
  [ "$(id -u)" = 0 ] || { echo "a lancer en root" >&2; exit 2; }
  avant=$(releve; stat -c '%n %Y' $FICHIERS 2>/dev/null)
  unshare -m --propagation private sh "$0" dedans "$1"
  code=$?
  apres=$(releve; stat -c '%n %Y' $FICHIERS 2>/dev/null)
  if [ "$avant" = "$apres" ]; then echo "OK    le vrai Ubuntu n'a pas change"
  else echo "FAUX  LE VRAI UBUNTU A CHANGE"; code=1; fi
  exit $code
fi

# --- dans l'espace prive ---------------------------------------------------------
ancien=$2
t=/media
mount -t tmpfs essai $t || exit 2
mkdir $t/compile $t/rien $t/ref
for d in /mnt/c/S-outils/rust-target "$ici/../target"; do
  r=$d/x86_64-unknown-linux-musl/release
  [ -f $t/compile/x86_64-unknown-linux-musl/release/s-ouvrir ] && break
  if [ -f "$r/s-ouvrir" ] && [ -f "$r/s-notifier" ]; then
    mkdir -p $t/compile/x86_64-unknown-linux-musl/release
    cp "$r/s-ouvrir" "$r/s-notifier" $t/compile/x86_64-unknown-linux-musl/release/
  fi
done
R=$t/compile/x86_64-unknown-linux-musl/release
[ -f $R/s-ouvrir ] || { echo "s-ouvrir et s-notifier ne sont pas compiles" >&2; exit 2; }
for d in usr etc; do
  mkdir -p $t/$d/haut $t/$d/travail
  mount -t overlay essai -o lowerdir=/$d,upperdir=$t/$d/haut,workdir=$t/$d/travail /$d || exit 2
done
mount -t tmpfs essai /run || exit 2

installer=$ici/../../linux/installer-linux.sh
faux=0
constat() {   # ce qu'on attend, puis la commande
  quoi=$1; shift
  if "$@" >/dev/null 2>&1; then echo "OK    $quoi"; else echo "FAUX  $quoi"; faux=$((faux + 1)); fi
}
non() { ! "$@"; }
pose() { sh "$installer" "$1" > $t/sortie 2>&1 || { echo "FAUX  l'installateur a echoue :"; cat $t/sortie; faux=$((faux + 1)); }; }
a_jour() { sh "$installer" --verifier "$1"; }
neuf() { rm -f $FICHIERS; sed -i '/^BROWSER=/d' /etc/environment; }
ouvre() { [ "$(readlink /usr/local/bin/xdg-open)" = "$1" ] && [ "$(readlink /usr/local/bin/wslview)" = "$1" ] \
  && grep -qxF "Exec=$1 %u" /usr/share/applications/s-ouvrir-windows.desktop; }
notifie() { grep -qxF "ExecStart=$1" /etc/systemd/user/s-notifier.service \
  && grep -qxF "Exec=$1" /usr/share/dbus-1/services/org.freedesktop.Notifications.service; }
PY="/usr/bin/python3 /usr/local/bin/s-notifier"
RS=/usr/local/bin/s-notifier-rust

echo "== PC neuf, programmes compiles"
neuf
constat "la verification voit qu'il manque tout" non a_jour $t/compile
pose $t/compile
constat "les liens passent par le programme Rust" ouvre s-ouvrir
constat "les notifications aussi" notifie $RS
constat "les programmes poses sont ceux qui sont compiles" sh -c "cmp $R/s-ouvrir /usr/local/bin/s-ouvrir && cmp $R/s-notifier $RS"
constat "les scripts sont a cote" sh -c "cmp '$ici/../../linux/s-ouvrir-windows' /usr/local/bin/s-ouvrir-windows && cmp '$ici/../../linux/s-notifier.py' /usr/local/bin/s-notifier"
constat "xdg-open repond (a blanc)" /usr/local/bin/xdg-open --dry-run https://example.org
constat "la verification dit que tout est en place" a_jour $t/compile
releve > $t/un; pose $t/compile; releve > $t/deux
constat "relance : rien ne change" cmp $t/un $t/deux

echo "== le programme compile n'est plus la"
constat "la verification ne demande rien" a_jour $t/rien
pose $t/rien; releve > $t/deux
constat "le Rust deja pose reste en service" cmp $t/un $t/deux

echo "== un programme plus recent est compile, pendant que l'ancien tourne"
cp /bin/sleep /usr/local/bin/s-ouvrir 2>/dev/null; cp "$(readlink -f /usr/bin/python3)" $RS
$RS -c 'import time; time.sleep(30)' & tourne=$!
sleep 0.3
constat "la verification le voit" non a_jour $t/compile
constat "l'ancien tourne" kill -0 $tourne
pose $t/compile; releve > $t/deux
constat "il est remplace" cmp $t/un $t/deux
kill $tourne 2>/dev/null; wait $tourne 2>/dev/null

echo "== retour en arriere voulu (les lignes du LISEZ-MOI)"
( cd /usr/local/bin && ln -sfn s-ouvrir-windows xdg-open && ln -sfn s-ouvrir-windows wslview \
  && sed -i 's/^Exec=s-ouvrir[-a-z]*/Exec=s-ouvrir-windows/' /usr/share/applications/s-ouvrir-windows.desktop )
constat "un seul des deux est revenu : la verification l'accepte" a_jour $t/compile
sed -i 's,=/usr/local/bin/s-notifier-rust,=/usr/bin/python3\x20/usr/local/bin/s-notifier,' \
  /etc/systemd/user/s-notifier.service /usr/share/dbus-1/services/org.freedesktop.Notifications.service
constat "les deux sont revenus : la verification l'accepte" a_jour $t/compile
pose $t/compile
constat "l'installateur ne rebranche pas les liens" ouvre s-ouvrir-windows
constat "ni les notifications" notifie "$PY"
rm /usr/local/bin/s-ouvrir $RS
pose $t/compile; releve > $t/deux
constat "programmes effaces puis relance : le Rust revient" cmp $t/un $t/deux

echo "== PC neuf, rien de compile"
neuf; pose $t/rien; releve > $t/script
constat "les liens passent par le script" ouvre s-ouvrir-windows
constat "les notifications aussi" notifie "$PY"
constat "aucun programme Rust pose" sh -c "[ ! -e /usr/local/bin/s-ouvrir ] && [ ! -e $RS ]"
constat "la verification dit que tout est en place" a_jour $t/rien
constat "puis on compile : la verification le voit" non a_jour $t/compile
pose $t/compile; releve > $t/deux
constat "et l'installateur passe au Rust" cmp $t/un $t/deux
if [ -n "$ancien" ]; then
  neuf; sh "$ancien" >/dev/null 2>&1; releve > $t/ref/ancien
  constat "sans Rust : memes fichiers que l'ancien installateur" cmp $t/ref/ancien $t/script
fi

echo "== un lien abime"
pose $t/compile; ln -sfn ailleurs /usr/local/bin/wslview
constat "la verification le voit" non a_jour $t/compile
pose $t/compile; releve > $t/deux
constat "l'installateur le repare" cmp $t/un $t/deux

echo "ESSAI FINI : $faux ecart(s)"
[ $faux = 0 ]
