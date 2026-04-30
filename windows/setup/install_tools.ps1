# Windows Tool Setup Script
# Run as Administrator after Chocolatey is installed

param(
    [string]$PackagesConfig = "$PSScriptRoot\packages.config",
    [string]$PythonScriptPath = "$PSScriptRoot\..\scripts"
)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Windows UX Collection VM - Tool Setup " -ForegroundColor White
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# 1. Check if Chocolatey is installed
if (-not (Get-Command choco -ErrorAction SilentlyContinue)) {
    Write-Host "Chocolatey not found. Installing..." -ForegroundColor Yellow
    & "$PSScriptRoot\install_chocolatey.ps1"
}

# 2. Install packages from packages.config
if (Test-Path $PackagesConfig) {
    Write-Host "Installing packages from $PackagesConfig..." -ForegroundColor Green
    choco install $PackagesConfig -y --no-progress --allow-downgrade
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Chocolatey install failed with exit code $LASTEXITCODE"
        exit 1
    }
} else {
    Write-Error "packages.config not found at $PackagesConfig"
    exit 1
}

# 3. Install Python packages via pip
Write-Host "Installing Python packages..." -ForegroundColor Green
$pipPackages = @("pywinauto", "psutil", "pillow", "opencv-python", "requests")
foreach ($pkg in $pipPackages) {
    Write-Host "  - $pkg" -ForegroundColor Gray
    pip install $pkg --quiet
}

# 4. Configure environment
Write-Host "Configuring environment..." -ForegroundColor Green

# Add ffmpeg to PATH if not present
$ffmpegPath = "C:\ProgramData\chocolatey\bin"
$currentPath = [Environment]::GetEnvironmentVariable("Path", "Machine")
if ($currentPath -notlike "*$ffmpegPath*") {
    [Environment]::SetEnvironmentVariable("Path", "$currentPath;$ffmpegPath", "Machine")
    $env:Path += ";$ffmpegPath"
}

# Create ux_data directory
$uxData = "C:\ux_data"
if (-not (Test-Path $uxData)) {
    New-Item -ItemType Directory -Path $uxData -Force | Out-Null
    Write-Host "Created $uxData" -ForegroundColor Gray
}

# 5. Verify installations
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Verification " -ForegroundColor White
Write-Host "========================================" -ForegroundColor Cyan

$tools = @(
    @{Name="Chocolatey"; Cmd="choco"; Arg="--version"},
    @{Name="Python"; Cmd="python"; Arg="--version"},
    @{Name="ffmpeg"; Cmd="ffmpeg"; Arg="-version"},
    @{Name="Git"; Cmd="git"; Arg="--version"}
)

foreach ($tool in $tools) {
    try {
        $result = & $tool.Cmd $tool.Arg 2>&1
        Write-Host "  [OK] $($tool.Name): $($result | Select-Object -First 1)" -ForegroundColor Green
    } catch {
        Write-Host "  [FAIL] $($tool.Name) not found" -ForegroundColor Red
    }
}

# Check Python packages
Write-Host ""
Write-Host "Python packages:" -ForegroundColor Gray
pip list | Select-String "pywinauto|psutil|pillow"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Installing Aurora Builder " -ForegroundColor White
Write-Host "========================================" -ForegroundColor Cyan

# 6. Install Aurora Builder (unattended MSI)
$auroraScript = "$PSScriptRoot\install_aurora.ps1"
if (Test-Path $auroraScript) {
    Write-Host "Running Aurora Builder installer..." -ForegroundColor Green
    & $auroraScript
} else {
    Write-Host "Aurora Builder install script not found, skipping." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Setup complete! Please restart PowerShell to refresh environment variables." -ForegroundColor Yellow
Write-Host "Next step: Configure SSH keys for SCP to devbox (see docs/03-windows-setup.md)" -ForegroundColor Cyan
