# Update PC : toutes les mises a jour de Windows, de Linux et d'Android, en meme temps.
#
# Chaque monde a son couloir, lance dans son propre processus, et les couloirs roulent
# ensemble. Cette fenetre montre ou en est chacun ; ce que chacun dit est garde dans
# %LOCALAPPDATA%\S\mises-a-jour (un journal par couloir, ecrase a chaque fois).
#
#   Windows Update    update-windows.ps1   les mises a jour de Windows (une autorisation UAC
#                                          s'il y en a a installer)
#   Programmes        entretien.ps1        winget upgrade --all : les programmes de Windows
#                                          et ceux de la boutique Microsoft
#   Linux             entretien.ps1        apt update + upgrade dans Ubuntu, puis WSL lui-meme
#                                          (noyau, WSLg) s'il n'y a aucune fenetre Linux ouverte
#   Android           update-android.ps1   ouvre F-Droid et Aurora Store : il reste a toucher
#                                          "Mises a jour" dans chacune (Android n'a pas de
#                                          commande pour le faire de l'exterieur)
#
#   -Verifier         chaque couloir dit ce qu'il ferait ; rien n'est installe ni ouvert
#   -SansWindows -SansProgrammes -SansLinux -SansAndroid   saute un couloir
#   -AvecSauvegarde   le couloir Linux sauvegarde d'abord le bureau de S et Ubuntu (~1,7 Go),
#                     ce que fait deja "Entretien de S" ; ici c'est en option, pour aller vite
#   -SansPause        ne demande pas d'appuyer sur Entree a la fin
#
# Jamais de redemarrage automatique : si Windows en veut un, le bilan le dit.
# Fermer cette fenetre n'arrete pas les couloirs deja partis.
#
# MEMOIRE (8 Go) : Android seul prend ~1,7 Go et Linux ~1,1 Go, tout ensemble avec une
# mise a jour de Windows. Mesure : les deux mondes ouverts, il ne reste que ~0,4 Go libres
# pendant la premiere minute, puis ca redescend. Si la machine rame, -SansAndroid.
param(
  [switch]$Verifier,
  [switch]$SansWindows,
  [switch]$SansProgrammes,
  [switch]$SansLinux,
  [switch]$SansAndroid,
  [switch]$AvecSauvegarde,
  [switch]$SansPause
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ici = $PSScriptRoot
$journaux = Join-Path $env:LOCALAPPDATA 'S\mises-a-jour'
New-Item -ItemType Directory -Force $journaux | Out-Null
$interactif = [Environment]::UserInteractive -and -not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected
$v = if ($Verifier) { ' -Verifier' } else { '' }

# Un message dans la bulle de Constellation (messages_s.py), si elle tourne.
function Dire($titre, $corps) {
  $m = $null
  if (-not [Threading.Mutex]::TryOpenExisting('S.Constellation', [ref]$m)) { return }
  $m.Dispose()
  $place = Join-Path $env:LOCALAPPDATA 'S\constellation\notifications-recues'
  New-Item -ItemType Directory -Force $place | Out-Null
  $json = @{ app = 'Update PC'; id = 0; remplace = 0; titre = $titre; corps = $corps; urgence = 1
             quand = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() } | ConvertTo-Json -Compress
  $nom = '{0}-update-pc.json' -f [DateTime]::UtcNow.Ticks
  $provisoire = Join-Path $place "$nom.tmp"
  [IO.File]::WriteAllText($provisoire, $json, (New-Object Text.UTF8Encoding($false)))
  Move-Item $provisoire (Join-Path $place $nom) -Force
}

# Les couloirs : nom, script, arguments, et s'ils sont demandes.
$sauvegarde = if ($AvecSauvegarde) { '' } else { ' -SansSauvegarde' }
$couloirs = @(
  @{ Nom = 'Windows Update'; Cle = 'windows'; Actif = -not $SansWindows
     Script = 'update-windows.ps1'; Args = $v },
  @{ Nom = 'Programmes'; Cle = 'programmes'; Actif = -not $SansProgrammes
     Script = 'entretien.ps1'; Args = "$v -SansSauvegarde -SansUbuntu -SansWsl -SansPause -SansBulle" },
  @{ Nom = 'Linux'; Cle = 'linux'; Actif = -not $SansLinux
     Script = 'entretien.ps1'; Args = "$v$sauvegarde -SansWinget -SansPause -SansBulle" },
  @{ Nom = 'Android'; Cle = 'android'; Actif = -not $SansAndroid
     Script = 'update-android.ps1'; Args = $v }
) | ForEach-Object { [pscustomobject]$_ }

foreach ($c in $couloirs) {
  $c | Add-Member -NotePropertyMembers @{ Etat = 'saute'; Processus = $null; Debut = $null; Fin = $null; Resume = ''; Journal = (Join-Path $journaux ($c.Cle + '.log')); Erreurs = (Join-Path $journaux ($c.Cle + '.err')) }
  if ($c.Actif -and -not (Test-Path (Join-Path $ici $c.Script))) { $c.Actif = $false; $c.Resume = ('introuvable : ' + $c.Script) }
}

# --------------------------------------------------------------- ce que montre la fenetre
# Les dernieres lignes d'un journal, lues pendant que le couloir l'ecrit encore.
function Lire-Fin($chemin) {
  try {
    $f = [IO.File]::Open($chemin, 'Open', 'Read', 'ReadWrite')
    try {
      if ($f.Length -gt 6000) { [void]$f.Seek(-6000, 'End') }
      $r = New-Object IO.StreamReader($f, [Text.Encoding]::UTF8)
      return ($r.ReadToEnd() -split "[`r`n]+")
    }
    finally { $f.Dispose() }
  }
  catch { return @() }
}

# La phrase propre d'une ligne : sans signes de progression ni couleurs de terminal.
function Propre($ligne) {
  $l = $ligne -replace "\x1b\[[0-9;?]*[A-Za-z]", ''
  $l = $l -replace '[^\x20-\x7E\xC0-\xFF]', ''
  return $l.Trim()
}

function Dernier-Message($c) {
  $lignes = Lire-Fin $c.Journal
  for ($i = $lignes.Count - 1; $i -ge 0; $i--) {
    $l = Propre $lignes[$i]
    if ($l -match '[A-Za-z]{3}' -and $l -notmatch '^=+ ') { return $l }
    if ($l -match '^=+ (.+)') { return $Matches[1] }
  }
  return 'demarrage...'
}

# Le resume d'un couloir fini : les lignes du bilan, ou a defaut sa derniere phrase.
function Resume-Du-Couloir($c) {
  $lignes = @(Lire-Fin $c.Journal) | ForEach-Object { Propre $_ } | Where-Object { $_ }
  $debut = -1
  for ($i = 0; $i -lt $lignes.Count; $i++) { if ($lignes[$i] -match '^=+ (Bilan|Ce qui serait fait)') { $debut = $i } }
  if ($debut -ge 0 -and $debut -lt $lignes.Count - 1) { return @($lignes[($debut + 1)..($lignes.Count - 1)]) }
  $e = Lire-Fin $c.Erreurs | Where-Object { $_ } | Select-Object -First 1
  if ($e) { return @(Propre $e) }
  return @(Dernier-Message $c)
}

$couleurs = @{ 'attente' = 'DarkGray'; 'en cours' = 'Yellow'; 'fait' = 'Green'; 'echec' = 'Red'; 'saute' = 'DarkGray' }

function Dessiner($debutTotal) {
  $largeur = [Math]::Max(40, [Console]::WindowWidth - 1)
  $dure = (Get-Date) - $debutTotal
  $t = if ($Verifier) { 'Update PC (verification : rien ne change)' } else { 'Update PC' }
  $entete = ('{0}  -  {1:mm\:ss}' -f $t, $dure)
  Write-Host $entete.PadRight($largeur) -ForegroundColor Cyan
  Write-Host ''.PadRight($largeur)
  foreach ($c in $couloirs) {
    $fin = if ($c.Fin) { $c.Fin } else { Get-Date }
    $temps = if ($c.Debut) { ' {0:mm\:ss}' -f ($fin - $c.Debut) } else { '      ' }
    $texte = switch ($c.Etat) {
      'en cours' { Dernier-Message $c }
      'saute' { $c.Resume }
      default { ($c.Resume -split ' ; ' | Select-Object -First 1) }
    }
    $ligne = ('  {0,-15}{1,-9}{2} {3}' -f $c.Nom, $c.Etat, $temps, $texte)
    if ($ligne.Length -gt $largeur) { $ligne = $ligne.Substring(0, $largeur) }
    Write-Host $ligne.PadRight($largeur) -ForegroundColor $couleurs[$c.Etat]
  }
}

# --------------------------------------------------------------- le depart
$debutTotal = Get-Date
Clear-Host
$haut = [Console]::CursorTop
$powershell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
foreach ($c in $couloirs) {
  if (-not $c.Actif) { continue }
  $script = Join-Path $ici $c.Script
  $c.Processus = Start-Process $powershell -PassThru -WindowStyle Hidden `
    -RedirectStandardOutput $c.Journal -RedirectStandardError $c.Erreurs `
    -ArgumentList ('-NoProfile -ExecutionPolicy RemoteSigned -File "{0}" {1}' -f $script, $c.Args)
  $null = $c.Processus.Handle          # sans cela, le code de sortie se perd
  $c.Etat = 'en cours'
  $c.Debut = Get-Date
}

# Tant qu'un couloir roule : on redessine, une fois par seconde.
$redemarrage = $false
while (@($couloirs | Where-Object { $_.Etat -eq 'en cours' }).Count) {
  foreach ($c in ($couloirs | Where-Object { $_.Etat -eq 'en cours' })) {
    if ($c.Processus.HasExited) {
      $c.Fin = Get-Date
      $c.Etat = if ($c.Processus.ExitCode -eq 0) { 'fait' } else { 'echec' }
      $c.Resume = (Resume-Du-Couloir $c) -join ' ; '
      if ($c.Resume -match 'Redemarrage de Windows necessaire') { $redemarrage = $true }
    }
  }
  if ($interactif) {
    try { [Console]::SetCursorPosition(0, $haut) } catch {}
    Dessiner $debutTotal
  }
  Start-Sleep -Seconds 1
}
if ($interactif) { try { [Console]::SetCursorPosition(0, $haut) } catch {}; Dessiner $debutTotal }

# --------------------------------------------------------------- le bilan
Write-Host ''
Write-Host $(if ($Verifier) { '=== Ce qui serait fait' } else { '=== Bilan' }) -ForegroundColor Cyan
$problemes = 0
foreach ($c in $couloirs) {
  if ($c.Etat -eq 'saute') { Write-Host ("  {0} : passe" -f $c.Nom) -ForegroundColor DarkGray; continue }
  if ($c.Etat -eq 'echec') { $problemes++ }
  $couleur = if ($c.Etat -eq 'echec') { 'Red' } else { 'White' }
  Write-Host ("  {0}" -f $c.Nom) -ForegroundColor $couleur
  foreach ($ligne in (Resume-Du-Couloir $c)) { Write-Host ("      {0}" -f $ligne) -ForegroundColor $couleur }
}
if ($redemarrage) { Write-Host ''; Write-Host '  Windows demande un redemarrage pour finir (rien n a ete redemarre).' -ForegroundColor Yellow }
Write-Host ''
Write-Host ("Journaux : {0}" -f $journaux)

if (-not $Verifier) {
  $titre = if ($problemes) { "Update PC termine, $problemes probleme(s)" } else { 'Update PC termine' }
  $resume = ($couloirs | Where-Object { $_.Etat -ne 'saute' } | ForEach-Object { '{0} : {1}' -f $_.Nom, $_.Etat }) -join "`n"
  if ($redemarrage) { $resume += "`nredemarrage de Windows a faire" }
  Dire $titre $resume
}
if ($interactif -and -not $Verifier -and -not $SansPause) { Write-Host ''; [void](Read-Host 'Appuyez sur Entree pour fermer') }
exit $(if ($problemes) { 1 } else { 0 })
