# Service Mesh with Istio

Production-ready Istio traffic-management and zero-trust security configuration
for a sample multi-service application, delivered as declarative, GitOps-ready
manifests.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![CI](https://github.com/abhisheksawant52/service-mesh-istio/actions/workflows/ci.yml/badge.svg)](https://github.com/abhisheksawant52/service-mesh-istio/actions/workflows/ci.yml)
[![Istio](https://img.shields.io/badge/Istio-1.22.x-466BB0.svg)](https://istio.io/)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-1.27%2B-326CE5.svg)](https://kubernetes.io/)

## Overview

This repository packages a realistic Istio service-mesh configuration for a
`bookstore` demo application composed of an `api` service and a `web` frontend
in the `demo` namespace. It covers the two pillars operators care about most:
**traffic management** (edge routing, weighted canary releases, retries,
timeouts, outlier detection) and **security** (mesh-wide mutual TLS,
identity-based authorization, and a controlled egress boundary).

Everything is expressed as declarative Kubernetes resources using the
`networking.istio.io/v1beta1` and `security.istio.io/v1beta1` APIs, so the mesh
can be reviewed in pull requests and applied by any GitOps tool. The
control-plane installation is pinned and reproducible, and continuous
integration validates every manifest against Kubernetes and Istio schemas
without needing a live cluster.

It is aimed at platform and DevOps engineers who want a house pattern for
onboarding services onto Istio with safe defaults: fail-closed mTLS,
default-deny authorization, and progressive delivery baked in.

## Architecture

```mermaid
flowchart LR
    client([External Client])

    subgraph mesh["Istio Mesh (mTLS STRICT)"]
        direction LR
        gw[istio-ingressgateway<br/>Gateway :443 TLS]
        vs{VirtualService<br/>route + canary split}

        subgraph api["api service"]
            v1[(subset v1<br/>90%)]
            v2[(subset v2<br/>10%)]
        end
        web[(web service<br/>subset v1)]
    end

    ext[(payments-api<br/>MESH_EXTERNAL)]

    client -->|HTTPS| gw
    gw --> vs
    vs -->|/api| v1
    vs -->|/api| v2
    vs -->|default| web
    v1 -. ServiceEntry .-> ext
    v2 -. ServiceEntry .-> ext

    peer[[PeerAuthentication<br/>STRICT mTLS]] -.enforces.- mesh
    authz[[AuthorizationPolicy<br/>default-deny + allow]] -.guards.- api
```

Components:

- **Gateway** — terminates public TLS on the shared ingress gateway, redirects
  HTTP → HTTPS.
- **VirtualService** — host/URI/header routing with a weighted v1/v2 canary,
  retries and request timeouts.
- **DestinationRule** — declares the `v1`/`v2` subsets and the upstream traffic
  policy (connection pooling, outlier detection, load balancing, `ISTIO_MUTUAL`).
- **PeerAuthentication** — enforces `STRICT` mTLS mesh-wide and per namespace.
- **AuthorizationPolicy** — default-deny plus least-privilege allow rules keyed
  on SPIFFE identities.
- **ServiceEntry** — allow-lists a single external host under a `REGISTRY_ONLY`
  egress policy.

## Features

- Edge TLS termination with automatic HTTP→HTTPS redirect.
- Progressive delivery via weighted canary routing (v1 90% / v2 10%).
- Header-based beta opt-in routing.
- Resilience: retries, per-try and request timeouts, outlier ejection, and
  bounded connection pools.
- Zero-trust security: mesh-wide `STRICT` mutual TLS.
- Default-deny authorization with identity-scoped allow rules.
- Controlled egress with an explicit `ServiceEntry` allow-list.
- Reproducible, version-pinned control-plane install (istioctl **or** Helm).
- Cluster-free CI validation (yamllint + kubeconform with Istio CRD schemas).

## Tech Stack

Istio 1.22.x · Kubernetes 1.27+ · Envoy · Kustomize · istioctl / Helm ·
kubeconform · yamllint · GitHub Actions

## Getting Started

### Prerequisites

- A Kubernetes cluster (v1.27+) with a `LoadBalancer`-capable ingress.
- `kubectl` configured against the cluster.
- `istioctl` 1.22.x **or** `helm` 3.x (see [`install/README.md`](install/README.md)).

### 1. Install the control plane

```bash
istioctl install -f install/istio-operator.yaml -y
istioctl verify-install -f install/istio-operator.yaml
```

### 2. Provide the ingress TLS secret

```bash
kubectl -n istio-system create secret tls bookstore-tls \
  --cert=tls.crt --key=tls.key
```

### 3. Apply the mesh configuration

```bash
# Kustomize entrypoint (recommended)
kubectl apply -k manifests/

# ...or apply the raw manifests
kubectl apply -f manifests/
```

### 4. Validate locally (no cluster required)

```bash
make lint       # yamllint
make validate   # kubeconform against Kubernetes + Istio CRD schemas
make analyze    # istioctl analyze (offline)
```

## Project Structure

```
.
├── install/                     # Istio control-plane installation
│   ├── istio-operator.yaml      # IstioOperator CR (profile, meshConfig, HPA)
│   ├── values.yaml              # Helm values (base/istiod/gateway)
│   └── README.md                # istioctl / helm install flow
├── manifests/                   # Mesh traffic + security config (demo ns)
│   ├── namespace.yaml           # demo namespace w/ sidecar injection
│   ├── gateway.yaml             # ingress Gateway (443 TLS, 80 redirect)
│   ├── virtualservice.yaml      # routing + weighted canary + retries
│   ├── destinationrule.yaml     # subsets + traffic policy + mTLS
│   ├── peerauthentication.yaml  # STRICT mTLS
│   ├── authorizationpolicy.yaml # default-deny + least-privilege allow
│   ├── serviceentry.yaml        # egress allow-list
│   └── kustomization.yaml       # kustomize entrypoint
├── docs/
│   ├── traffic-management.md
│   └── security.md
├── Makefile
└── .github/workflows/ci.yml
```

## Configuration

| Setting             | Value / Location                              | Description                                  |
| ------------------- | --------------------------------------------- | -------------------------------------------- |
| Public host         | `bookstore.example.com`                       | Ingress host in Gateway + VirtualService.    |
| TLS secret          | `bookstore-tls` (namespace `istio-system`)    | `kubernetes.io/tls` secret for edge TLS.     |
| Namespace           | `demo`                                        | App namespace with `istio-injection=enabled`.|
| Subset versions     | `v1`, `v2` (pod label `version`)              | Canary/stable subsets in DestinationRule.    |
| Canary split        | `v1: 90%`, `v2: 10%`                          | Weights in VirtualService `api-routes`.      |
| Beta opt-in header  | `x-canary: true`                              | Pins request to subset `v2`.                 |
| mTLS mode           | `STRICT`                                      | PeerAuthentication (mesh + namespace).       |
| Egress policy       | `REGISTRY_ONLY` + ServiceEntry allow-list     | External hosts blocked unless declared.      |
| Istio version       | `1.22.3`                                       | Pinned in `install/istio-operator.yaml`.     |

## Deployment

The mesh configuration is GitOps-friendly: point Argo CD or Flux at the
[`manifests/`](manifests/) Kustomize root, or apply directly with
`kubectl apply -k manifests/`. Progress a canary by adjusting the route weights
in [`virtualservice.yaml`](manifests/virtualservice.yaml) and re-applying — no
pod restarts required. See [`docs/traffic-management.md`](docs/traffic-management.md)
and [`docs/security.md`](docs/security.md) for operational guidance.

## Contributing

Contributions are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md) and our
[Code of Conduct](CODE_OF_CONDUCT.md).

## Security

Please report vulnerabilities as described in [SECURITY.md](SECURITY.md).

## License

Released under the [MIT License](LICENSE).
