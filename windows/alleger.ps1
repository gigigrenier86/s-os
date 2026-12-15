$log = Join-Path $PSScriptRoot 'alleger.log'
"Debut $(Get-Date)" | Out-File $log -Encoding utf8

function Write-Log($text) { $text | Out-File $log -Append -Encoding utf8; Write-Host $text }

$apps = @(
  'Microsoft.BingNews', 'Microsoft.BingWeather', 'Microsoft.BingSearch',
  'MicrosoftWindows.Client.WebExperience', 'Microsoft.WidgetsPlatformRuntime', 'Microsoft.StartExperiencesApp',
  'Microsoft.OutlookForWindows', 'Microsoft.MicrosoftOfficeHub', 'Microsoft.Todos', 'MSTeams',
  'Clipchamp.Clipchamp', 'Microsoft.MicrosoftSolitaireCollection', 'Microsoft.PowerAutomateDesktop', 'Microsoft.Windows.DevHome',
  'Microsoft.GetHelp', 'Microsoft.WindowsFeedbackHub', 'MicrosoftCorporationII.QuickAssist', 'MicrosoftCorporationII.MicrosoftFamily',
  'Microsoft.YourPhone', 'MicrosoftWindows.CrossDevice',
  'Microsoft.GamingApp', 'Microsoft.Xbox.TCUI', 'Microsoft.XboxGamingOverlay', 'Microsoft.XboxIdentityProvider', 'Microsoft.XboxSpeechToTextOverlay'
)

foreach ($name in $apps) {
  $pkg = Get-AppxPackage -Name $name
  if (-not $pkg) { Write-Log "ABSENT  $name"; continue }
  try { $pkg | Remove-AppxPackage -ErrorAction Stop; Write-Log "RETIRE  $name" }
  catch { Write-Log "ECHEC   $name : $($_.Exception.Message)" }
}

# Evite la fenetre "ms-gamingoverlay" au lancement des jeux sans la barre Xbox
New-Item 'HKCU:\System\GameConfigStore' -ErrorAction SilentlyContinue | Out-Null
Set-ItemProperty 'HKCU:\System\GameConfigStore' -Name GameDVR_Enabled -Value 0 -Type DWord
New-Item 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' -ErrorAction SilentlyContinue | Out-Null
Set-ItemProperty 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' -Name AppCaptureEnabled -Value 0 -Type DWord

# Copilot et Edge : droits administrateur requis
$admin = Join-Path $PSScriptRoot 'alleger-admin.ps1'
try { Start-Process powershell -Verb RunAs -Wait -ErrorAction Stop -ArgumentList "-NoProfile -ExecutionPolicy RemoteSigned -File `"$admin`"" }
catch { Write-Log "ECHEC   invite administrateur refusee : $($_.Exception.Message)" }

if (-not (Test-Path 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe')) {
  $run = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'
  (Get-Item $run).Property | Where-Object { $_ -like 'MicrosoftEdgeAutoLaunch*' } | ForEach-Object { Remove-ItemProperty $run -Name $_; Write-Log "RETIRE  demarrage $_" }
}
Write-Log "TERMINE"
