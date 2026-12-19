# entretien.ps1 -Auto, essaye dans un dossier a part.
#
#   powershell -NoProfile -ExecutionPolicy RemoteSigned -File essai-sauvegarde-auto.ps1
#
# Le vrai script dans un faux decor (commun-entretien.ps1). On joue les jours : des copies
# jeunes ou vieilles, Linux ouvert ou non. La tache de Windows n'est pas touchee.
# Sortie 0 si tout est bon.
. (Join-Path $PSScriptRoot 'commun-entretien.ps1')
$journal = "$t\local\S\mises-a-jour\sauvegarde-auto.log"

# Un dossier ou la derniere copie du bureau a $bureau jours, et celle d'Ubuntu $ubuntu ($null : aucune).
function New-Copies($bureau, $ubuntu) {
  $d = "$t\" + [guid]::NewGuid().ToString('N')
  New-Item -ItemType Directory $d | Out-Null
  foreach ($c in @{ N = 'Bureau-2020-01-01-0000.zip'; A = $bureau }, @{ N = 'Ubuntu-2020-01-01-0000.tar'; A = $ubuntu }) {
    if ($null -eq $c.A) { continue }
    [IO.File]::WriteAllText("$d\$($c.N)", 'ancienne')
    (Get-Item "$d\$($c.N)").LastWriteTime = [DateTime]::Today.AddDays(-$c.A).AddHours(13)
  }
  return $d
}
function Test-Jour($quoi, $d, $reglages, $code, $bureaux, $ubuntus, $message) {
  $r = Invoke-Entretien "-Auto -Dossier '$d'" $reglages ''
  $dit = if ($r.Texte -match 'Message : (.+?)\r') { $Matches[1] } else { '' }
  $b = (Get-Noms $d 'Bureau-*.zip').Count; $u = (Get-Noms $d 'Ubuntu-*.tar').Count
  $bon = $r.Code -eq $code -and $b -eq $bureaux -and $u -eq $ubuntus -and $dit -eq $message -and $r.Texte -notmatch 'Mise a jour|WINGET' -and (Get-Noms $d '*.partiel').Count -eq 0
  Write-Constat $(if ($bon) { $quoi } else { "$quoi : code $($r.Code), $b bureau(x), $u Ubuntu, message '$dit'" }) $bon
}

try {
  $faite = 'Sauvegarde de S faite'
  $premier = New-Copies $null $null
  Test-Jour 'premier jour : tout est copie, et il le dit' $premier @{} 0 1 1 $faite
  Write-Constat 'le journal garde cette sauvegarde' ((Test-Path $journal) -and [IO.File]::ReadAllText($journal) -match 'ecrite et relue')
  $avant = (Get-Item $journal).LastWriteTimeUtc
  Test-Jour 'le lendemain : rien, sans un mot' $premier @{} 0 1 1 ''
  Write-Constat 'et le journal garde la derniere vraie sauvegarde' ((Get-Item $journal).LastWriteTimeUtc -eq $avant)
  Test-Jour '6 jours : rien' (New-Copies 6 6) @{} 0 1 1 ''
  Test-Jour '7 jours : tout est refait' (New-Copies 7 7) @{} 0 2 2 $faite
  Test-Jour 'bureau recent, Ubuntu vieux : Ubuntu seul' (New-Copies 3 8) @{} 0 1 2 $faite
  Test-Jour 'bureau vieux, Ubuntu recent : le bureau seul' (New-Copies 8 3) @{} 0 2 1 $faite
  Test-Jour 'copies datees du futur : refaites plutot que jamais' (New-Copies -400 -400) @{} 0 2 2 $faite
  $ouvert = @{ ESSAI_OUVERT = '1' }
  Test-Jour 'Linux ouvert : le bureau est copie, Ubuntu attend, sans echec' (New-Copies 7 7) $ouvert 0 2 1 $faite
  Test-Jour 'Linux encore ouvert le lendemain : silence' (New-Copies 1 8) $ouvert 0 1 1 ''
  Test-Jour 'Linux ouvert depuis deux semaines : il le dit' (New-Copies 1 14) $ouvert 0 1 1 "Sauvegarde d'Ubuntu en attente"
  Test-Jour "l'export echoue : il le dit, l'ancienne reste" (New-Copies 1 8) @{ ESSAI_EXPORT = 'echec' } 1 1 1 'Sauvegarde de S : 1 probleme(s)'
  Test-Jour "un PC sans Ubuntu : le bureau seul, sans echec" (New-Copies 7 $null) @{ ESSAI_SANS_UBUNTU = '1' } 0 2 0 $faite
  Test-Jour "Ubuntu a disparu alors qu'il etait copie : il le dit" (New-Copies 1 8) @{ ESSAI_SANS_UBUNTU = '1' } 1 1 1 'Sauvegarde de S : 1 probleme(s)'
}
finally { if (Test-Path $t) { Remove-Item -LiteralPath $t -Recurse -Force } }
Write-Host "$script:faux ecart(s)"
exit $script:faux
