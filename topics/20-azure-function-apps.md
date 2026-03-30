# 20. Azure Function Apps

## Overview
Azure Functions is a serverless compute platform — you write code, Azure manages the infrastructure. Functions scale automatically from zero, and you pay only for execution time (consumption plan).

---

## Hosting Plans

| Plan | Cold Start | Scale | Max Duration | Best For |
|---|---|---|---|---|
| **Consumption** | Yes (~1–3s) | 0 → 200 instances auto | 10 min | Infrequent/unpredictable traffic |
| **Premium (EP)** | No (pre-warmed) | 1 → 100 instances, VNET | Unlimited | Low-latency, VNet integration |
| **Dedicated (App Service)** | No | Manual/autoscale | Unlimited | Predictable load, shared infra cost |
| **Container Apps** | Configurable | Event-driven | Unlimited | Custom runtimes, microservices |

**Key decision driver**: If you need VNet integration + no cold starts → Premium. If cost matters more than latency → Consumption.

---

## Triggers

Triggers determine what starts a function. Each function has exactly one trigger.

```
HTTP trigger          → REST API / webhook endpoint
Timer trigger         → Cron-scheduled jobs (NCRONTAB format)
Service Bus trigger   → Process messages from queues/topics
Event Hub trigger     → High-throughput event stream processing
Blob trigger          → Fires when a blob is created/updated in Storage
Queue Storage trigger → Azure Storage Queue messages
Event Grid trigger    → React to Azure resource events
Cosmos DB trigger     → Change feed processing
```

### Timer Trigger — NCRONTAB format
```csharp
// Runs every day at 8am UTC
[Function("DailyReport")]
public async Task RunAsync(
    [TimerTrigger("0 0 8 * * *")] TimerInfo timer,
    ILogger log)
{
    log.LogInformation($"Daily report triggered at {DateTime.UtcNow}");
}
```

### HTTP Trigger
```csharp
[Function("GetOrder")]
public IActionResult Run(
    [HttpTrigger(AuthorizationLevel.Function, "get", Route = "orders/{id}")] HttpRequest req,
    string id)
{
    return new OkObjectResult(new { orderId = id, status = "pending" });
}
```

---

## Bindings

Bindings declaratively connect a function to other services — no SDK boilerplate needed.

```
Input bindings  → read data into the function
Output bindings → write data out from the function
```

```csharp
// Trigger: HTTP request
// Input binding: read a blob
// Output binding: write to a queue
[Function("ProcessOrder")]
[QueueOutput("orders-processed", Connection = "StorageConnection")]   // output binding
public string Run(
    [HttpTrigger(AuthorizationLevel.Function, "post")] HttpRequest req,
    [BlobInput("orders/{id}.json", Connection = "StorageConnection")] string orderJson)  // input binding
{
    // orderJson is already populated from blob storage
    return $"processed:{JsonSerializer.Deserialize<Order>(orderJson).Id}";
}
```

---

## Durable Functions

Durable Functions adds stateful orchestration on top of the serverless model using the event sourcing pattern — state is checkpointed to Azure Storage.

### Patterns

**Function Chaining** — sequential steps
```csharp
[Function("ChainedOrchestrator")]
public static async Task<string> RunOrchestrator(
    [OrchestrationTrigger] TaskOrchestrationContext context)
{
    var result1 = await context.CallActivityAsync<string>("Step1", null);
    var result2 = await context.CallActivityAsync<string>("Step2", result1);
    return result2;
}
```

**Fan-out / Fan-in** — parallel execution
```csharp
var tasks = items.Select(item =>
    context.CallActivityAsync<Result>("ProcessItem", item));
var results = await Task.WhenAll(tasks);  // wait for all parallel tasks
```

**Human Interaction / Approval** — wait for external event
```csharp
await context.CreateTimer(deadline, CancellationToken.None);
var approved = await context.WaitForExternalEvent<bool>("ApprovalResponse");
if (!approved) throw new InvalidOperationException("Request denied");
```

---

## Deployment Slots

Slots allow zero-downtime deployments and easy rollback.

```
Production slot  ←→  swap  ←→  Staging slot
```

```bash
# Deploy to staging slot
az functionapp deployment source config-zip \
  --resource-group rg-myapp \
  --name myfunctionapp \
  --slot staging \
  --src build.zip

# Warm up staging, run smoke tests...

# Swap staging → production (instant, no downtime)
az functionapp deployment slot swap \
  --resource-group rg-myapp \
  --name myfunctionapp \
  --slot staging \
  --target-slot production

# Rollback: swap back
az functionapp deployment slot swap \
  --resource-group rg-myapp \
  --name myfunctionapp \
  --slot production \
  --target-slot staging
```

**Slot-sticky settings**: Some app settings should NOT swap (e.g., connection strings pointing to production DB). Mark them as "deployment slot settings" so they stay with the slot.

---

## Configuration & Secrets

```bash
# Set app settings (plain config)
az functionapp config appsettings set \
  --name myfunctionapp \
  --resource-group rg-myapp \
  --settings "ENVIRONMENT=production" "MAX_BATCH_SIZE=100"

# Reference Key Vault secret (no value stored in Function App config)
az functionapp config appsettings set \
  --name myfunctionapp \
  --resource-group rg-myapp \
  --settings "DB_PASSWORD=@Microsoft.KeyVault(VaultName=myvault;SecretName=db-password)"
# Requires the Function App's managed identity to have Key Vault Secrets User role
```

---

## VNet Integration (Premium Plan)

```bash
# Enable regional VNet integration — outbound traffic routes through VNet
az functionapp vnet-integration add \
  --name myfunctionapp \
  --resource-group rg-myapp \
  --vnet vnet-spoke \
  --subnet subnet-functions

# Route ALL outbound traffic through VNet (including internet)
az functionapp config appsettings set \
  --name myfunctionapp \
  --resource-group rg-myapp \
  --settings "WEBSITE_VNET_ROUTE_ALL=1"
```

---

## Monitoring

```bash
# Stream live logs
func azure functionapp logstream myfunctionapp

# Query Application Insights (KQL)
# Failed executions in last hour:
requests
| where timestamp > ago(1h)
| where success == false
| summarize count() by operation_Name, resultCode
| order by count_ desc

# Function execution duration P95:
customMetrics
| where name == "FunctionExecutionTimeMs"
| summarize percentile(value, 95) by bin(timestamp, 5m), tostring(customDimensions.FunctionName)
```

---

## Terraform Example

```hcl
resource "azurerm_linux_function_app" "api" {
  name                       = "func-myapp-${var.environment}"
  resource_group_name        = azurerm_resource_group.main.name
  location                   = var.location
  storage_account_name       = azurerm_storage_account.functions.name
  storage_account_access_key = azurerm_storage_account.functions.primary_access_key
  service_plan_id            = azurerm_service_plan.premium.id

  identity {
    type = "SystemAssigned"   # enables managed identity for Key Vault / Storage access
  }

  site_config {
    application_stack {
      dotnet_version              = "8.0"
      use_dotnet_isolated_runtime = true
    }
    application_insights_key               = azurerm_application_insights.main.instrumentation_key
    application_insights_connection_string = azurerm_application_insights.main.connection_string
  }

  app_settings = {
    "ENVIRONMENT"   = var.environment
    "SERVICE_BUS_CONNECTION" = "@Microsoft.KeyVault(VaultName=${azurerm_key_vault.main.name};SecretName=servicebus-conn)"
  }

  lifecycle {
    ignore_changes = [app_settings["WEBSITE_RUN_FROM_PACKAGE"]]
    # WEBSITE_RUN_FROM_PACKAGE is set by deployment tooling, not Terraform
  }
}
```

---

## Common Interview Questions

<details>
<summary>What is the difference between the Consumption and Premium hosting plans?</summary>

**Consumption**: Pay-per-execution, scales from zero, cold starts on first invocation (~1–3 seconds), max execution time 10 minutes, no VNet integration. Best for infrequent or unpredictable workloads where cost optimisation matters more than latency.

**Premium (Elastic Premium)**: Pre-warmed instances eliminate cold starts, VNet integration available, unlimited execution duration, scales from a minimum of 1 instance (always warm). Higher baseline cost but predictable latency. Required when: you need VNet integration (to reach private endpoints, databases on private subnets), you can't tolerate cold starts (user-facing APIs), or execution exceeds 10 minutes.

**Key insight for interviews**: The choice is almost always framed around cold starts + VNet integration. If neither matters, Consumption wins on cost.
</details>

<details>
<summary>How do you pass secrets to a Function App securely?</summary>

Three options in order of preference:

1. **Key Vault references** (best): Store the secret in Key Vault. In Function App settings, reference it as `@Microsoft.KeyVault(VaultName=myvault;SecretName=my-secret)`. Azure resolves the reference at runtime using the Function App's managed identity. No secret value ever touches the Function App configuration layer.

2. **Managed Identity + SDK**: Grant the Function App's managed identity direct access to the resource (e.g., Storage Blob Data Reader on a storage account). Use `DefaultAzureCredential` in code — no connection strings at all.

3. **App settings directly** (acceptable for non-sensitive config, not secrets): Values are encrypted at rest but visible in the portal to anyone with Contributor access.

Never hardcode secrets in code or `local.settings.json` committed to VCS.
</details>

<details>
<summary>What are Durable Functions and when would you use them?</summary>

Durable Functions is an extension that adds **stateful orchestration** to the serverless model. It uses the event sourcing pattern — every step's input/output is checkpointed to Azure Storage, so the orchestration can resume after a crash or restart without rerunning completed steps.

**When to use:**
- **Long-running workflows** that exceed the 10-minute consumption plan limit (e.g., order processing pipeline, document approval flow)
- **Fan-out/fan-in** — dispatch 1,000 parallel tasks and wait for all results (without managing queues manually)
- **Human interaction** — pause a workflow and wait for an external event (approval email response, webhook callback) for hours or days
- **Stateful workflows** — multi-step processes where each step depends on the previous

**When NOT to use**: Simple request/response APIs, short-lived operations, or cases where a simple queue-triggered function handles the use case.
</details>

<details>
<summary>How do deployment slots work and why are they useful?</summary>

Each Function App (Premium/Dedicated) can have multiple named slots (e.g., `staging`, `canary`) that run as separate instances with their own URL and settings. A **swap** exchanges the content and most settings between two slots instantly — it's a pointer swap at the platform level, not a redeployment.

**Zero-downtime deployment flow:**
1. Deploy new version to `staging` slot
2. Warm up staging — run smoke tests, let instances pre-load caches
3. Swap `staging` ↔ `production` — instant, no downtime, old production is now in staging
4. If something is wrong: swap back immediately (rollback in seconds)

**Slot-sticky settings**: Connection strings or settings that should NOT swap (e.g., DB connection string pointing to the production database) are marked as "deployment slot settings" — they stay with their slot through swaps. This prevents the staging slot from accidentally pointing at production data.
</details>
