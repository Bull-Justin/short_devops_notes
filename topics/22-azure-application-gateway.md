# 22. Azure Application Gateway

## Overview
Application Gateway is a Layer 7 (HTTP/HTTPS) load balancer and application delivery controller. It inspects HTTP requests and makes routing decisions based on URL path, hostname, headers, and cookies — unlike Azure Load Balancer which operates at Layer 4 (TCP/UDP).

---

## Key Components

```
Client → Frontend IP → Listener → Rule → Backend Pool
                                      ↘ HTTP Settings → Health Probe
```

| Component | Purpose |
|---|---|
| **Frontend IP** | Public or private IP the gateway listens on |
| **Listener** | Port + protocol + hostname + TLS cert — defines what the gateway accepts |
| **Request routing rule** | Maps a listener to a backend pool + HTTP settings (basic or path-based) |
| **Backend pool** | Target VMs, VMSS, App Services, IPs, FQDNs |
| **HTTP settings** | Backend protocol, port, session affinity, connection draining, timeout |
| **Health probe** | Custom or default HTTP probe to determine backend health |
| **WAF policy** | Web Application Firewall rules (OWASP core rule set + custom rules) |

---

## SKUs

| SKU | WAF | Autoscaling | Notes |
|---|---|---|---|
| Standard_v2 | No | Yes (0–125 units) | General load balancing |
| WAF_v2 | Yes | Yes (0–125 units) | Required for WAF; most common for public endpoints |

Always use v2 SKUs — v1 is legacy with no autoscaling and no zone redundancy.

---

## Listeners

### Basic listener
Matches all requests on a given port/protocol:
```
Port 443, HTTPS → routes everything to backend pool
```

### Multi-site listener
Routes based on `Host` header — multiple apps behind one gateway:
```
app1.example.com:443 → backend pool: app1-vms
app2.example.com:443 → backend pool: app2-vms
```

### Wildcard hostname
```
*.example.com → matches any subdomain
```

---

## Path-Based Routing

Route different URL paths to different backends:

```
/api/*      → backend: api-servers
/static/*   → backend: cdn-origin (or Azure Blob)
/*          → backend: web-servers (default)
```

```hcl
# Terraform example
resource "azurerm_application_gateway" "main" {
  ...
  url_path_map {
    name                               = "path-map"
    default_backend_address_pool_name  = "web-pool"
    default_backend_http_settings_name = "http-settings"

    path_rule {
      name                       = "api-rule"
      paths                      = ["/api/*"]
      backend_address_pool_name  = "api-pool"
      backend_http_settings_name = "api-http-settings"
    }

    path_rule {
      name                       = "static-rule"
      paths                      = ["/static/*"]
      backend_address_pool_name  = "static-pool"
      backend_http_settings_name = "static-http-settings"
    }
  }
}
```

---

## TLS Termination & End-to-End TLS

### TLS termination (offload)
Gateway terminates TLS; backend receives plain HTTP. Certificate lives on the gateway only.
```
Client --HTTPS--> App Gateway --HTTP--> Backend
```
- Simpler backend configuration
- Backend traffic is unencrypted (acceptable within a VNet, not outside)

### End-to-end TLS
Gateway terminates client TLS, re-encrypts for backend. Both certificates required.
```
Client --HTTPS--> App Gateway --HTTPS--> Backend
```
```hcl
backend_http_setting {
  name                                = "https-settings"
  protocol                            = "Https"
  port                                = 443
  pick_host_name_from_backend_address = true
  trusted_root_certificate_names      = ["backend-root-cert"]
}
```

### TLS certificates
```bash
# Import PFX certificate for frontend listener
az network application-gateway ssl-cert create \
  --gateway-name mygateway \
  --resource-group rg-network \
  --name my-cert \
  --cert-file cert.pfx \
  --cert-password "$(cat cert-password.txt)"

# Better: reference Key Vault certificate (auto-renews)
az network application-gateway ssl-cert create \
  --gateway-name mygateway \
  --resource-group rg-network \
  --name my-cert \
  --key-vault-secret-id "https://myvault.vault.azure.net/secrets/tls-cert"
```

---

## Health Probes

Default probe: HTTP GET `/` every 30 seconds. Custom probes give you more control:

```hcl
probe {
  name                = "api-health-probe"
  protocol            = "Http"
  host                = "api.internal"
  path                = "/health"
  interval            = 15          # seconds between probes
  timeout             = 10          # seconds before timeout
  unhealthy_threshold = 3           # consecutive failures before marked unhealthy
  match {
    status_code = ["200-399"]
  }
}
```

When a backend fails the probe:
1. Gateway marks it unhealthy and stops sending traffic to it
2. Probing continues; once it passes again, traffic resumes
3. Connection draining: existing connections finish gracefully (configurable timeout)

---

## Web Application Firewall (WAF)

WAF_v2 inspects inbound HTTP traffic against OWASP Core Rule Set (CRS) and custom rules.

### Modes
- **Detection**: Logs but does not block violations — use during initial rollout
- **Prevention**: Actively blocks matched requests — use in production

### Rule sets
- `OWASP_3.2` (current recommended) — protects against SQLi, XSS, LFI, RFI, etc.
- `Microsoft_BotManagerRuleSet_1.0` — bot protection
- `Microsoft_DefaultRuleSet_2.1` — Azure-managed rules

```hcl
waf_configuration {
  enabled          = true
  firewall_mode    = "Prevention"
  rule_set_type    = "OWASP"
  rule_set_version = "3.2"

  # Disable a specific rule that's causing false positives
  disabled_rule_group {
    rule_group_name = "REQUEST-942-APPLICATION-ATTACK-SQLI"
    rules           = [942100, 942110]
  }

  # Exclude a header from inspection (e.g. a known-safe JWT)
  exclusion {
    match_variable          = "RequestHeaderNames"
    selector_match_operator = "Equals"
    selector                = "Authorization"
  }
}
```

### Custom WAF rules
Block specific IPs, rate-limit, or match custom patterns:
```hcl
# Block a known bad IP range
custom_rule {
  name      = "BlockBadIP"
  priority  = 1
  rule_type = "MatchRule"
  action    = "Block"

  match_condition {
    match_variables {
      variable_name = "RemoteAddr"
    }
    operator           = "IPMatch"
    match_values       = ["198.51.100.0/24"]
  }
}
```

---

## Autoscaling

```hcl
sku {
  name = "WAF_v2"
  tier = "WAF_v2"
}

autoscale_configuration {
  min_capacity = 2    # always keep 2 units warm (avoids cold-start latency)
  max_capacity = 10
}
```

One capacity unit ≈ 2,500 persistent connections, 2.22 Mbps throughput, 10 requests/second. Size min_capacity based on your steady-state traffic, not peak.

---

## Integration with AKS (AGIC)

The Application Gateway Ingress Controller (AGIC) runs as a pod in AKS and programs Application Gateway rules based on Kubernetes Ingress resources.

```yaml
# Kubernetes Ingress → AGIC → Application Gateway rules
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: myapp-ingress
  annotations:
    kubernetes.io/ingress.class: azure/application-gateway
    appgw.ingress.kubernetes.io/ssl-redirect: "true"
    appgw.ingress.kubernetes.io/backend-path-prefix: "/"
spec:
  tls:
    - hosts: [myapp.example.com]
      secretName: myapp-tls
  rules:
    - host: myapp.example.com
      http:
        paths:
          - path: /api
            pathType: Prefix
            backend:
              service:
                name: api-service
                port:
                  number: 8080
          - path: /
            pathType: Prefix
            backend:
              service:
                name: web-service
                port:
                  number: 80
```

---

## Diagnostics & Monitoring

```bash
# Enable diagnostic logs to Log Analytics
az monitor diagnostic-settings create \
  --name agw-diag \
  --resource /subscriptions/.../applicationGateways/mygateway \
  --workspace /subscriptions/.../workspaces/myworkspace \
  --logs '[{"category":"ApplicationGatewayAccessLog","enabled":true},
           {"category":"ApplicationGatewayFirewallLog","enabled":true}]' \
  --metrics '[{"category":"AllMetrics","enabled":true}]'
```

Key KQL queries:
```kql
// Top blocked WAF rules
AzureDiagnostics
| where ResourceType == "APPLICATIONGATEWAYS"
| where Category == "ApplicationGatewayFirewallLog"
| where action_s == "Blocked"
| summarize count() by ruleId_s, ruleSetType_s
| top 10 by count_

// Backend response times P95
AzureDiagnostics
| where Category == "ApplicationGatewayAccessLog"
| summarize percentile(timeTaken_d, 95) by bin(TimeGenerated, 5m), backendPoolName_s

// 5xx errors
AzureDiagnostics
| where Category == "ApplicationGatewayAccessLog"
| where httpStatus_d >= 500
| summarize count() by bin(TimeGenerated, 5m), requestUri_s
```

---

## Common Interview Questions

<details>
<summary>What is the difference between Application Gateway and Azure Load Balancer?</summary>

- **Azure Load Balancer (L4)**: Operates at the transport layer. Routes TCP/UDP traffic based on IP address and port. No visibility into HTTP headers, URLs, or cookies. Very high throughput, very low latency. Used for non-HTTP workloads or when you just need TCP distribution.

- **Application Gateway (L7)**: Operates at the application layer. Understands HTTP/HTTPS fully — can route based on URL path, hostname, headers, cookies. Provides TLS termination, SSL offload, cookie-based session affinity, WAF, connection draining, and custom health probes. Slightly higher latency than L4, but essential for any HTTP workload that needs more than round-robin.

The pattern in Azure: Application Gateway (L7) sits in front for HTTP traffic with WAF; Azure Load Balancer (L4) is used internally for non-HTTP services or as a second tier behind Application Gateway for distributing to backend VMs.
</details>

<details>
<summary>How does WAF mode detection vs. prevention differ, and when would you switch?</summary>

- **Detection mode**: WAF evaluates all requests against the rule set and logs violations to Azure Diagnostics / Log Analytics, but does NOT block any requests. Traffic flows through unimpeded. Use this when: first enabling WAF on an existing application, after upgrading the rule set version, or when troubleshooting false positives.

- **Prevention mode**: WAF actively blocks requests that match rules. A blocked request returns a 403 to the client and is logged. Use this in production once you have confirmed your false positive rate is acceptable.

**Rollout process:**
1. Enable WAF in Detection mode
2. Monitor `ApplicationGatewayFirewallLog` for 2–4 weeks of normal traffic
3. Identify false positives (legitimate traffic being flagged)
4. Add exclusions or disable specific rules for those cases
5. Switch to Prevention mode
6. Monitor for unexpected 403 errors after switching
</details>

<details>
<summary>How do you achieve zero-downtime certificate rotation on Application Gateway?</summary>

The safest approach: **Key Vault integration + managed identity**.

1. Store the TLS certificate in Azure Key Vault as a certificate object (not just a secret). Key Vault handles auto-renewal via DigiCert/GlobalSign integration.
2. Reference the Key Vault certificate in the Application Gateway listener by its Key Vault secret ID.
3. Grant the Application Gateway's managed identity the `Key Vault Secrets User` role on the vault.
4. When the certificate in Key Vault is rotated/renewed, Application Gateway picks up the new version automatically on the next 4-hour sync cycle (or trigger manually).

The gateway serves the old cert until the new one is synced — no downtime, no manual steps, no outage window needed.

Manual rotation (if not using Key Vault integration): upload the new PFX cert to the gateway alongside the old one, update the listener to reference the new cert, then delete the old one — all without downtime since listeners are updated atomically.
</details>

<details>
<summary>How does session affinity work and when should you avoid it?</summary>

Application Gateway session affinity uses a gateway-managed cookie (`ApplicationGatewayAffinity`) to pin a client session to a specific backend instance. The first request routes to any available backend; subsequent requests from the same client go to the same backend as long as the cookie is present.

**When it's needed**: Legacy applications that store session state in local memory (in-process session) and can't share state between instances.

**When to avoid it**: It undermines load balancing — if 80% of active sessions are pinned to one backend and it's overloaded, the gateway can't rebalance them. It also means backend maintenance causes session loss.

**Better alternative**: Externalize session state to Redis (Azure Cache for Redis) or a database so any backend instance can serve any request. This enables true stateless scaling and makes rolling deployments transparent to users.
</details>
