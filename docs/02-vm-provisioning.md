# 02 - VM Provisioning

## Overview

This document covers provisioning the Tiny11 VM on Proxmox using Ansible.

## VM Specifications

| Parameter | Value |
|-----------|-------|
| Name | windows-ux-collection-vm |
| vCPU | 2 |
| RAM | 4096 MB (4GB) |
| Disk | 32GB virtio-scsi |
| Network | e1000, VLAN-aware, DHCP |
| ISO | Tiny11 25H2 x64 Pro |
| Boot Order | CD-ROM first, then disk |

## Ansible Playbook

The playbook is located at `ansible/playbooks/create_tiny11_vm.yml`.

### Key Features

- Uses `community.proxmox.proxmox_vm` module
- Reads credentials from environment variables (never hardcoded)
- Idempotent: Safe to run multiple times
- Creates VM with proper virtio drivers for optimal performance

### Running the Playbook

```bash
cd /var/home/kevbot/windows-ux-collection-vm
source ~/.config/proxmox/token

ansible-playbook ansible/playbooks/create_tiny11_vm.yml \
  -e "proxmox_host=$PROXMOX_HOST" \
  -e "vm_name=windows-ux-collection-vm"
```

## Unattended Installation

Tiny11 supports unattended installation via `autounattend.xml`. This file is attached to the VM as a virtual floppy drive during first boot.

### What autounattend.xml Does

- Skips Windows OOBE (Out-of-Box Experience)
- Creates user `kevbot` with password `changeme123!`
- Enables RDP (Remote Desktop Protocol)
- Enables OpenSSH Client for remote management
- Sets timezone to UTC
- Configures network to DHCP

### Applying autounattend.xml

After VM creation, attach the answer file:

```bash
source ~/.config/proxmox/token
ssh root@$PROXMOX_HOST "qm set <VMID> --args '-drive file=/path/to/autounattend.xml,format=raw,if=floppy'"
```

The Ansible playbook handles this automatically.

## Post-Provisioning Steps

1. **Start the VM**: `qm start <VMID>` (or via Proxmox GUI)
2. **Wait for install**: Tiny11 install typically takes 5-10 minutes
3. **Get VM IP**: Check Proxmox GUI or DHCP lease table
4. **Test RDP**: `xfreerdp /v:<VM_IP> /u:kevbot /p:changeme123!`
5. **Test SSH**: `ssh kevbot@<VM_IP>`

## Finding the VM IP

### Method 1: Proxmox GUI
Go to VM → Summary → Notes (IP may show here after install)

### Method 2: DHCP Lease Table
Check your router's DHCP leases for hostname `windows-ux-collection-vm`

### Method 3: ARP Scan from Devbox
```bash
sudo dnf install -y arp-scan
sudo arp-scan --localnet | grep -i "PVE"
```

### Method 4: Proxmox Guest Agent
```bash
ssh root@$PROXMOX_HOST "qm agent <VMID> network-get-interfaces"
```

## Troubleshooting

### VM Won't Start
- Check storage pool: `pvesh get /storage`
- Verify ISO exists: `pvesh get /nodes/kevbot-pve/storage/local/iso`

### Unattended Install Fails
- Ensure `autounattend.xml` is properly attached as floppy drive
- Check VM console in Proxmox GUI for error messages
- Try manual install first to verify ISO integrity

### Can't Reach VM
- Verify VM is running: `qm status <VMID>`
- Check firewall: Tiny11 may have Windows Firewall enabled
- Try ping from Proxmox host first: `ping <VM_IP>`

## Next Step

Proceed to [03-windows-setup.md](03-windows-setup.md) to configure Chocolatey and install tools on the running Windows VM.
