# eks-platform — developer entrypoints.
# Every target is meant to be safe to run from a clean machine.
# Run `make` or `make help` for the list.

SHELL := /usr/bin/env bash
.SHELLFLAGS := -euo pipefail -c
.ONESHELL:
.DEFAULT_GOAL := help

# ---------------------------------------------------------------------------
# Configuration. Override on the command line: `make tf-plan ENV=prod`
# ---------------------------------------------------------------------------
ENV               ?= dev
AWS_REGION        ?= ap-south-1
K8S_VERSION       ?= 1.35
KIND_CLUSTER      ?= eks-platform-local
KIND_NODE_IMAGE   ?= kindest/node:v1.35.0
ARGOCD_NAMESPACE  ?= argocd
ARGOCD_PORT       ?= 8080

TF_DIR       := terraform/envs/$(ENV)
EVIDENCE_DIR := docs/evidence
TS           := $(shell date -u +%Y%m%dT%H%M%SZ)

REQUIRED_TOOLS := terraform kubectl helm kind aws docker

# ---------------------------------------------------------------------------
# Meta
# ---------------------------------------------------------------------------
.PHONY: help
help: ## Show this help
	@grep -hE '^[a-zA-Z0-9_-]+:.*?## ' $(MAKEFILE_LIST) \
		| sort \
		| awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-22s\033[0m %s\n", $$1, $$2}'
	@echo ""
	@echo "  ENV=$(ENV)  AWS_REGION=$(AWS_REGION)  K8S_VERSION=$(K8S_VERSION)"

.PHONY: check-tools
check-tools: ## Verify every required CLI is on PATH
	@missing=0
	for t in $(REQUIRED_TOOLS); do
		if ! command -v "$$t" >/dev/null 2>&1; then
			echo "MISSING: $$t"
			missing=1
		else
			echo "ok:      $$t"
		fi
	done
	if [ "$$missing" -ne 0 ]; then
		echo ""
		echo "Install the missing tools, then re-run. See README quickstart."
		exit 1
	fi

# ---------------------------------------------------------------------------
# Local cluster (kind). Everything here is free.
# ---------------------------------------------------------------------------
.PHONY: kind-up
kind-up: ## Create the local kind cluster
	@kind create cluster \
		--name $(KIND_CLUSTER) \
		--image $(KIND_NODE_IMAGE) \
		--config local/kind-config.yaml \
		--wait 120s
	kubectl config use-context kind-$(KIND_CLUSTER)
	kubectl get nodes -o wide

.PHONY: kind-down
kind-down: ## Delete the local kind cluster
	@kind delete cluster --name $(KIND_CLUSTER)

.PHONY: kind-status
kind-status: ## Show nodes and all pods on the local cluster
	@kubectl get nodes -o wide
	echo ""
	kubectl get pods -A

# ---------------------------------------------------------------------------
# ArgoCD (works against kind or a real cluster, whichever kubectl points at)
# ---------------------------------------------------------------------------
.PHONY: argocd-install
argocd-install: ## Install ArgoCD into the current kubectl context
	@kubectl create namespace $(ARGOCD_NAMESPACE) --dry-run=client -o yaml | kubectl apply -f -
	helm repo add argo https://argoproj.github.io/argo-helm >/dev/null
	helm repo update >/dev/null
	helm upgrade --install argocd argo/argo-cd \
		--namespace $(ARGOCD_NAMESPACE) \
		--wait --timeout 10m
	echo "ArgoCD installed. Run 'make argocd-ui' next."

.PHONY: argocd-password
argocd-password: ## Print the initial ArgoCD admin password
	@kubectl -n $(ARGOCD_NAMESPACE) get secret argocd-initial-admin-secret \
		-o jsonpath='{.data.password}' | base64 -d
	echo ""

.PHONY: argocd-ui
argocd-ui: ## Port-forward the ArgoCD UI to localhost
	@echo "https://localhost:$(ARGOCD_PORT)   user: admin"
	echo "password: $$(kubectl -n $(ARGOCD_NAMESPACE) get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d)"
	kubectl -n $(ARGOCD_NAMESPACE) port-forward svc/argocd-server $(ARGOCD_PORT):443

# ---------------------------------------------------------------------------
# Terraform
# ---------------------------------------------------------------------------
.PHONY: tf-init
tf-init: ## terraform init for $(ENV)
	@terraform -chdir=$(TF_DIR) init -upgrade

.PHONY: tf-fmt
tf-fmt: ## Rewrite all Terraform to canonical format
	@terraform fmt -recursive terraform/

.PHONY: tf-validate
tf-validate: ## Validate every Terraform directory without touching a backend
	@found=0
	while IFS= read -r d; do
		found=1
		echo "==> $$d"
		terraform -chdir="$$d" init -backend=false -input=false >/dev/null
		terraform -chdir="$$d" validate
	done < <(find terraform -name '*.tf' -exec dirname {} \; | sort -u)
	if [ "$$found" -eq 0 ]; then echo "No Terraform files yet — nothing to validate."; fi

.PHONY: tf-plan
tf-plan: ## terraform plan for $(ENV), saved to $(ENV).tfplan
	@terraform -chdir=$(TF_DIR) plan -input=false -out=$(ENV).tfplan

.PHONY: tf-apply
tf-apply: ## Apply the saved plan for $(ENV)
	@terraform -chdir=$(TF_DIR) apply -input=false $(ENV).tfplan

# ---------------------------------------------------------------------------
# Teardown. Verify this works BEFORE the first real apply (see README, Cost).
# ---------------------------------------------------------------------------
.PHONY: destroy
destroy: ## Destroy $(ENV). Requires CONFIRM=$(ENV)
	@if [ "$${CONFIRM:-}" != "$(ENV)" ]; then
		echo "Refusing to destroy '$(ENV)'."
		echo "Re-run as: make destroy ENV=$(ENV) CONFIRM=$(ENV)"
		exit 1
	fi
	terraform -chdir=$(TF_DIR) destroy -input=false -auto-approve
	echo ""
	echo "Destroy finished. Now confirm no NAT gateways survive:"
	echo "  aws ec2 describe-nat-gateways --region $(AWS_REGION) \\"
	echo "    --filter Name=state,Values=available --query 'NatGateways[].NatGatewayId'"
	echo "Then check Cost Explorer tomorrow morning."

.PHONY: nat-check
nat-check: ## List any live NAT gateways in $(AWS_REGION) (the usual surprise bill)
	@aws ec2 describe-nat-gateways --region $(AWS_REGION) \
		--filter Name=state,Values=available \
		--query 'NatGateways[].{id:NatGatewayId,vpc:VpcId}' --output table

# ---------------------------------------------------------------------------
# Quality gates. Same commands CI runs.
# ---------------------------------------------------------------------------
.PHONY: lint
lint: fmt-check tflint trivy ## Run every static check

.PHONY: fmt-check
fmt-check: ## Fail if any Terraform is unformatted
	@terraform fmt -check -recursive terraform/

.PHONY: tflint
tflint: ## Lint Terraform for provider-specific mistakes
	@tflint --init
	tflint --recursive --config="$$(pwd)/.tflint.hcl"

.PHONY: trivy
trivy: ## Scan IaC for misconfiguration (pinned container, see ADR 0011)
	@docker run --rm -v "$$(pwd):/src:ro" -w /src \
		aquasec/trivy:0.74.0 config --exit-code 1 --severity HIGH,CRITICAL .

.PHONY: actionlint
actionlint: ## Lint GitHub Actions workflows
	@docker run --rm -v "$$(pwd):/repo:ro" -w /repo \
		rhysd/actionlint:1.7.12 -color

# ---------------------------------------------------------------------------
# Evidence capture. These produce the real numbers the resume cites.
# ---------------------------------------------------------------------------
.PHONY: evidence-apply
evidence-apply: ## Time a cold apply and record it under docs/evidence/
	@mkdir -p $(EVIDENCE_DIR)
	out=$(EVIDENCE_DIR)/apply-$(ENV)-$(TS).txt
	echo "env=$(ENV) region=$(AWS_REGION) k8s=$(K8S_VERSION) started=$(TS)" | tee "$$out"
	start=$$(date +%s)
	terraform -chdir=$(TF_DIR) apply -input=false -auto-approve 2>&1 | tee -a "$$out"
	end=$$(date +%s)
	echo "elapsed_seconds=$$((end - start))" | tee -a "$$out"
	echo "Recorded: $$out"

.PHONY: evidence-nodes
evidence-nodes: ## Snapshot cluster state for the README
	@mkdir -p $(EVIDENCE_DIR)
	out=$(EVIDENCE_DIR)/nodes-$(TS).txt
	kubectl get nodes -o wide | tee "$$out"
	kubectl get pods -A | tee -a "$$out"
	echo "Recorded: $$out"

.PHONY: clean
clean: ## Remove local plan files and Terraform caches
	@find terraform -name '*.tfplan' -delete
	find terraform -type d -name '.terraform' -prune -exec rm -rf {} +
	echo "Cleaned."
