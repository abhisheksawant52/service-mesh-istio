# Changelog

All notable changes to this project are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and this project
adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-07-08

### Added

- Istio control-plane installation via `IstioOperator`
  ([`install/istio-operator.yaml`](install/istio-operator.yaml)) and Helm values
  ([`install/values.yaml`](install/values.yaml)), pinned to Istio 1.22.3.
- Traffic-management manifests for the `bookstore` demo: `Gateway`,
  `VirtualService` (weighted canary, header match, retries, timeouts) and
  `DestinationRule` (subsets, connection pooling, outlier detection, mTLS).
- Security manifests: mesh-wide `STRICT` `PeerAuthentication`, default-deny and
  least-privilege `AuthorizationPolicy`, and a `REGISTRY_ONLY` egress
  `ServiceEntry`.
- Kustomize entrypoint tying the manifests together.
- Documentation for traffic management and security.
- Open-source project files, CI pipeline (yamllint + kubeconform), pre-commit
  hooks, issue/PR templates, CODEOWNERS, and Dependabot.

[0.1.0]: https://github.com/abhisheksawant52/service-mesh-istio/releases/tag/v0.1.0
