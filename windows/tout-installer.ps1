# S sur Windows : tout installer, ou tout remettre, en une commande.
#
# Le script regarde d'abord l'etat de chaque etape et ne refait que ce qui manque :
# on peut donc le relancer sans risque, apres un redemarrage ou une panne.
#
#   -Verifier   ne change rien : dit ce qui est en place et ce qui reste
#   -Oui        ne demande pas de confirmation
#   -Seulement  ne traite que ces etapes   (ex. -Seulement python,constellation)
#   -Sauf       passe ces etapes           (ex. -Sauf alleger)
#
# Une seule demande d'autorisation (UAC) est faite, et seulement si une etape
# qui en a besoin reste a faire. Journal : %LOCALAPPDATA%\S\tout-installer.log
param(
  [switch]$Verifier,
  [switch]$Oui,
  [string[]]$Seulement,
  [string[]]$Sauf,
  [switch]$Pause
)
$ErrorActionPreference = 'Stop'
$depot = Split-Path $PSScriptRoot
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$script:redemarrer = $false
$powershell = 'powershell -NoProfile -ExecutionPolicy RemoteSigned'
# Venu d'un téléchargement, ce fichier peut être bloqué par Windows.
Unblock-File (Join-Path $PSScriptRoot 'rust\poser.ps1') -ErrorAction SilentlyContinue
. (Join-Path $PSScriptRoot 'rust\poser.ps1')

function Lancer($fichier, $arguments = '') {
  $p = Start-Process powershell -Wait -PassThru -NoNewWindow `
    -ArgumentList "-NoProfile -ExecutionPolicy RemoteSigned -File `"$fichier`" $arguments"
  if ($p.ExitCode -ne 0) { throw "$fichier a rendu le code $($p.ExitCode)" }
}

function Winget($id) {
  if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw "winget est introuvable : installez « Programme d'installation d'application » depuis le Microsoft Store"
  }
  $a = @('install', '--id', $id, '-e', '--silent', '--accept-package-agreements', '--accept-source-agreements')
  & winget @a --scope user | Out-Host
  if ($LASTEXITCODE -ne 0) { & winget @a | Out-Host }
}

function Distributions {
  # wsl.exe parle en UTF-16 : on retire les octets nuls.
  @((& wsl.exe -l -q 2>$null) -replace "`0", '' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
}

function Memes-Fichiers($paires) {
  foreach ($p in $paires) {
    if (-not (Test-Path $p[1])) { return $false }
    if ((Get-FileHash $p[0]).Hash -ne (Get-FileHash $p[1]).Hash) { return $false }
  }
  return $true
}

function Fichiers-De-Constellation {
  $src = Join-Path $PSScriptRoot 'constellation'
  $app = 'C:\S-outils\constellation\app'
  $paires = @()
  foreach ($f in Get-ChildItem "$src\*.py", "$src\*.qml", "$src\inventaire.ps1", "$src\ecran.ps1", "$src\connexion.ps1") {
    $paires += , @($f.FullName, (Join-Path $app $f.Name))
  }
  foreach ($f in Get-ChildItem "$depot\files\usr\share\s\constellation\qml" -File) {
    $paires += , @($f.FullName, (Join-Path "$app\qml" $f.Name))
  }
  foreach ($f in Get-ChildItem "$depot\files\usr\share\s\constellation\glyphes" -File) {
    $paires += , @($f.FullName, (Join-Path "$app\glyphes" $f.Name))
  }
  $paires += , @("$depot\files\usr\bin\s-constellation", "$app\s-constellation")
  $paires += , @((Join-Path $PSScriptRoot 'entretien.ps1'), "$app\entretien.ps1")
  foreach ($f in Get-ChildItem (Join-Path $PSScriptRoot 'update-*.ps1')) {
    $paires += , @($f.FullName, (Join-Path $app $f.Name))
  }
  return $paires
}

# Un programme en Rust est compilé, mais pas encore posé (la règle : rust\poser.ps1) ?
function Rust-A-Poser {
  [bool]($ProgrammesRust | Where-Object { (Get-EtatRust $_ 'C:\S-outils\constellation\app') -eq 'a-poser' })
}

# Lance linux\installer-linux.sh dans Ubuntu. Les programmes en Rust y sont cherchés là où
# cargo les met : dans CARGO_TARGET_DIR s'il est donné, sinon aux endroits que le script connaît.
function Installer-Linux($option) {
  $ErrorActionPreference = 'Continue'   # un avertissement de wsl.exe n'est pas un échec : seul le code compte
  $a = @((& wsl.exe -d Ubuntu --exec wslpath -u (Join-Path $PSScriptRoot 'linux\installer-linux.sh')) | Select-Object -First 1)
  if ($option) { $a += $option }
  if ($env:CARGO_TARGET_DIR) { $a += (& wsl.exe -d Ubuntu --exec wslpath -u $env:CARGO_TARGET_DIR) | Select-Object -First 1 }
  & wsl.exe -d Ubuntu --exec sh @a
}

# Les petits outils de Linux sont-ils dans Ubuntu, et à jour ? Le script le dit lui-même.
function Liens-Linux-A-Jour {
  if (-not ((Distributions) -contains 'Ubuntu')) { return $false }
  Installer-Linux '--verifier' 2>$null | Out-Null
  return $LASTEXITCODE -eq 0
}

function Applications-A-Retirer {
  $texte = Get-Content (Join-Path $PSScriptRoot 'alleger.ps1') -Raw
  if ($texte -notmatch '(?s)\$apps = @\((.*?)\r?\n\)') { return @() }
  @([regex]::Matches($Matches[1], "'([A-Za-z0-9\.]+)'") | ForEach-Object { $_.Groups[1].Value })
}

$wslconfig = Join-Path $env:USERPROFILE '.wslconfig'
$ubuntu = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\ubuntu.exe'
$python = Join-Path $env:LOCALAPPDATA 'Programs\Python\Python312\python.exe'
$vivaldi = Join-Path $env:LOCALAPPDATA 'Vivaldi\Application\vivaldi.exe'
$wsa = 'C:\WSA\app\WSA_2407.40000.4.0_x64'

# Chaque etape : ce qu'elle fait, si elle veut les droits d'administrateur,
# comment savoir qu'elle est deja faite, et comment la faire.
$etapes = @(
  @{ Id = 'alleger'; Admin = $true
     Nom = "Retirer les applications préinstallées (Xbox, Copilot, Bing, Teams...)"
     Fait = { -not (Applications-A-Retirer | Where-Object { Get-AppxPackage -Name $_ }) }
     Faire = { Lancer (Join-Path $PSScriptRoot 'alleger.ps1') } },
  @{ Id = 'python'; Admin = $false
     Nom = "Python 3.12 (pour Constellation)"
     Fait = { Test-Path $python }
     Faire = { Winget 'Python.Python.3.12' } },
  @{ Id = 'vivaldi'; Admin = $false
     Nom = "Vivaldi"
     Fait = { Test-Path $vivaldi }
     Faire = { Winget 'Vivaldi.Vivaldi' } },
  @{ Id = 's-web'; Admin = $true
     Nom = "S-Web : Vivaldi réglé comme dans S, raccourcis, sauvegarde des favoris"
     Fait = { (Test-Path 'C:\ProgramData\S\web\demarrage.html') -and
              [bool](Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Vivaldi' -Name HomepageLocation -ErrorAction SilentlyContinue) -and
              [bool](Get-ScheduledTask -TaskName 'S-Web sauvegarde des favoris' -ErrorAction SilentlyContinue) }
     Faire = { Lancer (Join-Path $PSScriptRoot 'installer-s-web.ps1') } },
  @{ Id = 'wsl'; Admin = $true
     Nom = "Linux : WSL et Ubuntu (utilisateur root)"
     Fait = { (Distributions) -contains 'Ubuntu' }
     Faire = {
       & wsl.exe --install -d Ubuntu --no-launch | Out-Host
       if (Test-Path $ubuntu) { & $ubuntu install --root | Out-Host }
       if (-not ((Distributions) -contains 'Ubuntu')) { $script:redemarrer = $true }
     } },
  @{ Id = 'wslconfig'; Admin = $false
     Nom = "Mémoire de Linux : limite de 3 Go, 4 processeurs, et mémoire rendue à Windows quand Linux se repose"
     Fait = { (Test-Path $wslconfig) -and ((Get-Content $wslconfig -Raw) -match '(?im)^\s*autoMemoryReclaim\s*=\s*gradual\s*$') }
     Faire = {
       if (-not (Test-Path $wslconfig)) {
         Set-Content $wslconfig -Encoding ascii -Value "[wsl2]`r`nmemory=3GB`r`nprocessors=4`r`n`r`n[experimental]`r`nautoMemoryReclaim=gradual"
         return
       }
       # Un fichier qui existe déjà garde ses réglages : on ne fait qu'ajouter la ligne qui manque.
       $lignes = @(Get-Content $wslconfig)
       if (-not ($lignes -match '(?i)^\s*autoMemoryReclaim\s*=')) {
         $i = [array]::FindIndex($lignes, [Predicate[string]]{ param($l) $l -match '(?i)^\s*\[experimental\]\s*$' })
         if ($i -ge 0) { $lignes = $lignes[0..$i] + 'autoMemoryReclaim=gradual' + $lignes[($i + 1)..($lignes.Count - 1)] }
         else { $lignes += '', '[experimental]', 'autoMemoryReclaim=gradual' }
         Set-Content $wslconfig -Encoding ascii -Value $lignes
       }
       else {
         Set-Content $wslconfig -Encoding ascii -Value ($lignes -replace '(?i)^\s*autoMemoryReclaim\s*=.*$', 'autoMemoryReclaim=gradual')
       }
     } },
  @{ Id = 'ubuntu-outils'; Admin = $false
     Nom = "Outils Linux : Mousepad et x11-apps"
     Fait = { ((Distributions) -contains 'Ubuntu') -and
              [bool](& wsl.exe -d Ubuntu --exec sh -c 'command -v mousepad' 2>$null) }
     Faire = {
       if (-not ((Distributions) -contains 'Ubuntu')) { return @{ Note = 'après le redémarrage de Windows (Ubuntu n''est pas encore là)' } }
       & wsl.exe -d Ubuntu --exec sh -c 'apt-get update && apt-get install -y mousepad x11-apps' | Out-Host
     } },
  @{ Id = 'ubuntu-liens'; Admin = $false
     Nom = "Liens et notifications de Linux vers Windows (navigateur de Windows, bulle de Constellation)"
     Fait = { Liens-Linux-A-Jour }
     Faire = {
       if (-not ((Distributions) -contains 'Ubuntu')) { return @{ Note = 'après le redémarrage de Windows (Ubuntu n''est pas encore là)' } }
       Installer-Linux | Out-Host
       if ($LASTEXITCODE -ne 0) { throw "installer-linux.sh a rendu le code $LASTEXITCODE" }
     } },
  @{ Id = 'android'; Admin = $true
     Nom = "Android (WSABuilds)"
     Fait = { [bool](Get-AppxPackage -Name 'MicrosoftCorporationII.WindowsSubsystemForAndroid') }
     Faire = {
       if (-not (Test-Path $wsa)) {
         return @{ Note = "à la main : l'archive d'Android doit être décompressée dans $wsa (voir windows\LISEZ-MOI.md, étape 3)" }
       }
       Lancer (Join-Path $PSScriptRoot 'installer-wsa.ps1')
       $script:redemarrer = $true
     } },
  @{ Id = 'partage'; Admin = $false
     Nom = "Dossier commun à Windows, Linux et Android (Partage)"
     Fait = { (Test-Path (Join-Path $env:USERPROFILE 'Partage')) -and
              (Test-Path (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Partage.lnk')) }
     Faire = { Lancer (Join-Path $PSScriptRoot 'partage.ps1') } },
  @{ Id = 'constellation'; Admin = $false
     Nom = "Constellation : le bureau de S, son démarrage et son habillage"
     Fait = { (Test-Path 'C:\S-outils\constellation\venv\Scripts\python.exe') -and
              (Test-Path (Join-Path ([Environment]::GetFolderPath('Startup')) 'Constellation.lnk')) -and
              (Test-Path (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Update PC.lnk')) -and
              (Memes-Fichiers (Fichiers-De-Constellation)) -and -not (Rust-A-Poser) }
     Faire = { Lancer (Join-Path $PSScriptRoot 'constellation\installer.ps1') '-Demarrage' } },
  @{ Id = 'sauvegarde'; Admin = $false
     Nom = "Sauvegarde automatique du bureau et d'Ubuntu, une fois par semaine"
     Fait = { [bool](Get-ScheduledTask -TaskName 'S sauvegarde automatique' -ErrorAction SilentlyContinue) }
     Faire = { Lancer (Join-Path $PSScriptRoot 'sauvegarde-auto.ps1') } }
)

# Lance par « -File », une liste « a,b » arrive en un seul mot : on la coupe.
$Seulement = @($Seulement | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
$Sauf = @($Sauf | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
if ($Seulement) { $etapes =@($etapes | Where-Object { $Seulement -contains $_.Id }) }
if ($Sauf) { $etapes = @($etapes | Where-Object { $Sauf -notcontains $_.Id }) }
if (-not $etapes) { Write-Host "Aucune étape ne correspond. Étapes : alleger, python, vivaldi, s-web, wsl, wslconfig, ubuntu-outils, ubuntu-liens, android, partage, constellation, sauvegarde"; return }

function Etat($e) {
  try { if (& $e.Fait) { return 'fait' } else { return 'a faire' } } catch { return 'a faire' }
}

try { New-Item -ItemType Directory -Force (Join-Path $env:LOCALAPPDATA 'S') | Out-Null
      Start-Transcript -Path (Join-Path $env:LOCALAPPDATA 'S\tout-installer.log') -Append | Out-Null } catch { }

Write-Host ''
Write-Host 'S sur Windows' -ForegroundColor Cyan
foreach ($e in $etapes) {
  $e.Etat = Etat $e
  if ($e.Etat -eq 'fait') { Write-Host ("  [fait]     " + $e.Nom) -ForegroundColor DarkGray }
  else { Write-Host ("  [à faire]  " + $e.Nom) -ForegroundColor Yellow }
}
$restant = @($etapes | Where-Object { $_.Etat -ne 'fait' })
Write-Host ''
if ($Verifier) { Write-Host "Vérification seulement : rien n'a été changé."; try { Stop-Transcript | Out-Null } catch { }; return }
if (-not $restant) { Write-Host 'Tout est déjà en place.' -ForegroundColor Green; try { Stop-Transcript | Out-Null } catch { }; return }

if (-not $Oui) {
  $r = Read-Host "$($restant.Count) étape(s) à faire. Continuer ? (o/N)"
  if ($r -notmatch '^[oOyY]') { Write-Host 'Annulé.'; try { Stop-Transcript | Out-Null } catch { }; return }
}

# Une seule demande d'autorisation, et seulement si une etape en a besoin.
if (-not $admin -and ($restant | Where-Object { $_.Admin })) {
  Write-Host "Une étape demande les droits d'administrateur : une autorisation va s'afficher."
  $suite = "-Oui -Pause"
  if ($Seulement) { $suite += " -Seulement " + ($Seulement -join ',') }
  if ($Sauf) { $suite += " -Sauf " + ($Sauf -join ',') }
  try { Stop-Transcript | Out-Null } catch { }
  try { Start-Process powershell -Verb RunAs -Wait -ArgumentList "-NoProfile -ExecutionPolicy RemoteSigned -File `"$PSCommandPath`" $suite" }
  catch { Write-Host "Autorisation refusée : rien n'a été fait pour les étapes d'administrateur." -ForegroundColor Red }
  return
}

# Les fichiers venus d'un telechargement peuvent etre bloques par Windows.
Get-ChildItem $PSScriptRoot -Recurse -Include *.ps1, *.py, *.qml | Unblock-File -ErrorAction SilentlyContinue

if ($admin) {
  Write-Host 'Point de restauration avant les changements...' -ForegroundColor Cyan
  try { Lancer (Join-Path $PSScriptRoot 'restauration.ps1') "-Nom 'S - avant installation complete'" }
  catch { Write-Host "Point de restauration non créé : $($_.Exception.Message)" -ForegroundColor Yellow }
}

$manuel = @()
foreach ($e in $restant) {
  Write-Host ''
  Write-Host ("== " + $e.Nom) -ForegroundColor Cyan
  if ($e.Admin -and -not $admin) { $manuel += "$($e.Nom) : droits d'administrateur nécessaires"; continue }
  try {
    $note = & $e.Faire
    $note = (@($note) | Where-Object { $_ -is [hashtable] } | Select-Object -Last 1).Note
    if ($note) { Write-Host "   $note" -ForegroundColor Yellow; $manuel += "$($e.Nom) : $note"; continue }
    if ((Etat $e) -eq 'fait') { Write-Host '   en place.' -ForegroundColor Green }
    elseif ($script:redemarrer) { Write-Host '   pas encore en place : un redémarrage de Windows est nécessaire.' -ForegroundColor Yellow; break }
    else { Write-Host '   fait, mais je ne retrouve pas le résultat (voir ci-dessus).' -ForegroundColor Yellow; $manuel += "$($e.Nom) : à vérifier" }
  }
  catch { Write-Host "   ÉCHEC : $($_.Exception.Message)" -ForegroundColor Red; $manuel += "$($e.Nom) : a échoué" }
}

Write-Host ''
if ($script:redemarrer) {
  Write-Host "Redémarrez Windows, puis relancez la même commande : les étapes faites seront sautées." -ForegroundColor Cyan
}
if ($manuel) {
  Write-Host 'Reste à voir :' -ForegroundColor Yellow
  $manuel | ForEach-Object { Write-Host "  - $_" }
}
Write-Host 'Constellation s''ouvre à la prochaine ouverture de session (ou par « Constellation » au menu Démarrer).'
Write-Host "À la main, une fois : F-Droid et Aurora Store dans Android, puis « Share user folders » (voir windows\LISEZ-MOI.md)."
try { Stop-Transcript | Out-Null } catch { }
if ($Pause) { Read-Host "Appuyez sur Entrée pour fermer" | Out-Null }
