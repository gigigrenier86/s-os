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
set -e

ici=$(cd "$(dirname "$0")" && pwd)
[ "$(id -u)" = 0 ] || { echo "a lancer en root" >&2; exit 1; }

# notify-send : sert aux essais et a des scripts (deux petits paquets).
if ! command -v notify-send >/dev/null 2>&1; then
  apt-get update -qq
  apt-get install -y -qq libnotify-bin
fi

# --- les liens ---------------------------------------------------------------
install -m 755 "$ici/s-ouvrir-windows" /usr/local/bin/s-ouvrir-windows
ln -sf s-ouvrir-windows /usr/local/bin/wslview
ln -sf s-ouvrir-windows /usr/local/bin/xdg-open

cat > /usr/share/applications/s-ouvrir-windows.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Ouvrir avec Windows
Comment=Ouvre les liens dans le navigateur de Windows
Exec=s-ouvrir-windows %u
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
install -m 755 "$ici/s-notifier.py" /usr/local/bin/s-notifier

mkdir -p /etc/systemd/user /usr/share/dbus-1/services
cat > /etc/systemd/user/s-notifier.service <<'EOF'
[Unit]
Description=Notifications de S : Linux vers la bulle de Constellation (Windows)

[Service]
Type=dbus
BusName=org.freedesktop.Notifications
ExecStart=/usr/bin/python3 /usr/local/bin/s-notifier
Restart=on-failure
EOF
cat > /usr/share/dbus-1/services/org.freedesktop.Notifications.service <<'EOF'
[D-BUS Service]
Name=org.freedesktop.Notifications
Exec=/usr/bin/python3 /usr/local/bin/s-notifier
SystemdService=s-notifier.service
EOF

# Pris en compte tout de suite, si le bus de session tourne.
systemctl --user daemon-reload >/dev/null 2>&1 || true
busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus ReloadConfig >/dev/null 2>&1 || true

echo "Ubuntu est relie a Windows : liens, fichiers, notifications."
