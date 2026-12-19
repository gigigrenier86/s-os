# Installe Constellation dans C:\S-outils et cree son raccourci au menu Demarrer.
# Avec -Demarrage, elle s'ouvre aussi a chaque ouverture de session.
# Demande : Python 3.12 (winget install --id Python.Python.3.12 -e --scope user).
#
# Avec -GardeRust, pose aussi s-garde.exe (le garde de la barre, en Rust) a cote de
# constellation.py ; Constellation le prend alors a la place du garde Python.
# Sans -GardeRust, rien n'est pose ni retire : un s-garde.exe deja la reste la.
# Retour en arriere : renommer "$app\s-garde.exe" en "s-garde.exe.off".
#
# Avec -MemoireRust, pose aussi s-memoire.exe ; le raccourci "Liberer la memoire" le
# lance alors a la place de liberer_memoire.py, qui reste a cote. Sans -MemoireRust,
# rien n'est pose ni retire : un s-memoire.exe deja la reste en service.
# Retour en arriere, une ligne : voir "Brancher s-memoire" dans windows\rust\LISEZ-MOI.md.
param([switch]$Demarrage, [switch]$GardeRust, [switch]$MemoireRust)
$ErrorActionPreference = 'Stop'
$base = 'C:\S-outils\constellation'
$app = Join-Path $base 'app'
$venv = Join-Path $base 'venv'
$depot = Split-Path (Split-Path $PSScriptRoot)

if (-not (Test-Path "$venv\Scripts\python.exe")) {
  & "$env:LOCALAPPDATA\Programs\Python\Python312\python.exe" -m venv $venv
  & "$venv\Scripts\python.exe" -m pip install PySide6-Essentials
}

# Fermer proprement la Constellation qui tourne, pour remplacer ses fichiers.
if (Test-Path "$app\constellation.py") {
  & "$venv\Scripts\python.exe" "$app\constellation.py" --quitter
  Start-Sleep -Seconds 3
}

New-Item -ItemType Directory -Force "$app\qml", "$app\glyphes" | Out-Null
Copy-Item "$PSScriptRoot\*.py", "$PSScriptRoot\*.qml", "$PSScriptRoot\inventaire.ps1", "$PSScriptRoot\ecran.ps1", "$PSScriptRoot\connexion.ps1", "$PSScriptRoot\..\entretien.ps1" $app -Force
Copy-Item "$PSScriptRoot\..\update-*.ps1" $app -Force
Copy-Item "$depot\galerie\logo-s-os\logo-s-os-source.jpg" "$app\logo-s.jpg" -Force
& "$venv\Scripts\python.exe" "$app\logo.py"
$icone = Join-Path $env:LOCALAPPDATA 'S\constellation\logo.ico'
Copy-Item "$depot\files\usr\bin\s-constellation" $app -Force
Copy-Item "$depot\files\usr\share\s\constellation\qml\*" "$app\qml" -Force
Copy-Item "$depot\files\usr\share\s\constellation\glyphes\*" "$app\glyphes" -Force

if ($GardeRust) {
  # Compile avec : cargo build --release -p s-garde  (depuis windows\rust)
  $exe = @($env:CARGO_TARGET_DIR, 'C:\S-outils\rust-target', "$depot\windows\rust\target") |
    Where-Object { $_ } | ForEach-Object { Join-Path $_ 'release\s-garde.exe' } |
    Where-Object { Test-Path $_ } | Select-Object -First 1
  if ($exe) {
    Copy-Item $exe "$app\s-garde.exe" -Force
    Write-Host "s-garde.exe pose dans $app (retour : le renommer en s-garde.exe.off)"
  } else {
    Write-Warning 's-garde.exe est introuvable : compiler avec  cargo build --release -p s-garde  (dans windows\rust). Le garde Python reste en service.'
  }
}

if ($MemoireRust) {
  # Compile avec : cargo build --release -p s-memoire  (depuis windows\rust)
  $exe = @($env:CARGO_TARGET_DIR, 'C:\S-outils\rust-target', "$depot\windows\rust\target") |
    Where-Object { $_ } | ForEach-Object { Join-Path $_ 'release\s-memoire.exe' } |
    Where-Object { Test-Path $_ } | Select-Object -First 1
  if ($exe) {
    Copy-Item $exe "$app\s-memoire.exe" -Force
    Write-Host "s-memoire.exe pose dans $app"
  } else {
    Write-Warning 's-memoire.exe est introuvable : compiler avec  cargo build --release -p s-memoire  (dans windows\rust). Le raccourci garde ce qu''il lancait.'
  }
}

$coquille = New-Object -ComObject WScript.Shell
$dossiers = @([Environment]::GetFolderPath('Programs'))
if ($Demarrage) { $dossiers += [Environment]::GetFolderPath('Startup') }
foreach ($d in $dossiers) {
  $r = $coquille.CreateShortcut((Join-Path $d 'Constellation.lnk'))
  $r.TargetPath = "$venv\Scripts\pythonw.exe"
  $r.Arguments = "`"$app\constellation.py`""
  $r.WorkingDirectory = $app
  $r.Description = 'Le bureau de S'
  $r.IconLocation = "$icone,0"
  $r.Save()
  Write-Host "raccourci : $d\Constellation.lnk"
}
# Le secours : ferme Constellation et rend la barre de Windows, meme apres un arret brutal.
$r = $coquille.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Programs')) 'Quitter Constellation.lnk'))
$r.TargetPath = "$venv\Scripts\pythonw.exe"
$r.Arguments = "`"$app\constellation.py`" --quitter"
$r.WorkingDirectory = $app
$r.IconLocation = "$icone,0"
$r.Save()

# Rendre la memoire : eteint Linux et Android (demande d'abord si des fenetres y sont ouvertes).
# Le nom porte ses accents par leur code : PowerShell 5.1 lit ce fichier en ANSI, les accents y seraient abimes.
$libere = 'Lib' + [char]0xE9 + 'rer la m' + [char]0xE9 + 'moire'
# Le premier jet du raccourci s'appelait sans accents : on retire cet ancien nom.
Remove-Item (Join-Path ([Environment]::GetFolderPath('Programs')) 'Liberer la memoire.lnk') -ErrorAction SilentlyContinue
$r = $coquille.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Programs')) "$libere.lnk"))
if (Test-Path "$app\s-memoire.exe") {
  $r.TargetPath = "$app\s-memoire.exe"
  $r.Arguments = ''
} else {
  $r.TargetPath = "$venv\Scripts\pythonw.exe"
  $r.Arguments = "`"$app\liberer_memoire.py`""
}
$r.WorkingDirectory = $app
$r.Description = 'Eteint Linux et Android pour rendre leur memoire a Windows'
$r.IconLocation = "$icone,0"
$r.Save()

# L'entretien des trois mondes : sauvegarde d'Ubuntu, mises a jour d'Ubuntu et de Windows.
$r = $coquille.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Programs')) 'Entretien de S.lnk'))
$r.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$r.Arguments = "-NoProfile -ExecutionPolicy RemoteSigned -File `"$app\entretien.ps1`""
$r.WorkingDirectory = $app
$r.Description = "Sauvegarde Ubuntu, met a jour Ubuntu et les programmes Windows"
$r.IconLocation = "$icone,0"
$r.Save()

# Update PC : toutes les mises a jour de Windows, de Linux et d'Android en meme temps.
# Une icone sur le bureau (Constellation la montre avec les autres) et une au menu Demarrer.
$iconeMaj = Join-Path $env:LOCALAPPDATA 'S\constellation\maj.ico'
foreach ($d in @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('Programs'))) {
  $r = $coquille.CreateShortcut((Join-Path $d 'Update PC.lnk'))
  $r.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
  $r.Arguments = "-NoProfile -ExecutionPolicy RemoteSigned -File `"$app\update-pc.ps1`""
  $r.WorkingDirectory = $app
  $r.Description = 'Met a jour Windows, Linux et Android en meme temps'
  $r.IconLocation = "$iconeMaj,0"
  $r.Save()
}

# Bureau principal : rien de Windows ne doit paraitre avant Constellation.
# Tout remettre : python "$app\habillage.py" --retirer
if ($Demarrage) { & "$venv\Scripts\python.exe" "$app\habillage.py" }
Write-Host 'Constellation installee.'
