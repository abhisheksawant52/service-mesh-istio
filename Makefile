.DEFAULT_GOAL := help
.PHONY: help lint validate analyze apply diff delete clean

ISTIO_VERSION ?= 1.22.3
NAMESPACE ?= demo

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-12s\033[0m %s\n", $$1, $$2}'

lint: ## Lint all YAML with yamllint
	yamllint install manifests

validate: ## Validate manifests against Kubernetes/Istio schemas (no cluster)
	kubeconform -strict -ignore-missing-schemas -summary \
		-kubernetes-version 1.29.0 \
		install manifests

analyze: ## Run istioctl analyze against the manifests (no cluster needed)
	istioctl analyze --use-kube=false manifests

apply: ## Apply the mesh configuration with kustomize
	kubectl apply -k manifests

diff: ## Show a server-side diff of the mesh configuration
	kubectl diff -k manifests

delete: ## Remove the mesh configuration
	kubectl delete -k manifests

clean: ## Remove downloaded tooling and packaged charts
	rm -rf istio-$(ISTIO_VERSION) *.tgz
