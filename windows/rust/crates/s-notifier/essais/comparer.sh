#!/bin/sh
# Ancien s-notifier.py contre binaire Rust : meme appels, chacun sur son bus
# prive et dans son dossier d'essai. Aucune bulle : le bus ne connait aucun
# service installe et rien n'est depose chez Windows.
ancien=$1
nouveau=$2
ici=$(dirname "$0")
t=$(mktemp -d /tmp/s-notifier-essai.XXXXXX) || exit 1

cat >"$t/bus.conf" <<'EOF'
<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN"
 "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig>
  <type>session</type>
  <listen>unix:tmpdir=/tmp</listen>
  <auth>EXTERNAL</auth>
  <policy context="default">
    <allow send_destination="*" eavesdrop="true"/>
    <allow eavesdrop="true"/>
    <allow own="*"/>
  </policy>
</busconfig>
EOF

dbus-run-session --config-file="$t/bus.conf" -- sh "$ici/une_version.sh" python "$t" "$ici" \
  python3 -I -B "$ici/ancien.py" "$ancien" &
a=$!
dbus-run-session --config-file="$t/bus.conf" -- sh "$ici/une_version.sh" rust "$t" "$ici" "$nouveau" &
b=$!
wait $a $b

contenu() {
  # Les fichiers dans l'ordre ou le lecteur les prend, sans l'heure.
  for f in $(ls "$t/$1" | sort); do
    case $f in
      *-*.json) printf '%s %s\n' "${f##*-}" "$(sed -E 's/"quand": [0-9]+(\.[0-9]+)?\}/"quand": T}/' "$t/$1/$f")" ;;
      *) echo "$f" ;;
    esac
  done
}
contenu python >"$t/python.fichiers"
contenu rust >"$t/rust.fichiers"

echo "=== reponses : $(wc -l <"$t/python.rep") lignes (ancien), $(wc -l <"$t/rust.rep") (Rust)"
diff "$t/python.rep" "$t/rust.rep" && echo "identiques"
echo "=== fichiers : $(grep -c '{' "$t/python.fichiers") messages (ancien), $(grep -c '{' "$t/rust.fichiers") (Rust)"
diff "$t/python.fichiers" "$t/rust.fichiers" && echo "identiques"
echo "=== apercu des reponses (Rust)"
grep -vE '^rafale-(0[3-9]|1[0-9]|2[0-3]) ' "$t/rust.rep"
echo "=== apercu des fichiers (Rust)"
head -c 2500 "$t/rust.fichiers"; echo
grep -E '^u-|"titre": "r2|revenu|trop|recent|vieux' "$t/rust.fichiers" | head -20
for n in python rust; do
  echo "=== $n : $(cat "$t/$n.arret") ; memoire $(awk '{print $2, $3}' "$t/$n.mem")"
  echo "erreurs : $(cat "$t/$n.err" | head -5)"
  echo "seconde : $(cat "$t/$n.second" | head -3)"
done

# Activation par D-Bus : la premiere notification demarre le binaire.
mkdir -p "$t/services" "$t/activation"
printf '[D-BUS Service]\nName=org.freedesktop.Notifications\nExec=%s\n' "$nouveau" \
  >"$t/services/org.freedesktop.Notifications.service"
sed "s|<auth>|<servicedir>$t/services</servicedir>\n  <auth>|" "$t/bus.conf" >"$t/bus-activation.conf"
echo "=== activation (Rust), par notify-send"
S_NOTIFIER_DOSSIER="$t/activation" dbus-run-session --config-file="$t/bus-activation.conf" -- \
  notify-send --print-id -u critical "Reveil" "premiere notification"
echo "code : $?"
cat "$t"/activation/*.json; echo
echo "travail : $t"
