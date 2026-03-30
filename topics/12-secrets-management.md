# 12. Secrets Management

## Core Principles
- Never store secrets in code, environment variables (in plain Dockerfiles), or CI pipeline YAML
- Secret rotation — how do apps handle secret reload without restart?
- Zero-trust: least-privilege access, time-bounded tokens, audit logs

## Azure Key Vault
- Secrets, Keys, Certificates — distinct object types
- Versioning — applications should reference by name, not version (to pick up rotation)
- Access with managed identity (preferred) or service principal
- Key Vault references in App Service / Azure Functions (`@Microsoft.KeyVault(...)`)
- CSI driver in AKS — mounts secrets as files or env vars

## HashiCorp Vault
- Dynamic secrets: Vault generates short-lived credentials (DB, cloud, SSH)
- Auth methods: AppRole, Kubernetes (JWT), OIDC, AWS IAM
- Policies: path-based ACL
- Secret engines: KV v2, database, PKI, transit (encryption-as-a-service)
- Agent sidecar / Vault Injector for Kubernetes

## Best Practices
- Rotate all secrets regularly (automate it)
- Separate secrets by environment — prod vault ≠ dev vault
- Alert on secret access anomalies
- Use short-lived tokens (OIDC/JWT) over long-lived static credentials
