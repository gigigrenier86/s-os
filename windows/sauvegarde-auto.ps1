# La sauvegarde de S toute seule, une fois par semaine : pose la tache de Windows qui la lance.
#
#   powershell -NoProfile -ExecutionPolicy RemoteSigned -File sauvegarde-auto.ps1
#
#   -Heure      a quelle heure (12:30)
#   -Retirer    enleve la tache ; les sauvegardes deja faites restent
#
# La tache passe CHAQUE JOUR, mais entretien.ps1 -Auto ne copie que ce dont la derniere copie
# a 7 jours ou plus. Une tache hebdomadaire aurait attendu une semaine entiere des que Linux
# est ouvert, ou le PC eteint, a l'heure dite ; la, la copie se fait le lendemain. Une
# sauvegarde faite a la main compte aussi.
#
# PC eteint a l'heure dite : elle part peu apres le demarrage suivant. Elle tourne sans
# fenetre, sous ce compte, sans droits d'administrateur, et ne reveille pas le PC.
param([string]$Heure = '12:30', [switch]$Retirer)
$ErrorActionPreference = 'Stop'
$nom = 'S sauvegarde automatique'
$script = 'C:\S-outils\constellation\app\entretien.ps1'

if ($Retirer) {
  if (Get-ScheduledTask -TaskName $nom -ErrorAction SilentlyContinue) {
    Unregister-ScheduledTask -TaskName $nom -Confirm:$false
    Write-Host "Tache retiree : $nom. Les sauvegardes deja faites restent."
  }
  else { Write-Host "Aucune tache : $nom." }
  exit 0
}

if (-not (Test-Path $script)) { throw "$script est introuvable : installez d'abord Constellation (constellation\installer.ps1)" }
# Une version d'avant -Auto prendrait l'option pour une erreur : la tache echouerait chaque jour, sans un mot.
if (-not (Get-Command $script).Parameters.ContainsKey('Auto')) { throw "$script est trop ancien : il ne connait pas -Auto. Relancez constellation\installer.ps1" }

# conhost --headless : sans lui, une fenetre noire passerait a l'ecran chaque jour.
$action = New-ScheduledTaskAction -Execute 'conhost.exe' -Argument "--headless powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File `"$script`" -Auto"
$declencheur = New-ScheduledTaskTrigger -Daily -At $Heure
$reglages = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 1)
$compte = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited
Register-ScheduledTask -TaskName $nom -Action $action -Trigger $declencheur -Settings $reglages -Principal $compte -Force `
  -Description "Sauvegarde le bureau de S et Ubuntu une fois par semaine. L'enlever : Unregister-ScheduledTask -TaskName '$nom'" | Out-Null
Write-Host "Tache posee : $nom, chaque jour a $Heure ; une copie par semaine."
