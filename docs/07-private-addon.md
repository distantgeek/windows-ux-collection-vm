# 07 - Private Addon

## Overview

This document explains the private addon pattern for adding app-specific configurations (like Aurora Builder) without exposing them in the public repo.

## Why Private Addon?

The public `distantgeek/windows-ux-collection-vm` repo is:
- Generic and reusable by anyone
- Safe (no secrets, no app-specific details)
- Focused on the Tiny11 + data collection toolchain

The private addon (in `private/` directory, gitignored) is for:
- Your specific app (Aurora Builder)
- Custom test sequences
- Installer paths/license keys
- Sensitive configuration

## Directory Structure

```
private/                     # Gitignored - never pushed to public repo
├── README.md                # Documents your private setup
├── packages.config.addon    # Additional Chocolatey packages for your app
├── aurora_tests.py          # Custom pywinauto tests for Aurora Builder
├── aurora_installer.exe     # App installer (gitignored by *.exe rule)
└── screenshots/             # Custom reference screenshots
```

## Setting Up Private Addon

### 1. Create private directory (already gitignored)

```bash
cd ~/windows-ux-collection-vm
mkdir -p private/screenshots
```

### 2. Create private README

```bash
cat > private/README.md << 'EOF'
# Private Addon: Aurora Builder

This directory contains Aurora Builder-specific configurations for the windows-ux-collection-vm.

## Setup

1. Place `aurora_installer.exe` in this directory
2. Copy `windows/scripts/run_tests.py` to `private/aurora_tests.py`
3. Customize `aurora_tests.py` with Aurora Builder-specific UI automation
4. Update `packages.config.addon` with any additional Chocolatey packages

## Running Aurora Builder Tests

```powershell
cd C:\private
python aurora_tests.py
```

## Additional Chocolatey Packages

Edit `packages.config.addon` and run:
```powershell
choco install packages.config.addon -y
```
EOF
```

### 3. Create Aurora Builder test template

Copy the generic `run_tests.py` and customize:

```bash
cp windows/scripts/run_tests.py private/aurora_tests.py
```

Then edit `private/aurora_tests.py` to set:
```python
APP_PATH = r"C:\Program Files\Aurora Builder\AuroraBuilder.exe"
APP_NAME = "Aurora Builder"

def aurora_test_sequence(app):
    """Custom test sequence for Aurora Builder"""
    main = app.window(title_re=".*Aurora Builder.*")
    # Example: Click "New Project" button
    # main.child_window(title="New Project", control_type="Button").click()
    # Add your click paths, input sequences here
    # ... etc
```

### 4. Aurora Builder Installer (Already in `private/`)

The MSI installer is downloaded to `private/` during setup:
```bash
ls private/
# Output: AuroraBuilder.msi  (extracted from Aurora Setup.zip)
```

The `install_aurora.ps1` script handles unattended installation automatically.
```

## Using Private Addon with Orchestration

Update `orchestrate.ps1` to look for private scripts:

```powershell
# In orchestrate.ps1, change:
$TestScript = "C:\private\aurora_tests.py"  # Instead of default run_tests.py
```

Or pass as parameter:
```powershell
.\orchestrate.ps1 -TestScript "C:\private\aurora_tests.py" -Duration 600
```

## Chocolatey Addon Packages

If Aurora Builder needs additional tools:

Create `private/packages.config.addon`:
```xml
<?xml version="1.0" encoding="utf-8"?>
<packages>
  <package id="aurora-builder" version="1.0.0" />  <!-- If available on Chocolatey -->
  <package id="some-dependency" />
</packages>
```

Install:
```powershell
choco install C:\private\packages.config.addon -y
```

## Security Notes

- `private/` is in `.gitignore` - never committed to public repo
- If you need to version-control private configs, create a separate private repo
- Never copy private addon files to `windows/scripts/` (they'll be committed)
- Aurora Builder installer may contain license keys - keep in `private/`

## Example: Full Private Setup

```bash
# On devbox
cd ~/windows-ux-collection-vm/private

# Add Aurora Builder installer (external source)
scp user@host:aurora_installer.exe .

# Customize tests
vim aurora_tests.py

# Push to VM
scp -r private/ kevbot@<VM_IP>:C:\private\
```

Then on VM:
```powershell
cd C:\private
python aurora_tests.py
```

## Next Steps

The public repo is complete. Your private addon lives in `private/` and is your responsibility to maintain separately from the public project.
