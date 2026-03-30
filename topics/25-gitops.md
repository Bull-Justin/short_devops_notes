# 25. GitOps (Argo CD / Flux)

## Overview

GitOps is a deployment model where Git is the single source of truth for both application code and infrastructure state. A GitOps operator running in the cluster continuously reconciles actual cluster state against the desired state declared in Git.

```
Developer pushes to Git
        |
  [CI pipeline]  -- builds image, updates manifest in Git
        |
  [GitOps operator]  -- detects Git change, applies to cluster
        |
  [Kubernetes cluster]  -- actual state converges to desired state
```

**Key properties:**
- Deployments happen by merging a PR, not running `kubectl apply`
- The cluster state is always reproducible from Git
- Drift is automatically detected and corrected
- Rollback = revert a commit

---

## Argo CD

Argo CD is a declarative GitOps CD tool for Kubernetes. It runs as a controller in the cluster and syncs Applications from a Git source.

### Core Concepts

| Concept | Description |
|---|---|
| **Application** | Maps a Git source (repo + path) to a cluster destination (namespace) |
| **Project** | Groups applications, enforces RBAC and source/destination restrictions |
| **Sync** | The act of applying Git state to the cluster |
| **Health** | Whether the deployed resources are actually healthy (not just applied) |
| **Drift** | Difference between Git state and live cluster state |

### Application Manifest

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: orders-api
  namespace: argocd
spec:
  project: production

  source:
    repoURL: https://github.com/myorg/k8s-manifests
    targetRevision: main
    path: apps/orders-api/overlays/prod

  destination:
    server: https://kubernetes.default.svc
    namespace: orders

  syncPolicy:
    automated:
      prune: true       # delete resources removed from Git
      selfHeal: true    # revert manual kubectl changes
    syncOptions:
      - CreateNamespace=true
    retry:
      limit: 3
      backoff:
        duration: 5s
        factor: 2
        maxDuration: 3m
```

### ApplicationSet - Multi-cluster / Multi-env deployments

```yaml
apiVersion: argoproj.io/v1alpha1
kind: ApplicationSet
metadata:
  name: orders-api
  namespace: argocd
spec:
  generators:
    - list:
        elements:
          - cluster: aks-prod-eastus
            url: https://aks-prod-eastus.example.com
            env: prod
          - cluster: aks-staging-eastus
            url: https://aks-staging-eastus.example.com
            env: staging

  template:
    metadata:
      name: "orders-api-{{env}}"
    spec:
      project: default
      source:
        repoURL: https://github.com/myorg/k8s-manifests
        targetRevision: main
        path: "apps/orders-api/overlays/{{env}}"
      destination:
        server: "{{url}}"
        namespace: orders
      syncPolicy:
        automated:
          prune: true
          selfHeal: true
```

### Sync Waves - Control ordering within an application

```yaml
# Database migration job runs before the application deployment
metadata:
  annotations:
    argocd.argoproj.io/sync-wave: "-1"   # negative = earlier wave
---
metadata:
  annotations:
    argocd.argoproj.io/sync-wave: "0"    # default wave
---
metadata:
  annotations:
    argocd.argoproj.io/sync-wave: "1"    # runs after wave 0
```

---

## Flux

Flux v2 is a CNCF GitOps toolkit composed of independent controllers. More modular than Argo CD; preferred in enterprises that want to compose their own GitOps stack.

### Core Controllers

| Controller | Purpose |
|---|---|
| **source-controller** | Watches Git repos, Helm repos, OCI registries for changes |
| **kustomize-controller** | Applies Kustomize manifests from source |
| **helm-controller** | Manages Helm releases declaratively |
| **notification-controller** | Sends alerts (Slack, Teams, PagerDuty) on reconciliation events |
| **image-automation-controller** | Updates image tags in Git when new images are pushed |

### GitRepository + Kustomization

```yaml
apiVersion: source.toolkit.fluxcd.io/v1
kind: GitRepository
metadata:
  name: k8s-manifests
  namespace: flux-system
spec:
  interval: 1m
  url: https://github.com/myorg/k8s-manifests
  ref:
    branch: main
  secretRef:
    name: github-credentials
---
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: orders-api
  namespace: flux-system
spec:
  interval: 5m
  path: ./apps/orders-api/overlays/prod
  prune: true
  sourceRef:
    kind: GitRepository
    name: k8s-manifests
  healthChecks:
    - apiVersion: apps/v1
      kind: Deployment
      name: orders-api
      namespace: orders
  timeout: 2m
```

---

## Secrets in GitOps

You cannot store plaintext secrets in Git. Common patterns:

### Sealed Secrets (Bitnami)
Encrypt secrets with a cluster-specific public key. Only the cluster's private key can decrypt them. Safe to commit encrypted SealedSecret manifests to Git.

```bash
# Seal a secret for the cluster
kubectl create secret generic db-password \
  --from-literal=password=supersecret \
  --dry-run=client -o yaml | \
  kubeseal --controller-name=sealed-secrets --format yaml > db-password-sealed.yaml

# Commit db-password-sealed.yaml to Git - safe to store
# Cluster controller decrypts it into a regular Secret
```

### External Secrets Operator (ESO)
Pull secrets from Azure Key Vault, AWS Secrets Manager, HashiCorp Vault at runtime. Nothing sensitive lives in Git.

```yaml
apiVersion: external-secrets.io/v1beta1
kind: ExternalSecret
metadata:
  name: db-password
  namespace: orders
spec:
  refreshInterval: 1h
  secretStoreRef:
    name: azure-keyvault
    kind: ClusterSecretStore
  target:
    name: db-password       # creates this Kubernetes Secret
  data:
    - secretKey: password
      remoteRef:
        key: orders-db-password   # Key Vault secret name
```

---

## Argo CD vs. Flux

| | Argo CD | Flux |
|---|---|---|
| UI | Rich built-in UI | No built-in UI (use Weave GitOps) |
| Architecture | Single monolithic controller | Modular toolkit of controllers |
| Multi-tenancy | Projects + RBAC | Multiple Flux instances or namespaced resources |
| ApplicationSets | Yes (built-in) | Requires separate tooling |
| Image automation | Argo CD Image Updater (separate) | Built-in image-automation-controller |
| CNCF status | Graduated | Graduated |
| Best for | Teams wanting a full GitOps platform with UI | Teams wanting composable, lightweight GitOps primitives |

---

## Common Interview Questions

<details>
<summary>What is the difference between GitOps and traditional CI/CD push-based deployments?</summary>

**Push-based (traditional CI/CD):**
- The CI pipeline has credentials to the cluster and runs `kubectl apply` or `helm upgrade` directly
- The cluster state is only updated when the pipeline runs
- If someone runs `kubectl apply` manually, there is no correction mechanism
- Credentials for every target environment must be stored in the CI system

**Pull-based (GitOps):**
- An operator running *inside* the cluster watches Git and applies changes
- The cluster credentials never leave the cluster
- Drift is continuously detected and corrected (self-healing)
- Rollback is a git revert - you get full audit trail from Git history
- The pipeline only writes to Git; it never touches the cluster directly

The key security benefit: blast radius of a compromised CI system is limited to Git access, not direct cluster access.
</details>

<details>
<summary>How do you handle secrets in a GitOps workflow where everything is committed to Git?</summary>

You never commit plaintext secrets. Two main approaches:

**Sealed Secrets**: Encrypt secrets with the cluster's public key before committing. Only the cluster's Sealed Secrets controller can decrypt them with its private key. The encrypted SealedSecret manifest is safe to commit. Downside: if the controller's private key is lost, all sealed secrets must be re-created.

**External Secrets Operator (ESO)**: Store secrets in an external vault (Azure Key Vault, AWS Secrets Manager, HashiCorp Vault) and commit only an ExternalSecret manifest that describes *which* secret to pull and *where* to put it. The ESO controller fetches and syncs the actual secret at runtime. Nothing sensitive is in Git at all. This is the preferred pattern for production because the secrets source-of-truth is the vault, not the cluster.

For most production environments: use ESO with Azure Key Vault + Workload Identity so the pod authenticates to Key Vault without any stored credentials.
</details>

<details>
<summary>What is an ApplicationSet in Argo CD and when would you use it?</summary>

An ApplicationSet is a template that generates multiple Argo CD Applications from a single definition. Instead of creating one Application manifest per environment per cluster, you define generators that produce the variations.

**Common generators:**
- **List**: Explicit list of clusters/environments
- **Cluster**: Auto-generates an Application for every cluster registered with Argo CD
- **Git**: Discovers directories in a repo - every folder becomes an Application
- **Matrix**: Combines two generators (e.g., every app x every cluster)

**When to use it:**
- You have the same application deployed across multiple environments (dev/staging/prod)
- You have multiple clusters and want consistent deployment across all of them
- You want to onboard new environments without creating new Application manifests manually

Without ApplicationSets, managing 10 apps x 5 clusters = 50 Application manifests to maintain. With ApplicationSets, that's 1 ApplicationSet manifest.
</details>
