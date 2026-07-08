# Istio Installation

This directory contains the control-plane installation configuration for the
service mesh. Two equivalent install paths are provided; pick one.

## Pinned version

| Component | Version |
| --------- | ------- |
| Istio     | 1.22.3  |
| Profile   | default |

> Keep the version in [`istio-operator.yaml`](istio-operator.yaml) (`spec.tag`)
> and the `istioctl` binary in lockstep. CI validates against the same minor.

## Prerequisites

- A Kubernetes cluster (v1.27+) with a `LoadBalancer`-capable ingress.
- `kubectl` configured against the target cluster.
- `istioctl` **or** `helm` 3.x on your `PATH`.

Download the pinned `istioctl`:

```bash
curl -L https://istio.io/downloadIstio | ISTIO_VERSION=1.22.3 sh -
export PATH="$PWD/istio-1.22.3/bin:$PATH"
istioctl version --remote=false
```

## Option A — istioctl (recommended)

```bash
# Pre-flight cluster checks
istioctl x precheck

# Install the control plane + ingress gateway from the IstioOperator CR
istioctl install -f install/istio-operator.yaml -y

# Verify the installation
istioctl verify-install -f install/istio-operator.yaml
kubectl -n istio-system get pods
```

## Option B — Helm charts

```bash
helm repo add istio https://istio-release.storage.googleapis.com/charts
helm repo update

kubectl create namespace istio-system

# 1. CRDs
helm install istio-base istio/base -n istio-system --version 1.22.3

# 2. Control plane
helm install istiod istio/istiod -n istio-system --version 1.22.3 \
  -f install/values.yaml --wait

# 3. Ingress gateway
helm install istio-ingressgateway istio/gateway -n istio-system \
  --version 1.22.3 -f install/values.yaml
```

## Post-install

Label the application namespace for sidecar injection and apply the mesh
configuration:

```bash
kubectl apply -k ../manifests
```

See [`../manifests`](../manifests) for the traffic and security policies and
[`../docs`](../docs) for operational guidance.

## Uninstall

```bash
istioctl uninstall -f install/istio-operator.yaml -y
kubectl delete namespace istio-system
```
