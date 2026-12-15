# L'image de l'ecran de verrouillage et de connexion, pour le compte courant.
# Sans droits d'administrateur.
#   -Image <chemin>   la poser (l'ancienne est gardee a cote)
#   -Retirer          remettre l'ancienne
param([string]$Image, [switch]$Retirer)
$ErrorActionPreference = 'Stop'
$etat = Join-Path $env:LOCALAPPDATA 'S\constellation'
$memoire = Join-Path $etat 'ecran_d_origine.json'
$cdm = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'

Add-Type -AssemblyName System.Runtime.WindowsRuntime
[void][Windows.System.UserProfile.LockScreen, Windows.System.UserProfile, ContentType = WindowsRuntime]
[void][Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$methodes = [System.WindowsRuntimeSystemExtensions].GetMethods() |
  Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 }
$operation = $methodes | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } |
  Select-Object -First 1
$action = $methodes | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncAction' -and -not $_.IsGenericMethod } |
  Select-Object -First 1

function Set-ImageVerrou([string]$chemin) {
  $lecture = [Windows.Storage.StorageFile]::GetFileFromPathAsync($chemin)
  $fichier = $operation.MakeGenericMethod([Windows.Storage.StorageFile]).Invoke($null, @($lecture)).Result
  $pose = [Windows.System.UserProfile.LockScreen]::SetImageFileAsync($fichier)
  [void]$action.Invoke($null, @($pose)).Wait(15000)
}

if ($Retirer) {
  if (-not (Test-Path $memoire)) { return }
  $o = Get-Content $memoire -Raw | ConvertFrom-Json
  if ($o.copie -and (Test-Path $o.copie)) { Set-ImageVerrou $o.copie }
  # « Windows a la une » changeait l'image tout seul : on le remet.
  if ($o.alaune -eq 1) { Set-ItemProperty $cdm RotatingLockScreenEnabled 1 }
  Remove-Item $memoire
  Write-Host 'ecran de connexion : comme avant'
  return
}

New-Item -ItemType Directory -Force $etat | Out-Null
if (-not (Test-Path $memoire)) {
  $copie = $null
  $uri = [Windows.System.UserProfile.LockScreen]::OriginalImageFile
  if ($uri -and $uri.IsFile -and (Test-Path $uri.LocalPath)) {
    $copie = Join-Path $etat ('ecran_d_origine' + [IO.Path]::GetExtension($uri.LocalPath))
    # Apres un retrait, l'image en place est deja cette copie.
    if ($uri.LocalPath -ne $copie) { Copy-Item -LiteralPath $uri.LocalPath $copie -Force }
  }
  $alaune = (Get-ItemProperty $cdm -ErrorAction SilentlyContinue).RotatingLockScreenEnabled
  @{ copie = $copie; alaune = $alaune; source = "$uri" } | ConvertTo-Json |
    Set-Content $memoire -Encoding utf8
}
Set-ImageVerrou $Image
$flux = [Windows.System.UserProfile.LockScreen]::GetImageStream()
Write-Host "ecran de connexion : $($flux.Size) octets en place (image posee : $((Get-Item $Image).Length))"
