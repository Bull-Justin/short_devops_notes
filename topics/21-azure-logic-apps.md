# 21. Azure Logic Apps

## Overview
Logic Apps is a low-code/no-code workflow automation platform. You build workflows visually (or in JSON) by connecting **triggers** and **actions** from a library of 400+ connectors (Office 365, Salesforce, SAP, databases, HTTP, Service Bus, etc.).

---

## Standard vs. Consumption

| | Consumption | Standard |
|---|---|---|
| Hosting | Multi-tenant (shared) | Single-tenant (dedicated) |
| Pricing | Per action execution | Per vCPU/hour (like Functions Premium) |
| VNet integration | No | Yes |
| Stateful workflows | Yes | Yes |
| Stateless workflows | No | Yes (faster, no storage checkpointing) |
| Private endpoint | No | Yes |
| Built-in connectors | Managed only | Built-in (in-process, faster) + managed |
| Dev tools | Portal only | Portal + VS Code + Azure CLI |

**When to choose Standard**: VNet integration needed, cost predictability at high volume, local dev/test workflow, stateless workflows for low-latency.

---

## Core Concepts

### Triggers
Every workflow starts with exactly one trigger:
- **Recurrence** — scheduled (cron-like)
- **HTTP Request** — webhook/REST endpoint
- **Service Bus / Event Hub** — message-driven
- **When a file is created** (SharePoint, OneDrive, Blob)
- **When an email arrives** (Office 365, Outlook)
- **HTTP polling** — Logic App polls an endpoint on an interval

### Actions
Steps that execute after the trigger fires:
- HTTP calls, condition branches, loops (for-each, until), switch
- Parse JSON, compose, select, filter array
- Connector actions (send email, create Teams message, insert SQL row)

### Expressions
Logic Apps uses a functional expression language:
```
@{triggerBody()?['orderId']}               → read from trigger payload
@{utcNow()}                                → current UTC timestamp
@{concat('Order-', variables('orderId'))}  → string concat
@{if(equals(body('GetStatus'), 'failed'), 'FAILED', 'OK')}
@{length(body('ListItems')?['value'])}     → array length
```

---

## Common Workflow Patterns

### HTTP Webhook — process an incoming event
```json
{
  "triggers": {
    "manual": {
      "type": "Request",
      "kind": "Http",
      "inputs": {
        "schema": {
          "type": "object",
          "properties": {
            "orderId": { "type": "string" },
            "amount":  { "type": "number" }
          }
        }
      }
    }
  },
  "actions": {
    "Condition_High_Value": {
      "type": "If",
      "expression": {
        "greater": ["@triggerBody()?['amount']", 10000]
      },
      "actions": {
        "Send_Approval_Email": {
          "type": "ApiConnection",
          "inputs": {
            "host": { "connection": { "name": "@parameters('$connections')['office365']['connectionId']" } },
            "method": "post",
            "path": "/v2/Mail",
            "body": {
              "To": "finance@company.com",
              "Subject": "High-value order requires approval",
              "Body": "Order @{triggerBody()?['orderId']} for $@{triggerBody()?['amount']}"
            }
          }
        }
      }
    }
  }
}
```

### Scheduled job — poll an API and process results
```json
{
  "triggers": {
    "Recurrence": {
      "type": "Recurrence",
      "recurrence": {
        "frequency": "Hour",
        "interval": 1
      }
    }
  },
  "actions": {
    "HTTP_GetOrders": {
      "type": "Http",
      "inputs": {
        "method": "GET",
        "uri": "https://api.internal/orders/pending",
        "authentication": {
          "type": "ManagedServiceIdentity",
          "audience": "https://management.azure.com/"
        }
      }
    },
    "For_each_order": {
      "type": "Foreach",
      "foreach": "@body('HTTP_GetOrders')?['orders']",
      "actions": {
        "Process_Order": {
          "type": "Http",
          "inputs": {
            "method": "POST",
            "uri": "https://api.internal/orders/@{items('For_each_order')?['id']}/process"
          }
        }
      }
    }
  }
}
```

---

## Error Handling

### Run After configuration
Control what happens when a previous action fails:
```json
"Send_Failure_Alert": {
  "type": "Http",
  "runAfter": {
    "Process_Order": ["Failed", "TimedOut", "Skipped"]
  }
}
```

### Retry policy
```json
"HTTP_CallExternalAPI": {
  "type": "Http",
  "inputs": { "method": "POST", "uri": "..." },
  "retryPolicy": {
    "type": "exponential",
    "count": 4,
    "interval": "PT5S",    // 5 second base, doubles each retry
    "minimumInterval": "PT5S",
    "maximumInterval": "PT1H"
  }
}
```

### Scope blocks for try/catch
```json
"Try_Block": {
  "type": "Scope",
  "actions": { ... }
},
"Catch_Block": {
  "type": "Scope",
  "runAfter": { "Try_Block": ["Failed"] },
  "actions": {
    "Log_Error": { ... },
    "Send_Alert": { ... }
  }
}
```

---

## Managed Identity Authentication

Logic Apps Standard supports system-assigned and user-assigned managed identities. Use them instead of stored credentials for all Azure service connections:

```json
"HTTP_Call_Internal_API": {
  "type": "Http",
  "inputs": {
    "method": "GET",
    "uri": "https://myapi.internal/data",
    "authentication": {
      "type": "ManagedServiceIdentity",
      "audience": "api://my-app-registration-client-id"
    }
  }
}
```

```bash
# Grant the Logic App's managed identity access to a Service Bus namespace
az role assignment create \
  --role "Azure Service Bus Data Receiver" \
  --assignee <logic-app-principal-id> \
  --scope /subscriptions/.../resourceGroups/.../providers/Microsoft.ServiceBus/namespaces/mybus
```

---

## Terraform Example

```hcl
resource "azurerm_logic_app_standard" "workflow" {
  name                       = "logic-${var.app_name}-${var.environment}"
  resource_group_name        = azurerm_resource_group.main.name
  location                   = var.location
  app_service_plan_id        = azurerm_service_plan.logic.id
  storage_account_name       = azurerm_storage_account.logic.name
  storage_account_access_key = azurerm_storage_account.logic.primary_access_key

  identity {
    type = "SystemAssigned"
  }

  app_settings = {
    "FUNCTIONS_WORKER_RUNTIME"     = "node"
    "WEBSITE_NODE_DEFAULT_VERSION" = "~18"
    "ServiceBusConnection__fullyQualifiedNamespace" = "${azurerm_servicebus_namespace.main.name}.servicebus.windows.net"
    # Using managed identity connection — no connection string with keys
  }

  site_config {
    vnet_route_all_enabled = true   # route all outbound traffic through VNet
  }
}
```

---

## Monitoring & Diagnostics

```bash
# View run history
az logic workflow run list \
  --resource-group rg-myapp \
  --name my-logic-app \
  --query "[].{id:name, status:status, startTime:startTime}" \
  -o table

# View details of a failed run
az logic workflow run show \
  --resource-group rg-myapp \
  --name my-logic-app \
  --run-name <run-id>

# View action-level details
az logic workflow run action list \
  --resource-group rg-myapp \
  --name my-logic-app \
  --run-name <run-id>
```

KQL in Log Analytics:
```kql
// Failed Logic App runs in last 24h
AzureDiagnostics
| where ResourceType == "WORKFLOWS/RUNS"
| where status_s == "Failed"
| where TimeGenerated > ago(24h)
| project TimeGenerated, resource_workflowName_s, status_s, error_message_s
| order by TimeGenerated desc
```

---

## Common Interview Questions

<details>
<summary>What is the difference between Logic Apps Consumption and Standard?</summary>

**Consumption (multi-tenant):**
- Runs on shared Microsoft infrastructure
- Billed per action execution (~$0.000025/action)
- No VNet integration — cannot reach private endpoints
- Only managed API connectors
- Good for: simple integration workflows, low-volume, quick prototyping

**Standard (single-tenant):**
- Runs on dedicated App Service infrastructure (like Functions Premium)
- Billed per vCPU-hour regardless of executions
- Full VNet integration — can reach private databases, APIs on private subnets
- Built-in connectors run in-process (faster, no extra charge per execution)
- Stateless workflow mode — no Storage checkpointing, lower latency
- Local development with VS Code extension
- Good for: enterprise workloads, VNet-integrated workflows, high-volume automation

The decision almost always comes down to: **Does the workflow need to reach private resources?** → Standard. Otherwise → Consumption.
</details>

<details>
<summary>How do you handle errors and retries in Logic Apps?</summary>

Three layers of error handling:

1. **Retry policy on individual actions**: Configure `retryPolicy` (fixed, exponential, or none) on any HTTP or connector action. Exponential backoff is the default for transient failures.

2. **`runAfter` conditions**: Control which prior action statuses cause a downstream action to execute. Setting `runAfter: ["Failed", "TimedOut"]` creates a catch-block equivalent — the action only runs if the preceding one failed.

3. **Scope blocks as try/catch**: Wrap a group of actions in a `Scope`. Add a second scope with `runAfter: { "Try_Scope": ["Failed"] }` as the catch block. This gives you structured error handling across multiple steps — log the error, send an alert, write to a dead-letter queue.

For idempotency: ensure actions inside retry loops are safe to repeat (use upsert not insert, use idempotency keys on HTTP calls).
</details>

<details>
<summary>When would you choose Logic Apps over Azure Functions?</summary>

**Choose Logic Apps when:**
- The workflow is primarily connecting existing services (email, Office 365, Salesforce, SAP) via pre-built connectors
- Non-developers need to maintain or modify the workflow (visual designer)
- You need a quick integration with minimal custom code
- Long-running human-in-the-loop workflows (wait for email approval)

**Choose Functions when:**
- Significant custom business logic that would be messy in expression language
- Complex data transformation (parsing custom formats, cryptography)
- Performance-sensitive code where function startup time matters
- Strong typing and IDE support are important (large team, complex codebase)
- You want full control over execution environment and dependencies

**Hybrid pattern**: Logic Apps orchestrates the overall workflow (when to trigger, routing between steps), and calls Azure Functions for steps requiring real code. This is common in enterprise integration — Logic App as the integration backbone, Functions for compute-heavy steps.
</details>
