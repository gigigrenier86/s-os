#!/bin/sh
# Ancien script (mode d'essai) contre binaire Rust (--dry-run), SANS RIEN OUVRIR.
# Un faux explorer.exe passe devant le vrai et note tout ce qu'on lui donne.
ancien="$1"
nouveau="$2"
t=$(mktemp -d /tmp/s-ouvrir-essai.XXXXXX) || exit 1
mkdir "$t/faux" "$t/f"
printf '#!/bin/sh\nprintf "%%s\\n" "$@" >> "%s/ouvertures"\nexit 1\n' "$t" > "$t/faux/explorer.exe"
chmod +x "$t/faux/explorer.exe"
export PATH="$t/faux:$PATH"
cd "$t/f" || exit 1
: > doc.txt
: > doc.txt.
: > prog.EXE
: > sans_extension
: > 'a"b.txt'
: > 'piege.exe.'
: > 'piege.ps1 '
: > 'piege.EXE . .'
ln -s prog.EXE lien.txt
ln -s prog.EXE joli.

propre() { sed -e "s|${t##*/}|T|g" -e 's|^s-ouvrir-windows : ||' -e 's|^s-ouvrir : ||' | tr '\n' '|'; }

pareils=0
differents=0
essai() {
  nom="$1"; shift
  a=$(S_OUVRIR_ESSAI=1 sh "$ancien" "$@" 2>&1); ca=$?
  n=$("$nouveau" --dry-run "$@" 2>&1); cn=$?
  a="[$ca] $(printf '%s' "$a" | propre)"
  n="[$cn] $(printf '%s' "$n" | propre)"
  if [ "$a" = "$n" ]; then
    pareils=$((pareils + 1))
    printf 'pareil    %-22s %s\n' "$nom" "$n"
  else
    differents=$((differents + 1))
    printf 'DIFFERENT %-22s\n            ancien : %s\n            rust   : %s\n' "$nom" "$a" "$n"
  fi
}

essai https 'https://example.org/a?b=1&c=2'
essai https-majuscules 'HTTPS://EXAMPLE.ORG'
essai http-melange 'Http://example.org'
essai mailto 'mailto:a@example.org'
essai ftp 'ftp://example.org'
essai javascript 'javascript:alert(1)'
essai ms-settings 'ms-settings:display'
essai option-ignoree '-n'
essai guillemet 'https://a"b'
essai retour-a-la-ligne "$(printf 'https://a\nb')"
essai fichier "$t/f/doc.txt"
essai fichier-exe "$t/f/prog.EXE"
essai lien-vers-exe "$t/f/lien.txt"
essai sans-extension "$t/f/sans_extension"
essai dossier "$t/f"
essai introuvable "$t/f/rien.txt"
essai vide ''
essai deux-points 'a:b'
essai file-url "file://$t/f/doc.txt"
essai file-url-exe "file://$t/f/prog.EXE"
essai file-url-guillemet "file://$t/f/a%22b.txt"
essai guillemet-direct "$t/f/a\"b.txt"
essai chemin-windows 'C:\Windows\win.ini'
essai chemin-windows-exe 'C:\Windows\notepad.exe'
essai chemin-windows-point 'C:\Windows\notepad.exe.'
essai melange 'https://ok.example' 'ftp://non.example'
essai relatif doc.txt
essai exe-point-final "$t/f/piege.exe."
essai ps1-espace-final "$t/f/piege.ps1 "
essai exe-points-espaces "$t/f/piege.EXE . ."
essai lien-point-final "$t/f/joli."
essai url-exe-point "file://$t/f/piege.exe%2E"
essai url-ps1-espace "file://$t/f/piege.ps1%20"
essai txt-point-final "$t/f/doc.txt."
echo "--- pareils : $pareils ; differents : $differents"

if [ -e "$t/ouvertures" ]; then
  echo "!!! explorer.exe a ete appele pendant les essais a blanc :"; cat "$t/ouvertures"
else
  echo "--- essais a blanc : explorer.exe jamais appele"
fi

# Le vrai chemin d'ouverture, avec le faux explorer.exe : rien ne s'ouvre.
ln -s "$nouveau" "$t/xdg-open"
"$t/xdg-open" 'https://example.org/vrai-chemin' "$t/f/doc.txt" "$t/f/prog.EXE" 2>&1 | sed "s|${t##*/}|T|g"
echo "--- recu par le faux explorer.exe :"
sed "s|${t##*/}|T|g" "$t/ouvertures"

cd /tmp && rm -rf "$t"
