# Windows Update en ligne de commande (le couloir Windows de update-pc.ps1).
#
#   sans option   cherche les mises a jour de Windows (sans droits particuliers) ; s'il y
#                 en a, demande UNE autorisation (fenetre UAC) et les installe
#   -Verifier     cherche et liste, n'installe rien, ne demande rien
#
# Ce que ca prend : les mises a jour "logiciel" (qualite, securite, .NET, Defender...).
# Ce que ca ne prend pas :
#   - les pilotes (ils se mettent a jour par le fabricant ou dans Parametres) ;
#   - une mise a jour qui demande d'accepter un contrat (EULA) ou qui peut poser une
#     question : le script n'accepte rien a votre place, il la signale pour que vous
#     la fassiez dans Parametres > Windows Update.
# Jamais de redemarrage automatique : si Windows en veut un, le bilan le dit.
#
# L'installation se fait dans un second processus (-Installer), lance en administrateur ;
# il ecrit ce qu'il fait dans le fichier -Resultat, que ce script relit et montre.
param(
  [switch]$Verifier,
  [switch]$Installer,
  [string]$Resultat
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

function Titre($t) { Write-Host ""; Write-Host "=== $t" -ForegroundColor Cyan }
function En-Mo($octets) { '{0:N0} Mo' -f ([double]$octets / 1MB) }

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

# Ce qui est a installer et ce qui est a laisser (avec la raison), parmi ce que Windows propose.
function Chercher {
  $session = New-Object -ComObject Microsoft.Update.Session
  $trouve = $session.CreateUpdateSearcher().Search("IsInstalled=0 and IsHidden=0 and Type='Software'")
  $oui = @(); $non = @()
  foreach ($u in $trouve.Updates) {
    if (-not $u.EulaAccepted) { $non += [pscustomobject]@{ Mise = $u; Raison = 'demande d accepter un contrat' } }
    elseif ($u.InstallationBehavior.CanRequestUserInput) { $non += [pscustomobject]@{ Mise = $u; Raison = 'peut poser une question' } }
    else { $oui += $u }
  }
  [pscustomobject]@{ Session = $session; Oui = $oui; Non = $non }
}

# --------------------------------------------------------- le second processus (admin)
if ($Installer) {
  function Noter($texte) { Add-Content -Path $Resultat -Value $texte -Encoding UTF8 }
  Set-Content -Path $Resultat -Value 'DEBUT' -Encoding UTF8
  try {
    $c = Chercher
    if ($c.Oui.Count -eq 0) { Noter 'RIEN'; Noter 'CODE:0'; exit 0 }
    $liste = New-Object -ComObject Microsoft.Update.UpdateColl
    foreach ($u in $c.Oui) { [void]$liste.Add($u) }
    Noter ("Telechargement de {0} mise(s) a jour..." -f $liste.Count)
    $dl = $c.Session.CreateUpdateDownloader()
    $dl.Updates = $liste
    [void]$dl.Download()
    $prets = New-Object -ComObject Microsoft.Update.UpdateColl
    foreach ($u in $c.Oui) { if ($u.IsDownloaded) { [void]$prets.Add($u) } }
    if ($prets.Count -eq 0) { throw 'aucun telechargement n a abouti' }
    Noter ("Installation de {0} mise(s) a jour (cela peut durer plusieurs minutes)..." -f $prets.Count)
    $inst = $c.Session.CreateUpdateInstaller()
    $inst.Updates = $prets
    $inst.AllowSourcePrompts = $false
    $res = $inst.Install()
    $bien = 0; $mal = 0
    for ($i = 0; $i -lt $prets.Count; $i++) {
      $code = $res.GetUpdateResult($i).ResultCode          # 2 = installee, 3 = avec erreurs
      if ($code -eq 2 -or $code -eq 3) { $bien++; Noter ("installee : " + $prets.Item($i).Title) }
      else { $mal++; Noter ("ECHEC (code $code) : " + $prets.Item($i).Title) }
    }
    if ($res.RebootRequired) { Noter 'REDEMARRAGE' }
    Noter ("BILAN:{0}:{1}" -f $bien, $mal)
    Noter ('CODE:' + $(if ($mal) { 1 } else { 0 }))
    exit $(if ($mal) { 1 } else { 0 })
  }
  catch {
    Noter ("ERREUR : " + $_.Exception.Message)
    Noter 'CODE:1'
    exit 1
  }
}

# --------------------------------------------------------- le couloir
$bilan = New-Object System.Collections.Generic.List[string]
$echec = $false
$redemarrage = $false
try {
  Titre 'Windows Update : recherche'
  Write-Host 'Recherche aupres de Microsoft (une a deux minutes)...'
  $c = Chercher
  foreach ($u in $c.Oui) { Write-Host ("  a installer : {0} ({1})" -f $u.Title, (En-Mo $u.MaxDownloadSize)) }
  foreach ($n in $c.Non) { Write-Host ("  laissee ({0}) : {1}" -f $n.Raison, $n.Mise.Title) -ForegroundColor Yellow }

  if ($Verifier) {
    $bilan.Add(("windows update : {0} a installer" -f $c.Oui.Count))
  }
  elseif ($c.Oui.Count -eq 0) {
    Write-Host 'Rien a installer.'
    $bilan.Add('windows update : a jour')
  }
  else {
    $dossier = Join-Path $env:LOCALAPPDATA 'S\mises-a-jour'
    New-Item -ItemType Directory -Force $dossier | Out-Null
    $fichier = Join-Path $dossier 'windows-update-installation.txt'
    Remove-Item $fichier -Force -ErrorAction SilentlyContinue
    if ($admin) {
      $p = Start-Process powershell -PassThru -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy RemoteSigned -File `"$PSCommandPath`" -Installer -Resultat `"$fichier`""
    }
    else {
      Write-Host 'AUTORISATION A DONNER : une fenetre Windows (UAC) demande de continuer, il faut accepter.' -ForegroundColor Yellow
      try {
        $p = Start-Process powershell -Verb RunAs -PassThru -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy RemoteSigned -File `"$PSCommandPath`" -Installer -Resultat `"$fichier`""
      }
      catch { throw 'l autorisation (UAC) n a pas ete donnee : rien n est installe' }
    }
    # On relit ce que le processus ecrit, jusqu'a sa ligne CODE:.
    $deja = 0; $code = $null; $apres = 0
    $limite = (Get-Date).AddMinutes(120)
    while ($null -eq $code) {
      Start-Sleep -Seconds 2
      if ((Get-Date) -gt $limite) { $code = 1; Write-Host 'Plus de deux heures : j arrete d attendre (l installation continue peut-etre).' -ForegroundColor Red; break }
      $lignes = @()
      if (Test-Path $fichier) { try { $lignes = @(Get-Content $fichier -Encoding UTF8 -ErrorAction Stop) } catch {} }
      for ($i = $deja; $i -lt $lignes.Count; $i++) {
        $l = $lignes[$i]
        if ($l -match '^CODE:(\d+)') { $code = [int]$Matches[1] }
        elseif ($l -eq 'REDEMARRAGE') { $redemarrage = $true }
        elseif ($l -match '^BILAN:(\d+):(\d+)') { $bilan.Add(("windows update : {0} installee(s), {1} en echec" -f $Matches[1], $Matches[2])) }
        elseif ($l -ne 'DEBUT' -and $l -ne 'RIEN') { Write-Host $l }
      }
      $deja = $lignes.Count
      # Le processus lance en administrateur peut refuser qu'on l'interroge : alors on se fie a sa ligne CODE:.
      $sorti = $false
      try { $sorti = $p.HasExited } catch {}
      # Fini sans ligne CODE: apres deux relectures de plus : il s'est arrete sans rendre compte.
      if ($sorti) { $apres++ }
      if ($null -eq $code -and $apres -ge 3) { $code = 1; Write-Host 'Le processus d installation s est arrete sans rendre compte.' -ForegroundColor Red }
    }
    if ($code -ne 0) { $echec = $true; if (-not ($bilan -match 'windows update')) { $bilan.Add('windows update : ECHEC') } }
    elseif (-not ($bilan -match 'windows update')) { $bilan.Add('windows update : a jour') }
  }
  if ($c.Non.Count) { $bilan.Add(("windows update : {0} laissee(s), a faire dans Parametres" -f $c.Non.Count)) }
}
catch {
  Write-Host "Windows Update : $($_.Exception.Message)" -ForegroundColor Red
  $bilan.Add('windows update : ECHEC (' + $_.Exception.Message + ')')
  $echec = $true
}

Titre ($(if ($Verifier) { 'Ce qui serait fait' } else { 'Bilan' }))
$bilan | ForEach-Object { Write-Host "  $_" }
if ($redemarrage) { Write-Host '  Redemarrage de Windows necessaire' -ForegroundColor Yellow }
exit $(if ($echec) { 1 } else { 0 })
