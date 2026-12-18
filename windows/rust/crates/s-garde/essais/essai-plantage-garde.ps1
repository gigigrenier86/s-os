# Essai de plantage : on TUE Constellation et on regarde si s-garde rend la barre.
#
#   powershell -ExecutionPolicy Bypass -File essai-plantage-garde.ps1
#
# A faire seulement quand Constellation tourne AVEC s-garde.exe comme garde
# (voir windows\rust\LISEZ-MOI.md, "Brancher s-garde"). Le script refuse sinon, sans
# rien changer. Il tue Constellation de force (comme un plantage), attend jusqu'a
# 20 secondes que la barre de Windows revienne, puis dit ce qu'il a vu.
# Si la barre ne revient pas, il la rend lui-meme avec s-garde.exe.
param(
    [string]$Exe = 'C:\S-outils\constellation\app\s-garde.exe'
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$etat = Join-Path $env:LOCALAPPDATA 'S\constellation'
$memBarre = Join-Path $etat 'barre_windows_d_origine'
$memBandeaux = Join-Path $etat 'bandeaux_windows_d_origine.json'

function Dire($texte) { Write-Host $texte }
function Lire-Etat {
    $t = (& $Exe --dry-run | Out-String)
    $visibles = -1
    if ($t -match '(\d+) visible') { $visibles = [int]$Matches[1] }
    return @{ Texte = $t; Visibles = $visibles; Ouverte = ($t -match 'Constellation : ouverte') }
}

if (-not (Test-Path $Exe)) { Dire "s-garde.exe est introuvable : $Exe. Rien n'a ete change."; exit 1 }

# 1. Les conditions.
$avant = Lire-Etat
if (-not $avant.Ouverte) { Dire 'Constellation n''est pas ouverte. Rien n''a ete change.'; exit 1 }
$constellation = @(Get-CimInstance Win32_Process | Where-Object {
    $_.Name -match '^pythonw?\.exe$' -and $_.CommandLine -match 'constellation\.py' -and $_.CommandLine -notmatch '--quitter' })
if ($constellation.Count -eq 0) { Dire 'Je ne trouve pas le processus de Constellation. Rien n''a ete change.'; exit 1 }
$ids = @($constellation | ForEach-Object { [int]$_.ProcessId })
$gardes = @(Get-CimInstance Win32_Process -Filter "Name='s-garde.exe'")
$bon = $null
foreach ($g in $gardes) {
    if ($g.CommandLine -match 's-garde\.exe"?\s+"?(\d+)"?' -and ($ids -contains [int]$Matches[1])) { $bon = $g }
}
if (-not $bon) {
    Dire 'Le garde en service n''est pas s-garde.exe (aucun s-garde.exe ne surveille Constellation).'
    Dire 'Il faut d''abord brancher s-garde et relancer Constellation. Rien n''a ete change.'
    exit 1
}
if ($avant.Visibles -ne 0) {
    Dire 'La barre de Windows est visible : cachez-la (avant-dernier cercle de Constellation) avant l''essai. Rien n''a ete change.'
    exit 1
}
if (-not (Test-Path $memBarre)) { Dire 'La memoire de la barre est absente : l''essai ne prouverait rien. Rien n''a ete change.'; exit 1 }

Dire ('Pret : s-garde.exe (processus {0}) surveille Constellation ({1}). La barre est cachee.' -f $bon.ProcessId, ($ids -join ', '))
Dire 'Dans 5 secondes, Constellation sera tuee de force. Ctrl+C pour annuler.'
Start-Sleep -Seconds 5

# 2. Le plantage.
$debut = Get-Date
foreach ($id in ($ids | Sort-Object -Descending)) { Stop-Process -Id $id -Force -ErrorAction SilentlyContinue }
Dire 'Constellation est tuee.'

# 3. La barre revient-elle ?
$vue = $false
for ($i = 0; $i -lt 40; $i++) {
    Start-Sleep -Milliseconds 500
    $a = Lire-Etat
    if ($a.Visibles -ge 1) { $vue = $true; break }
}
$duree = [math]::Round(((Get-Date) - $debut).TotalSeconds, 1)
$ok = $true
if ($vue) { Dire ('OK   la barre de Windows est revenue (en {0} s)' -f $duree) }
else { Dire 'FAUX la barre n''est pas revenue en 20 s'; $ok = $false }
Start-Sleep -Seconds 3
if (-not (Get-Process -Id $bon.ProcessId -ErrorAction SilentlyContinue)) { Dire 'OK   s-garde.exe a fini' }
else { Dire 'FAUX s-garde.exe tourne encore'; $ok = $false }
if (-not (Test-Path $memBarre)) { Dire 'OK   la memoire de la barre est effacee' }
else { Dire 'FAUX la memoire de la barre est restee'; $ok = $false }
if (-not (Test-Path $memBandeaux)) { Dire 'OK   la memoire des bandeaux est effacee' }
else { Dire 'FAUX la memoire des bandeaux est restee'; $ok = $false }

# 4. Le secours, si le garde a failli.
if (-not $ok) {
    Dire 'Secours : je rends la barre moi-meme avec s-garde.exe.'
    & $Exe --rendre-maintenant $memBarre $memBandeaux | Out-String | Out-Null
    Start-Sleep -Seconds 2
    $s = Lire-Etat
    Dire ('Apres le secours : {0} barre(s) visible(s).' -f $s.Visibles)
}

Dire ''
if ($ok) { Dire 'RESULTAT : tout est bon. Relancez Constellation par le menu Demarrer.' }
else { Dire 'RESULTAT : au moins un controle a echoue. Relancez Constellation par le menu Demarrer et dites-moi ce qui est affiche ci-dessus.' }
if ($ok) { exit 0 } else { exit 1 }
