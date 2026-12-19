# La sauvegarde de entretien.ps1, essayee dans un dossier a part.
#
#   powershell -NoProfile -ExecutionPolicy RemoteSigned -File essai-entretien.ps1
#
# C'est le vrai script, lance dans un faux decor (commun-entretien.ps1) : Ubuntu n'est ni
# arrete ni lu, et rien n'est ecrit hors du dossier temporaire. Sortie 0 si tout est bon.
# Le mode -Auto a son essai : essai-sauvegarde-auto.ps1.
. (Join-Path $PSScriptRoot 'commun-entretien.ps1')
try {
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
