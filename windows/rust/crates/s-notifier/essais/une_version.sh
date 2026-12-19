#!/bin/sh
# Lance une version sur le bus courant, lui envoie les appels, puis attend qu'elle
# s'arrete seule. Usage : une_version.sh <nom> <travail> <ici> commande...
nom=$1; t=$2; ici=$3; shift 3
dossier="$t/$nom"
mkdir -p "$dossier"
: > "$dossier/vieux.json"
touch -d '5 minutes ago' "$dossier/vieux.json"
echo recent > "$dossier/recent.txt"
export S_NOTIFIER_DOSSIER="$dossier"
"$@" 2>"$t/$nom.err" &
pid=$!
python3 -I -B "$ici/client.py" >"$t/$nom.rep" 2>&1
debut=$(date +%s)
grep VmRSS "/proc/$pid/status" >"$t/$nom.mem"
# Une seconde instance : le nom est deja tenu.
timeout 10 "$@" 2>"$t/$nom.second"
echo "seconde instance : code $?" >>"$t/$nom.rep"
wait $pid
code=$?
echo "arret seul apres $(($(date +%s) - debut)) s, code $code" >"$t/$nom.arret"
