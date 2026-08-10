# Budka homelab command aliases. Run from the repository root.

.PHONY: help deps provision deploy ping restart prep-template check

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

deps: ## Install locked Python dependencies + Ansible collections
	mise run bootstrap

provision: ## Create the VMs on Proxmox (from the vms list)
	mise run provision

deploy: ## Configure hosts and deploy their stacks
	mise run deploy

check: ## Dry-run the deploy (--check --diff)
	mise run dry-run

ping: ## Connectivity check against all hosts
	mise run ping

restart: ## Run the restart playbook
	mise run restart

prep-template: ## Build the verified Ubuntu 26.04 LTS cloud template
	mise run prep-template
