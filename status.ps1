param(
  [string]$CvatDir = ""
)

$ErrorActionPreference = "Stop"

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
    return $Provided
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
  return ""
}

$CvatDir = Find-CvatDir $CvatDir
if ([string]::IsNullOrWhiteSpace($CvatDir)) {
  Write-Host "===== CVAT ZH PLUGIN STATUS =====" -ForegroundColor Cyan
  Write-Host "CVAT dir: not detected" -ForegroundColor Yellow
  Write-Host "Please pass -CvatDir, for example: -CvatDir '\\wsl.localhost\Ubuntu\home\YOUR_USER\cvat'" -ForegroundColor Yellow
  exit 1
}
$OverridePath = Join-Path $CvatDir "docker-compose.override.zh-plugin.yml"

Write-Host "===== CVAT ZH PLUGIN STATUS =====" -ForegroundColor Cyan
Write-Host "CVAT dir: $CvatDir"
Write-Host "Override: $OverridePath"
if (Test-Path -LiteralPath $OverridePath) { Write-Host "Override file: exists" -ForegroundColor Green } else { Write-Host "Override file: missing" -ForegroundColor Yellow }
Write-Host ""

docker ps --filter name=cvat_ui --format "table {{.Names}}\t{{.Image}}\t{{.Status}}"
Write-Host ""

try {
  $mountsJson = docker inspect cvat_ui --format '{{json .Mounts}}' 2>$null
  if ($LASTEXITCODE -eq 0 -and $mountsJson) {
    $mounts = $mountsJson | ConvertFrom-Json
    $pluginMounts = @($mounts | Where-Object { $_.Destination -match 'cvat-zh-plugin|/etc/nginx/conf.d/default.conf' })
    if ($pluginMounts.Count -ge 3 -and @($pluginMounts | Where-Object { $_.RW -eq $false }).Count -eq $pluginMounts.Count) {
      Write-Host "Read-only mounts: OK" -ForegroundColor Green
    } elseif ($pluginMounts.Count -gt 0) {
      Write-Host "Read-only mounts: check needed" -ForegroundColor Yellow
      $pluginMounts | Format-Table Source,Destination,RW -AutoSize
    } else {
      Write-Host "Read-only mounts: not detected" -ForegroundColor Yellow
    }
  }
} catch {
  Write-Host "Mount check failed: $($_.Exception.Message)" -ForegroundColor Yellow
}

try {
  $html = curl.exe --noproxy '*' -sS -m 10 http://localhost:8080/
  if ($html -match "cvat-zh-plugin\.js" -and $html -match "cvat-zh-plugin\.css") { Write-Host "Page injection: detected" -ForegroundColor Green } else { Write-Host "Page injection: not detected" -ForegroundColor Yellow }

  if ($html -match "useI18n") { Write-Host "Legacy useI18n reference: FOUND - old source-level build/cache may still be active" -ForegroundColor Red } else { Write-Host "Legacy useI18n reference: not found" -ForegroundColor Green }
  if ($html -match "2f860") { Write-Host "Old broken UI asset 2f860: FOUND - browser/server may still use an old custom build" -ForegroundColor Red } else { Write-Host "Old broken UI asset 2f860: not found" -ForegroundColor Green }

  $mainAsset = [regex]::Match($html, 'assets/(cvat-ui\.[^"''<> ]+\.min\.js)')
  if ($mainAsset.Success) {
    Write-Host "Main UI asset: $($mainAsset.Groups[1].Value)"
    if ($mainAsset.Groups[1].Value -match '2f860') {
      Write-Host "Main UI asset looks like old broken custom build. Press Ctrl+F5, or run install.ps1 again." -ForegroundColor Red
    }
  }

  if ($html -match "cvat-zh-plugin\.js\?v=([0-9A-Za-z_.-]+)") {
    Write-Host "Injected plugin version query: $($Matches[1])"
  }
} catch {
  Write-Host "Page access failed: $($_.Exception.Message)" -ForegroundColor Red
}

$legacyItems = @(
  (Join-Path $CvatDir "docker-compose.override.i18n.yml"),
  (Join-Path $CvatDir "docker-compose.chinese-helper.yml"),
  (Join-Path $CvatDir "cvat-ui\plugins\chinese-helper"),
  (Join-Path $CvatDir "scripts\install-chinese-helper-plugin.sh"),
  (Join-Path $CvatDir "scripts\uninstall-chinese-helper-plugin.sh")
)
$foundLegacy = $false
foreach ($legacy in $legacyItems) {
  if (Test-Path -LiteralPath $legacy) {
    $foundLegacy = $true
    Write-Host "Legacy source-level helper still present: $legacy" -ForegroundColor Yellow
  }
}
if (-not $foundLegacy) {
  Write-Host "Legacy source-level helper files: not found" -ForegroundColor Green
}
