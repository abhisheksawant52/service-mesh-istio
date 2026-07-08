# Security

The mesh enforces a zero-trust posture: identity-based mutual TLS between
workloads and explicit, least-privilege authorization.

## Mutual TLS (PeerAuthentication)

[`peerauthentication.yaml`](../manifests/peerauthentication.yaml) sets mTLS to
`STRICT`:

- A mesh-wide `default` policy in `istio-system` requires mTLS for all
  workload-to-workload traffic.
- A namespace policy `demo-strict` reinforces the intent locally.

In `STRICT` mode sidecars **reject plaintext**. Every connection is
authenticated with SPIFFE identities of the form:

```
spiffe://cluster.local/ns/<namespace>/sa/<service-account>
```

Certificates are issued and rotated automatically by istiod; no keys are stored
in this repository.

Verify effective mTLS status:

```bash
istioctl authn tls-check web.demo.svc.cluster.local
istioctl proxy-config secret deploy/api -n demo
```

## Authorization (AuthorizationPolicy)

[`authorizationpolicy.yaml`](../manifests/authorizationpolicy.yaml) implements a
default-deny model:

1. **`default-deny`** — an ALLOW policy with no `rules` denies all requests in
   the `demo` namespace that are not explicitly permitted.
2. **`api-allow`** — permits only the `web` service account and the ingress
   gateway to call the `api` service (`GET`/`POST`).
3. **`web-allow-ingress`** — permits the ingress gateway to reach the `web`
   frontend.

Because policies combine additively, adding a workload to the mesh grants it no
access until a matching ALLOW rule is written — the safe default.

### Identity vs. network

Authorization is based on **workload identity** (the SPIFFE principal), not IP
addresses. This means rules survive pod rescheduling and scale events, and are
not bypassable by spoofing source IPs.

## TLS ingress

The [Gateway](../manifests/gateway.yaml) terminates public TLS using the
Kubernetes secret `bookstore-tls` (`kubernetes.io/tls`). Create it from a
CA-issued or cert-manager certificate:

```bash
kubectl -n istio-system create secret tls bookstore-tls \
  --cert=tls.crt --key=tls.key
```

Plaintext `:80` traffic is redirected to `:443`. Private keys must never be
committed; `secrets/*.pem` is git-ignored.

## Egress control

With `REGISTRY_ONLY` outbound policy, unknown external destinations are blocked
by default. Only hosts declared in
[`serviceentry.yaml`](../manifests/serviceentry.yaml) are reachable, giving a
data-exfiltration-resistant egress boundary.

## Hardening checklist

- [x] Mesh-wide `STRICT` mTLS
- [x] Namespace default-deny authorization
- [x] Least-privilege service-to-service rules by SPIFFE identity
- [x] TLS termination at the edge with HTTP→HTTPS redirect
- [x] `REGISTRY_ONLY` egress with an explicit allow-list
- [x] No secrets committed to the repository
