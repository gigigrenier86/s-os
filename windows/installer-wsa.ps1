$ErrorActionPreference = 'Stop'
$log = Join-Path $PSScriptRoot 'wsa.log'
"Debut $(Get-Date)" | Out-File $log -Encoding utf8
function Write-Log($text) { $text | Out-File $log -Append -Encoding utf8; Write-Host $text }
$root = 'C:\WSA\app\WSA_2407.40000.4.0_x64'

try {
  Set-Location $root

  # 1. Mode developpeur (necessaire pour enregistrer le paquet)
  $key = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock'
  if (-not (Test-Path $key)) { New-Item $key -Force | Out-Null }
  Set-ItemProperty $key AllowDevelopmentWithoutDevLicense 1 -Type DWord
  Write-Log 'MODE DEVELOPPEUR active'

  # 2. Fonctions de virtualisation
  $restart = $false
  foreach ($name in 'VirtualMachinePlatform', 'HypervisorPlatform') {
    if ((Get-WindowsOptionalFeature -Online -FeatureName $name).State -ne 'Enabled') {
      $r = Enable-WindowsOptionalFeature -Online -NoRestart -FeatureName $name -WarningAction SilentlyContinue
      if ($r.RestartNeeded) { $restart = $true }
      Write-Log "ACTIVE $name"
    }
  }

  # 3. Ressources de langue (script fourni avec l'archive)
  if (Test-Path '.\MakePri.ps1') {
    $p = Start-Process powershell -PassThru -Wait -NoNewWindow -ArgumentList '-NoProfile -ExecutionPolicy RemoteSigned -File .\MakePri.ps1' -WorkingDirectory $root
    Write-Log "RESSOURCES code $($p.ExitCode)"
  }

  # 4. Dependances puis Android
  [xml]$manifest = Get-Content '.\AppxManifest.xml'
  foreach ($dep in $manifest.Package.Dependencies.PackageDependency) {
    $have = Get-AppxPackage -Name $dep.Name | Where-Object Architecture -eq 'X64' | Sort-Object { [version]$_.Version } | Select-Object -Last 1
    if ($have -and [version]$have.Version -ge [version]$dep.MinVersion) { Write-Log "DEPENDANCE presente $($dep.Name)"; continue }
    Add-AppxPackage -ForceApplicationShutdown -ForceUpdateFromAnyVersion -Path "$root\$($dep.Name)_x64.appx"
    Write-Log "DEPENDANCE installee $($dep.Name)"
  }
  Add-AppxPackage -ForceApplicationShutdown -ForceUpdateFromAnyVersion -Register "$root\AppxManifest.xml"
  Write-Log 'ANDROID installe'
  if ($restart) { Write-Log 'REDEMARRAGE NECESSAIRE' }
  Write-Log 'TERMINE'
}
catch { Write-Log "ECHEC : $($_.Exception.Message) (ligne $($_.InvocationInfo.ScriptLineNumber))" }
