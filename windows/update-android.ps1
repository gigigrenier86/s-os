# Android (le couloir Android de update-pc.ps1).
#
# CE QUI SE FAIT SEUL : rien. Android (WSA 2407, WSABuilds) ne recoit plus de mises a jour
# de securite de Microsoft, et ses applications se mettent a jour par leurs boutiques,
# F-Droid et Aurora Store, qui demandent un geste dans l'application. Il n'y a pas de
# commande pour le faire de l'exterieur sans le mode developpeur (laisse eteint, a dessein).
#
# CE QUE FAIT CE SCRIPT : il demarre Android et ouvre F-Droid, et Aurora Store s'il y a
# d'autres applications Android que les deux boutiques (Aurora ne met a jour que les
# applications venues de Google Play ; seul, il n'a rien a faire). Elles rafraichissent
# leur liste a l'ouverture ; il reste a toucher "Mises a jour" puis "Tout mettre a jour"
# dans chacune. Android reste ouvert apres ("Liberer la memoire" l'eteint).
#
# BUG CONNU D'AURORA 4.8.4 (vu le 2026-12-15 sur ce PC, logcat d'Android) : "Check for
# updates" ferme Aurora, IllegalArgumentException : Key "<paquet>" was already used. Google
# renvoie deux fois le meme paquet et la liste (Jetpack Compose) exige des cles uniques.
# Correctif propose en amont (merge request !604 de AuroraOSS/AuroraStore) ; sa presence
# dans une version publiee n'est pas confirmee. NE PAS passer a la 4.8.5 (F-Droid, "beta") :
# essayee le 2026-12-15, elle ne plante pas mais n'ouvre aucune fiche ("No app details for
# package"), meme en compte anonyme ; la 4.8.4 ouvre les fiches. Garder la 4.8.4.
#
#   -Verifier   dit ce qu'il ouvrirait, n'ouvre rien
param([switch]$Verifier)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

function Titre($t) { Write-Host ""; Write-Host "=== $t" -ForegroundColor Cyan }
$bilan = New-Object System.Collections.Generic.List[string]
$echec = $false

try {
  Titre 'Android'
  $wsa = Get-AppxPackage -Name 'MicrosoftCorporationII.WindowsSubsystemForAndroid' -ErrorAction SilentlyContinue
  if (-not $wsa) {
    Write-Host 'Android (WSA) n est pas installe.'
    $bilan.Add('android : non installe, rien a faire')
  }
  else {
    Write-Host ("Android (WSA {0}) : sans mises a jour de securite, ses applications se mettent a jour par leurs boutiques." -f $wsa.Version)
    $boutiques = @()
    foreach ($b in @(@('F-Droid', 'org.fdroid.fdroid'), @('Aurora Store', 'com.aurora.store'))) {
      $app = Get-StartApps | Where-Object { $_.AppID -eq $b[1] } | Select-Object -First 1
      if ($app) { $boutiques += [pscustomobject]@{ Nom = $b[0]; Id = $app.AppID } }
      else { Write-Host ("{0} : non installee." -f $b[0]) -ForegroundColor Yellow }
    }
    # Les applications Android du menu Demarrer ont pour identifiant leur nom de paquet
    # (minuscules et points) ; ceux de Windows ont des majuscules.
    $autres = @(Get-StartApps | Where-Object { $_.AppID -cmatch '^[a-z][a-z0-9_]*(\.[a-z0-9_]+)+$' -and $_.AppID -notin @('org.fdroid.fdroid', 'com.aurora.store') })
    $auroraSaute = $false
    if ($autres.Count -eq 0 -and ($boutiques | Where-Object { $_.Id -eq 'com.aurora.store' })) {
      $boutiques = @($boutiques | Where-Object { $_.Id -ne 'com.aurora.store' })
      $auroraSaute = $true
      Write-Host 'Aurora Store : non ouvert, aucune application Google Play n est installee (rien a mettre a jour).'
    }
    if (-not $boutiques) {
      $bilan.Add('android : aucune boutique a ouvrir (F-Droid, Aurora Store)')
    }
    elseif ($Verifier) {
      Write-Host ("Ouvrirait : " + (($boutiques | ForEach-Object { $_.Nom }) -join ', '))
      $bilan.Add(("android : ouvrirait {0}" -f (($boutiques | ForEach-Object { $_.Nom }) -join ' et ')))
      if ($auroraSaute) { $bilan.Add('android : Aurora Store saute (aucune application Google Play installee)') }
    }
    else {
      foreach ($b in $boutiques) {
        Write-Host ("Ouverture de {0} (le premier demarrage d Android prend une a deux minutes)..." -f $b.Nom)
        Start-Process explorer.exe ('shell:AppsFolder\' + $b.Id)
        Start-Sleep -Seconds 3
      }
      # Android est-il debout ? Son processus de machine virtuelle le dit.
      $debout = $false
      for ($i = 0; $i -lt 60 -and -not $debout; $i++) {
        $debout = [bool](Get-Process -Name vmmemWSA -ErrorAction SilentlyContinue)
        if (-not $debout) { Start-Sleep -Seconds 2 }
      }
      if ($debout) {
        Write-Host 'Android est demarre.'
        $bilan.Add(("android : {0} ouvert(es) : a vous de toucher Mises a jour puis Tout mettre a jour" -f (($boutiques | ForEach-Object { $_.Nom }) -join ' et ')))
        if ($auroraSaute) { $bilan.Add('android : Aurora Store non ouvert (aucune application Google Play installee)') }
        elseif ($boutiques | Where-Object { $_.Id -eq 'com.aurora.store' }) { $bilan.Add('android : si Aurora se ferme sur Mises a jour : bug connu de la 4.8.4, passez par F-Droid') }
      }
      else {
        $echec = $true
        $bilan.Add('android : ECHEC (Android n a pas demarre en deux minutes)')
      }
    }
  }
}
catch {
  Write-Host "Android : $($_.Exception.Message)" -ForegroundColor Red
  $bilan.Add('android : ECHEC (' + $_.Exception.Message + ')')
  $echec = $true
}

Titre ($(if ($Verifier) { 'Ce qui serait fait' } else { 'Bilan' }))
$bilan | ForEach-Object { Write-Host "  $_" }
exit $(if ($echec) { 1 } else { 0 })
