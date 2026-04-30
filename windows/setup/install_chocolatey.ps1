# Install Chocolatey Package Manager
# Run as Administrator

Write-Host "Installing Chocolatey..." -ForegroundColor Cyan

# Check if already installed
if (Get-Command choco -ErrorAction SilentlyContinue) {
    Write-Host "Chocolatey is already installed. Version: $(choco --version)" -ForegroundColor Green
    exit 0
}

# Set execution policy for this process
Set-ExecutionPolicy Bypass -Scope Process -Force

# Enable TLS 1.2/1.3
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072

# Install Chocolatey
try {
    iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
    Write-Host "Chocolatey installed successfully!" -ForegroundColor Green
} catch {
    Write-Error "Failed to install Chocolatey: $_"
    exit 1
}

# Refresh environment variables
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")

# Verify
if (Get-Command choco -ErrorAction SilentlyContinue) {
    Write-Host "Chocolatey version: $(choco --version)" -ForegroundColor Green
} else {
    Write-Error "Chocolatey installation may have failed - choco command not found"
    exit 1
}
