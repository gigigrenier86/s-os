#!/bin/sh
# S sur Windows : relie Ubuntu (WSL) a Windows. Sans danger a relancer.
#
#   - un lien ou un fichier ouvert par un programme Linux s'ouvre dans Windows
#     (une adresse web dans S-Web) : wslview, xdg-open, navigateur par defaut ;
#   - les notifications des programmes Linux sont montrees par la bulle de
#     Constellation (s-notifier, demarre par D-Bus a la premiere notification).
#
# A lancer en root, depuis Windows :
#   wsl.exe -d Ubuntu --exec sh /mnt/c/.../windows/linux/installer-linux.sh
#
#   --verifier   ne change rien ; code 0 si tout est en place, 1 sinon (et dit quoi)
#   DOSSIER      (dernier mot, facultatif) le dossier de compilation de cargo
#
# Chaque outil existe en deux versions : le script de ce dossier, et un programme en
# Rust (windows/rust). Le script est toujours pose. Le programme l'est aussi s'il est
# compile, et c'est lui qui sert :
#   - pas compile, jamais pose : le script sert ;
#   - pas compile, deja pose   : le programme reste en service ;
#   - pose, mais les liens menent au script : retour en arriere voulu, on n'y touche
#     pas. Pour remettre le programme : effacer celui de /usr/local/bin, et relancer.
# Compiler : voir "s-ouvrir" et "s-notifier" dans windows/rust/LISEZ-MOI.md.
set -e

ici=$(cd "$(dirname "$0")" && pwd)
verifier=non
if [ "${1:-}" = --verifier ]; then verifier=oui; shift; fi
dossier=${1:-}

bin=/usr/local/bin
bureau=/usr/share/applications/s-ouvrir-windows.desktop
unite=/etc/systemd/user/s-notifier.service
dbus=/usr/share/dbus-1/services/org.freedesktop.Notifications.service
python_notifier="/usr/bin/python3 $bin/s-notifier"

# Le programme Rust compile pour ce Linux, ou rien.
compile() {
  [ "$(uname -m)" = x86_64 ] || return 0
  for d in "${dossier:-/mnt/c/S-outils/rust-target}" "${dossier:-$ici/../rust/target}"; do
    if [ -f "$d/x86_64-unknown-linux-musl/release/$1" ]; then
      echo "$d/x86_64-unknown-linux-musl/release/$1"
      return 0
    fi
  done
}

# --- qui sert : le script, ou le programme en Rust ? ---------------------------
rust_ouvrir=$(compile s-ouvrir)
ouvrir=s-ouvrir-windows
if [ -x $bin/s-ouvrir ] && [ "$(readlink $bin/xdg-open)" = s-ouvrir-windows ]; then
  rust_ouvrir=
  echo "s-ouvrir : retour au script garde"
elif [ -n "$rust_ouvrir" ] || [ -x $bin/s-ouvrir ]; then
  ouvrir=s-ouvrir
fi

rust_notifier=$(compile s-notifier)
notifier=$python_notifier
if [ -x $bin/s-notifier-rust ] && grep -qxF "ExecStart=$python_notifier" $unite 2>/dev/null; then
  rust_notifier=
  echo "s-notifier : retour au script garde"
elif [ -n "$rust_notifier" ] || [ -x $bin/s-notifier-rust ]; then
  notifier=$bin/s-notifier-rust
fi

if [ $verifier = oui ]; then
  manque=0
  en_place() {   # ce que c'est, puis la commande qui le verifie
    quoi=$1; shift
    "$@" >/dev/null 2>&1 || { echo "a faire : $quoi"; manque=1; }
  }
  en_place "notify-send" command -v notify-send
  en_place "s-ouvrir-windows" cmp -s "$ici/s-ouvrir-windows" $bin/s-ouvrir-windows
  en_place "s-notifier" cmp -s "$ici/s-notifier.py" $bin/s-notifier
  [ -z "$rust_ouvrir" ] || en_place "s-ouvrir (Rust)" cmp -s "$rust_ouvrir" $bin/s-ouvrir
  [ -z "$rust_notifier" ] || en_place "s-notifier (Rust)" cmp -s "$rust_notifier" $bin/s-notifier-rust
  en_place "lien xdg-open" [ "$(readlink $bin/xdg-open)" = $ouvrir ]
  en_place "lien wslview" [ "$(readlink $bin/wslview)" = $ouvrir ]
  en_place "raccourci des liens" grep -qxF "Exec=$ouvrir %u" $bureau
  en_place "unite s-notifier" grep -qxF "ExecStart=$notifier" $unite
  en_place "service D-Bus s-notifier" grep -qxF "Exec=$notifier" $dbus
  [ $manque = 1 ] || echo "en place : $ouvrir, ${notifier##*/}"
  exit $manque
fi

[ "$(id -u)" = 0 ] || { echo "a lancer en root" >&2; exit 1; }

# notify-send : sert aux essais et a des scripts (deux petits paquets).
if ! command -v notify-send >/dev/null 2>&1; then
  apt-get update -qq
  apt-get install -y -qq libnotify-bin
fi

# --- les liens ---------------------------------------------------------------
install -m 755 "$ici/s-ouvrir-windows" $bin/s-ouvrir-windows
[ -z "$rust_ouvrir" ] || install -m 755 "$rust_ouvrir" $bin/s-ouvrir
ln -sfn $ouvrir $bin/xdg-open
ln -sfn $ouvrir $bin/wslview

cat > $bureau <<EOF
[Desktop Entry]
Type=Application
Name=Ouvrir avec Windows
Comment=Ouvre les liens dans le navigateur de Windows
Exec=$ouvrir %u
NoDisplay=true
MimeType=x-scheme-handler/http;x-scheme-handler/https;x-scheme-handler/mailto;text/html;
EOF

# Le navigateur par defaut des programmes Linux (GTK, Qt) : celui de Windows.
if [ ! -e /etc/xdg/mimeapps.list ]; then
  mkdir -p /etc/xdg
  cat > /etc/xdg/mimeapps.list <<'EOF'
[Default Applications]
x-scheme-handler/http=s-ouvrir-windows.desktop
x-scheme-handler/https=s-ouvrir-windows.desktop
x-scheme-handler/mailto=s-ouvrir-windows.desktop
text/html=s-ouvrir-windows.desktop
EOF
elif ! grep -q 's-ouvrir-windows.desktop' /etc/xdg/mimeapps.list; then
  echo "note : /etc/xdg/mimeapps.list existe deja et n'a pas ete modifie" >&2
fi

# $BROWSER, pour les scripts et les terminaux.
cat > /etc/profile.d/s-windows.sh <<'EOF'
export BROWSER=wslview
EOF
grep -q '^BROWSER=' /etc/environment 2>/dev/null || echo 'BROWSER=wslview' >> /etc/environment

# --- les notifications ---------------------------------------------------------
install -m 755 "$ici/s-notifier.py" $bin/s-notifier
[ -z "$rust_notifier" ] || install -m 755 "$rust_notifier" $bin/s-notifier-rust

mkdir -p /etc/systemd/user /usr/share/dbus-1/services
cat > $unite <<EOF
[Unit]
Description=Notifications de S : Linux vers la bulle de Constellation (Windows)

[Service]
Type=dbus
BusName=org.freedesktop.Notifications
ExecStart=$notifier
Restart=on-failure
EOF
cat > $dbus <<EOF
[D-BUS Service]
Name=org.freedesktop.Notifications
Exec=$notifier
SystemdService=s-notifier.service
EOF

# Pris en compte tout de suite, si le bus de session tourne.
systemctl --user daemon-reload >/dev/null 2>&1 || true
busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus ReloadConfig >/dev/null 2>&1 || true

echo "Ubuntu est relie a Windows : liens et fichiers ($ouvrir), notifications (${notifier##*/})."
