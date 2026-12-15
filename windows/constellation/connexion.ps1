# L'ecran d'avant la connexion, pour toute la machine : l'image du compte seul
# ne s'y voit pas apres un demarrage a froid. Windows demande une autorisation.
#   -Image <chemin>   la poser, et retirer le flou derriere le mot de passe
#   -Retirer          remettre comme avant
# Pendant que l'image est posee, les Parametres disent que l'ecran de
# verrouillage est « gere par votre organisation » : c'est ce reglage-ci.
param([string]$Image, [switch]$Retirer, [switch]$Eleve)
$ErrorActionPreference = 'Stop'
$csp = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\PersonalizationCSP'
$sys = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'
$dossier = Join-Path $env:ProgramData 'S'
$copie = Join-Path $dossier 'connexion.png'
$noms = 'LockScreenImagePath', 'LockScreenImageUrl', 'LockScreenImageStatus'

function Test-EnPlace {
  $c = Get-ItemProperty $csp -ErrorAction SilentlyContinue
  $s = Get-ItemProperty $sys -ErrorAction SilentlyContinue
  if ($Retirer) { return -not $c.LockScreenImagePath -and $null -eq $s.DisableAcrylicBackgroundOnLogon }
  return $c.LockScreenImagePath -eq $copie -and $c.LockScreenImageStatus -eq 1 -and
    $s.DisableAcrylicBackgroundOnLogon -eq 1 -and (Test-Path $copie) -and
    (Get-FileHash $copie).Hash -eq (Get-FileHash $Image).Hash
}

if (Test-EnPlace) { Write-Host 'avant la connexion : deja comme voulu'; return }

# Le role, pas le nom du groupe : sur un Windows en francais, « Administrators »
# n'existe pas. Et -Eleve interdit de se relancer une seconde fois.
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
  [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
  if ($Eleve) { throw 'droits d''administrateur absents malgre l''elevation' }
  $suite = if ($Retirer) { '-Retirer' } else { "-Image `"$Image`"" }
  try {
    Start-Process powershell.exe -Verb RunAs -Wait -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy RemoteSigned -File `"$PSCommandPath`" $suite -Eleve"
  } catch { }
  if (Test-EnPlace) { Write-Host 'avant la connexion : fait' }
  else { Write-Host 'avant la connexion : inchange (autorisation refusee ?)' }
  return
}

if ($Retirer) {
  Remove-ItemProperty $csp $noms -ErrorAction SilentlyContinue
  Remove-ItemProperty $sys DisableAcrylicBackgroundOnLogon -ErrorAction SilentlyContinue
  Remove-Item $copie -ErrorAction SilentlyContinue
  return
}
New-Item -ItemType Directory -Force $dossier | Out-Null
Copy-Item -LiteralPath $Image $copie -Force
if (-not (Test-Path $csp)) { New-Item $csp -Force | Out-Null }
if (-not (Test-Path $sys)) { New-Item $sys -Force | Out-Null }
Set-ItemProperty $csp LockScreenImagePath $copie
Set-ItemProperty $csp LockScreenImageUrl $copie
Set-ItemProperty $csp LockScreenImageStatus 1 -Type DWord
Set-ItemProperty $sys DisableAcrylicBackgroundOnLogon 1 -Type DWord
