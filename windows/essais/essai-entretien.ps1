# La sauvegarde de entretien.ps1, essayee dans un dossier a part.
#
#   powershell -NoProfile -ExecutionPolicy RemoteSigned -File essai-entretien.ps1
#
# C'est le vrai script, lance avec un faux bureau, un faux dossier de sauvegarde et un faux
# wsl.exe (une fonction du meme nom, que PowerShell prend avant le programme) : Ubuntu n'est
# ni arrete ni lu, et rien n'est ecrit hors du dossier temporaire. Sortie 0 si tout est bon.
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
  if ($args -contains '-l') { 'Ubuntu' }
  elseif ($args -contains '--export') {
    if ($env:ESSAI_EXPORT -eq 'echec') { $global:LASTEXITCODE = 1 } else { Copy-Item $env:ESSAI_EXPORT $args[2] }
  }
}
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

function Invoke-Entretien($options, $reglages = @{}) {
  $garde = @{}
  $tous = @{ LOCALAPPDATA = "$t\local"; S_ETAT = $null; ESSAI_EXPORT = "$t\bon.tar"; ESSAI_OUVERT = $null; ESSAI_DISQUES = $null }
  foreach ($k in $reglages.Keys) { $tous[$k] = $reglages[$k] }
  foreach ($k in $tous.Keys) { $garde[$k] = [Environment]::GetEnvironmentVariable($k); [Environment]::SetEnvironmentVariable($k, $tous[$k]) }
  try {
    $s = & powershell -NoProfile -ExecutionPolicy RemoteSigned -Command ". '$t\doublures.ps1'; & '$script' -SansUbuntu -SansWsl -SansWinget -SansPause -SansBulle $options; exit `$LASTEXITCODE" | Out-String
    return [pscustomobject]@{ Code = $LASTEXITCODE; Texte = $s }
  }
  finally { foreach ($k in $garde.Keys) { [Environment]::SetEnvironmentVariable($k, $garde[$k]) } }
}
function Get-Noms($dossier, $filtre) { , @(Get-ChildItem $dossier -Filter $filtre -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object { $_.Name }) }

try {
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

  # --- tout va bien ----------------------------------------------------------------
  $d = "$t\normal"
  $r = Invoke-Entretien "-Dossier '$d'"
  Write-Constat "tout va bien : code 0" ($r.Code -eq 0)
  $zips = Get-Noms $d 'Bureau-*'; $tars = Get-Noms $d 'Ubuntu-*'
  Write-Constat "un bureau et un Ubuntu, aucun reste .partiel" ($zips.Count -eq 1 -and $tars.Count -eq 1 -and $zips[0] -like '*.zip' -and $tars[0] -like '*.tar')
  Expand-Archive "$d\$($zips[0])" "$t\rendu"
  $rendus = @(Get-ChildItem "$t\rendu" -Recurse -File | ForEach-Object { $_.FullName.Substring("$t\rendu\".Length).Replace('\', '/') } | Sort-Object)
  Write-Constat "l'archive contient exactement ce qui doit etre garde ($($rendus.Count))" (($rendus -join '|') -eq (($gardes | Sort-Object) -join '|'))
  $pareils = @($gardes | Where-Object { (Get-FileHash "$t\rendu\$_").Hash -eq (Get-FileHash "$t\local\S\$_").Hash }).Count
  Write-Constat "deballee, elle rend les memes fichiers a l'octet" ($pareils -eq $gardes.Count)
  $acces = @((Get-Acl $d).Access | ForEach-Object { $_.IdentityReference.Translate([Security.Principal.SecurityIdentifier]).Value } | Sort-Object -Unique)
  $voulus = @([Security.Principal.WindowsIdentity]::GetCurrent().User.Value, 'S-1-5-18', 'S-1-5-32-544' | Sort-Object)
  Write-Constat "le dossier n'est ouvert qu'a ce compte, au systeme et aux administrateurs" (($acces -join '|') -eq ($voulus -join '|'))

  # --- ce qui tourne mal ------------------------------------------------------------
  foreach ($cas in @{ Nom = "l'export echoue"; Export = 'echec' }, @{ Nom = "l'archive d'Ubuntu est coupee"; Export = "$t\coupe.tar" }, @{ Nom = "l'archive n'est pas un Linux"; Export = "$t\autre.tar" }) {
    $d = "$t\" + [guid]::NewGuid().ToString('N')
    New-Item -ItemType Directory $d | Out-Null
    foreach ($a in 1, 2) { [IO.File]::WriteAllText("$d\Ubuntu-2020-01-0$a-0000.tar", 'ancienne') }
    $r = Invoke-Entretien "-Dossier '$d'" @{ ESSAI_EXPORT = $cas.Export }
    Write-Constat "$($cas.Nom) : code 1, les anciennes restent, le bureau est garde" ($r.Code -eq 1 -and ((Get-Noms $d 'Ubuntu-*') -join '|') -eq 'Ubuntu-2020-01-01-0000.tar|Ubuntu-2020-01-02-0000.tar' -and (Get-Noms $d 'Bureau-*.zip').Count -eq 1)
  }
  $d = "$t\ouvert"
  $r = Invoke-Entretien "-Dossier '$d'" @{ ESSAI_OUVERT = '1' }
  Write-Constat "Linux ouvert : Ubuntu saute et le dit, le bureau est garde" ($r.Code -eq 1 -and $r.Texte -match 'SAUTEE' -and (Get-Noms $d 'Ubuntu-*').Count -eq 0 -and (Get-Noms $d 'Bureau-*.zip').Count -eq 1)

  $d = "$t\bloque"
  $verrou = [IO.File]::Open("$etat\placees.json", 'Open', 'Read', 'None')
  try { $r = Invoke-Entretien "-Dossier '$d'" } finally { $verrou.Dispose() }
  Write-Constat "un fichier du bureau illisible : echec dit, aucun zip incomplet, Ubuntu garde" ($r.Code -eq 1 -and $r.Texte -match 'bureau : ECHEC' -and (Get-Noms $d 'Bureau-*').Count -eq 0 -and (Get-Noms $d 'Ubuntu-*.tar').Count -eq 1)

  $d = "$t\partage"
  $lecteur = [IO.File]::Open("$etat\placees.json", 'Open', 'ReadWrite', 'ReadWrite, Delete')
  try { $r = Invoke-Entretien "-Dossier '$d'" } finally { $lecteur.Dispose() }
  Write-Constat "un fichier ouvert par Constellation se sauvegarde quand meme" ($r.Code -eq 0 -and (Get-Noms $d 'Bureau-*.zip').Count -eq 1)

  # --- les vieilles copies ----------------------------------------------------------
  $d = "$t\vieilles"
  New-Item -ItemType Directory $d | Out-Null
  foreach ($a in 10..21) { [IO.File]::WriteAllText("$d\Bureau-2020-01-$a-0000.zip", 'x') }
  foreach ($a in 1..3) { [IO.File]::WriteAllText("$d\Ubuntu-2020-01-0$a-0000.tar", 'x'); (Get-Item "$d\Ubuntu-2020-01-0$a-0000.tar").LastWriteTime = [datetime]"2020-01-0$a" }
  [IO.File]::WriteAllText("$d\a moi.txt", 'x')
  $r = Invoke-Entretien "-Dossier '$d'"
  $z = Get-Noms $d 'Bureau-*'; $u = Get-Noms $d 'Ubuntu-*'
  Write-Constat "10 bureaux et 2 Ubuntu restent, les plus recents, et rien d'autre n'est touche" ($z.Count -eq 10 -and $z[0] -eq 'Bureau-2020-01-13-0000.zip' -and $u.Count -eq 2 -and $u[0] -eq 'Ubuntu-2020-01-03-0000.tar' -and (Test-Path "$d\a moi.txt"))

  # --- rien a garder, et le choix du disque (a blanc : rien n'est ecrit) --------------
  $r = Invoke-Entretien "-Verifier -Dossier '$t\vide'" @{ LOCALAPPDATA = "$t\personne" }
  Write-Constat "ni bureau ni favoris : ce n'est pas un echec" ($r.Code -eq 0 -and $r.Texte -match 'rien a sauvegarder')
  foreach ($cas in @{ D = 'sata'; Ou = 'Z:\Sauvegardes-S'; Averti = $false }, @{ D = 'usb'; Averti = $true }, @{ D = 'exfat'; Averti = $true }, @{ D = 'un seul'; Averti = $true }) {
    $ou = if ($cas.Ou) { $cas.Ou } else { "$t\profil\Sauvegardes-S" }
    $r = Invoke-Entretien '-Verifier' @{ ESSAI_DISQUES = $cas.D; USERPROFILE = "$t\profil" }
    Write-Constat "disque '$($cas.D)' : $(if ($cas.Averti) { 'celui de Windows, et il le dit' } else { 'choisi, sans avertir' })" ($r.Texte.Contains("Sauvegardes dans $ou`r") -and ($r.Texte -match 'ATTENTION') -eq $cas.Averti)
  }
  Write-Constat "a blanc, rien n'est ecrit" (-not (Test-Path "$t\vide") -and -not (Test-Path "$t\profil\Sauvegardes-S"))
}
finally { if (Test-Path $t) { Remove-Item -LiteralPath $t -Recurse -Force } }
Write-Host "$script:faux ecart(s)"
exit $script:faux
