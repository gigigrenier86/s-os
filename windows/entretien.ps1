# Entretien de S sous Windows : une seule commande pour les trois mondes.
#
#   1. sauvegarde d'Ubuntu (wsl --export) dans %USERPROFILE%\Sauvegardes-S, AVANT
#      tout changement ; les 2 dernieres sont gardees ;
#   2. mise a jour d'Ubuntu (apt update + upgrade, sans rien retirer) ;
#   3. mise a jour des programmes Windows (winget upgrade --all).
#
#   -Verifier       dit ce qui serait fait (place pour la sauvegarde, mises a jour
#                   disponibles) et ne change rien, sauf la LISTE des paquets
#                   d'Ubuntu (apt update), sans danger
#   -SansSauvegarde / -SansUbuntu / -SansWinget   saute une etape
#                   (-SansUbuntu -SansWinget : la sauvegarde seule)
#   -SansWsl        ne met pas a jour WSL lui-meme (noyau Linux, WSLg) apres Ubuntu
#   -SansPause      ne demande pas d'appuyer sur Entree a la fin
#   -SansBulle      ne laisse pas de message dans la bulle de Constellation
#                   (update-pc.ps1 lance ce script par morceaux et parle seul)
#   -Forcer         sauvegarde Ubuntu meme si des fenetres Linux sont ouvertes
#                   (elles se ferment : ce qui n'y est pas enregistre est perdu)
#   -Dossier        ou ranger les sauvegardes
#   -Garder         combien de sauvegardes garder (2)
#
# ANDROID : ni sauvegarde ni mise a jour ici. WSA (2407) ne recoit plus de mises a
# jour de securite (le garder eteint au repos), et ses applications se mettent
# a jour par F-Droid et Aurora.
#
# POURQUOI LA SAUVEGARDE PASSE EN PREMIER : une mise a jour qui tourne mal se
# rattrape avec ce qui existait avant elle (wsl --import Ubuntu <dossier> <tar>).
#
# CE QUE CA NE FAIT PAS : Windows Update (voir update-windows.ps1, lance avec le reste
# par update-pc.ps1) ; mettre a jour un programme que winget ne connait pas ;
# sauvegarder ce qui est hors d'Ubuntu.
param(
  [switch]$Verifier,
  [switch]$SansSauvegarde,
  [switch]$SansUbuntu,
  [switch]$SansWinget,
  [switch]$SansWsl,
  [switch]$Forcer,
  [switch]$SansPause,
  [switch]$SansBulle,
  [string]$Dossier = (Join-Path $env:USERPROFILE 'Sauvegardes-S'),
  [int]$Garder = 2,
  [string]$Distribution = 'Ubuntu'
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$interactif = [Environment]::UserInteractive -and -not [Console]::IsInputRedirected
$bilan = New-Object System.Collections.Generic.List[string]
$echecs = 0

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

# --------------------------------------------------------------------------- 1
if (-not $SansSauvegarde) {
  Titre "1. Sauvegarde d'$Distribution"
  try {
    if (-not (Distribution-Presente)) { throw "la distribution $Distribution n'est pas installee" }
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
      $bilan.Add("sauvegarde : prete ($(En-Go $taille) environ)")
    }
    elseif ((Fenetres-Linux-Ouvertes) -and -not $Forcer) {
      Write-Host "Des fenetres ou sessions Linux sont ouvertes : la sauvegarde les fermerait." -ForegroundColor Yellow
      Write-Host "Fermez-les puis relancez, ou ajoutez -Forcer."
      $bilan.Add("sauvegarde : SAUTEE (Linux ouvert)")
      $echecs++
    }
    else {
      Write-Host "Ecriture de $cible (quelques minutes)..."
      New-Item -ItemType Directory -Force $Dossier | Out-Null
      & wsl.exe --terminate $Distribution | Out-Null
      $provisoire = "$cible.partiel"
      & wsl.exe --export $Distribution $provisoire
      if ($LASTEXITCODE -ne 0 -or -not (Test-Path $provisoire) -or (Get-Item $provisoire).Length -lt 50MB) {
        Remove-Item $provisoire -Force -ErrorAction SilentlyContinue
        throw "wsl --export a echoue (code $LASTEXITCODE)"
      }
      Move-Item $provisoire $cible
      Write-Host ("Sauvegarde ecrite : {0}" -f (En-Go (Get-Item $cible).Length))
      # Garder les plus recentes. Un fichier .partiel d'un essai interrompu part avec.
      Get-ChildItem $Dossier -Filter "$Distribution-*.partiel" -ErrorAction SilentlyContinue | Remove-Item -Force
      Get-ChildItem $Dossier -Filter "$Distribution-*.tar" | Sort-Object LastWriteTime -Descending |
        Select-Object -Skip ([Math]::Max(1, $Garder)) | ForEach-Object { Write-Host "Ancienne sauvegarde retiree : $($_.Name)"; Remove-Item $_.FullName -Force }
      $bilan.Add("sauvegarde : faite ($(En-Go (Get-Item $cible).Length))")
    }
  }
  catch {
    Write-Host "Sauvegarde : $($_.Exception.Message)" -ForegroundColor Red
    $bilan.Add("sauvegarde : ECHEC")
    $echecs++
  }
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
if (-not $Verifier -and -not $SansBulle) {
  Dire ($(if ($echecs) { "Entretien termine, avec $echecs probleme(s)" } else { 'Entretien termine' })) ($bilan -join "`n")
}
if ($interactif -and -not $Verifier -and -not $SansPause) { Write-Host ''; [void](Read-Host 'Appuyez sur Entree pour fermer') }
exit $(if ($echecs) { 1 } else { 0 })
