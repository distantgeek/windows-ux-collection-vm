# 03 - Windows Setup

## Overview

This document covers the post-installation setup of the Tiny11 VM, including Chocolatey package manager and all data collection tools.

## Initial Access

Connect to the VM via RDP or SSH after the unattended install completes:

```bash
# RDP (from Linux devbox)
xfreerdp /v:<VM_IP> /u:kevbot /p:changeme123!

# SSH
ssh kevbot@<VM_IP>
```

**Default credentials**: `kevbot` / `changeme123!`

## Chocolatey Installation

Chocolatey is chosen over winget because Tiny11 often removes the App Installer component. Chocolatey installs via a single PowerShell command and works on all Windows systems with PowerShell.

### Install Chocolatey

Run in PowerShell (as Administrator):

```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
```

Verify:
```powershell
choco --version
```

### Install Packages

The `windows/setup/packages.config` file defines all packages to install. This approach:
- Is version-controlled and reproducible
- Makes rebuilds trivial (just re-run choco)
- Documents exactly what tools are available

Run as Administrator:

```powershell
cd C:\path\to\windows\setup
choco install packages.config -y --no-progress
```

This installs:
- **Python 3.12** - For pywinauto scripts
- **ffmpeg** - For screen recording
- **OBS Studio** - Alternative screen recording with more options
- **Git for Windows** - Version control and SSH
- **VSCode** - Optional IDE for script editing
- **AutoIt** - Alternative automation tool
- **7-Zip** - Archive utility
- **Firefox/Chrome** - Browsers for web-based components
- **Process Explorer/Wireshark** - Debugging tools

### Post-Install Python Packages

After Chocolatey installs Python, add the Python packages for automation:

```powershell
pip install pywinauto psutil pillow opencv-python
```

## Enable OpenSSH Server (if not enabled)

```powershell
# Check if installed
Get-WindowsCapability -Online | Where-Object Name -like 'OpenSSH*'

# Install if needed
Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0

# Start and enable service
Start-Service sshd
Set-Service -Name sshd -StartupType 'Automatic'

# Allow through firewall
New-NetFirewallRule -Name sshd -DisplayName 'OpenSSH Server (sshd)' -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22
```

## Setup Passwordless SCP to Devbox

To automatically send recordings/telemetry to the devbox:

### On Windows VM

```powershell
# Generate SSH key (if not present)
ssh-keygen -t ed25519 -f C:\Users\kevbot\.ssh\id_ed25519 -N ""
```

Copy the public key:
```powershell
type C:\Users\kevbot\.ssh\id_ed25519.pub
```

### On Devbox

```bash
echo "<paste_windows_public_key_here>" >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

### Test SCP

On Windows VM:
```powershell
scp C:\test.txt kevbot@<DEVBOX_IP>:/home/kevbot/windows-ux-collection-vm/telemetry/
```

## Configure Windows Firewall

Allow ffmpeg and Python through firewall if needed:

```powershell
New-NetFirewallRule -DisplayName "ffmpeg" -Direction Inbound -Program "C:\ProgramData\chocolatey\bin\ffmpeg.exe" -Action Allow
New-NetFirewallRule -DisplayName "Python" -Direction Inbound -Program "C:\Python312\python.exe" -Action Allow
```

## Install Chocolatey Packages

Run the setup script:

```powershell
C:\path\to\windows\setup\install_tools.ps1
```

This script:
1. Installs Chocolatey (if not present)
2. Reads `packages.config` and installs all packages
3. Installs Python packages via pip
4. Configures paths and environment variables
5. **Downloads and installs Aurora Builder (unattended MSI)**
6. Verifies all tools are working

### Aurora Builder Silent Install

The `install_tools.ps1` script automatically calls `install_aurora.ps1` which:
- Downloads `Aurora Setup.zip` from `https://aurorabuilder.com/downloads/Aurora%20Setup.zip`
- Extracts the MSI installer
- Runs `msiexec /quiet /norestart` for silent installation
- Logs to `C:\ux_data\aurora_install.log`
- Verifies installation by finding the executable

### Manual Aurora Builder Install (if automatic fails)

```powershell
# Download manually
Invoke-WebRequest -Uri "https://aurorabuilder.com/downloads/Aurora%20Setup.zip" -OutFile "C:\temp\AuroraSetup.zip"

# Extract and install
Expand-Archive -Path "C:\temp\AuroraSetup.zip" -DestinationPath "C:\temp\aurora"
msiexec.exe /i "C:\temp\aurora\Aurora Setup.msi" /quiet /norestart /l*v "C:\ux_data\aurora_install.log"
```

## Verification

After setup, verify all tools are installed:

```powershell
# Check Chocolatey packages
choco list --local-only

# Check Python packages
pip list | Select-String "pywinauto|psutil"

# Check ffmpeg
ffmpeg -version

# Check OBS
& "C:\Program Files\obs-studio\bin\64bit\obs64.exe" --version
```

## Next Step

Proceed to [04-data-collection.md](04-data-collection.md) to set up the data collection scripts.
