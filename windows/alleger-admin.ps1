$log = Join-Path $PSScriptRoot 'alleger.log'
function Write-Log($text) { $text | Out-File $log -Append -Encoding utf8; Write-Host $text }

# WebView2 n'est pas touche. Les profils (favoris, mots de passe) sont conserves.
foreach ($key in 'Microsoft Copilot', 'Microsoft Edge') {
  $entry = Get-ItemProperty "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\$key" -ErrorAction SilentlyContinue
  if (-not $entry) { Write-Log "ABSENT  $key"; continue }
  if ($entry.UninstallString -notmatch '^"([^"]+)"\s+(.*)$') { Write-Log "ECHEC   $key : commande inattendue"; continue }
  $exe = $Matches[1]; $arguments = $Matches[2] + ' --force-uninstall'
  $p = Start-Process $exe -ArgumentList $arguments -Wait -PassThru
  Write-Log "CODE    $key : $($p.ExitCode)"
}
