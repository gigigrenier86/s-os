# Essai reel de s-memoire. ETEINT LINUX ET ANDROID POUR DE VRAI.
#
#   powershell -NoProfile -ExecutionPolicy RemoteSigned -File essai-reel-memoire.ps1 [-Auto]
#
# Deux temps : 1. on repond NON, rien ne doit s'eteindre (code 1) ;
#              2. on repond OUI, tout doit s'eteindre (code 0).
#
# Sans -Auto : quelqu'un repond aux questions. Enregistrer et fermer ses fenetres
#   Linux et Android avant. Sans fenetre ouverte, s-memoire ne demande rien et le
#   premier temps est saute.
# Avec -Auto : le script lit la question et y repond lui-meme. Il refuse de partir si
#   Linux ou Android est allume, et ouvre sa propre session Linux (un simple "sleep") :
#   il n'y a donc rien a perdre.
param([string]$Exe = 'C:\S-outils\rust-target\release\s-memoire.exe', [switch]$Auto)
$ErrorActionPreference = 'Stop'
$script:faux = 0
$OUI = 6
$NON = 7

Add-Type -Namespace S -Name Boite -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode)]
public static extern IntPtr FindWindowExW(IntPtr parent, IntPtr apres, string classe, string titre);
[DllImport("user32.dll")]
public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
[DllImport("user32.dll")]
public static extern IntPtr GetDlgItem(IntPtr h, int id);
[DllImport("user32.dll", CharSet = CharSet.Unicode, EntryPoint = "SendMessageW")]
public static extern IntPtr LireTexte(IntPtr h, uint message, IntPtr taille, System.Text.StringBuilder texte);
[DllImport("user32.dll", EntryPoint = "SendMessageW")]
public static extern IntPtr SendMessageW(IntPtr h, uint message, IntPtr w, IntPtr l);
[DllImport("user32.dll", EntryPoint = "PostMessageW")]
public static extern bool PostMessageW(IntPtr h, uint message, IntPtr w, IntPtr l);
'@

function Get-Noms([string[]]$Noms) {
  @(Get-Process -Name $Noms -ErrorAction SilentlyContinue | ForEach-Object { $_.Name } | Sort-Object -Unique)
}
function Get-Machines { Get-Noms @('vmmemWSL', 'vmmemWSA', 'WsaService') }
function Test-Ouvert {
  $m = @(Get-Machines)
  (($m -contains 'vmmemWSL') -and @(Get-Noms @('msrdc', 'wsl')).Count -gt 0) -or
  ((($m -contains 'vmmemWSA') -or ($m -contains 'WsaService')) -and @(Get-Noms @('WsaClient')).Count -gt 0)
}
function Get-LibreMo { [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024) }
function Show-Constat([string]$Quoi, [bool]$Bon) {
  if ($Bon) { Write-Host "OK    $Quoi" } else { Write-Host "FAUX  $Quoi"; $script:faux++ }
}
function Find-Boite([int]$IdProcessus) {
  # La boite de dialogue (#32770) qui appartient a ce processus, sinon zero.
  $h = [IntPtr]::Zero
  while ($true) {
    $h = [S.Boite]::FindWindowExW([IntPtr]::Zero, $h, '#32770', [NullString]::Value)   # $null deviendrait un titre vide
    if ($h -eq [IntPtr]::Zero) { return $h }
    $de = [uint32]0
    $null = [S.Boite]::GetWindowThreadProcessId($h, [ref]$de)
    if ($de -eq $IdProcessus) { return $h }
  }
}
function Invoke-Memoire([int]$Reponse) {
  $attendue = Test-Ouvert
  $debut = Get-Date
  $p = Start-Process -FilePath $Exe -PassThru
  $null = $p.Handle                       # sans quoi ExitCode reste vide
  # La question, si elle vient : on note qu'elle a ete montree, son texte, et son
  # bouton par defaut.
  $h = [IntPtr]::Zero
  $limite = (Get-Date).AddSeconds(10)
  while ($h -eq [IntPtr]::Zero -and -not $p.HasExited -and (Get-Date) -lt $limite) {
    Start-Sleep -Milliseconds 100
    $h = Find-Boite $p.Id
  }
  if ($attendue) { Show-Constat 'la question est affichee' ($h -ne [IntPtr]::Zero) }
  else { Show-Constat 'rien d''ouvert : aucune question' ($h -eq [IntPtr]::Zero) }
  if ($h -ne [IntPtr]::Zero) {
    $t = New-Object System.Text.StringBuilder 1024
    $null = [S.Boite]::LireTexte([S.Boite]::GetDlgItem($h, 0xFFFF), 0x000D, [IntPtr]1024, $t)   # WM_GETTEXT
    Write-Host ('      "' + (($t.ToString() -split '\s*\n\s*' | Where-Object { $_ }) -join ' / ') + '"')
    $defaut = [S.Boite]::SendMessageW($h, 0x0400, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64() -band 0xFFFF   # DM_GETDEFID
    Show-Constat 'le bouton par defaut est Non' ($defaut -eq $NON)
    if ($Auto) { $null = [S.Boite]::PostMessageW($h, 0x0111, [IntPtr]$Reponse, [IntPtr]::Zero) }           # WM_COMMAND
  }
  if (-not $p.WaitForExit(300000)) { Write-Host 'pas fini apres 5 minutes'; return $null }
  Write-Host ('      code {0} en {1:n0} s' -f $p.ExitCode, ((Get-Date) - $debut).TotalSeconds)
  $p.ExitCode
}

if (-not (Test-Path $Exe)) { throw "introuvable : $Exe" }
if ($Auto) {
  if (@(Get-Machines).Count -gt 0) {
    Write-Host "Refuse : deja allume ($(@(Get-Machines) -join ', ')). -Auto ne part que si Linux et Android sont eteints."
    exit 3
  }
  $session = Start-Process -FilePath "$env:SystemRoot\System32\wsl.exe" -ArgumentList '--exec', 'sleep', '600' -WindowStyle Hidden -PassThru
  $limite = (Get-Date).AddSeconds(30)
  while ((@(Get-Machines) -notcontains 'vmmemWSL') -and (Get-Date) -lt $limite) { Start-Sleep -Milliseconds 500 }
  Start-Sleep -Seconds 3
}

$avant = @(Get-Machines)
Write-Host "Allume : $($avant -join ', ')  |  memoire libre : $(Get-LibreMo) Mo"
if ($avant.Count -eq 0) { Write-Host 'Linux et Android sont eteints : rien a essayer.'; exit 3 }

if (Test-Ouvert) {
  Write-Host ''
  Write-Host '=== 1. Reponse NON'
  $code = Invoke-Memoire $NON
  Show-Constat 'refus : code 1' ($code -eq 1)
  Show-Constat 'refus : rien ne s''est eteint' ((@(Get-Machines) -join ',') -eq ($avant -join ','))
  if ($Auto) { Show-Constat 'refus : la session Linux vit encore' (-not $session.HasExited) }
  if ($code -ne 1) { Write-Host 'ESSAI FINI : arrete apres le premier temps.'; exit 1 }
  Start-Sleep -Seconds 5
} else {
  Write-Host 'Aucune fenetre ouverte : premier temps saute, aucune question ne sera posee.'
}

Write-Host ''
Write-Host '=== 2. Reponse OUI'
$libre = Get-LibreMo
$code = Invoke-Memoire $OUI
$apres = @(Get-Machines)
Show-Constat 'extinction : code 0' ($code -eq 0)
Show-Constat "extinction : plus rien d'allume (reste : $($apres -join ', '))" ($apres.Count -eq 0)
Write-Host "memoire libre : $libre Mo avant, $(Get-LibreMo) Mo apres"
Write-Host "ESSAI FINI : $($script:faux) ecart(s). La bulle de Constellation est a verifier a l'oeil."
exit $script:faux
