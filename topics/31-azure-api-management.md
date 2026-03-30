# 31. Azure API Management (APIM)

## Overview

Azure API Management is a fully managed API gateway. It sits in front of your backend APIs and provides: authentication, rate limiting, transformation, caching, developer portal, and observability - without changing your backend code.

```
Client --> [APIM Gateway] --> Backend API
              |
         [Policies: auth, rate limit, transform, cache]
         [Developer Portal]
         [Analytics]
```

---

## Core Concepts

| Concept | Description |
|---|---|
| **API** | Represents a backend service - has operations (endpoints) |
| **Product** | Groups APIs together with a subscription policy. Developers subscribe to Products. |
| **Subscription** | A key that grants access to a Product |
| **Policy** | XML or expression-based rules applied at gateway, API, operation, or product scope |
| **Backend** | The actual upstream service URL |
| **Named value** | Key-value store for secrets/config referenced in policies |

---

## Terraform - Create APIM Instance

```hcl
resource "azurerm_api_management" "main" {
  name                = "apim-${var.app_name}-${var.environment}"
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  publisher_name      = "My Company"
  publisher_email     = "api-team@company.com"
  sku_name            = "Standard_1"   # Developer (no SLA), Basic, Standard, Premium

  identity {
    type = "SystemAssigned"   # for Key Vault access
  }

  # VNet integration (Premium SKU only for full internal mode)
  virtual_network_type = "External"   # External = public IP + VNet integration
  virtual_network_configuration {
    subnet_id = azurerm_subnet.apim.id
  }
}

resource "azurerm_api_management_api" "orders" {
  name                = "orders-api"
  resource_group_name = azurerm_resource_group.main.name
  api_management_name = azurerm_api_management.main.name
  revision            = "1"
  display_name        = "Orders API"
  path                = "orders"
  protocols           = ["https"]
  subscription_required = true

  import {
    content_format = "openapi+json-link"
    content_value  = "https://raw.githubusercontent.com/myorg/orders-api/main/openapi.json"
  }
}

resource "azurerm_api_management_backend" "orders" {
  name                = "orders-backend"
  resource_group_name = azurerm_resource_group.main.name
  api_management_name = azurerm_api_management.main.name
  protocol            = "http"
  url                 = "https://orders-api.internal.example.com"

  tls {
    validate_certificate_chain = true
    validate_certificate_name  = true
  }
}
```

---

## Policies

Policies are the core of APIM. They are XML snippets that execute at four points:

```xml
<policies>
  <inbound>
    <!-- executes when request arrives at gateway, before forwarding to backend -->
  </inbound>
  <backend>
    <!-- executes when forwarding to backend -->
  </backend>
  <outbound>
    <!-- executes on response from backend, before returning to client -->
  </outbound>
  <on-error>
    <!-- executes on any error in the policy pipeline -->
  </on-error>
</policies>
```

### Authentication - Validate JWT

```xml
<inbound>
  <validate-jwt header-name="Authorization" failed-validation-httpcode="401"
                failed-validation-error-message="Unauthorized">
    <openid-config url="https://login.microsoftonline.com/{tenant-id}/v2.0/.well-known/openid-configuration" />
    <required-claims>
      <claim name="aud">
        <value>api://orders-api-client-id</value>
      </claim>
    </required-claims>
  </validate-jwt>
  <base />
</inbound>
```

### Rate Limiting

```xml
<inbound>
  <!-- Rate limit by subscription key: 100 calls per 60 seconds -->
  <rate-limit calls="100" renewal-period="60" />

  <!-- Rate limit by IP address: 50 calls per 60 seconds per IP -->
  <rate-limit-by-key calls="50" renewal-period="60"
                     counter-key="@(context.Request.IpAddress)" />

  <!-- Quota: 10,000 calls per month per subscription -->
  <quota calls="10000" renewal-period="2592000" />
  <base />
</inbound>
```

### Request / Response Transformation

```xml
<inbound>
  <!-- Add a header before forwarding to backend -->
  <set-header name="X-Internal-Request" exists-action="override">
    <value>true</value>
  </set-header>

  <!-- Remove a header the client sent -->
  <set-header name="X-Forwarded-For" exists-action="delete" />

  <!-- Rewrite URL path -->
  <rewrite-uri template="/v2/orders/{order-id}" copy-unmatched-params="true" />
  <base />
</inbound>

<outbound>
  <!-- Remove internal headers from response -->
  <set-header name="X-Internal-Server" exists-action="delete" />

  <!-- Modify JSON response body -->
  <find-and-replace from="internal-id" to="id" />
  <base />
</outbound>
```

### Caching

```xml
<inbound>
  <!-- Cache GET responses for 300 seconds, vary by query string -->
  <cache-lookup vary-by-developer="false" vary-by-developer-groups="false">
    <vary-by-query-parameter>status</vary-by-query-parameter>
    <vary-by-query-parameter>page</vary-by-query-parameter>
  </cache-lookup>
  <base />
</inbound>
<outbound>
  <cache-store duration="300" />
  <base />
</outbound>
```

### Mock Response (useful for frontend teams during backend development)

```xml
<inbound>
  <mock-response status-code="200" content-type="application/json" />
</inbound>
```

### Backend Circuit Breaker

```xml
<backend>
  <retry condition="@(context.Response.StatusCode >= 500)" count="3"
         interval="2" delta="2" max-interval="10" first-fast-retry="false">
    <forward-request />
  </retry>
</backend>
```

---

## Products and Subscriptions

```hcl
# Product - groups APIs with access policy
resource "azurerm_api_management_product" "public_api" {
  product_id            = "public-api"
  api_management_name   = azurerm_api_management.main.name
  resource_group_name   = azurerm_resource_group.main.name
  display_name          = "Public API"
  subscription_required = true
  approval_required     = false
  published             = true
  subscriptions_limit   = 5   # max subscriptions per user
}

resource "azurerm_api_management_product_api" "orders_in_public" {
  api_name            = azurerm_api_management_api.orders.name
  product_id          = azurerm_api_management_product.public_api.product_id
  api_management_name = azurerm_api_management.main.name
  resource_group_name = azurerm_resource_group.main.name
}
```

---

## Named Values (Secrets)

Store secrets in APIM Named Values, backed by Key Vault:

```hcl
resource "azurerm_api_management_named_value" "backend_api_key" {
  name                = "backend-api-key"
  resource_group_name = azurerm_resource_group.main.name
  api_management_name = azurerm_api_management.main.name
  display_name        = "Backend API Key"
  secret              = true

  value_from_key_vault {
    secret_id = azurerm_key_vault_secret.backend_api_key.id
  }
}
```

Reference in policy:
```xml
<set-header name="X-API-Key" exists-action="override">
  <value>{{backend-api-key}}</value>   <!-- references the named value -->
</set-header>
```

---

## API Versioning

```
/v1/orders  →  Version 1 backend
/v2/orders  →  Version 2 backend (new response format)

Or via header:
  Api-Version: 2024-01  →  Version set routing
```

```hcl
resource "azurerm_api_management_api_version_set" "orders" {
  name                = "orders-version-set"
  resource_group_name = azurerm_resource_group.main.name
  api_management_name = azurerm_api_management.main.name
  display_name        = "Orders API"
  versioning_scheme   = "Segment"   # URL path: /v1/orders, /v2/orders
  # Alternatives: "Header" (Api-Version header), "Query" (?api-version=v1)
}
```

---

## Monitoring

```kql
// Top APIs by request count
ApiManagementGatewayLogs
| where TimeGenerated > ago(24h)
| summarize RequestCount = count() by ApiId, OperationId
| top 20 by RequestCount

// Error rate by API
ApiManagementGatewayLogs
| where TimeGenerated > ago(1h)
| summarize
    Total = count(),
    Errors = countif(ResponseCode >= 400)
    by ApiId
| extend ErrorRate = round(100.0 * Errors / Total, 2)
| order by ErrorRate desc

// Latency P95 per operation
ApiManagementGatewayLogs
| where TimeGenerated > ago(1h)
| summarize P95 = percentile(TotalTime, 95) by OperationId
| order by P95 desc
```

---

## Common Interview Questions

<details>
<summary>What is the difference between an API Gateway and a load balancer?</summary>

A **load balancer** (L4 or L7) distributes traffic across identical backend instances. It is transparent to the API - it doesn't understand the API contract, authentication, or business logic. It routes requests and balances load.

An **API Gateway** (like APIM) is an application-layer proxy that understands the API contract. It adds:
- **Authentication/authorization**: Validate JWT tokens, API keys, OAuth flows before traffic reaches backends
- **Rate limiting and quotas**: Per-client, per-product usage enforcement
- **Request/response transformation**: Reshape payloads, add/remove headers, translate between formats
- **API versioning**: Route v1 and v2 clients to different backends
- **Developer experience**: Self-service portal, API documentation, subscription management
- **Observability**: Detailed per-API, per-operation, per-client analytics

In Azure, the typical architecture uses both: **APIM** as the API Gateway handling auth, throttling, and routing logic, then **Azure Load Balancer or AKS ingress** behind it to distribute load across backend instances.
</details>

<details>
<summary>How do you handle authentication in APIM?</summary>

Three main patterns:

1. **Subscription key** (simplest): Client includes `Ocp-Apim-Subscription-Key` header. APIM validates the key against its subscription store. Good for partner API access where you want per-client usage tracking and rate limiting. Not suitable for end-user authentication.

2. **JWT validation** (most common): Client authenticates with Entra ID (or any OIDC provider) and gets a JWT token. Client sends the token in the `Authorization: Bearer <token>` header. APIM validates the token's signature, expiry, audience, and claims using the `validate-jwt` policy. No round-trip to the auth server on each request - validation is cryptographic.

3. **Client certificate (mTLS)**: Client presents a client certificate. APIM validates it against a trusted CA or thumbprint. Used for machine-to-machine scenarios where both sides are controlled. More complex to manage than JWTs.

For internal service-to-service calls: use managed identity. Grant the calling service's managed identity access to the APIM subscription, and have the service obtain a token via `DefaultAzureCredential` to call the APIM-fronted API.
</details>
