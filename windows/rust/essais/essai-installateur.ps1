# constellation\installer.ps1, essaye dans un dossier a part.
#
#   powershell -NoProfile -ExecutionPolicy RemoteSigned -File essai-installateur.ps1
#
# C'est le vrai installateur, dont une copie est modifiee pour ne rien toucher : le
# dossier de Constellation, le menu Demarrer et le Bureau deviennent des dossiers
# temporaires, et il ne ferme pas la Constellation qui tourne. Chaque remplacement est
# compte : s'il en manque un, l'essai s'arrete avant de lancer quoi que ce soit.
# Le Python de Constellation sert a dessiner le logo (dans le dossier temporaire).
$ErrorActionPreference = 'Stop'
$depot = Split-Path (Split-Path (Split-Path $PSScriptRoot))
$source = Join-Path $depot 'windows\constellation'
$vrai = 'C:\S-outils\constellation'
$t = Join-Path ([IO.Path]::GetTempPath()) ("s-essai-installateur-" + $PID)
$app = "$t\constellation\app"
$menu = "$t\menu"
$script:faux = 0

function Write-Constat($quoi, $bon) {
  if ($bon) { Write-Host "OK    $quoi" } else { Write-Host "FAUX  $quoi"; $script:faux++ }
}
function Get-Empreinte($f) { if (Test-Path -LiteralPath $f) { (Get-FileHash -LiteralPath $f).Hash } else { 'absent' } }
function Get-Releve {
  $f = @(Get-ChildItem "$vrai\app" -File) + @(Get-ChildItem ([Environment]::GetFolderPath('Programs')), ([Environment]::GetFolderPath('Desktop')), ([Environment]::GetFolderPath('Startup')) -Filter *.lnk)
  ($f | ForEach-Object { "$($_.FullName) $($_.LastWriteTimeUtc.Ticks) $($_.Length)" }) -join "`n"
}

# --- la copie qui ne touche a rien ------------------------------------------------
$texte = [IO.File]::ReadAllText("$source\installer.ps1")
function Set-Copie($ancien, $nouveau, $fois) {
  $n = ($script:texte.Length - $script:texte.Replace($ancien, '').Length) / $ancien.Length
  if ($n -ne $fois) { throw "installer.ps1 a change : $n fois au lieu de $fois : $ancien" }
  $script:texte = $script:texte.Replace($ancien, $nouveau)
}
Set-Copie "`$base = 'C:\S-outils\constellation'" "`$base = '$t\constellation'; `$env:LOCALAPPDATA = '$t\local'; `$env:S_ETAT = ''" 1
Set-Copie "`$venv = Join-Path `$base 'venv'" "`$venv = '$vrai\venv'" 1
Set-Copie "& `"`$venv\Scripts\python.exe`" `"`$app\constellation.py`" --quitter" '# (essai : ne ferme rien)' 1
Set-Copie 'Start-Sleep -Seconds 3' '' 1
Set-Copie "& `"`$venv\Scripts\python.exe`" `"`$app\habillage.py`"" "throw 'essai : jamais habillage.py'" 1
Set-Copie "Split-Path (Split-Path `$PSScriptRoot)" "'$depot'" 1
$texte = $texte.Replace('$PSScriptRoot', $source)
$texte = [regex]::Replace($texte, "\[Environment\]::GetFolderPath\('(\w+)'\)", { param($m) "'$menu\" + $m.Groups[1].Value + "'" })
foreach ($interdit in 'GetFolderPath', "--quitter`r", "--quitter`n  Start", "'C:\S-outils\constellation'", '$PSScriptRoot') {
  if ($texte.Contains($interdit)) { throw "la copie contient encore : $interdit" }
}

function Invoke-Installateur($compile, $options = '') {
  # -NoNewWindow : la sortie revient ici. CARGO_TARGET_DIR dit ou est le compile, et nulle part ailleurs.
  $env:CARGO_TARGET_DIR = $compile
  try { $s = & powershell -NoProfile -ExecutionPolicy RemoteSigned -Command "& '$t\installer.ps1' $options; exit 0" | Out-String }
  finally { $env:CARGO_TARGET_DIR = $null }
  if ($LASTEXITCODE -ne 0 -or $s -notmatch 'Constellation installee\.') { Write-Constat "l'installateur va au bout : $s" $false }
  return $s
}
function Get-Cible {
  $l = @(Get-ChildItem "$menu\Programs" -Filter 'Lib*moire.lnk')
  if ($l.Count -ne 1) { return "$($l.Count) raccourci(s)" }
  $r = (New-Object -ComObject WScript.Shell).CreateShortcut($l[0].FullName)
  return "$(Split-Path $r.TargetPath -Leaf) $($r.Arguments)".Trim()
}
function Set-Compile($dossier, $garde, $memoire, $inventaire) {
  New-Item -ItemType Directory -Force "$dossier\release" | Out-Null
  [IO.File]::WriteAllText("$dossier\release\s-garde.exe", $garde)
  [IO.File]::WriteAllText("$dossier\release\s-memoire.exe", $memoire)
  [IO.File]::WriteAllText("$dossier\release\s-inventaire.exe", $inventaire)
}

$avant = Get-Releve
$tourne = $null
$python = "pythonw.exe `"$app\liberer_memoire.py`""
try {
  New-Item -ItemType Directory -Force "$menu\Programs", "$menu\Desktop", "$menu\Startup", "$t\local\S\constellation", "$t\rien", "$app" | Out-Null
  [IO.File]::WriteAllText("$t\installer.ps1", $texte)
  Set-Compile "$t\v1" 'garde 1' 'memoire 1' 'inventaire 1'
  Set-Compile "$t\v2" 'garde 2' 'memoire 2' 'inventaire 2'
  $g = "$app\s-garde.exe"; $m = "$app\s-memoire.exe"; $i = "$app\s-inventaire.exe"

  Write-Host '== PC neuf, rien de compile'
  $null = Invoke-Installateur "$t\rien"
  Write-Constat 'aucun exe pose' (-not (Test-Path "$app\*.exe"))
  Write-Constat 'le raccourci lance Python' ((Get-Cible) -eq $python)
  Write-Constat 'Constellation est la, avec ses scripts Python' ((Test-Path "$app\constellation.py") -and (Test-Path "$app\barre_windows.py") -and (Test-Path "$app\liberer_memoire.py") -and (Test-Path "$app\releve.py") -and (Test-Path "$app\inventaire.ps1"))

  Write-Host '== les programmes sont compiles'
  $null = Invoke-Installateur "$t\v1"
  Write-Constat 'les trois exe sont poses' (([IO.File]::ReadAllText($g) -eq 'garde 1') -and ([IO.File]::ReadAllText($m) -eq 'memoire 1') -and ([IO.File]::ReadAllText($i) -eq 'inventaire 1'))
  Write-Constat 'le raccourci lance s-memoire.exe' ((Get-Cible) -eq 's-memoire.exe')
  Write-Constat 'les anciens scripts restent a cote' ((Test-Path "$app\barre_windows.py") -and (Test-Path "$app\liberer_memoire.py") -and (Test-Path "$app\releve.py") -and (Test-Path "$app\inventaire.ps1"))
  $s = Invoke-Installateur "$t\v1"
  Write-Constat 'relance : deja a jour, aucune copie de trop' (([regex]::Matches($s, 'deja a jour')).Count -eq 3 -and -not (Test-Path "$app\*.avant"))
  $null = Invoke-Installateur "$t\rien"
  Write-Constat 'plus rien de compile : le Rust deja pose reste en service' (([IO.File]::ReadAllText($g) -eq 'garde 1') -and (Get-Cible) -eq 's-memoire.exe')

  Write-Host "== une version plus recente, pendant que l'ancien garde tourne"
  Copy-Item "$env:SystemRoot\System32\PING.EXE" $g -Force
  $tourne = Start-Process $g -ArgumentList '-n', '60', '127.0.0.1' -PassThru -WindowStyle Hidden
  $null = Invoke-Installateur "$t\v2"
  Write-Constat "l'ancien tourne encore" (-not $tourne.HasExited)
  Write-Constat 'les nouveaux sont poses' (([IO.File]::ReadAllText($g) -eq 'garde 2') -and ([IO.File]::ReadAllText($m) -eq 'memoire 2') -and ([IO.File]::ReadAllText($i) -eq 'inventaire 2'))
  Write-Constat "les precedents sont gardes en .avant" ([IO.File]::ReadAllText("$m.avant") -eq 'memoire 1')
  Set-Compile "$t\v3" 'garde 3' 'memoire 3' 'inventaire 3'
  $s = Invoke-Installateur "$t\v3"
  Write-Constat ".avant tourne encore : s-garde n'est pas remplace, mais reste entier" ([IO.File]::ReadAllText($g) -eq 'garde 2')
  Write-Constat "et l'installation va au bout" ([IO.File]::ReadAllText($m) -eq 'memoire 3')
  $tourne.Kill(); $tourne.WaitForExit(); $tourne = $null

  Write-Host '== retour en arriere voulu (les lignes du LISEZ-MOI)'
  [IO.File]::WriteAllText("$g.off", 'un vieux .off')
  Move-Item $g "$g.off" -Force
  Move-Item $m "$m.off" -Force
  Move-Item $i "$i.off" -Force
  $s = Invoke-Installateur "$t\v3"
  Write-Constat 'les exe ne reviennent pas' (-not (Test-Path $g) -and -not (Test-Path $m) -and -not (Test-Path $i))
  Write-Constat 'le raccourci lance Python' ((Get-Cible) -eq $python)
  $null = Invoke-Installateur "$t\v3" '-GardeRust'
  Write-Constat '-GardeRust remet s-garde, et lui seul' (([IO.File]::ReadAllText($g) -eq 'garde 3') -and -not (Test-Path $m) -and -not (Test-Path $i))
  $null = Invoke-Installateur "$t\v3" '-MemoireRust'
  Write-Constat '-MemoireRust remet s-memoire et son raccourci' (([IO.File]::ReadAllText($m) -eq 'memoire 3') -and (Get-Cible) -eq 's-memoire.exe')
  $null = Invoke-Installateur "$t\v3" '-InventaireRust'
  Write-Constat '-InventaireRust remet s-inventaire' ([IO.File]::ReadAllText($i) -eq 'inventaire 3')
} finally {
  if ($tourne -and -not $tourne.HasExited) { $tourne.Kill(); $tourne.WaitForExit() }
  if ($t -like '*\s-essai-installateur-*') { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}
Write-Constat "la vraie installation et ses raccourcis n'ont pas change" ($avant -eq (Get-Releve))
Write-Host "ESSAI FINI : $($script:faux) ecart(s)"
exit [int]($script:faux -gt 0)
