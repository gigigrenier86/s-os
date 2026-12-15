# La liste des programmes du menu Demarrer (Windows, Linux, Android), en JSON.
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$coquille = New-Object -ComObject WScript.Shell
$raccourcis = @{}
$racines = "$env:ProgramData\Microsoft\Windows\Start Menu\Programs",
           "$env:APPDATA\Microsoft\Windows\Start Menu\Programs"
Get-ChildItem $racines -Recurse -Filter *.lnk -ErrorAction SilentlyContinue | ForEach-Object {
  $r = $coquille.CreateShortcut($_.FullName)
  $raccourcis[$_.BaseName] = @{ cible = $r.TargetPath; args = $r.Arguments
                                icone = $r.IconLocation -replace ',\s*-?\d+$', '' }
}
$liste = Get-StartApps | ForEach-Object {
  $r = $raccourcis[$_.Name]
  [pscustomobject]@{ nom = $_.Name; appid = $_.AppID; cible = $r.cible; args = $r.args; icone = $r.icone }
}
ConvertTo-Json -InputObject @($liste) -Compress
