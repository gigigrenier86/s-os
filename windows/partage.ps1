# S - un dossier commun a Windows, Linux et Android, comme s-partage sur Bazzite.
#
#   Windows  %USERPROFILE%\Partage   (hors de OneDrive, expres)
#   Linux    ~/Partage               (lien vers le meme dossier, via WSL)
#   Android  /sdcard/Windows/...     (par le partage integre de WSA : a activer
#                                     dans ses Parametres, voir LISEZ-MOI.md)
#
#   -Retirer  enleve le lien Linux et le raccourci. Le dossier et les fichiers restent.
param([switch]$Retirer)
$ErrorActionPreference = 'Stop'
$dossier = Join-Path $env:USERPROFILE 'Partage'
$raccourci = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Partage.lnk'

$linux = Get-Command wsl.exe -ErrorAction SilentlyContinue

if ($Retirer) {
  if (Test-Path $raccourci) { Remove-Item $raccourci }
  if ($linux) { wsl.exe -- bash -lc 'if [ -L ~/Partage ]; then rm ~/Partage; fi' }
  Write-Host "partage retire ; le dossier reste : $dossier"
  return
}

New-Item -ItemType Directory -Force $dossier | Out-Null
Write-Host "Windows : $dossier"

if ($linux) {
  $chemin = (wsl.exe -e wslpath -u $dossier).Trim()
  # Un vrai dossier ~/Partage deja la n'est jamais ecrase.
  wsl.exe -e bash -lc 'if [ -e ~/Partage ] && [ ! -L ~/Partage ]; then exit 3; fi; ln -sfn "$0" ~/Partage' $chemin
  if ($LASTEXITCODE -eq 0) { Write-Host 'Linux   : ~/Partage' }
  elseif ($LASTEXITCODE -eq 3) { Write-Host 'Linux   : ~/Partage existe deja et n''est pas un lien ; rien touche' }
  else { Write-Host "Linux   : echec (code $LASTEXITCODE)" }
} else {
  Write-Host 'Linux   : WSL absent'
}

$s = (New-Object -ComObject WScript.Shell).CreateShortcut($raccourci)
$s.TargetPath = $dossier
$s.Description = 'Le dossier commun a Windows, Linux et Android'
$s.Save()
Write-Host 'Bureau  : raccourci Partage'
