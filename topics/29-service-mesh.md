# 29. Service Mesh & Advanced Kubernetes Networking

## Overview

A service mesh moves network concerns (mTLS, retries, circuit breaking, observability) out of application code and into a dedicated infrastructure layer. Every service gets a sidecar proxy (Envoy) injected alongside it. All traffic between services flows through these proxies.

```
Without mesh:
  Service A  --HTTP-->  Service B

With mesh:
  Service A  --> [Envoy sidecar] --mTLS--> [Envoy sidecar] --> Service B
                       |                          |
                 [Control Plane]          [Control Plane]
                 (Istiod/Linkerd)
```

---

## Why a Service Mesh

| Problem | Mesh Solution |
|---|---|
| Every service reinvents retry/timeout logic | Configure once in mesh, apply everywhere |
| TLS between services requires cert management per app | mTLS automatic, zero app changes |
| No visibility into inter-service traffic | Automatic traces, metrics per service-to-service call |
| Hard to enforce which services can talk to which | Authorization policies in the mesh |
| Traffic splitting for canary requires app logic | Mesh weight-based routing |

---

## Istio

Istio is the most feature-rich service mesh. It uses Envoy as the data plane and Istiod as the control plane.

### Components

| Component | Role |
|---|---|
| **Istiod** | Control plane: distributes config, manages certificates, service discovery |
| **Envoy (sidecar)** | Data plane: intercepts all inbound/outbound traffic per pod |
| **Ingress Gateway** | Mesh entry point for traffic from outside the cluster |
| **Egress Gateway** | Controlled exit point for traffic leaving the mesh |

### Installation (AKS)

```bash
# Install istioctl
curl -L https://istio.io/downloadIstio | sh -
export PATH=$PWD/istio-*/bin:$PATH

# Install Istio on AKS with default profile
istioctl install --set profile=default -y

# Enable sidecar injection for a namespace
kubectl label namespace orders istio-injection=enabled

# Verify
kubectl get pods -n istio-system
istioctl analyze
```

### Traffic Management

```yaml
# VirtualService - define routing rules
apiVersion: networking.istio.io/v1beta1
kind: VirtualService
metadata:
  name: orders-api
  namespace: orders
spec:
  hosts:
    - orders-api
  http:
    # Canary: 10% to v2, 90% to v1
    - match:
        - headers:
            x-canary:
              exact: "true"
      route:
        - destination:
            host: orders-api
            subset: v2
    - route:
        - destination:
            host: orders-api
            subset: v1
          weight: 90
        - destination:
            host: orders-api
            subset: v2
          weight: 10
      timeout: 5s
      retries:
        attempts: 3
        perTryTimeout: 2s
        retryOn: 5xx,reset,connect-failure
```

```yaml
# DestinationRule - define subsets and traffic policy
apiVersion: networking.istio.io/v1beta1
kind: DestinationRule
metadata:
  name: orders-api
  namespace: orders
spec:
  host: orders-api
  trafficPolicy:
    connectionPool:
      tcp:
        maxConnections: 100
      http:
        h2UpgradePolicy: UPGRADE
    outlierDetection:                    # circuit breaker
      consecutive5xxErrors: 5
      interval: 30s
      baseEjectionTime: 30s
      maxEjectionPercent: 50
  subsets:
    - name: v1
      labels:
        version: v1
    - name: v2
      labels:
        version: v2
```

### mTLS

```yaml
# Enforce strict mTLS across the entire mesh
apiVersion: security.istio.io/v1beta1
kind: PeerAuthentication
metadata:
  name: default
  namespace: istio-system   # mesh-wide
spec:
  mtls:
    mode: STRICT   # reject non-mTLS traffic between services
```

```yaml
# Namespace-level mTLS (permissive = accept both mTLS and plaintext)
apiVersion: security.istio.io/v1beta1
kind: PeerAuthentication
metadata:
  name: default
  namespace: orders
spec:
  mtls:
    mode: PERMISSIVE   # use during migration to mesh
```

### Authorization Policy - Zero Trust between services

```yaml
# Only allow payments-api to call orders-api
apiVersion: security.istio.io/v1beta1
kind: AuthorizationPolicy
metadata:
  name: orders-api-authz
  namespace: orders
spec:
  selector:
    matchLabels:
      app: orders-api
  action: ALLOW
  rules:
    - from:
        - source:
            principals:
              - "cluster.local/ns/payments/sa/payments-api"
      to:
        - operation:
            methods: ["GET", "POST"]
            paths: ["/orders/*"]
```

### Observability

Istio automatically generates metrics, traces, and access logs for all traffic.

```bash
# Install addons (Prometheus, Grafana, Jaeger, Kiali)
kubectl apply -f samples/addons/

# Open Kiali - service map UI
istioctl dashboard kiali

# Open Jaeger - distributed tracing
istioctl dashboard jaeger

# Check traffic metrics for a service
kubectl exec -it <pod> -n orders -c istio-proxy -- \
  pilot-agent request GET stats | grep orders-api
```

---

## Linkerd

Linkerd is a lighter-weight alternative to Istio. Uses a Rust-based micro-proxy (not Envoy). Simpler to operate but fewer features.

```bash
# Install
linkerd install --crds | kubectl apply -f -
linkerd install | kubectl apply -f -
linkerd check

# Inject sidecar into a namespace
kubectl annotate namespace orders linkerd.io/inject=enabled

# Traffic stats
linkerd viz stat deploy -n orders
linkerd viz top deploy/orders-api -n orders

# Tap - live request stream
linkerd viz tap deploy/orders-api -n orders
```

---

## When to Use a Service Mesh

**Use a mesh when:**
- You have many microservices and need consistent mTLS, retries, and timeouts without adding code to each
- You need fine-grained traffic control (canary, A/B testing, circuit breaking) at the infrastructure level
- Compliance requires encryption for all in-cluster traffic
- You need deep observability (per-service-to-service metrics, traces) without instrumenting every app

**Don't use a mesh when:**
- You have 3-5 services - the operational overhead isn't worth it
- Your team doesn't have Kubernetes expertise yet - learn K8s fundamentals first
- You're on a tight resource budget - sidecars add ~50MB RAM per pod

---

## Common Interview Questions

<details>
<summary>What is mTLS and how does a service mesh implement it?</summary>

**mTLS (mutual TLS)**: Both the client and server present certificates during the TLS handshake. In standard TLS, only the server presents a certificate (client trusts the server). In mTLS, both sides prove their identity - so the server also verifies who the client is.

**How Istio implements it:**
1. Istiod acts as a certificate authority (CA) - it issues a certificate to every pod's sidecar proxy based on the pod's Kubernetes service account (SPIFFE identity: `spiffe://cluster.local/ns/orders/sa/orders-api`)
2. Certificates are rotated automatically (default 24 hours)
3. When Service A calls Service B, both sidecars perform mTLS using these certificates
4. Applications don't need to handle certificates - they send plaintext to their local sidecar, which handles encryption/decryption

**Why it matters**: In a flat cluster network, any compromised pod can send traffic to any other pod. With mTLS + AuthorizationPolicy, even if an attacker compromises one pod, they can't call other services without a valid certificate for an authorized service account.
</details>

<details>
<summary>What is circuit breaking and how is it configured in Istio?</summary>

Circuit breaking is a pattern that stops sending requests to a failing backend, giving it time to recover. Named after electrical circuit breakers.

**States:**
- **Closed**: Normal operation - requests flow through
- **Open**: Backend is failing - requests fail immediately (no waiting for timeout)
- **Half-open**: Probe requests sent to check if backend recovered

**In Istio via DestinationRule:**
```yaml
outlierDetection:
  consecutive5xxErrors: 5    # open circuit after 5 consecutive 5xx errors
  interval: 30s              # evaluate over a 30s window
  baseEjectionTime: 30s      # keep the backend ejected for 30s minimum
  maxEjectionPercent: 50     # don't eject more than 50% of backends at once
```

**Why it matters**: Without circuit breaking, a slow or failing downstream service causes all calling services to pile up connections waiting for timeouts. This cascades - the caller's thread pool exhausts, then its callers pile up, and so on. Circuit breaking limits the blast radius of a dependency failure.
</details>
