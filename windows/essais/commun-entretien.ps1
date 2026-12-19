# Ce que partagent essai-entretien.ps1 et essai-sauvegarde-auto.ps1 (charge par un point) :
# un faux bureau, de fausses sauvegardes, et de fausses commandes a la place de wsl.exe et
# de winget.exe (des fonctions du meme nom, que PowerShell prend avant les programmes).
# Ubuntu n'est ni arrete ni lu, et rien n'est ecrit hors du dossier temporaire $t.
$ErrorActionPreference = 'Stop'
$script = Join-Path (Split-Path $PSScriptRoot) 'entretien.ps1'
$t = Join-Path ([IO.Path]::GetTempPath()) ("s-essai-entretien-" + $PID)
$tar = "$env:SystemRoot\System32\tar.exe"
$script:faux = 0
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

function Write-Constat($quoi, $bon) {
  if ($bon) { Write-Host "OK    $quoi" } else { Write-Host "FAUX  $quoi"; $script:faux++ }
}

# Ce que voit le script a la place des vrais outils. ESSAI_* dit quel cas jouer.
$doublures = @'
function wsl.exe {
  $global:LASTEXITCODE = 0
  if ($args -contains '-l') { if ($env:ESSAI_SANS_UBUNTU) { 'Autre' } else { 'Ubuntu' } }
  elseif ($args -contains '--export') {
    if ($env:ESSAI_EXPORT -eq 'echec') { $global:LASTEXITCODE = 1 } else { Copy-Item $env:ESSAI_EXPORT $args[2] }
  }
}
function winget.exe { 'WINGET APPELE' }
function Get-Process { if ($env:ESSAI_OUVERT) { 'msrdc' } }
function Start-Sleep { }
if ($env:ESSAI_DISQUES) {
  function Get-Partition($DriveLetter) {
    $p = @([pscustomobject]@{ DriveLetter = 'C'; DiskNumber = 1 })
    if ($env:ESSAI_DISQUES -ne 'un seul') { $p += [pscustomobject]@{ DriveLetter = 'Z'; DiskNumber = 2 } }
    if ($DriveLetter) { $p | Where-Object DriveLetter -eq $DriveLetter } else { $p }
  }
  function Get-Disk($Number) { [pscustomobject]@{ BusType = $(if ($env:ESSAI_DISQUES -eq 'usb') { 'USB' } else { 'SATA' }) } }
  function Get-Volume($DriveLetter) { [pscustomobject]@{ FileSystem = $(if ($env:ESSAI_DISQUES -eq 'exfat') { 'exFAT' } else { 'NTFS' }); DriveType = 'Fixed'; SizeRemaining = 100GB } }
}
'@

function Invoke-Entretien($options, $reglages = @{}, $base = '-SansUbuntu -SansWsl -SansWinget -SansPause') {
  $garde = @{}
  $tous = @{ LOCALAPPDATA = "$t\local"; S_ETAT = $null; ESSAI_EXPORT = "$t\bon.tar"; ESSAI_OUVERT = $null; ESSAI_DISQUES = $null; ESSAI_SANS_UBUNTU = $null }
  foreach ($k in $reglages.Keys) { $tous[$k] = $reglages[$k] }
  foreach ($k in $tous.Keys) { $garde[$k] = [Environment]::GetEnvironmentVariable($k); [Environment]::SetEnvironmentVariable($k, $tous[$k]) }
  try {
    $s = & powershell -NoProfile -ExecutionPolicy RemoteSigned -Command ". '$t\doublures.ps1'; & '$script' $base -SansBulle $options; exit `$LASTEXITCODE" | Out-String
    return [pscustomobject]@{ Code = $LASTEXITCODE; Texte = $s }
  }
  finally { foreach ($k in $garde.Keys) { [Environment]::SetEnvironmentVariable($k, $garde[$k]) } }
}
function Get-Noms($dossier, $filtre) { , @(Get-ChildItem $dossier -Filter $filtre -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object { $_.Name }) }

# --- le faux bureau : ce qui doit etre garde, et ce qui ne doit pas l'etre ----------
$etat = "$t\local\S\constellation"
New-Item -ItemType Directory -Force "$etat\icones", "$etat\qml", "$etat\notifications-recues", "$etat\choses", "$t\local\S\sauvegardes-web", "$t\racine\etc" | Out-Null
[IO.File]::WriteAllText("$t\doublures.ps1", $doublures)
$gardes = 'constellation/reglages.json', 'constellation/placees.json', 'constellation/epingles.json', 'constellation/barre_windows_visible',
          'constellation/habillage_d_origine.json', 'constellation/choses/plus tard.json', 'sauvegardes-web/Bookmarks-1.json'
$ecartes = 'constellation/apps.json', 'constellation/gelees.json', 'constellation/journal.log', 'constellation/quitter', 'constellation/barre_windows_d_origine',
           'constellation/bandeaux_windows_d_origine.json', 'constellation/placees.json.tmp', 'constellation/icones/a.png', 'constellation/qml/b.qml', 'constellation/notifications-recues/c.json'
foreach ($n in $gardes + $ecartes) { [IO.File]::WriteAllText("$t\local\S\$($n.Replace('/', '\'))", "contenu de $n, caf$([char]0xE9)") }

# --- les fausses sauvegardes d'Ubuntu : une bonne, une coupee, une qui n'est pas Ubuntu -
$octets = New-Object byte[] (60MB)
(New-Object Random 1).NextBytes($octets)
[IO.File]::WriteAllBytes("$t\racine\gros", $octets)
[IO.File]::WriteAllText("$t\racine\etc\passwd", "root:x:0:0`n")
& $tar -cf "$t\autre.tar" -C "$t\racine" gros
& $tar -cf "$t\bon.tar" -C "$t\racine" etc gros
$bon = [IO.File]::ReadAllBytes("$t\bon.tar")
$coupe = New-Object byte[] (55MB)
[Array]::Copy($bon, $coupe, $coupe.Length)
[IO.File]::WriteAllBytes("$t\coupe.tar", $coupe)
