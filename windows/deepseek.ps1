# Deuxieme avis DeepSeek.
#   .\deepseek.ps1 -Question "..." [-Joindre fichier1, fichier2] [-Modele nom] [-Modeles]
# La cle est lue dans la variable DEEPSEEK_API_KEY ; elle n'est jamais affichee.
# Seuls la question et les fichiers passes a -Joindre sont envoyes.
param(
  [string]$Question,
  [string[]]$Joindre = @(),
  [string]$Modele,
  [switch]$Modeles
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
[Console]::OutputEncoding = [Text.Encoding]::UTF8

$key = $env:DEEPSEEK_API_KEY
if (-not $key) { $key = [Environment]::GetEnvironmentVariable('DEEPSEEK_API_KEY', 'User') }
if (-not $key) { Write-Output 'Cle absente : definissez la variable DEEPSEEK_API_KEY.'; exit 1 }
$headers = @{ Authorization = "Bearer $($key.Trim())" }

function Invoke-DeepSeek($Path, $Body) {
  $args_ = @{ Uri = "https://api.deepseek.com/$Path"; Headers = $headers; UseBasicParsing = $true; TimeoutSec = 600 }
  if ($Body) {
    $args_.Method = 'Post'
    $args_.ContentType = 'application/json; charset=utf-8'
    $args_.Body = [Text.Encoding]::UTF8.GetBytes(($Body | ConvertTo-Json -Depth 6))
  }
  $r = Invoke-WebRequest @args_
  [Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray()) | ConvertFrom-Json
}

# Les noms de modeles changent : la liste vient du service.
$available = @((Invoke-DeepSeek 'models').data | ForEach-Object { $_.id })
if ($Modeles) { $available; exit 0 }
if (-not $Question) { Write-Output 'Indiquez -Question.'; exit 1 }
if (-not $Modele) {
  $Modele = $available | Where-Object { $_ -match 'pro|reason' } | Select-Object -First 1
  if (-not $Modele) { $Modele = $available[0] }
}

$text = $Question
foreach ($file in $Joindre) {
  $full = (Resolve-Path -LiteralPath $file).Path
  if ((Split-Path $full -Leaf) -match '^\.env|\.(pem|key|pfx|kdbx)$') { throw "Fichier refuse (secrets possibles) : $file" }
  $content = [IO.File]::ReadAllText($full, [Text.Encoding]::UTF8)
  $text += "`n`n--- $(Split-Path $full -Leaf) ---`n$content"
}

$answer = Invoke-DeepSeek 'chat/completions' @{ model = $Modele; messages = @(@{ role = 'user'; content = $text }); stream = $false }
"[modele : $Modele | jetons : $($answer.usage.total_tokens)]"
$answer.choices[0].message.content
