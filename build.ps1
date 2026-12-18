<#
.SYNOPSIS
    Build radio_browser.exe with Nuitka.

.DESCRIPTION
    Nuitka translates Python to C and compiles it to a native executable.

    Default: --onefile, a single self-contained .exe (what releases and the updater use).
    -Standalone: a build\app.dist\ folder instead (faster to start, easier to inspect).

    Uses Python 3.13 through the "py" launcher when it is installed, because
    Nuitka's support for 3.14 is still experimental. Needs a C compiler:
    Visual Studio with "Desktop development with C++" (MSVC).
    On first run Nuitka downloads Dependency Walker into its cache.

.EXAMPLE
    .\build.ps1              # single exe (default)
    .\build.ps1 -Standalone  # folder build
    .\build.ps1 -Debug       # keep a console window to see errors

.REQUIREMENTS
    py -3.13 -m pip install -r requirements.txt nuitka zstandard
#>

param(
    [switch]$Standalone,
    [switch]$Debug
)

$ErrorActionPreference = "Stop"
$root = $PSScriptRoot

Write-Host "=== Radio Browser - Nuitka build ===" -ForegroundColor Cyan

$ErrorActionPreference = "Continue"  # native stderr below must not abort the script
$pyExe = "python"
$pyArgs = @()
if (Get-Command py -ErrorAction SilentlyContinue) {
    py -3.13 -c "import sys" 2>$null
    if ($LASTEXITCODE -eq 0) { $pyExe = "py"; $pyArgs = @("-3.13") }
}
Write-Host "Python: $pyExe $pyArgs" -ForegroundColor Gray

& $pyExe @pyArgs -c "import nuitka, zstandard" 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Installing Nuitka and zstandard..." -ForegroundColor Yellow
    & $pyExe @pyArgs -m pip install nuitka zstandard
}
$ErrorActionPreference = "Stop"

$outDir = Join-Path $root "build"
if (Test-Path $outDir) { Remove-Item $outDir -Recurse -Force }
New-Item -ItemType Directory -Path $outDir | Out-Null

$nuitkaArgs = @(
    "-m", "nuitka",
    "--assume-yes-for-downloads",
    "--include-package=accessible_output2",
    "--include-package=sound_lib",
    "--include-package=libloader",
    "--include-package=platform_utils",
    "--include-package=platformdirs",
    "--include-package-data=accessible_output2",
    "--output-dir=$outDir",
    "--output-filename=radio_browser.exe"
)

if ($Debug) {
    $nuitkaArgs += "--windows-console-mode=force"
} else {
    $nuitkaArgs += "--windows-console-mode=disable"
}

if ($Standalone) {
    $nuitkaArgs += "--standalone"
    Write-Host "Mode: standalone (folder)" -ForegroundColor Yellow
} else {
    $nuitkaArgs += "--onefile"
    $nuitkaArgs += "--remove-output"
    Write-Host "Mode: onefile (single exe)" -ForegroundColor Yellow
}

$nuitkaArgs += (Join-Path $root "src\app.py")

& $pyExe @pyArgs @nuitkaArgs

if ($LASTEXITCODE -ne 0) {
    Write-Host "Build FAILED." -ForegroundColor Red
    exit $LASTEXITCODE
}

$exePath = if ($Standalone) { Join-Path $outDir "app.dist\radio_browser.exe" } else { Join-Path $outDir "radio_browser.exe" }
if (Test-Path $exePath) {
    $sizeMB = [math]::Round((Get-Item $exePath).Length / 1MB, 2)
    $hash = (Get-FileHash $exePath -Algorithm SHA256).Hash.ToLower()
    Write-Host ""
    Write-Host "Build successful!" -ForegroundColor Green
    Write-Host "  Output : $exePath"
    Write-Host "  Size   : $sizeMB MB"
    Write-Host "  SHA256 : $hash"
} else {
    Write-Host "Build output not found at expected path." -ForegroundColor Red
    exit 1
}
