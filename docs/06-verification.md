# 06 - Verification

## Overview

This document provides a step-by-step checklist to verify the entire windows-ux-collection-vm setup works end-to-end.

## Pre-Verification Checklist

- [ ] Proxmox API token works (`pvesh get /nodes` via curl)
- [ ] GitHub repo created and cloned
- [ ] Tiny11 ISO uploaded to Proxmox `/var/lib/vz/template/iso/`
- [ ] SSH key for Proxmox exists at `~/.ssh/id_ed25519_proxmox`

## Phase 1: VM Provisioning

```bash
cd ~/windows-ux-collection-vm
source ~/.config/proxmox/token

# Run Ansible playbook
ansible-playbook ansible/playbooks/create_tiny11_vm.yml -e "proxmox_host=$PROXMOX_HOST"
```

**Verify:**
- [ ] VM created in Proxmox GUI (check Datacenter → node → VMs)
- [ ] VM specs correct (2 vCPU, 4GB RAM, 32GB disk)
- [ ] Tiny11 ISO attached
- [ ] `autounattend.xml` attached as floppy drive

## Phase 2: Windows Installation

Start the VM and wait ~10 minutes for unattended install.

```bash
ssh root@$PROXMOX_HOST "qm start <VMID>"
```

**Verify:**
- [ ] VM shows running in Proxmox GUI
- [ ] Can RDP to VM: `xfreerdp /v:<VM_IP> /u:kevbot /p:changeme123!`
- [ ] User `kevbot` exists and can log in
- [ ] Windows activated (Tiny11 may show "Windows 11 Pro" in Settings)

## Phase 3: Chocolatey & Tools + Aurora Builder

Run setup script on Windows VM (via RDP PowerShell as Admin):

```powershell
# Copy files to VM first (via SCP from devbox)
scp -r ~/windows-ux-collection-vm/windows/setup kevbot@<VM_IP>:C:\setup\
```

Then on VM:
```powershell
cd C:\setup
.\install_tools.ps1
```

**Verify:**
- [ ] Chocolatey installed: `choco --version`
- [ ] Python installed: `python --version` (expect 3.12.x)
- [ ] ffmpeg installed: `ffmpeg -version`
- [ ] OBS installed: Check `C:\Program Files\obs-studio\`
- [ ] Git installed: `git --version`
- [ ] pywinauto installed: `pip show pywinauto`
- [ ] **Aurora Builder installed**: Check `C:\Program Files\Aurora Builder\` or `C:\ux_data\aurora_install.log`

## Phase 4: SSH/SCP Setup

**On Windows VM:**
```powershell
ssh-keygen -t ed25519 -f C:\Users\kevbot\.ssh\id_ed25519 -N ""
type C:\Users\kevbot\.ssh\id_ed25519.pub
```

**On Devbox:**
```bash
echo "<paste_public_key>" >> ~/.ssh/authorized_keys
```

**Verify:**
- [ ] Passwordless SSH from Windows to devbox: `ssh kevbot@<DEVBOX_IP> exit`
- [ ] SCP works: `scp C:\test.txt kevbot@<DEVBOX_IP>:/tmp/test.txt`

## Phase 5: Data Collection Test

**On Windows VM:**
```powershell
cd C:\scripts
.\orchestrate.ps1 -TestScript "run_tests.py" -Duration 60 -DevboxIP "<DEVBOX_IP>"
```

**Verify on Devbox:**
- [ ] Telemetry JSON arrives: `ls ~/windows-ux-collection-vm/telemetry/`
- [ ] Recording MP4 arrives: `ls ~/windows-ux-collection-vm/recordings/`
- [ ] JSON is valid: `cat ~/windows-ux-collection-vm/telemetry/telemetry_*.json | jq .`
- [ ] Video plays: `ffplay ~/windows-ux-collection-vm/recordings/recording_*.mp4`

## Phase 6: Credential Safety Audit

**Check the repo before pushing:**

```bash
cd ~/windows-ux-collection-vm
git status
git diff
```

**Verify NO secrets in files:**
- [ ] No Proxmox tokens in any file
- [ ] No SSH private keys committed
- [ ] No passwords in scripts (default password `changeme123!` is acceptable as it's a well-known default)
- [ ] `.gitignore` covers `private/`, `*.iso`, `telemetry/`, `recordings/`

## Phase 7: Push to GitHub

```bash
cd ~/windows-ux-collection-vm
git add .
git commit -m "feat: initial commit with full Tiny11 UX collection VM setup"
git push origin main
```

**Verify:**
- [ ] Repo visible at https://github.com/distantgeek/windows-ux-collection-vm
- [ ] No sensitive files in the repo (check GitHub web interface)
- [ ] Docs render correctly (README, docs/)

## Troubleshooting Common Issues

| Issue | Solution |
|-------|----------|
| VM won't start | Check Proxmox storage: `pvesh get /storage` |
| Can't RDP to VM | Check Windows Firewall, ensure RDP enabled in `autounattend.xml` |
| Chocolatey install fails | Check PowerShell execution policy: `Get-ExecutionPolicy` |
| SCP fails | Verify SSH keys, check Windows OpenSSH service is running |
| ffmpeg recording blank | Try `gdigrab` vs `dshow`, check if RDP session is active |
| pywinauto can't find window | Use `Inspect.exe` (from Windows SDK) to find correct element names |

## Next Step

Proceed to [07-private-addon.md](07-private-addon.md) to see how to add private app-specific configurations.
