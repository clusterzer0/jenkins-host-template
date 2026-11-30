# The interface of this repository.
#
# These targets are what you use. Their names, their arguments and what they mean are
# kept the same for the life of this repository: a new one may be added, but none is
# renamed, removed or given a different meaning. What they run underneath (the Terraform
# in host/, the scripts) is free to change. If you script against anything here, script
# against these.
#
#   make secrets                          create the passwords (never overwrites)
#   make configure REPO=<https url>       point Jenkins at YOUR copy of this repository
#   make plan                             show what would change; changes nothing
#   make up                               create or update Jenkins (asks before applying)
#   make url                              print the address and where the admin password is
#   make upgrade VERSION=<release tag>    move to a platform release, then show the plan
#   make down CONFIRM=yes                 remove Jenkins AND its home (build history)
#
# Everything runs from host/. Terraform records absolute paths in its state, so use these
# targets, or run Terraform from host/ every time.

SHELL := /bin/bash
HOST  := host
TF    ?= terraform

.DEFAULT_GOAL := help
.PHONY: help secrets configure plan up url upgrade down

help: ## List the targets
	@grep -h -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  make %-10s %s\n", $$1, $$2}'

secrets: ## Create the passwords in host/secrets (never overwrites one that exists)
	@$(HOST)/make-secrets.sh

configure: ## Point Jenkins at your repository:  make configure REPO=https://github.com/you/yours.git
	@test -n "$(REPO)" || { echo "usage: make configure REPO=<https url of your copy of this repository>"; exit 2; }
	@touch $(HOST)/terraform.tfvars
	@grep -v '^gitops_repo_url' $(HOST)/terraform.tfvars > $(HOST)/terraform.tfvars.new || true
	@printf 'gitops_repo_url = "%s"\n' "$(REPO)" >> $(HOST)/terraform.tfvars.new
	@mv $(HOST)/terraform.tfvars.new $(HOST)/terraform.tfvars
	@echo "set gitops_repo_url in $(HOST)/terraform.tfvars"

plan: ## Show what would change; changes nothing
	@cd $(HOST) && $(TF) init -input=false >/dev/null && $(TF) plan

up: ## Create or update Jenkins (Terraform asks before it applies)
	@cd $(HOST) && $(TF) init -input=false >/dev/null && $(TF) apply
	@$(MAKE) --no-print-directory url

url: ## Print the address and where the admin password is
	@u=$$(cd $(HOST) && $(TF) output -no-color -raw url 2>/dev/null); \
	  case "$$u" in http*) echo "address:  $$u";; *) echo "address:  (not created yet: run make up)";; esac
	@echo "sign in:  admin, password in $(HOST)/secrets/jenkins_admin_password"

upgrade: ## Take a platform release:  make upgrade VERSION=v0.2.0  (then read the plan, then make up)
	@test -n "$(VERSION)" || { echo "usage: make upgrade VERSION=<release tag>"; exit 2; }
	@sed -i.bak -E 's#(//terraform/modules/docker\?ref=)[^"]+#\1$(VERSION)#' $(HOST)/main.tf && rm -f $(HOST)/main.tf.bak
	@grep -n 'ref=' $(HOST)/main.tf | sed 's/^/  now pinned: /'
	@cd $(HOST) && $(TF) init -upgrade -input=false >/dev/null && $(TF) plan

down: ## Remove Jenkins AND its home volume (build history):  make down CONFIRM=yes
	@test "$(CONFIRM)" = yes || { echo "this deletes the Jenkins home volume, which holds your build history."; echo "run:  make down CONFIRM=yes"; exit 2; }
	@cd $(HOST) && $(TF) destroy -auto-approve
