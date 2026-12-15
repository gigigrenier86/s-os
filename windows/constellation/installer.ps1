# Installe Constellation dans C:\S-outils et cree son raccourci au menu Demarrer.
# Avec -Demarrage, elle s'ouvre aussi a chaque ouverture de session.
# Demande : Python 3.12 (winget install --id Python.Python.3.12 -e --scope user).
param([switch]$Demarrage)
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
Copy-Item "$PSScriptRoot\*.py", "$PSScriptRoot\*.qml", "$PSScriptRoot\inventaire.ps1", "$PSScriptRoot\ecran.ps1", "$PSScriptRoot\connexion.ps1" $app -Force
Copy-Item "$depot\galerie\logo-s-os\logo-s-os-source.jpg" "$app\logo-s.jpg" -Force
& "$venv\Scripts\python.exe" "$app\logo.py"
$icone = Join-Path $env:LOCALAPPDATA 'S\constellation\logo.ico'
Copy-Item "$depot\files\usr\bin\s-constellation" $app -Force
Copy-Item "$depot\files\usr\share\s\constellation\qml\*" "$app\qml" -Force
Copy-Item "$depot\files\usr\share\s\constellation\glyphes\*" "$app\glyphes" -Force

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

# Bureau principal : rien de Windows ne doit paraitre avant Constellation.
# Tout remettre : python "$app\habillage.py" --retirer
if ($Demarrage) { & "$venv\Scripts\python.exe" "$app\habillage.py" }
Write-Host 'Constellation installee.'
