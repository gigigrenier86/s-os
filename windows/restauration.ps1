param([string]$Nom = 'S - apres installation Android')
$ErrorActionPreference = 'Stop'
$log = Join-Path $PSScriptRoot 'restauration.log'
"Debut $(Get-Date)" | Out-File $log -Encoding utf8
function Write-Log($text) { $text | Out-File $log -Append -Encoding utf8; Write-Host $text }
try {
  Enable-ComputerRestore -Drive 'C:\'
  Write-Log 'PROTECTION du systeme activee sur C:'
  $name = $Nom
  # Limite de 24 h levee le temps de la creation, puis remise comme avant
  $key = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
  $value = 'SystemRestorePointCreationFrequency'
  $before = (Get-ItemProperty $key -Name $value -ErrorAction SilentlyContinue).$value
  try {
    Set-ItemProperty $key $value 0 -Type DWord
    Checkpoint-Computer -Description $name -RestorePointType MODIFY_SETTINGS -WarningVariable warn -WarningAction SilentlyContinue
    if ($warn) { Write-Log "AVIS $warn" }
  }
  finally {
    if ($null -eq $before) { Remove-ItemProperty $key -Name $value -ErrorAction SilentlyContinue }
    else { Set-ItemProperty $key $value $before -Type DWord }
    Write-Log 'LIMITE de 24 h retablie'
  }
  Get-ComputerRestorePoint | ForEach-Object { Write-Log "POINT $($_.SequenceNumber) | $($_.Description) | $($_.ConvertToDateTime($_.CreationTime))" }
  Write-Log 'TERMINE'
}
catch { Write-Log "ECHEC : $($_.Exception.Message)" }
