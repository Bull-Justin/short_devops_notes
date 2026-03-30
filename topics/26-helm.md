# 26. Helm

## Overview

Helm is the package manager for Kubernetes. A **chart** is a collection of YAML templates that describe a set of Kubernetes resources. Helm renders the templates with user-supplied values and applies them to a cluster.

```
Chart (templates + values) + Values (overrides) = Rendered Manifests → kubectl apply
```

---

## Chart Structure

```
mychart/
  Chart.yaml          # chart metadata (name, version, appVersion)
  values.yaml         # default values
  charts/             # chart dependencies (sub-charts)
  templates/
    deployment.yaml
    service.yaml
    ingress.yaml
    _helpers.tpl      # named templates / partials (not rendered directly)
    NOTES.txt         # printed to user after install
```

### Chart.yaml

```yaml
apiVersion: v2
name: orders-api
description: Orders API microservice
type: application
version: 1.4.0          # chart version (semver) - bump when chart changes
appVersion: "2.1.0"     # version of the application being packaged
dependencies:
  - name: redis
    version: "18.x.x"
    repository: https://charts.bitnami.com/bitnami
    condition: redis.enabled
```

---

## Templates

Templates use Go templating with Helm-specific functions.

```yaml
# templates/deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ include "orders-api.fullname" . }}
  labels:
    {{- include "orders-api.labels" . | nindent 4 }}
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels:
      {{- include "orders-api.selectorLabels" . | nindent 6 }}
  template:
    metadata:
      labels:
        {{- include "orders-api.selectorLabels" . | nindent 8 }}
    spec:
      containers:
        - name: {{ .Chart.Name }}
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag | default .Chart.AppVersion }}"
          ports:
            - containerPort: {{ .Values.service.port }}
          resources:
            {{- toYaml .Values.resources | nindent 12 }}
          {{- if .Values.config.secretName }}
          envFrom:
            - secretRef:
                name: {{ .Values.config.secretName }}
          {{- end }}
```

### _helpers.tpl - Reusable named templates

```yaml
{{/*
Expand the name of the chart.
*/}}
{{- define "orders-api.fullname" -}}
{{- printf "%s-%s" .Release.Name .Chart.Name | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "orders-api.labels" -}}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}
```

---

## values.yaml

```yaml
replicaCount: 2

image:
  repository: myacr.azurecr.io/orders-api
  tag: ""          # empty = use Chart.AppVersion

service:
  type: ClusterIP
  port: 8080

ingress:
  enabled: false
  className: azure/application-gateway
  hosts:
    - host: orders.example.com
      paths:
        - path: /
          pathType: Prefix

resources:
  requests:
    cpu: 100m
    memory: 128Mi
  limits:
    cpu: 500m
    memory: 256Mi

autoscaling:
  enabled: false
  minReplicas: 2
  maxReplicas: 10
  targetCPUUtilizationPercentage: 80

config:
  secretName: ""   # name of a K8s secret to inject as env vars

redis:
  enabled: false   # enable the redis sub-chart dependency
```

---

## CLI Reference

```bash
# Add a chart repository
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update

# Search for charts
helm search repo bitnami/redis
helm search hub nginx

# Install
helm install orders-api ./orders-api \
  --namespace orders --create-namespace \
  --values values-prod.yaml \
  --set image.tag=v2.1.3

# Upgrade (install if not exists)
helm upgrade --install orders-api ./orders-api \
  --namespace orders --create-namespace \
  --values values-prod.yaml \
  --set image.tag=v2.1.3 \
  --atomic \            # roll back automatically if upgrade fails
  --timeout 5m \
  --wait                # wait for pods to be ready before returning

# List releases
helm list -n orders
helm list --all-namespaces

# Check release status
helm status orders-api -n orders

# View rendered templates (dry run - no apply)
helm template orders-api ./orders-api --values values-prod.yaml

# Show differences before upgrade
helm diff upgrade orders-api ./orders-api --values values-prod.yaml
# (requires helm-diff plugin: helm plugin install https://github.com/databus23/helm-diff)

# Rollback to previous revision
helm rollback orders-api 1 -n orders

# History
helm history orders-api -n orders

# Uninstall
helm uninstall orders-api -n orders
```

---

## Values Override Hierarchy

Values are merged in this order (later = higher priority):

```
1. values.yaml (chart defaults)
2. values from dependency charts
3. -f / --values file(s) passed at install/upgrade
4. --set flags (highest priority, override everything)
```

```bash
# Production override file
helm upgrade --install orders-api ./orders-api \
  -f values-base.yaml \
  -f values-prod.yaml \          # prod-specific overrides
  --set image.tag=$GIT_SHA       # CI injects the exact image tag
```

---

## Helm in CI/CD (GitHub Actions)

```yaml
- name: Deploy with Helm
  run: |
    helm upgrade --install orders-api ./charts/orders-api \
      --namespace orders \
      --create-namespace \
      --values ./charts/orders-api/values-prod.yaml \
      --set image.tag=${{ github.sha }} \
      --atomic \
      --timeout 10m \
      --wait
  env:
    KUBECONFIG: ${{ steps.kubeconfig.outputs.kubeconfig-path }}
```

---

## Helm Secrets - Managing sensitive values

Never commit secrets in values files. Options:

```bash
# Option 1: --set at deploy time (value from CI secret)
helm upgrade --install orders-api ./orders-api \
  --set config.dbPassword=$DB_PASSWORD

# Option 2: helm-secrets plugin (encrypts values files with SOPS/age)
helm secrets upgrade orders-api ./orders-api \
  -f values-prod.yaml \
  -f secrets-prod.yaml.enc   # encrypted, safe to commit

# Option 3: Reference an existing K8s secret (preferred)
# Don't pass secrets through Helm at all - pre-create secrets via
# External Secrets Operator or Sealed Secrets, then reference by name:
helm upgrade --install orders-api ./orders-api \
  --set config.secretName=orders-api-secrets
```

---

## Common Interview Questions

<details>
<summary>What is the difference between helm install and helm upgrade --install?</summary>

`helm install` fails if the release already exists. `helm upgrade --install` is idempotent - it installs if the release doesn't exist, upgrades if it does. In CI/CD pipelines, always use `helm upgrade --install` so the same command works on first deploy and subsequent updates without checking whether the release exists first.

`--atomic` is another important flag: if the upgrade fails (pods don't become ready within the timeout), Helm automatically rolls back to the previous revision. Without `--atomic`, a failed upgrade leaves the release in a broken state that must be manually rolled back.
</details>

<details>
<summary>How do you manage environment-specific configuration in Helm?</summary>

The standard pattern is multiple values files layered on top of the chart's defaults:

```
values.yaml           - chart defaults (what works in dev with minimal config)
values-staging.yaml   - staging overrides (replica count, resource limits, domains)
values-prod.yaml      - production overrides (higher replicas, prod domains, autoscaling on)
```

Deploy with: `helm upgrade --install ... -f values-prod.yaml --set image.tag=$SHA`

The `--set` flag is used for values that change per-deploy (image tag, commit SHA) rather than per-environment. Environment-specific config belongs in values files committed to Git. Secrets are never in values files - they come from external secret stores or CI pipeline secrets injected via `--set` at deploy time.
</details>

<details>
<summary>How does Helm track release state and what is a Helm release?</summary>

A Helm release is a named instance of a chart deployed to a cluster. Helm stores release metadata (chart version, values used, rendered manifests, revision history) as Kubernetes Secrets in the release's namespace (in Helm v3). Each `helm upgrade` creates a new revision secret.

This means:
- `helm history` shows all revisions and their status
- `helm rollback` works by re-applying the manifests from a previous revision's secret
- Release state is stored in the cluster, not on the local machine - any CI runner with cluster access can manage the release

In Helm v3 (current), there are no Tiller server-side components - the client talks directly to the Kubernetes API. This eliminated the major security concern of Helm v2 where Tiller had cluster-admin privileges.
</details>

<details>
<summary>What is the difference between chart version and appVersion?</summary>

- **version** (chart version): The version of the Helm chart itself - the templates, default values, and chart configuration. Increment this when you change the chart's structure or defaults.
- **appVersion**: The version of the application being packaged. Informational only - Helm doesn't use it for any logic. By convention, `image.tag` defaults to `appVersion` when not overridden.

Example: You can bump the chart version (fix a template bug) without changing the appVersion (the application code hasn't changed). Or bump appVersion when releasing a new application version while keeping the same chart structure.
</details>
