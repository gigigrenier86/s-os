# Les programmes Windows en Rust, pour les installateurs (constellation\installer.ps1 et
# tout-installer.ps1) : ou les trouver une fois compiles, et quand les poser a cote de
# constellation.py. Ce fichier ne fait rien seul : on le charge avec  . poser.ps1
#
# La regle :
#   - compile et pas encore pose, ou different   -> on le pose ;
#   - pas compile                                -> rien ne change : le Python sert, ou
#                                                   l'exe deja pose reste en service ;
#   - X.exe retire en X.exe.off                  -> retour en arriere voulu : on n'y touche pas.
#
# Rien n'est compile ici. Pour compiler, depuis windows\rust :
#   cargo build --release -p s-garde -p s-memoire -p s-inventaire

$ProgrammesRust = 's-garde', 's-memoire', 's-inventaire'

# Comme cargo : si CARGO_TARGET_DIR est donne, c'est la et nulle part ailleurs.
function Find-ProgrammeRust($nom) {
  $dossiers = if ($env:CARGO_TARGET_DIR) { @($env:CARGO_TARGET_DIR) } else { @('C:\S-outils\rust-target', "$PSScriptRoot\target") }
  $dossiers | ForEach-Object { Join-Path $_ "release\$nom.exe" } |
    Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}

# 'pas-compile', 'retire', 'a-jour' ou 'a-poser'
function Get-EtatRust($nom, $app) {
  $exe = Find-ProgrammeRust $nom
  if (-not $exe) { return 'pas-compile' }
  $pose = Join-Path $app "$nom.exe"
  if (-not (Test-Path -LiteralPath $pose)) {
    if (Test-Path -LiteralPath "$pose.off") { return 'retire' }
    return 'a-poser'
  }
  if ((Get-FileHash -LiteralPath $exe).Hash -eq (Get-FileHash -LiteralPath $pose).Hash) { return 'a-jour' }
  return 'a-poser'
}

# Pose le programme s'il le faut. N'arrete jamais l'installation : en cas d'echec, ce qui
# servait avant sert encore. -Force : le pose meme apres un retour en arriere.
function Install-ProgrammeRust($nom, $app, [switch]$Force) {
  $pose = Join-Path $app "$nom.exe"
  $mis_de_cote = $false
  try {
    $etat = Get-EtatRust $nom $app
    if ($etat -eq 'pas-compile') {
      Write-Host "$nom.exe n'est pas compile : rien ne change (compiler : cargo build --release -p $nom, dans windows\rust)"
      return
    }
    if ($etat -eq 'a-jour') { Write-Host "$nom.exe : deja a jour"; return }
    if ($etat -eq 'retire' -and -not $Force) {
      Write-Host "$nom.exe : retire expres ($nom.exe.off), le Python reste en service"
      return
    }
    # Windows laisse renommer un programme ouvert, pas l'ecraser.
    if (Test-Path -LiteralPath $pose) {
      Move-Item -LiteralPath $pose "$pose.avant" -Force -ErrorAction Stop
      $mis_de_cote = $true
    }
    Copy-Item -LiteralPath (Find-ProgrammeRust $nom) $pose -Force -ErrorAction Stop
    Write-Host "$nom.exe pose dans $app"
  } catch {
    if ($mis_de_cote) { Move-Item -LiteralPath "$pose.avant" $pose -Force -ErrorAction SilentlyContinue }
    Write-Warning "$nom.exe n'a pas pu etre pose, rien ne change : $($_.Exception.Message)"
  }
}
