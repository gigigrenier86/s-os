# Entretien de S sous Windows : une seule commande pour les trois mondes.
#
#   1. sauvegarde, AVANT tout changement, dans \Sauvegardes-S d'un AUTRE disque que
#      celui de Windows s'il y en a un (sinon %USERPROFILE%\Sauvegardes-S, et il le dit) :
#        1a. le bureau de S (reglages, places des etoiles, epingles) et les favoris de
#            S-Web : quelques Mo, les 10 dernieres copies sont gardees ;
#        1b. Ubuntu en entier (wsl --export) ; les 2 dernieres sont gardees ;
#   2. mise a jour d'Ubuntu (apt update + upgrade, sans rien retirer) ;
#   3. mise a jour des programmes Windows (winget upgrade --all).
#
#   -Verifier       dit ce qui serait fait (place pour la sauvegarde, mises a jour
#                   disponibles) et ne change rien, sauf la LISTE des paquets
#                   d'Ubuntu (apt update), sans danger
#   -SansSauvegarde / -SansUbuntu / -SansWinget   saute une etape
#                   (-SansUbuntu -SansWsl -SansWinget : la sauvegarde seule)
#   -SansWsl        ne met pas a jour WSL lui-meme (noyau Linux, WSLg) apres Ubuntu
#   -SansPause      ne demande pas d'appuyer sur Entree a la fin
#   -SansBulle      ne laisse pas de message dans la bulle de Constellation
#                   (update-pc.ps1 lance ce script par morceaux et parle seul)
#   -Forcer         sauvegarde Ubuntu meme si des fenetres Linux sont ouvertes
#                   (elles se ferment : ce qui n'y est pas enregistre est perdu)
#   -Dossier        ou ranger les sauvegardes (au lieu de l'autre disque)
#   -Garder         combien de sauvegardes d'Ubuntu garder (2)
#   -Auto           ce que lance la tache de Windows (sauvegarde-auto.ps1), chaque jour : la
#                   sauvegarde seule, et seulement ce dont la derniere copie a 7 jours ou plus.
#                   Linux ouvert : Ubuntu attend le lendemain. Ne dit rien quand il n'y a rien
#                   a faire. Journal : %LOCALAPPDATA%\S\mises-a-jour\sauvegarde-auto.log
#
# ANDROID : ni sauvegarde ni mise a jour ici. WSA (2407) ne recoit plus de mises a
# jour de securite (le garder eteint au repos), et ses applications se mettent
# a jour par F-Droid et Aurora.
#
# POURQUOI LA SAUVEGARDE PASSE EN PREMIER : une mise a jour qui tourne mal se
# rattrape avec ce qui existait avant elle. RESTAURER : voir windows\LISEZ-MOI.md.
#
# CE QUE CA NE FAIT PAS : Windows Update (voir update-windows.ps1, lance avec le reste
# par update-pc.ps1) ; mettre a jour un programme que winget ne connait pas ;
# sauvegarder les fichiers personnels de Windows, les programmes, ni Android.
param(
  [switch]$Verifier,
  [switch]$SansSauvegarde,
  [switch]$SansUbuntu,
  [switch]$SansWinget,
  [switch]$SansWsl,
  [switch]$Forcer,
  [switch]$SansPause,
  [switch]$SansBulle,
  [switch]$Auto,
  [string]$Dossier = '',
  [int]$Garder = 2,
  [string]$Distribution = 'Ubuntu'
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$interactif = [Environment]::UserInteractive -and -not [Console]::IsInputRedirected
$bilan = New-Object System.Collections.Generic.List[string]
$echecs = 0
if ($Auto) { $SansUbuntu = $SansWsl = $SansWinget = $SansPause = $true }

function Titre($t) { Write-Host ""; Write-Host "=== $t" -ForegroundColor Cyan }

# Un message dans la bulle de Constellation (messages_s.py), si elle tourne.
function Dire($titre, $corps) {
  $m = $null
  if (-not [Threading.Mutex]::TryOpenExisting('S.Constellation', [ref]$m)) { return }
  $m.Dispose()
  $place = Join-Path $env:LOCALAPPDATA 'S\constellation\notifications-recues'
  New-Item -ItemType Directory -Force $place | Out-Null
  $json = @{ app = 'Entretien'; id = 0; remplace = 0; titre = $titre; corps = $corps; urgence = 1
             quand = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() } | ConvertTo-Json -Compress
  $nom = '{0}-entretien.json' -f [DateTime]::UtcNow.Ticks
  $provisoire = Join-Path $place "$nom.tmp"
  [IO.File]::WriteAllText($provisoire, $json, (New-Object Text.UTF8Encoding($false)))
  Move-Item $provisoire (Join-Path $place $nom) -Force
}

function En-Go($octets) { '{0:N1} Go' -f ($octets / 1GB) }

# wsl.exe parle en UTF-16 pour ses propres messages (wsl -l...) : on les lit comme tels.
function Wsl-Texte([string[]]$arguments) {
  $avant = [Console]::OutputEncoding
  [Console]::OutputEncoding = [Text.Encoding]::Unicode
  try { return ((& wsl.exe @arguments) -join "`n") } finally { [Console]::OutputEncoding = $avant }
}

# Ce qu'une commande lancee DANS Linux affiche (wsl --exec ...) est de l'UTF-8 ordinaire.
function Linux-Texte([string[]]$arguments) {
  $avant = [Console]::OutputEncoding
  [Console]::OutputEncoding = [Text.Encoding]::UTF8
  try { return ((& wsl.exe @arguments) -join "`n") } finally { [Console]::OutputEncoding = $avant }
}

function Distribution-Presente {
  (Wsl-Texte @('-l', '-q')) -split "`n" | ForEach-Object { $_.Trim([char]0, ' ', "`r") } | Where-Object { $_ -eq $Distribution }
}

function Fenetres-Linux-Ouvertes {
  # Un wsl.exe qui vient de finir (l'apt de cette meme passe) met un instant a disparaitre :
  # on lui laisse 15 s avant de croire qu'une fenetre ou une session Linux est ouverte.
  for ($i = 0; $i -lt 15; $i++) {
    if (-not (Get-Process -Name msrdc, wsl -ErrorAction SilentlyContinue)) { return $false }
    Start-Sleep -Seconds 1
  }
  return $true
}

# LA DESTINATION SE VERIFIE, ELLE NE SE SUPPOSE PAS (regle reprise de s-sauvegarder) : une
# copie sur le disque de Windows ne protege pas d'une panne de ce disque. On prend un disque
# interne, NTFS, qui n'est pas celui de Windows : d'abord celui qui porte deja des
# sauvegardes, sinon le plus vide. Jamais un disque USB : il peut manquer, ou etre a autre chose.
function Numero-Disque($lettre) {
  try { return (Get-Partition -DriveLetter $lettre -ErrorAction Stop).DiskNumber } catch { return $null }
}

function Dossier-Sur-Autre-Disque {
  try {
    $windows = Numero-Disque $env:SystemDrive.Substring(0, 1)
    if ($null -eq $windows) { return $null }
    $choix = foreach ($p in Get-Partition -ErrorAction Stop) {
      if (-not $p.DriveLetter -or $p.DiskNumber -eq $windows) { continue }
      if ((Get-Disk -Number $p.DiskNumber).BusType -notin 'SATA', 'ATA', 'NVMe', 'SAS', 'RAID') { continue }
      $v = Get-Volume -DriveLetter $p.DriveLetter
      if ($v.FileSystem -ne 'NTFS' -or $v.DriveType -ne 'Fixed') { continue }
      $d = "$($p.DriveLetter):\Sauvegardes-S"
      [pscustomobject]@{ Dossier = $d; Deja = (Test-Path $d); Libre = $v.SizeRemaining }
    }
    return ($choix | Sort-Object Deja, Libre -Descending | Select-Object -First 1).Dossier
  }
  catch { return $null }
}

# Hors du profil, un dossier neuf serait lisible par tous les comptes du PC ; or Ubuntu porte
# des cles et des mots de passe. Il n'est donc ouvert qu'a ce compte, au systeme et aux
# administrateurs. Un dossier qui existe deja garde ses droits.
function Preparer-Dossier {
  if (Test-Path $Dossier) { return }
  New-Item -ItemType Directory -Force $Dossier | Out-Null
  $moi = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
  & icacls.exe $Dossier /inheritance:r /grant:r "*${moi}:(OI)(CI)F" '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' /Q | Out-Null
  if ($LASTEXITCODE -ne 0) { Write-Host "Les droits de $Dossier n'ont pas pu etre restreints." -ForegroundColor Yellow }
}

# Lu sans gener Constellation, qui remplace ces fichiers pendant qu'elle tourne.
function Lire-Octets($chemin) {
  $f = [IO.File]::Open($chemin, 'Open', 'Read', 'ReadWrite, Delete')
  try { $m = New-Object IO.MemoryStream; $f.CopyTo($m); return , $m.ToArray() } finally { $f.Dispose() }
}
function Empreinte([byte[]]$octets) {
  $sha = [Security.Cryptography.SHA256]::Create()
  try { return [BitConverter]::ToString($sha.ComputeHash($octets)) } finally { $sha.Dispose() }
}

# Le bureau : tout ce que le dossier d'etat garde, SAUF ce que Constellation refait seule
# (icones, qml, glyphes, inventaire) et ce qui n'a de sens que pour la session en cours :
# remis plus tard, 'quitter' la fermerait, et gelees / barre / bandeaux lui feraient
# reparer un plantage qui n'a pas eu lieu.
$horsBureau = 'icones', 'qml', 'glyphes', 'notifications-recues', 'apps.json', 'gelees.json', 'journal.log',
              'quitter', 'barre_windows_d_origine', 'bandeaux_windows_d_origine.json'

function Fichiers-Du-Bureau {
  $etat = if ($env:S_ETAT) { $env:S_ETAT } else { Join-Path $env:LOCALAPPDATA 'S\constellation' }
  foreach ($source in @{ Nom = 'constellation'; Ou = $etat }, @{ Nom = 'sauvegardes-web'; Ou = (Join-Path $env:LOCALAPPDATA 'S\sauvegardes-web') }) {
    if (-not (Test-Path $source.Ou)) { continue }
    $racine = (Get-Item $source.Ou).FullName
    foreach ($premier in Get-ChildItem $racine -Force) {
      if ($premier.Name -in $horsBureau) { continue }
      foreach ($f in Get-ChildItem $premier.FullName -Recurse -File -Force) {
        if ($f.Extension -eq '.tmp') { continue }
        [pscustomobject]@{ Chemin = $f.FullName; Date = $f.LastWriteTime
                           Nom = $source.Nom + $f.FullName.Substring($racine.Length).Replace('\', '/') }
      }
    }
  }
}

# Ecrit l'archive, puis la ROUVRE et compare chaque fichier : une copie jamais relue ne prouve rien.
function Ecrire-Bureau($fichiers, $cible) {
  Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
  $provisoire = "$cible.partiel"
  Remove-Item $provisoire -Force -ErrorAction SilentlyContinue
  $attendu = @{}
  $zip = [IO.Compression.ZipFile]::Open($provisoire, 'Create')
  try {
    foreach ($f in $fichiers) {
      $octets = Lire-Octets $f.Chemin
      $attendu[$f.Nom] = Empreinte $octets
      $entree = $zip.CreateEntry($f.Nom)
      $entree.LastWriteTime = $f.Date
      $flux = $entree.Open()
      try { $flux.Write($octets, 0, $octets.Length) } finally { $flux.Dispose() }
    }
  }
  finally { $zip.Dispose() }
  $zip = [IO.Compression.ZipFile]::OpenRead($provisoire)
  try {
    if ($zip.Entries.Count -ne $attendu.Count) { throw "l'archive relue a $($zip.Entries.Count) fichiers au lieu de $($attendu.Count)" }
    foreach ($entree in $zip.Entries) {
      $m = New-Object IO.MemoryStream
      $flux = $entree.Open()
      try { $flux.CopyTo($m) } finally { $flux.Dispose() }
      if ((Empreinte $m.ToArray()) -ne $attendu[$entree.FullName]) { throw "relu different : $($entree.FullName)" }
    }
  }
  finally { $zip.Dispose() }
  Move-Item $provisoire $cible -Force
}

# Un tar coupe (disque plein, panne) a l'air normal dans un dossier : on le lit jusqu'au bout.
function Tar-Lisible($chemin) {
  $avant = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'      # sinon une ligne d'avertissement de tar arrete le script
  try {
    $n = 0; $passwd = $false
    & "$env:SystemRoot\System32\tar.exe" -tf $chemin 2>$null | ForEach-Object { $n++; if ($_ -match '^(\./)?etc/passwd$') { $passwd = $true } }
    return ($LASTEXITCODE -eq 0 -and $n -gt 0 -and $passwd)
  }
  finally { $ErrorActionPreference = $avant }
}

# L'age en jours de la derniere copie. Sans copie, ou datee du futur (horloge dereglee) :
# tres vieille, pour qu'une nouvelle soit faite plutot que jamais.
$jamais = 9999
function Age-Derniere($filtre) {
  $f = Get-ChildItem $Dossier -Filter $filtre -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
  if (-not $f) { return $jamais }
  $age = ([DateTime]::Today - $f.LastWriteTime.Date).Days
  if ($age -lt 0) { return $jamais }
  return $age
}

# --------------------------------------------------------------------------- 1
if (-not $SansSauvegarde) {
  if (-not $Dossier) { $Dossier = Dossier-Sur-Autre-Disque }
  if (-not $Dossier) { $Dossier = Join-Path $env:USERPROFILE 'Sauvegardes-S' }
  $Dossier = [IO.Path]::GetFullPath($Dossier)
  $bureauDu = $ubuntuDu = $true
  if ($Auto) {
    $ageUbuntu = Age-Derniere "$Distribution-*.tar"
    $bureauDu = (Age-Derniere 'Bureau-*.zip') -ge 7
    $ubuntuDu = $ageUbuntu -ge 7
    if (-not $bureauDu -and -not $ubuntuDu) { Write-Host 'Les copies ont moins de 7 jours : rien a faire.'; exit 0 }
    # Le journal n'est ecrit que s'il y a a faire : il garde donc la derniere vraie sauvegarde.
    if (-not $Verifier) { try { Start-Transcript (Join-Path $env:LOCALAPPDATA 'S\mises-a-jour\sauvegarde-auto.log') -Force | Out-Null } catch { } }
  }
  Titre '1a. Sauvegarde du bureau de S et des favoris'
  $memeDisque = (Numero-Disque $Dossier.Substring(0, 1)) -eq (Numero-Disque $env:SystemDrive.Substring(0, 1))
  Write-Host "Sauvegardes dans $Dossier"
  if ($memeDisque) {
    Write-Host 'ATTENTION : c est le disque de Windows. Si ce disque tombe en panne, les sauvegardes partent avec.' -ForegroundColor Yellow
  }
  if (-not $bureauDu) { Write-Host 'La derniere copie a moins de 7 jours : rien a faire.' }
  else { try {
    $fichiers = @(Fichiers-Du-Bureau)
    $cible = Join-Path $Dossier ('Bureau-{0}.zip' -f (Get-Date -Format 'yyyy-MM-dd-HHmm'))
    if (-not $fichiers.Count) {
      Write-Host 'Ni bureau de S ni favoris sur ce compte : rien a sauvegarder.'
      $bilan.Add('bureau : rien a sauvegarder')
    }
    elseif ($Verifier) {
      Write-Host "Ecrirait : $cible ($($fichiers.Count) fichiers)"
      $bilan.Add("bureau : pret ($($fichiers.Count) fichiers)")
    }
    else {
      Preparer-Dossier
      try { Ecrire-Bureau $fichiers $cible }
      catch { Remove-Item "$cible.partiel" -Force -ErrorAction SilentlyContinue; throw }
      Write-Host ("Sauvegarde ecrite et relue : {0} ({1} fichiers, {2:N1} Mo)" -f $cible, $fichiers.Count, ((Get-Item $cible).Length / 1MB))
      Get-ChildItem $Dossier -Filter 'Bureau-*.partiel' | Remove-Item -Force
      Get-ChildItem $Dossier -Filter 'Bureau-*.zip' | Sort-Object Name -Descending | Select-Object -Skip 10 |
        ForEach-Object { Write-Host "Ancienne sauvegarde retiree : $($_.Name)"; Remove-Item $_.FullName -Force }
      $bilan.Add("bureau : sauvegarde ($($fichiers.Count) fichiers)$(if ($memeDisque) { ', sur le disque de Windows' })")
    }
  }
  catch {
    Write-Host "Bureau : $($_.Exception.Message)" -ForegroundColor Red
    $bilan.Add('bureau : ECHEC')
    $echecs++
  } }

  Titre "1b. Sauvegarde d'$Distribution"
  $presente = $ubuntuDu -and [bool](Distribution-Presente)
  if (-not $ubuntuDu) { Write-Host 'La derniere copie a moins de 7 jours : rien a faire.' }
  elseif ($Auto -and -not $presente -and $ageUbuntu -eq $jamais) { Write-Host "Pas d'$Distribution sur ce PC : rien a sauvegarder." }
  else { try {
    if (-not $presente) { throw "la distribution $Distribution n'est pas installee" }
    # Le disque virtuel donne la taille ; la place libre doit la depasser avec de la marge.
    $disque = $null
    foreach ($cle in Get-ChildItem 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss' -ErrorAction SilentlyContinue) {
      $p = Get-ItemProperty $cle.PSPath
      if ($p.DistributionName -eq $Distribution -and $p.BasePath) {
        $vhd = Join-Path ($p.BasePath -replace '^\\\\\?\\', '') 'ext4.vhdx'
        if (Test-Path $vhd) { $disque = Get-Item $vhd }
      }
    }
    $taille = if ($disque) { $disque.Length } else { 4GB }
    $lecteur = Get-PSDrive -Name ([IO.Path]::GetFullPath($Dossier).Substring(0, 1))
    $besoin = [long]($taille * 1.2) + 1GB
    Write-Host ("Disque d'{0} : {1} ; place libre sur {2}: {3} ; il en faut au moins {4}." -f $Distribution, (En-Go $taille), $lecteur.Name, (En-Go $lecteur.Free), (En-Go $besoin))
    if ($lecteur.Free -lt $besoin) { throw "pas assez de place dans $Dossier : rien n'est sauvegarde" }

    $cible = Join-Path $Dossier ('{0}-{1}.tar' -f $Distribution, (Get-Date -Format 'yyyy-MM-dd-HHmm'))
    if ($Verifier) {
      Write-Host "Ecrirait : $cible"
      $bilan.Add("ubuntu : sauvegarde prete ($(En-Go $taille) environ)")
    }
    elseif ($Auto -and (Fenetres-Linux-Ouvertes)) {
      # Dit une fois, avec la copie du bureau ; puis silence, sauf si l'attente dure.
      Write-Host 'Linux est ouvert : la sauvegarde le fermerait. Elle attend demain.'
      if ($ageUbuntu -eq $jamais) { $bilan.Add('ubuntu : en attente, Linux est ouvert (aucune copie encore)') }
      elseif ($bilan.Count -or $ageUbuntu -ge 14) { $bilan.Add("ubuntu : en attente, Linux est ouvert (derniere copie : $ageUbuntu jours)") }
    }
    elseif ((Fenetres-Linux-Ouvertes) -and -not $Forcer) {
      Write-Host "Des fenetres ou sessions Linux sont ouvertes : la sauvegarde les fermerait." -ForegroundColor Yellow
      Write-Host "Fermez-les puis relancez, ou ajoutez -Forcer."
      $bilan.Add("ubuntu : sauvegarde SAUTEE (Linux ouvert)")
      $echecs++
    }
    else {
      Write-Host "Ecriture de $cible (quelques minutes)..."
      Preparer-Dossier
      & wsl.exe --terminate $Distribution | Out-Null
      $provisoire = "$cible.partiel"
      $dit = (Wsl-Texte @('--export', $Distribution, $provisoire)).Trim([char]0, ' ', "`r", "`n")
      if ($LASTEXITCODE -ne 0 -or -not (Test-Path $provisoire) -or (Get-Item $provisoire).Length -lt 50MB) {
        Remove-Item $provisoire -Force -ErrorAction SilentlyContinue
        throw "wsl --export a echoue (code $LASTEXITCODE) $dit"
      }
      Write-Host 'Relecture...'
      if (-not (Tar-Lisible $provisoire)) {
        Remove-Item $provisoire -Force -ErrorAction SilentlyContinue
        throw 'la sauvegarde ecrite ne se relit pas en entier : elle est jetee, les anciennes restent'
      }
      Move-Item $provisoire $cible
      Write-Host ("Sauvegarde ecrite et relue : {0}" -f (En-Go (Get-Item $cible).Length))
      # Garder les plus recentes. Un fichier .partiel d'un essai interrompu part avec.
      Get-ChildItem $Dossier -Filter "$Distribution-*.partiel" -ErrorAction SilentlyContinue | Remove-Item -Force
      Get-ChildItem $Dossier -Filter "$Distribution-*.tar" | Sort-Object LastWriteTime -Descending |
        Select-Object -Skip ([Math]::Max(1, $Garder)) | ForEach-Object { Write-Host "Ancienne sauvegarde retiree : $($_.Name)"; Remove-Item $_.FullName -Force }
      $bilan.Add("ubuntu : sauvegarde ($(En-Go (Get-Item $cible).Length))$(if ($memeDisque) { ', sur le disque de Windows' })")
    }
  }
  catch {
    Write-Host "Sauvegarde : $($_.Exception.Message)" -ForegroundColor Red
    $bilan.Add("ubuntu : sauvegarde ECHEC")
    $echecs++
  } }
}

# --------------------------------------------------------------------------- 2
if (-not $SansUbuntu) {
  Titre "2. Mise a jour d'$Distribution"
  try {
    if (-not (Distribution-Presente)) { throw "la distribution $Distribution n'est pas installee" }
    # Tout se passe dans Ubuntu, en root, sans question : DEBIAN_FRONTEND coupe les ecrans
    # de configuration, --force-confold garde les fichiers de reglage de l'utilisateur.
    $apt = 'export DEBIAN_FRONTEND=noninteractive; apt-get update -qq && '
    if ($Verifier) {
      $apt += 'apt-get -s -o Debug::NoLocking=1 upgrade | grep -c "^Inst " || true'
      $n = (Linux-Texte @('-d', $Distribution, '-u', 'root', '--exec', 'sh', '-c', $apt)).Trim()
      Write-Host "Paquets a mettre a jour : $n"
      $bilan.Add("ubuntu : $n a mettre a jour")
    }
    else {
      $apt += 'apt-get -y -o Dpkg::Options::=--force-confold upgrade'
      & wsl.exe -d $Distribution -u root --exec sh -c $apt
      if ($LASTEXITCODE -ne 0) { throw "apt a echoue (code $LASTEXITCODE)" }
      $bilan.Add('ubuntu : a jour')
    }
  }
  catch {
    Write-Host "Ubuntu : $($_.Exception.Message)" -ForegroundColor Red
    $bilan.Add('ubuntu : ECHEC')
    $echecs++
  }
}

# WSL lui-meme (noyau Linux, WSLg) : apres apt, parce que la mise a jour eteint Linux.
# Etape a part : -SansUbuntu ne la saute pas (seul -SansWsl le fait).
if (-not $SansWsl) {
  if ($SansUbuntu) { Titre '2b. Mise a jour de WSL' }
  if ($true) {
    try {
      if ($Verifier) {
        $v = (Wsl-Texte @('--version')) -split "`n" | Select-Object -First 1
        Write-Host "WSL : $($v.Trim([char]0, ' ', "`r")) ; wsl --update serait lance"
        $bilan.Add('wsl : serait mis a jour par wsl --update')
      }
      elseif ((Fenetres-Linux-Ouvertes) -and -not $Forcer) {
        Write-Host 'Des fenetres ou sessions Linux sont ouvertes : WSL n est pas mis a jour (il les fermerait).' -ForegroundColor Yellow
        $bilan.Add('wsl : SAUTE (Linux ouvert)')
      }
      else {
        & wsl.exe --update
        if ($LASTEXITCODE -ne 0) { throw "wsl --update a rendu le code $LASTEXITCODE" }
        $bilan.Add('wsl : a jour')
      }
    }
    catch {
      Write-Host "WSL : $($_.Exception.Message)" -ForegroundColor Red
      $bilan.Add('wsl : ECHEC')
      $echecs++
    }
  }
}

# --------------------------------------------------------------------------- 3
if (-not $SansWinget) {
  Titre '3. Mise a jour des programmes Windows'
  try {
    if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) { throw "winget est introuvable" }
    if ($Verifier) {
      $sortie = (& winget.exe upgrade --accept-source-agreements | Out-String)
      Write-Host $sortie
      # "2 upgrades available." : on en tire le nombre, sinon on renvoie a la liste.
      if ($sortie -match '(\d+)\s+(upgrades?|mises?)\s') { $bilan.Add("windows : $($Matches[1]) a mettre a jour") }
      elseif ($sortie -match 'No installed package found|Aucun') { $bilan.Add('windows : a jour') }
      else { $bilan.Add('windows : liste affichee ci-dessus') }
    }
    else {
      & winget.exe upgrade --all --silent --accept-package-agreements --accept-source-agreements
      # 0 = fait ; -1978335189 (0x8A15002B) = rien a mettre a jour
      if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne -1978335189) { throw "winget a rendu le code $LASTEXITCODE" }
      $bilan.Add('windows : a jour')
    }
  }
  catch {
    Write-Host "Windows : $($_.Exception.Message)" -ForegroundColor Red
    $bilan.Add('windows : ECHEC')
    $echecs++
  }
}

# ------------------------------------------------------------------------ bilan
Titre ($(if ($Verifier) { 'Ce qui serait fait' } else { 'Bilan' }))
$bilan | ForEach-Object { Write-Host "  $_" }
$message = if ($Auto) {
  if ($echecs) { "Sauvegarde de S : $echecs probleme(s)" }
  elseif ($bilan -match ' : sauvegarde \(') { 'Sauvegarde de S faite' }
  elseif ($bilan -match 'en attente') { "Sauvegarde d'$Distribution en attente" }
}
elseif ($echecs) { "Entretien termine, avec $echecs probleme(s)" } else { 'Entretien termine' }
if ($message -and -not $Verifier) {
  Write-Host "Message : $message"
  if (-not $SansBulle) { Dire $message ($bilan -join "`n") }
}
if ($Auto) { try { Stop-Transcript | Out-Null } catch { } }
if ($interactif -and -not $Verifier -and -not $SansPause) { Write-Host ''; [void](Read-Host 'Appuyez sur Entree pour fermer') }
exit $(if ($echecs) { 1 } else { 0 })
