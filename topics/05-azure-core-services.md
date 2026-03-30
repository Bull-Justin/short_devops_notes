# 5. Azure Core Services

## Identity & Access
- Azure AD / Entra ID: tenants, directories, B2B vs. B2C
- RBAC: management plane vs. data plane, built-in roles, custom roles
- Managed Identities: system-assigned vs. user-assigned
- Conditional Access policies
- Privileged Identity Management (PIM) — JIT access

## Compute
- VMs: availability sets vs. availability zones vs. scale sets (VMSS)
- Azure Kubernetes Service (AKS) — covered in [08-kubernetes.md](08-kubernetes.md)
- App Service plans: Free/Shared/Basic/Standard/Premium/Isolated (ASE)
- Azure Functions: consumption plan vs. premium plan vs. dedicated
- Container Instances (ACI) — serverless containers

## Storage
- Blob storage: tiers (Hot/Cool/Archive), lifecycle management, versioning
- Azure Files: SMB/NFS, Azure File Sync
- Managed disks: Standard HDD/SSD, Premium SSD, Ultra Disk
- Storage account redundancy: LRS, ZRS, GRS, GZRS, RA-GRS

## Key Vault
- Secrets, Keys (RSA/EC), Certificates
- Soft delete, purge protection
- Access policies vs. RBAC
- Key Vault Firewall and private endpoint integration

## Resource Organization
- Management groups → Subscriptions → Resource groups → Resources
- Azure Policy: audit, deny, deployIfNotExists, modify effects
- Blueprints (deprecated) / Azure Landing Zones

## Common Interview Questions
- What is the difference between a system-assigned and user-assigned managed identity?
- How do you restrict a storage account to only allow traffic from specific VNets?
- Explain the Azure resource hierarchy and how policies cascade.
- How would you grant a VM access to Key Vault without storing credentials?
