$ErrorActionPreference = 'Stop'
$log = Join-Path $PSScriptRoot 's-web.log'
"Debut $(Get-Date)" | Out-File $log -Encoding utf8
function Write-Log($text) { $text | Out-File $log -Append -Encoding utf8; Write-Host $text }

try {
  $vivaldi = Join-Path $env:LOCALAPPDATA 'Vivaldi\Application\vivaldi.exe'
  if (-not (Test-Path $vivaldi)) { throw "Vivaldi introuvable : $vivaldi" }

  $dir = 'C:\ProgramData\S\web'
  New-Item $dir -ItemType Directory -Force | Out-Null

  # 1. Icone et page de demarrage depuis le depot
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  $ProgressPreference = 'SilentlyContinue'
  $base = 'https://raw.githubusercontent.com/gigigrenier86/s-os/main/files/usr/share'
  $png = Join-Path $dir 's-web.png'
  $page = Join-Path $dir 'demarrage.html'
  Invoke-WebRequest -UseBasicParsing -UserAgent 'generic-client' "$base/icons/hicolor/256x256/apps/s-web.png" -OutFile $png
  Invoke-WebRequest -UseBasicParsing -UserAgent 'generic-client' "$base/s/web/demarrage.html" -OutFile $page
  Write-Log "TELECHARGE s-web.png $((Get-Item $png).Length) octets, demarrage.html $((Get-Item $page).Length) octets"

  $utf8 = New-Object Text.UTF8Encoding $false
  $html = [IO.File]::ReadAllText($page, $utf8)
  $html = $html.Replace('file:///usr/share/icons/hicolor/256x256/apps/s-web.png', 's-web.png')
  $html = [regex]::Replace($html, '(?s)\s*<div class="signet">.*?</div>', '')
  $html = [regex]::Replace($html, '<div class="sous-titre">[^<]*</div>', '<div class="sous-titre">le navigateur de S</div>')
  [IO.File]::WriteAllText($page, $html, $utf8)

  # 2. Icone Windows (.ico contenant le PNG)
  $bytes = [IO.File]::ReadAllBytes($png)
  $ico = Join-Path $dir 's-web.ico'
  $stream = [IO.File]::Create($ico)
  $w = New-Object IO.BinaryWriter $stream
  $w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]1)
  $w.Write([byte]0); $w.Write([byte]0); $w.Write([byte]0); $w.Write([byte]0)
  $w.Write([uint16]1); $w.Write([uint16]32); $w.Write([uint32]$bytes.Length); $w.Write([uint32]22)
  $w.Write($bytes); $w.Close()

  # 3. Regles (equivalent de s-web.json)
  $pol = 'HKLM:\SOFTWARE\Policies\Vivaldi'
  $id = 'ddkjiahejlhfcafbddmgiahcphecmpfh'
  $ubol = "$pol\3rdparty\extensions\$id\policy"
  foreach ($k in $pol, "$pol\ExtensionInstallForcelist", "$ubol\rulesets") { if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null } }
  Set-ItemProperty $pol RestoreOnStartup 1 -Type DWord
  Set-ItemProperty $pol HomepageLocation 'file:///C:/ProgramData/S/web/demarrage.html' -Type String
  Set-ItemProperty $pol HomepageIsNewTabPage 0 -Type DWord
  Set-ItemProperty $pol DefaultPopupsSetting 2 -Type DWord
  Set-ItemProperty "$pol\ExtensionInstallForcelist" '1' "$id;https://clients2.google.com/service/update2/crx" -Type String
  $rules = '+default', '+annoyances-cookies', '+annoyances-overlays', '+annoyances-social', '+annoyances-widgets', '+annoyances-others', '+annoyances-notifications', '+annoyances-ai'
  for ($i = 0; $i -lt $rules.Count; $i++) { Set-ItemProperty "$ubol\rulesets" "$($i + 1)" $rules[$i] -Type String }
  Set-ItemProperty $ubol defaultFiltering 3 -Type DWord
  foreach ($n in 'popupBlockMode', 'strictBlockMode', 'showBlockedCount') { Set-ItemProperty $ubol $n 1 -Type DWord }
  Write-Log 'REGLES posees'

  # 4. Raccourcis
  $shell = New-Object -ComObject WScript.Shell
  foreach ($lnk in "$env:PUBLIC\Desktop\S-Web.lnk", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\S-Web.lnk") {
    $s = $shell.CreateShortcut($lnk)
    $s.TargetPath = $vivaldi
    $s.Arguments = '--no-first-run'
    $s.IconLocation = "$ico,0"
    $s.Description = 'Navigateur de S'
    $s.Save()
  }
  # Les raccourcis de Vivaldi portent aussi le S. Sa mise a jour peut les
  # refaire : relancer ce script les remet.
  foreach ($lnk in "$([Environment]::GetFolderPath('Desktop'))\Vivaldi.lnk", "$([Environment]::GetFolderPath('Programs'))\Vivaldi.lnk") {
    if (Test-Path $lnk) { $s = $shell.CreateShortcut($lnk); $s.IconLocation = "$ico,0"; $s.Save() }
  }
  Write-Log 'RACCOURCIS crees'

  # 5. Sauvegarde horaire des favoris, seulement s'ils ont change
  $backup = Join-Path $dir 'sauvegarder.ps1'
  @'
$source = Join-Path $env:LOCALAPPDATA 'Vivaldi\User Data\Default\Bookmarks'
$dest = Join-Path $env:LOCALAPPDATA 'S\sauvegardes-web'
if (-not (Test-Path $source) -or (Get-Item $source).Length -eq 0) { exit 0 }
New-Item $dest -ItemType Directory -Force | Out-Null
$last = Get-ChildItem $dest -Filter 'Bookmarks-*.json' | Sort-Object Name -Descending | Select-Object -First 1
if ($last -and (Get-FileHash $last.FullName).Hash -eq (Get-FileHash $source).Hash) { exit 0 }
Copy-Item $source (Join-Path $dest "Bookmarks-$(Get-Date -Format yyyyMMdd-HHmmss).json")
Get-ChildItem $dest -Filter 'Bookmarks-*.json' | Sort-Object Name -Descending | Select-Object -Skip 100 | Remove-Item
'@ | Set-Content $backup -Encoding utf8
  $action = New-ScheduledTaskAction -Execute 'conhost.exe' -Argument "--headless powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File $backup"
  $trigger = New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Hours 1)
  $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
  $principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited
  Register-ScheduledTask -TaskName 'S-Web sauvegarde des favoris' -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Force | Out-Null
  Write-Log 'SAUVEGARDE planifiee'
  Write-Log 'TERMINE'
}
catch { Write-Log "ECHEC : $($_.Exception.Message) (ligne $($_.InvocationInfo.ScriptLineNumber))" }
