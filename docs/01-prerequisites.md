# 01 - Prerequisites

## Overview

This document covers all prerequisites needed before provisioning the Tiny11 VM.

## Proxmox API Access

### Credential File

Credentials live at `~/.config/proxmox/token` on the operator's machine (where this repo is cloned). This file is sourced into the shell automatically and should never be committed to the repo.

**File format:**
```bash
PROXMOX_HOST=192.168.x.x
PROXMOX_USER=claude@pam
PROXMOX_TOKEN_NAME=claudeToken
PROXMOX_TOKEN_VALUE=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
```

**Shell profile sourcing** (add to `~/.bashrc` or `~/.zshrc` if not already present):
```bash
if [ -f "$HOME/.config/proxmox/token" ]; then
    set -a
    source "$HOME/.config/proxmox/token"
    set +a
fi
```

### Verify Proxmox Connectivity

```bash
source ~/.config/proxmox/token
curl -s -k -H "Authorization: PVEAPIToken=$PROXMOX_USER!$PROXMOX_TOKEN_NAME=$PROXMOX_TOKEN_VALUE" \
  https://$PROXMOX_HOST:8006/api2/json/nodes
```

Expected output: JSON with node information showing `"status":"online"`.

### Proxmox SSH Access (Optional)

For some Windows VM setup tasks, SSH to Proxmox may be needed. Generate a key if not present:

```bash
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_proxmox -N "" -C "kevbot@proxmox"
```

Add the public key to Proxmox via GUI:
1. Go to your node → Click **Shell**
2. Run: `echo "<public_key>" >> /root/.ssh/authorized_keys`

## Tiny11 25H2 ISO

### Download

Download Tiny11 25H2 x64 Pro from the official SourceForge repository:
- **Primary**: https://sourceforge.net/projects/tiny-11-releases/
- **Mirror**: https://archive.org/download/tiny11_25H2

Look for: `tiny11_25H2_x64_Pro.iso` (approximately 3-4GB)

### Verify Checksum

SourceForge provides SHA256 and MD5 checksum files. Verify your download:

```bash
sha256sum tiny11_25H2_x64_Pro.iso
# Compare output with the SHA256 checksum file from SourceForge
```

### Upload to Proxmox

```bash
source ~/.config/proxmox/token
scp tiny11_25H2_x64_Pro.iso root@$PROXMOX_HOST:/var/lib/vz/template/iso/
```

Or via Proxmox GUI: Datacenter → Storage → local → ISO Images → Upload.

## Devbox Tool Requirements

Verify these tools are installed on the devbox (Fedora):

```bash
git --version          # Needed: any recent version
ansible --version      # Needed: 2.9+
python3 --version      # Needed: 3.8+
pip --version          # Needed for ansible-galaxy collections
```

### Install Missing Tools

```bash
sudo dnf install -y ansible python3-pip
pip install --user ansible-core
ansible-galaxy collection install community.proxmox
```

## GitHub Access

For pushing to the remote repo:

```bash
ssh -T git@github.com
# Expected: "Hi distantgeek! You've successfully authenticated..."
```

If not authenticated, ensure your SSH key is added to GitHub at https://github.com/settings/keys.

## Network Requirements

- Proxmox host reachable on port 8006 (HTTPS API) and 22 (SSH)
- Devbox can reach Proxmox on the homelab LAN (192.168.x.x)
- Future Windows VM will get DHCP address on same network

## Next Step

Proceed to [02-vm-provisioning.md](02-vm-provisioning.md) to create the Ansible playbook and provision the VM.
