# Install Aurora Builder Silently
# Downloads and installs Aurora Builder MSI unattended
# Run after Chocolatey/tools setup is complete

param(
    [string]$DownloadUrl = "https://aurorabuilder.com/downloads/Aurora%20Setup.zip",
    [string]$InstallDir = "C:\Program Files\Aurora Builder",
    [switch]$SkipDownload
)

$ErrorActionPreference = "Stop"
$ProgressPreference = 'SilentlyContinue'

Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Aurora Builder - Silent Install " -ForegroundColor White
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# 1. Create temp directory
$tempDir = "C:\temp_aurora"
if (-not (Test-Path $tempDir)) {
    New-Item -ItemType Directory -Path $tempDir -Force | Out-Null
}

# 2. Download ZIP (if not skipped)
if (-not $SkipDownload) {
    $zipPath = "$tempDir\AuroraSetup.zip"
    Write-Host "Downloading Aurora Builder..." -ForegroundColor Yellow
    try {
        Invoke-WebRequest -Uri $DownloadUrl -OutFile $zipPath -UseBasicParsing
        Write-Host "Download complete: $zipPath" -ForegroundColor Green
    } catch {
        Write-Error "Download failed: $_"
        exit 1
    }
    
    # 3. Extract ZIP
    Write-Host "Extracting ZIP..." -ForegroundColor Yellow
    try {
        Expand-Archive -Path $zipPath -DestinationPath $tempDir -Force
        Write-Host "Extraction complete" -ForegroundColor Green
    } catch {
        Write-Error "Extraction failed: $_"
        exit 1
    }
}

# 4. Find MSI
$msiPath = Get-ChildItem -Path $tempDir -Filter "*.msi" -Recurse | Select-Object -First 1
if (-not $msiPath) {
    Write-Error "No MSI found in $tempDir"
    exit 1
}
Write-Host "Found MSI: $($msiPath.FullName)" -ForegroundColor Gray

# 5. Silent install with msiexec
Write-Host "Installing Aurora Builder (silent)..." -ForegroundColor Yellow
$logPath = "C:\ux_data\aurora_install.log"
$msiexecArgs = @(
    "/i", "`"$($msiPath.FullName)`"",
    "/quiet",
    "/norestart",
    "/l*v", "`"$logPath`""
)

$process = Start-Process "msiexec.exe" -ArgumentList $msiexecArgs -Wait -PassThru
if ($process.ExitCode -eq 0) {
    Write-Host "Aurora Builder installed successfully!" -ForegroundColor Green
} else {
    Write-Error "Installation failed with exit code: $($process.ExitCode). Check log: $logPath"
    exit 1
}

# 6. Verify installation
$auroraExe = Get-ChildItem -Path "C:\Program Files" -Filter "Aurora*.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
if ($auroraExe) {
    Write-Host "Verified: $($auroraExe.FullName)" -ForegroundColor Green
} else {
    Write-Host "WARNING: Could not find Aurora Builder executable after install" -ForegroundColor Yellow
}

# 7. Cleanup temp files (optional)
Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "Temp files cleaned up" -ForegroundColor Gray

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Aurora Builder setup complete! " -ForegroundColor White
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Log file: $logPath" -ForegroundColor Gray
