# Exercise: Remote State with Locking — Simulate a Concurrent Apply

## Setup

```bash
# 1. Create storage account for state (one-time)
RANDOM_SUFFIX=$RANDOM
STORAGE_ACCOUNT="tfstate${RANDOM_SUFFIX}"
az group create -n rg-tfstate -l eastus
az storage account create \
  -n "$STORAGE_ACCOUNT" \
  -g rg-tfstate \
  --sku Standard_LRS \
  --min-tls-version TLS1_2 \
  --allow-blob-public-access false
az storage container create -n tfstate --account-name "$STORAGE_ACCOUNT"
echo "Storage account: $STORAGE_ACCOUNT"

# 2. Update backend.tf with the storage account name, then:
terraform init
terraform apply -auto-approve
```

## Simulate a Concurrent Apply (State Lock Collision)

Azure Blob Storage implements state locking using **blob leases**. When `terraform apply` starts, it acquires an exclusive lease on the `.tfstate` blob. Any second apply that tries to acquire the same lease is blocked until the first completes or the lease expires.

### Terminal 1 — Start a slow apply
```bash
# Add a slow resource or use a sleep null_resource to make the apply take time
terraform apply -auto-approve &
APPLY_PID=$!
echo "Apply PID: $APPLY_PID"
```

### Terminal 2 — Try a concurrent apply immediately
```bash
terraform apply -auto-approve
# Expected output:
# ╷
# │ Error: Error acquiring the state lock
# │
# │ Error message: state blob is already locked
# │ Lock Info:
# │   ID:        <lock-id>
# │   Path:      tfstate/hub-spoke/dev.tfstate
# │   Operation: OperationTypeApply
# │   Who:       user@hostname
# │   Version:   1.x.x
# │   Created:   2026-03-30 ...
# ╵
```

The second apply fails immediately with a clear error — it does NOT corrupt state.

## Inspect the Lock in Azure

```bash
# Show the blob lease status
az storage blob show \
  --container-name tfstate \
  --name "hub-spoke/dev.tfstate" \
  --account-name "$STORAGE_ACCOUNT" \
  --query "properties.lease" \
  -o json
# Output: {"duration": "infinite", "state": "leased", "status": "locked"}
```

## Force-Unlock (Emergency Use Only)

If an apply was interrupted (e.g., laptop died mid-apply) and left a stale lock:

```bash
# Get the Lock ID from the error message or state file
terraform force-unlock <lock-id>
# Requires confirmation — type 'yes'
```

> **Warning**: Only force-unlock if you are certain no other apply is running. Force-unlocking while another apply is in progress can corrupt state.

## Separate State by Environment

Best practice: never share state between environments. Use different state keys:

```hcl
# dev
key = "hub-spoke/dev.tfstate"

# staging
key = "hub-spoke/staging.tfstate"

# prod
key = "hub-spoke/prod.tfstate"
```

Or use Terraform workspaces:
```bash
terraform workspace new staging
terraform workspace select staging
terraform apply  # uses hub-spoke/staging.tfstate automatically
```
