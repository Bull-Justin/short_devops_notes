# 28. Disaster Recovery & Business Continuity

## Overview

Disaster Recovery (DR) is the process of restoring services after a failure. Business Continuity (BC) is the broader strategy to keep the business operating during and after a disaster. In cloud DevOps, DR is a design discipline, not a backup checkbox.

---

## Core Concepts

### RTO and RPO

| Metric | Definition | Example |
|---|---|---|
| **RTO** (Recovery Time Objective) | Maximum acceptable downtime | "We must be back online within 4 hours" |
| **RPO** (Recovery Point Objective) | Maximum acceptable data loss | "We can lose at most 1 hour of transactions" |
| **RTA** (Recovery Time Actual) | How long recovery actually took | Measured during DR test |

```
Disaster occurs
      |
      |<----------- RTO ----------->|
      |                             |
   [failure]              [service restored]
      |
      |<-- RPO -->|
      |           |
   [last backup] [failure]    = data loss window
```

**Designing toward RTO/RPO:**
- RPO 0 = synchronous replication (expensive, adds latency)
- RPO minutes = async replication or point-in-time backups
- RTO minutes = active-active multi-region (expensive)
- RTO hours = active-passive with automated failover
- RTO days = cold backup restore (cheap but slow)

---

## DR Tiers

| Tier | Strategy | RTO | RPO | Cost |
|---|---|---|---|---|
| **Active-Active** | Traffic served from 2+ regions simultaneously | Seconds (traffic reroute) | Near-zero | Highest |
| **Active-Passive (Warm)** | Standby region running but not serving traffic | Minutes | Minutes | High |
| **Active-Passive (Cold)** | Standby infrastructure provisioned but off | Hours | Hours | Medium |
| **Backup & Restore** | Restore from backup on new infrastructure | Hours-Days | Hours-Days | Lowest |

---

## Azure DR Services

### Azure Site Recovery (ASR)

ASR replicates VMs and physical servers to a secondary Azure region. On failover, replicated VMs boot in the DR region.

```bash
# Enable replication for a VM (Azure CLI)
az site-recovery protected-item create \
  --resource-group rg-prod \
  --vault-name myrecoveryvault \
  --fabric-name primary-fabric \
  --protection-container-name primary-container \
  --replicated-protected-item-name myvm-replication \
  --policy-id /subscriptions/.../replicationPolicies/24-hour-policy \
  --recoverable-vm myvm
```

**Key ASR concepts:**
- **Recovery vault**: Container for ASR + Azure Backup configuration
- **Replication policy**: RPO threshold (minimum 30 seconds for Hyper-V, 5 minutes for VMware/Azure)
- **Test failover**: Validate DR plan without affecting production (runs in isolated VNet)
- **Failover**: Actually cut over to DR region
- **Failback**: After production region is restored, replicate changes back and switch back

### Azure Backup

```bash
# Create Recovery Services vault
az backup vault create \
  --resource-group rg-backup \
  --name mybackupvault \
  --location eastus

# Enable backup for a VM
az backup protection enable-for-vm \
  --resource-group rg-prod \
  --vault-name mybackupvault \
  --vm myvm \
  --policy-name DefaultPolicy

# Trigger on-demand backup
az backup protection backup-now \
  --resource-group rg-prod \
  --vault-name mybackupvault \
  --container-name myvm \
  --item-name myvm \
  --backup-management-type AzureIaasVM \
  --retain-until 30-01-2027

# List restore points
az backup recoverypoint list \
  --resource-group rg-prod \
  --vault-name mybackupvault \
  --container-name myvm \
  --item-name myvm \
  --backup-management-type AzureIaasVM
```

---

## Database DR

### Azure SQL / Managed Instance

```hcl
# Active Geo-Replication - secondary is readable, near-zero RPO
resource "azurerm_sql_database" "primary" {
  name                = "orders-db"
  resource_group_name = azurerm_resource_group.primary.name
  server_name         = azurerm_sql_server.primary.name
  edition             = "Premium"
}

resource "azurerm_sql_database" "secondary" {
  name                = "orders-db"
  resource_group_name = azurerm_resource_group.secondary.name
  server_name         = azurerm_sql_server.secondary.name
  create_mode         = "OnlineSecondary"
  source_database_id  = azurerm_sql_database.primary.id
}

# Auto-Failover Group - automatic DNS failover, no connection string change needed
resource "azurerm_sql_failover_group" "orders" {
  name                = "orders-failover-group"
  resource_group_name = azurerm_resource_group.primary.name
  server_name         = azurerm_sql_server.primary.name
  databases           = [azurerm_sql_database.primary.id]

  partner_servers {
    id = azurerm_sql_server.secondary.id
  }

  read_write_endpoint_failover_policy {
    mode          = "Automatic"
    grace_minutes = 60   # failover if primary unreachable for 60 minutes
  }
}
```

**Failover Group DNS**: Applications connect to `<failover-group>.database.windows.net` - this DNS name always points to the current primary. No connection string changes needed on failover.

### Azure Cosmos DB

```hcl
resource "azurerm_cosmosdb_account" "main" {
  name                = "mycosmosdb"
  resource_group_name = azurerm_resource_group.main.name
  location            = "eastus"
  offer_type          = "Standard"
  kind                = "GlobalDocumentDB"

  consistency_policy {
    consistency_level = "Session"
    # Strong: zero data loss, synchronous, highest latency
    # Bounded Staleness: configurable lag, good balance
    # Session: default, per-session consistency
    # Consistent Prefix: no out-of-order reads
    # Eventual: lowest latency, most data loss risk
  }

  # Multi-region writes (active-active) - RPO ~0
  geo_location {
    location          = "eastus"
    failover_priority = 0   # primary
    zone_redundant    = true
  }

  geo_location {
    location          = "westus"
    failover_priority = 1   # secondary
    zone_redundant    = true
  }

  automatic_failover_enabled         = true
  multiple_write_locations_enabled   = true   # both regions accept writes
}
```

---

## Kubernetes DR

### Velero - Cluster backup and restore

```bash
# Install Velero with Azure Blob backend
velero install \
  --provider azure \
  --plugins velero/velero-plugin-for-microsoft-azure:v1.7.0 \
  --bucket velero-backups \
  --secret-file ./credentials-velero \
  --backup-location-config resourceGroup=rg-backup,storageAccount=velerobackups,subscriptionId=$SUB_ID

# Create a backup
velero backup create prod-backup --include-namespaces orders,payments

# Schedule daily backups
velero schedule create daily-backup \
  --schedule="0 1 * * *" \
  --include-namespaces orders,payments \
  --ttl 720h    # retain for 30 days

# Restore into a different cluster
velero restore create --from-backup prod-backup

# Check backup status
velero backup describe prod-backup
velero backup logs prod-backup
```

### Multi-region AKS strategy

```
Active-Active:
  - Two AKS clusters in different regions
  - Azure Front Door distributes traffic across both
  - Shared state in geo-replicated database / Cosmos DB
  - Requires application to handle split-brain scenarios

Active-Passive:
  - Primary cluster serves all traffic
  - Secondary cluster scaled down (node count 0)
  - Azure Traffic Manager health probe on primary endpoint
  - On failure: Traffic Manager routes to secondary, scale up secondary
  - Velero backup from primary restored to secondary beforehand
```

---

## Chaos Engineering

Test your DR plan by deliberately injecting failures before a real disaster does.

### Azure Chaos Studio

```hcl
resource "azurerm_chaos_studio_experiment" "vm_shutdown" {
  name                = "vm-shutdown-test"
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location

  identity {
    type = "SystemAssigned"
  }

  steps {
    branch {
      actions {
        action_id = "/providers/Microsoft.Chaos/locations/eastus/targetTypes/Microsoft-VirtualMachine/capabilityTypes/Shutdown-1.0"
        target {
          id        = azurerm_virtual_machine.app.id
          type      = "ChaosTarget"
          selector  = "web-servers"
        }
        parameters = {
          abruptShutdown = "false"
        }
        duration = "PT10M"   # 10 minute shutdown
      }
    }
  }
}
```

**Chaos Engineering principles:**
1. Define steady-state (normal behavior metrics)
2. Hypothesize the system will maintain steady-state during the experiment
3. Introduce failure (kill a node, slow network, corrupt dependency)
4. Compare actual vs. steady-state
5. Fix any gaps, document findings

**Game days**: Scheduled exercises where the team practices the DR runbook under realistic conditions. Validates the runbook, measures actual RTA vs. target RTO, identifies gaps in tooling and team knowledge.

---

## DR Runbook Template

```markdown
# Service: Orders API DR Runbook

## Trigger Criteria
- Primary region (East US) Azure portal shows region outage
- Orders API health checks failing for > 15 minutes from all monitoring locations
- PagerDuty incident P1 raised by on-call

## RTO Target: 30 minutes
## RPO Target: 5 minutes

## Failover Steps

### 1. Confirm outage (5 min)
- [ ] Check Azure Status: status.azure.com
- [ ] Confirm database replication lag: Azure Portal > SQL Failover Group > Replication lag
- [ ] Confirm secondary region is healthy

### 2. Database failover (5 min)
- [ ] Initiate SQL Failover Group manual failover:
      az sql failover-group set-primary --name orders-failover-group \
        --resource-group rg-prod-westus --server orders-sql-westus
- [ ] Verify secondary is now accepting writes

### 3. Scale up secondary AKS cluster (10 min)
- [ ] kubectl config use-context aks-prod-westus
- [ ] kubectl scale deployment orders-api --replicas=10 -n orders
- [ ] Verify pods are running: kubectl get pods -n orders

### 4. Traffic failover (5 min)
- [ ] Azure Traffic Manager: manually override endpoint to westus
      az network traffic-manager endpoint update \
        --name eastus-endpoint --profile-name orders-tm \
        --resource-group rg-prod --type azureEndpoints \
        --endpoint-status Disabled
- [ ] Verify DNS propagation: dig orders.example.com

### 5. Validate (5 min)
- [ ] Run smoke tests against secondary endpoint
- [ ] Confirm error rates normal in Datadog
- [ ] Notify stakeholders

## Failback (after primary region restored)
- [ ] Verify primary region healthy
- [ ] Re-enable replication from secondary back to primary
- [ ] Wait for replication to catch up (check lag = 0)
- [ ] Reverse traffic failover
- [ ] Scale down secondary cluster
```

---

## Common Interview Questions

<details>
<summary>What is the difference between RTO and RPO and how do you design toward them?</summary>

**RPO (Recovery Point Objective)** is the maximum amount of data loss acceptable - measured in time. An RPO of 1 hour means you can lose up to 1 hour of data. It determines your backup/replication frequency.

**RTO (Recovery Time Objective)** is the maximum acceptable downtime. An RTO of 4 hours means the service must be restored within 4 hours of a disaster. It determines your failover infrastructure investment.

**Design choices:**
- RPO near-zero requires synchronous replication (data written to both regions before acknowledging to the client). Adds latency. Use for financial transactions.
- RPO minutes uses async replication (Cosmos DB, Azure SQL geo-replication, ASR). Low overhead.
- RTO near-zero requires active-active with traffic immediately rerouting (Azure Front Door, Traffic Manager). Both regions serve production traffic.
- RTO hours uses active-passive with pre-provisioned standby that you warm up during failover.
- RTO days means you're relying on backup restore - only acceptable for non-critical systems.

Cost scales with ambition: active-active with near-zero RPO/RTO can cost 2-3x a single-region deployment. Always get business sign-off on the cost of the RTO/RPO they're asking for.
</details>

<details>
<summary>How do you test a DR plan without affecting production?</summary>

You must test DR regularly - untested DR plans fail when you need them most.

**Methods:**

1. **Tabletop exercise**: Walk through the runbook verbally as a team. Identify gaps in documentation, unclear ownership, missing access. Low risk, low value - good starting point.

2. **Test failover (ASR)**: Azure Site Recovery supports test failover into an isolated VNet. The primary region continues serving traffic. You validate that the DR environment boots and works correctly without affecting production.

3. **Velero restore test**: Restore a Kubernetes namespace backup into a separate test cluster. Validate that the application starts correctly with the restored data.

4. **Chaos Engineering game day**: Deliberately kill a component in production during low-traffic hours. Measure whether the system handles it gracefully and whether your runbook works. This is the highest-value test.

**Key principle**: Measure your RTA (Recovery Time Actual) during every test. If RTA > RTO, you have a gap to fix. If RTA keeps growing as your system gets more complex, your DR plan isn't keeping up with your architecture.
</details>
