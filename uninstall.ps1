param(
  [string]$CvatDir = "",
  [string]$CvatVersion = "v2.44.3",
  [string]$ProjectName = "cvat"
)

$ErrorActionPreference = "Stop"

function Fail($Message) {
  Write-Host "[CVAT-ZH-PLUGIN] ERROR: $Message" -ForegroundColor Red
  exit 1
}

function Test-CvatDir([string]$Dir) {
  if ([string]::IsNullOrWhiteSpace($Dir)) { return $false }
  $compose = Join-Path $Dir "docker-compose.yml"
  if (!(Test-Path -LiteralPath $compose)) { return $false }
  try {
    $content = Get-Content -Raw -LiteralPath $compose
    return ($content -match "cvat_ui" -and $content -match "cvat_server")
  } catch { return $false }
}

function Find-CvatDir([string]$Provided) {
  if (![string]::IsNullOrWhiteSpace($Provided)) {
    if (Test-CvatDir $Provided) { return (Resolve-Path -LiteralPath $Provided).ProviderPath }
    Fail "CVAT dir is not valid or docker-compose.yml is missing: $Provided"
  }

  $candidates = New-Object System.Collections.Generic.List[string]
  try {
    $dir = Get-Item -LiteralPath (Get-Location).Path
    for ($i = 0; $i -lt 8 -and $null -ne $dir; $i++) {
      $candidates.Add($dir.FullName)
      $dir = $dir.Parent
    }
  } catch {}
  $wslHome = "\\wsl.localhost\Ubuntu\home"
  if (Test-Path -LiteralPath $wslHome) {
    try { Get-ChildItem -LiteralPath $wslHome -Directory -ErrorAction SilentlyContinue | ForEach-Object { $candidates.Add((Join-Path $_.FullName "cvat")) } } catch {}
  }
  foreach ($candidate in ($candidates | Select-Object -Unique)) {
    if (Test-CvatDir $candidate) { return (Resolve-Path -LiteralPath $candidate).ProviderPath }
  }
  Fail "Cannot auto-detect CVAT directory. Please pass -CvatDir."
}

function Invoke-Checked([scriptblock]$Command, [string]$Label) {
  & $Command
  if ($LASTEXITCODE -ne 0) { Fail "$Label failed, exit code: $LASTEXITCODE" }
}

$CvatDir = Find-CvatDir $CvatDir
$OverridePath = Join-Path $CvatDir "docker-compose.override.zh-plugin.yml"
$ComposeFile = Join-Path $CvatDir "docker-compose.yml"

if (Test-Path -LiteralPath $OverridePath) {
  Write-Host "[CVAT-ZH-PLUGIN] Remove override: $OverridePath" -ForegroundColor Cyan
  Remove-Item -LiteralPath $OverridePath -Force
} else {
  Write-Host "[CVAT-ZH-PLUGIN] Override not found, skip: $OverridePath" -ForegroundColor Yellow
}

Write-Host "[CVAT-ZH-PLUGIN] Recreate official cvat_ui only; keep backend/db/data unchanged." -ForegroundColor Cyan
$env:CVAT_VERSION = $CvatVersion
try {
  Invoke-Checked { docker compose -f $ComposeFile -p $ProjectName up -d --force-recreate --no-deps cvat_ui } "docker compose up cvat_ui"
} finally {
  Remove-Item Env:\CVAT_VERSION -ErrorAction SilentlyContinue
}

Write-Host "[CVAT-ZH-PLUGIN] Container status:" -ForegroundColor Cyan
Invoke-Checked { docker ps --filter name=cvat_ui --format "table {{.Names}}\t{{.Image}}\t{{.Status}}" } "docker ps"

Write-Host ""
Write-Host "[CVAT-ZH-PLUGIN] Uninstall OK. Refresh browser, or press Ctrl+F5 if cache remains." -ForegroundColor Green
