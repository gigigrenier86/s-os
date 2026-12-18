# Essai reel de s-garde. A faire Constellation FERMEE.
#
#   powershell -ExecutionPolicy Bypass -File C:\S-outils\essai-reel-garde.ps1
#   powershell -ExecutionPolicy Bypass -File C:\S-outils\essai-reel-garde.ps1 -Changement
#
# Sans -Changement : tous les appels partent pour de vrai, mais la memoire
# fabriquee decrit l'etat ACTUEL de la barre : rien ne doit bouger.
# Avec -Changement : la memoire demande l'inverse du masquage automatique de la
# barre, pour voir un effet. Le script remet ensuite l'etat d'avant.
#
# Ce script ne touche ni aux fichiers de memoire de Constellation, ni a la cle
# des bandeaux de notification, ni a barre_windows.py. Tout ce qu'il fabrique
# est dans %TEMP%\s-garde-essai.
param(
    [switch]$Changement,
    [switch]$AvecConstellation,
    [string]$Exe = 'C:\S-outils\rust-target\release\s-garde.exe'
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$dossier = Join-Path $env:TEMP 's-garde-essai'

function Lire-Etat {
    $t = (& $Exe --dry-run | Out-String)
    $o = @{ Texte = $t; Visibles = -1; Etat = -1 }
    $o.Ouverte = ($t -match 'Constellation : ouverte')
    $o.Fermee = ($t -match 'Constellation : ferm')
    if ($t -match '(\d+) visible') { $o.Visibles = [int]$Matches[1] }
    if ($t -match 'ABM_GETSTATE\) : (\d+)') { $o.Etat = [int]$Matches[1] }
    $o.Icones = ($t -match 'bureau : visibles')
    return $o
}

function Dire($texte) { Write-Host $texte }

if (-not (Test-Path $Exe)) { Dire "s-garde.exe est introuvable : $Exe"; exit 1 }

# 1. Les conditions : rien n'est change tant qu'elles ne sont pas toutes reunies.
$avant = Lire-Etat
if ($avant.Ouverte -and -not $AvecConstellation) {
    Dire 'Constellation est ouverte. Deux choix, puis relancez ce script :'
    Dire '  - la fermer normalement et attendre 5 secondes, ou'
    Dire '  - la garder ouverte : cliquez l''avant-dernier cercle pres de l''heure (la barre de Windows revient), puis ajoutez -AvecConstellation.'
    Dire 'Rien n''a ete change.'
    exit 1
}
if ($avant.Ouverte -and $Changement) {
    Dire '-Changement ne se fait que Constellation fermee. Rien n''a ete change.'
    exit 1
}
if ((-not $avant.Fermee -and -not $avant.Ouverte) -or $avant.Etat -lt 0 -or $avant.Visibles -lt 0) {
    Dire 'Je n''ai pas pu lire l''etat de Windows. Rien n''a ete change. Texte recu :'
    Dire $avant.Texte
    exit 1
}
if ($avant.Visibles -lt 1) {
    Dire 'La barre de Windows n''est pas visible. Constellation fermee : attendez 5 secondes. Constellation ouverte : cliquez l''avant-dernier cercle pres de l''heure, attendez 5 secondes. Puis relancez.'
    Dire 'Rien n''a ete change.'
    exit 1
}
$ic = 0
if ($avant.Icones) { $ic = 1 }
Dire ('Avant : Constellation {2}, barre visible, etat {0}, icones {1}.' -f $avant.Etat, $(if ($avant.Icones) { 'visibles' } else { 'masquees' }), $(if ($avant.Ouverte) { 'ouverte' } else { 'fermee' }))

# 2. Les fichiers de l'essai, a part de ceux de Constellation.
New-Item -ItemType Directory -Force $dossier | Out-Null
$fichierAvant = Join-Path $dossier 'avant.txt'      # pour le retour en arriere
$fichierEssai = Join-Path $dossier 'memoire_essai'  # ce que le garde va lire
$cible = $avant.Etat
if ($Changement) { $cible = $avant.Etat -bxor 1 }
[IO.File]::WriteAllText($fichierAvant, ('{0} {1}' -f $avant.Etat, $ic))
[IO.File]::WriteAllText($fichierEssai, ('{0} {1}' -f $cible, $ic))
Dire ('Memoire fabriquee : "{0} {1}"' -f $cible, $ic)

$ok = $true
$restaurer = $Changement
try {
    # 3. Un faux processus de 8 secondes, que le garde surveille.
    $faux = Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\PING.EXE') -ArgumentList '-n', '9', '127.0.0.1' -WindowStyle Hidden -PassThru
    $garde = Start-Process -FilePath $Exe -ArgumentList @([string]$faux.Id, ('"' + $fichierEssai + '"')) -PassThru
    Start-Sleep -Seconds 3
    $attend = (-not $garde.HasExited) -and (Test-Path $fichierEssai)
    if ($attend) { Dire 'OK   apres 3 s : le garde attend (il est vivant, la memoire est intacte)' }
    else { Dire 'FAUX apres 3 s : le garde ne devait pas avoir fini'; $ok = $false }

    if (-not $garde.WaitForExit(40000)) {
        Dire 'FAUX le garde n''a pas fini en 40 s'
        $ok = $false
    }
    else {
        if ($garde.ExitCode -eq 0) { Dire 'OK   le garde a fini sans erreur (code 0)' }
        else { Dire ('FAUX code de sortie {0}' -f $garde.ExitCode); $ok = $false }
        if (-not (Test-Path $fichierEssai)) { Dire 'OK   la memoire a ete effacee (le garde est alle au bout)' }
        else { Dire 'FAUX la memoire est restee'; $ok = $false }
    }
    Start-Sleep -Seconds 2

    # 4. Ce que Windows montre apres.
    $apres = Lire-Etat
    Dire ('Apres : barre {0} visible(s), etat {1}, icones {2}.' -f $apres.Visibles, $apres.Etat, $(if ($apres.Icones) { 'visibles' } else { 'masquees' }))
    if ($apres.Visibles -ge 1) { Dire 'OK   la barre est visible' } else { Dire 'FAUX la barre n''est pas visible'; $ok = $false }
    if ($apres.Etat -eq $cible) { Dire ('OK   etat de la barre = {0}, comme demande' -f $cible) }
    else { Dire ('FAUX etat {0}, on attendait {1}' -f $apres.Etat, $cible); $ok = $false }
    if ($apres.Icones -eq $avant.Icones) { Dire 'OK   icones du bureau inchangees' }
    else { Dire 'FAUX icones du bureau changees'; $ok = $false }
    if ($Changement) {
        Dire 'Regardez la barre : le masquage automatique vient de changer. Elle va etre remise comme avant.'
        Start-Sleep -Seconds 4
    }
}
finally {
    # 5. Le retour : l'etat d'avant, avec s-garde lui-meme.
    if ($restaurer) {
        $retour = Join-Path $dossier 'retour'
        Copy-Item $fichierAvant $retour -Force
        & $Exe --rendre-maintenant $retour | Out-String | Out-Null
        Start-Sleep -Seconds 2
        $fin = Lire-Etat
        if ($fin.Etat -eq $avant.Etat) { Dire ('OK   etat remis comme avant ({0})' -f $avant.Etat) }
        else {
            Dire ('ATTENTION : etat {0}, il etait {1}.' -f $fin.Etat, $avant.Etat)
            Dire 'Remise a la main : clic droit sur la barre > Parametres de la barre des taches > Comportements.'
            $ok = $false
        }
    }
}

if ($ok) {
    Remove-Item $dossier -Recurse -Force
    Dire 'RESULTAT : tout est bon. Les fichiers de l''essai sont effaces.'
    exit 0
}
Dire 'RESULTAT : au moins un controle a echoue. Les fichiers de l''essai restent dans ce dossier :'
Dire $dossier
Dire 'Ligne de retour : & ''C:\S-outils\rust-target\release\s-garde.exe'' --rendre-maintenant "$env:TEMP\s-garde-essai\avant.txt"'
exit 1
