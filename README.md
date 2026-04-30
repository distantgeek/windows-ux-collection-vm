# Windows UX Collection VM

Tiny11 Windows VM with automated data collection tools for UX testing. Provisions via Proxmox, collects screen recordings and telemetry via pywinauto/ffmpeg.

## Quick Start

1. **Prerequisites**: Proxmox host with API token, Tiny11 25H2 ISO
2. **Provision VM**: `make provision-vm PROXMOX_HOST=<ip>`
3. **Setup Windows**: Run `windows/setup/install_chocolatey.ps1` then `install_tools.ps1`
4. **Collect Data**: `make run-tests VM_HOST=<vm_ip>` or schedule via Windows Task Scheduler

## Documentation

Detailed step-by-step guides in [`docs/`](docs/):

| Document | Description |
|----------|-------------|
| [01-prerequisites.md](docs/01-prerequisites.md) | Proxmox API, Tiny11 ISO, devbox tools |
| [02-vm-provisioning.md](docs/02-vm-provisioning.md) | Ansible playbook, autounattend.xml |
| [03-windows-setup.md](docs/03-windows-setup.md) | Chocolatey, Python, ffmpeg, OBS setup |
| [04-data-collection.md](docs/04-data-collection.md) | pywinauto tests, screen recording, telemetry |
| [05-orchestration.md](docs/05-orchestration.md) | Workflow automation, SCP to devbox |
| [06-verification.md](docs/06-verification.md) | End-to-end testing checklist |
| [07-private-addon.md](docs/07-private-addon.md) | Private split for app-specific configs |

## VM Specs

- **OS**: Tiny11 25H2 x64 Pro (stripped Windows 11)
- **Resources**: 2 vCPU, 4GB RAM, 32GB virtio-scsi disk
- **Network**: e1000 NIC, DHCP
- **Tools**: Chocolatey, Python 3.12, ffmpeg, OBS Studio, Git, pywinauto

## Security

- Proxmox credentials via environment variables only (see `docs/01-prerequisites.md`)
- SSH keys for passwordless auth between VM and devbox
- No secrets committed to repo (see `.gitignore`)
- Private addons in `private/` (gitignored)

## License

Apache 2.0
