# Makefile for windows-ux-collection-vm
# Requires: Proxmox API token in ~/.config/proxmox/token

.PHONY: help create-repo provision-vm run-tests push pull clean verify-connections

# Variables
VM_NAME = windows-ux-collection-vm
PROXMOX_HOST ?= $(shell grep PROXMOX_HOST ~/.config/proxmox/token | cut -d= -f2)
VM_HOST ?= $(shell grep VM_IP .env 2>/dev/null || echo "192.168.2.100")
DEVBOX_IP ?= $(shell hostname -I | awk '{print $$1}')

help:
	@echo "Windows UX Collection VM - Available targets:"
	@echo "  create-repo    - Create GitHub repo (run once)"
	@echo "  provision-vm   - Provision Tiny11 VM on Proxmox"
	@echo "  run-tests      - Trigger test run on VM via SSH"
	@echo "  push           - Git push to origin"
	@echo "  pull           - Git pull from origin"
	@echo "  clean          - Remove local telemetry/recordings"
	@echo "  verify-connections - Test Proxmox API and GitHub auth"

verify-connections:
	@echo "Checking Proxmox API..."
	@source ~/.config/proxmox/token && curl -s -k -H "Authorization: PVEAPIToken=$$PROXMOX_USER!$$PROXMOX_TOKEN_NAME=$$PROXMOX_TOKEN_VALUE" https://$(PROXMOX_HOST):8006/api2/json/nodes | jq -r '.data[0].node' 2>/dev/null || echo "Proxmox API: FAILED"
	@echo "Checking GitHub auth..."
	@gh auth status 2>&1 | grep -q "Logged in" && echo "GitHub: OK" || echo "GitHub: Not authenticated"

provision-vm:
	@source ~/.config/proxmox/token && cd ansible/playbooks && ansible-playbook create_tiny11_vm.yml -e "proxmox_host=$(PROXMOX_HOST)"

run-tests:
	@echo "Triggering tests on VM at $(VM_HOST)..."
	ssh kevbot@$(VM_HOST) "powershell -File C:\\scripts\\orchestrate.ps1 -DevboxIP $(DEVBOX_IP)"

push:
	git push origin main

pull:
	git pull origin main

clean:
	rm -rf telemetry/ recordings/
	find . -name "*.json" -not -name "packages.config" -delete
	find . -name "*.mp4" -delete

check-vm-ip:
	@echo "To find VM IP, run on Proxmox host:"
	@echo "  ssh root@$(PROXMOX_HOST) 'qm agent <VMID> network-get-interfaces'"

status:
	@source ~/.config/proxmox/token && curl -s -k -H "Authorization: PVEAPIToken=$$PROXMOX_USER!$$PROXMOX_TOKEN_NAME=$$PROXMOX_TOKEN_VALUE" https://$(PROXMOX_HOST):8006/api2/json/nodes/kevbot-pve/qemu | jq '.data[] | select(.name=="$(VM_NAME)") | {vmid, name, status, cpu, mem}'

# Chocolatey packages.config validation
validate-packages:
	@echo "Validating packages.config..."
	@xmllint --noout windows/setup/packages.config 2>&1 || (echo "Invalid XML" && exit 1)
	@echo "packages.config is valid XML"

# Python environment setup (for devbox-side tools)
setup-dev:
	pip install --user pyyaml requests
