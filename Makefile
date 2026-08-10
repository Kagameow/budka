# budka homelab — common operations.
# Run from the repo root. All targets operate on the ansible/ project.

ANSIBLE_DIR := ansible
PLAYBOOK    := $(ANSIBLE_DIR)/playbooks

.PHONY: help deps provision deploy ping restart prep-template check

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

deps: ## Install Ansible Galaxy collections + Python deps
	cd $(ANSIBLE_DIR) && ansible-galaxy collection install -r requirements.yml
	pip install 'proxmoxer>=2.3' requests

provision: ## Create the VMs on Proxmox (from the vms list)
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/provision.yml

deploy: ## Configure hosts and deploy their stacks
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/site.yml

check: ## Dry-run the deploy (--check --diff)
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/site.yml --check --diff

ping: ## Connectivity check against all hosts
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/ping.yml

restart: ## Run the restart playbook
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/restart.yml

prep-template: ## Add a cloud-init drive to the Proxmox template (run once)
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/prep-template.yml
