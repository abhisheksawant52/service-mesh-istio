# Traffic Management

This document describes how north-south and east-west traffic is routed through
the mesh for the `bookstore` demo application in the `demo` namespace.

## Request path

```
client → istio-ingressgateway (Gateway) → VirtualService → DestinationRule subset → pod
```

1. **Gateway** ([`gateway.yaml`](../manifests/gateway.yaml)) binds the public
   host `bookstore.example.com` to the shared `istio-ingressgateway`. TLS is
   terminated on `:443` (mode `SIMPLE`, cert from secret `bookstore-tls`) and
   `:80` issues a 301 redirect to HTTPS.
2. **VirtualService** ([`virtualservice.yaml`](../manifests/virtualservice.yaml))
   matches on URI/headers and selects the destination service and subset.
3. **DestinationRule** ([`destinationrule.yaml`](../manifests/destinationrule.yaml))
   defines the `v1`/`v2` subsets by the `version` pod label and the upstream
   traffic policy (pooling, outlier detection, load balancing, mTLS).

## Routing rules

Rules are evaluated top-to-bottom; the first match wins.

| Order | Match                                   | Destination            |
| ----- | --------------------------------------- | ---------------------- |
| 1     | `/api*` **and** header `x-canary: true` | `api` subset `v2`      |
| 2     | `/api*`                                 | `api` v1 90% / v2 10%  |
| 3     | (default)                               | `web` subset `v1`      |

The header rule is intentionally listed before the weighted rule so beta opt-in
requests bypass the canary split.

## Canary / weighted release

The `api-routes` rule performs a 90/10 weighted split between `v1` and `v2`.
Progress a release by editing the `weight` values and re-applying:

```bash
# Shift 30% of traffic to v2
kubectl -n demo edit virtualservice bookstore
kubectl apply -k manifests/
```

Roll back instantly by setting `v2` weight to `0`. Because routing is
config-driven, no pod restarts are required.

## Resilience

The `api-routes` rule is configured for:

- **Retries** — 3 attempts, 2s per-try timeout, on
  `connect-failure,refused-stream,5xx`.
- **Request timeout** — 10s (`web` uses 15s).
- **Outlier detection** — eject an endpoint after 5 consecutive `5xx`s for 30s,
  capped at 50% of the pool (see the DestinationRule).
- **Connection pooling** — bounded TCP connections and pending HTTP requests to
  protect the upstream from overload.

## Egress

The mesh runs with `outboundTrafficPolicy: REGISTRY_ONLY`, so external calls are
denied unless declared. [`serviceentry.yaml`](../manifests/serviceentry.yaml)
allow-lists `api.payments.example.com:443` for the `api` service.

## Verifying

```bash
istioctl analyze -n demo
istioctl proxy-config routes deploy/istio-ingressgateway.istio-system
# Exercise the canary
for i in $(seq 1 20); do
  curl -s -o /dev/null -w "%{http_code}\n" https://bookstore.example.com/api/books
done
```
