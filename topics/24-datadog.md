# 24. Datadog

## Overview
Datadog is a cloud-native observability and security platform. It unifies metrics, logs, traces, and synthetic tests into a single pane of glass. Core products relevant to DevOps:

| Product | Purpose |
|---|---|
| **Infrastructure Monitoring** | Host/container/cloud metrics, live process view |
| **APM & Distributed Tracing** | Request traces, service maps, profiling |
| **Log Management** | Ingestion, parsing, search, alerts on logs |
| **Synthetics** | API and browser tests run on a schedule from global locations |
| **Monitors & Alerts** | Threshold, anomaly, forecast, composite alerts → PagerDuty/Slack |
| **Dashboards** | Custom visualisations, SLO tracking |
| **Security (CSPM/SIEM)** | Cloud posture management, threat detection |
| **Database Monitoring** | Query-level metrics for PostgreSQL, MySQL, SQL Server |

---

## Agent

The Datadog Agent runs on every host/node and collects metrics, logs, and traces. It is a single binary (Go) with integrations loaded as checks.

```bash
# Install on Ubuntu/Debian
DD_API_KEY="<api-key>" DD_SITE="datadoghq.com" bash -c \
  "$(curl -L https://s3.amazonaws.com/dd-agent-bootstrap/bootstrap.sh)"

# Verify
datadog-agent status

# Key directories
/etc/datadog-agent/datadog.yaml       # main config
/etc/datadog-agent/conf.d/            # integration configs
/var/log/datadog/                     # agent logs
```

### Kubernetes (DaemonSet via Helm)

```bash
helm repo add datadog https://helm.datadoghq.com
helm install datadog datadog/datadog \
  --set datadog.apiKey="$DD_API_KEY" \
  --set datadog.site="datadoghq.com" \
  --set datadog.logs.enabled=true \
  --set datadog.logs.containerCollectAll=true \
  --set datadog.apm.portEnabled=true \
  --set datadog.processAgent.enabled=true \
  --set clusterAgent.enabled=true \
  --namespace datadog --create-namespace
```

### Cluster Agent
The Cluster Agent aggregates cluster-level data (Events, HPA metrics, Kubernetes state) from a single pod rather than every node — reduces API server load at scale.

---

## Metrics

### Metric Types

| Type | Description | Example |
|---|---|---|
| **Gauge** | Instantaneous value | CPU %, memory used, connection pool size |
| **Count** | Number of events in a time window | Requests per minute, errors |
| **Rate** | Count per second (normalised) | system.net.bytes_sent |
| **Histogram** | Distribution (p50, p75, p90, p95, p99, max, avg) | Request duration |
| **Distribution** | Global percentile across all hosts | Same but accurate across fleet |
| **Set** | Count of unique values | Unique active users |

### DogStatsD — custom metrics from application code

```python
from datadog import initialize, statsd

initialize(statsd_host="localhost", statsd_port=8125)

# Gauge — track connection pool size
statsd.gauge("app.db.connection_pool.size", pool.size, tags=["env:prod", "service:orders"])

# Increment counter on each order processed
statsd.increment("app.orders.processed", tags=["env:prod", "status:success"])

# Histogram — track request processing time
with statsd.timed("app.order.processing_time_ms", tags=["env:prod"]):
    process_order(order)

# Distribution — globally accurate percentiles
statsd.distribution("app.api.response_time", duration_ms, tags=["endpoint:/checkout"])
```

### Tags
Tags are the core of Datadog's data model. Everything is tagged; queries filter and group by tags.

```
# Standard tags (apply everywhere)
env:prod
service:orders-api
version:1.2.3
team:payments

# Infrastructure tags
host:vm-web-01
region:eastus
availability-zone:eastus-1
kubernetes_cluster:aks-prod
```

---

## Monitors & Alerts

### Monitor Types

| Type | When to Use |
|---|---|
| **Metric** | Threshold on a numeric metric (CPU > 90%) |
| **Log** | Alert when log query returns > N results |
| **APM** | Error rate or latency SLO breach on a service |
| **Synthetic** | Alert when a synthetic test fails |
| **Anomaly** | Alert when a metric deviates from expected pattern (ML-based) |
| **Forecast** | Alert when a metric is predicted to breach a threshold |
| **Composite** | Combine multiple monitors with AND/OR logic |
| **Watchdog** | AI-detected anomalies (automatic, no config) |
| **SLO** | Alert when error budget is burning too fast |

### Metric Monitor — example via Terraform

```hcl
resource "datadog_monitor" "high_cpu" {
  name    = "High CPU on {{host.name}}"
  type    = "metric alert"
  message = <<-EOT
    CPU usage is critically high on {{host.name}}.
    - Current: {{value}}%
    - Threshold: {{threshold}}%

    **Runbook**: https://wiki.internal/runbooks/high-cpu
    @pagerduty-oncall
  EOT

  query = "avg(last_5m):avg:system.cpu.user{env:prod} by {host} > 90"

  monitor_thresholds {
    critical          = 90
    critical_recovery = 80
    warning           = 75
    warning_recovery  = 65
  }

  notify_no_data    = true
  no_data_timeframe = 10   # alert if no data for 10 minutes (agent down?)

  renotify_interval = 60   # re-alert every 60 min if still triggering
  require_full_window = false

  tags = ["env:prod", "team:platform", "service:infrastructure"]
}
```

### Log Monitor

```hcl
resource "datadog_monitor" "error_spike" {
  name    = "Error spike in orders-api [{{value}} errors/5min]"
  type    = "log alert"
  message = "@slack-alerts-prod Error spike detected. @oncall-engineer"

  query = "logs(\"service:orders-api status:error\").index(\"*\").rollup(\"count\").last(\"5m\") > 50"

  monitor_thresholds {
    critical = 50
    warning  = 20
  }

  tags = ["service:orders-api", "env:prod"]
}
```

### Composite Monitor — alert only when multiple conditions are true

```hcl
# Only alert if BOTH high error rate AND high latency are true
# (reduces noise — high errors with fast responses might be expected validation errors)
resource "datadog_monitor" "composite_degraded" {
  name    = "orders-api Degraded — high errors AND high latency"
  type    = "composite"
  message = "Service is degraded. @pagerduty-p1"

  query = "${datadog_monitor.high_error_rate.id} && ${datadog_monitor.high_latency.id}"

  tags = ["service:orders-api", "env:prod"]
}
```

---

## Dashboards

### Dashboard as Code (Terraform)

```hcl
resource "datadog_dashboard" "orders_service" {
  title       = "Orders Service — Production"
  layout_type = "ordered"
  reflow_type = "fixed"

  widget {
    timeseries_definition {
      title = "Request Rate (req/s)"
      request {
        q            = "sum:trace.web.request.hits{service:orders-api,env:prod}.as_rate()"
        display_type = "line"
        style {
          palette    = "dog_classic"
          line_type  = "solid"
          line_width = "normal"
        }
      }
      yaxis { include_zero = true }
    }
  }

  widget {
    timeseries_definition {
      title = "P95 Latency (ms)"
      request {
        q            = "p95:trace.web.request{service:orders-api,env:prod}"
        display_type = "line"
      }
    }
  }

  widget {
    query_value_definition {
      title      = "Error Rate"
      autoscale  = true
      precision  = 2
      request {
        q          = "sum:trace.web.request.errors{service:orders-api,env:prod}.as_rate() / sum:trace.web.request.hits{service:orders-api,env:prod}.as_rate() * 100"
        aggregator = "avg"
        conditional_formats {
          comparator = ">="
          value      = 5
          palette    = "white_on_red"
        }
        conditional_formats {
          comparator = ">="
          value      = 1
          palette    = "white_on_yellow"
        }
        conditional_formats {
          comparator = "<"
          value      = 1
          palette    = "white_on_green"
        }
      }
    }
  }
}
```

---

## APM & Distributed Tracing

### Auto-instrumentation (Python)

```bash
pip install ddtrace
DD_ENV=prod DD_SERVICE=orders-api DD_VERSION=1.2.3 ddtrace-run python app.py
```

### Manual spans

```python
from ddtrace import tracer

@tracer.wrap(service="orders-api", resource="process_payment")
def process_payment(order_id: str) -> dict:
    with tracer.trace("payment.validate", resource=order_id) as span:
        span.set_tag("order.id", order_id)
        span.set_tag("payment.method", "card")
        result = validate_payment(order_id)
        if result.error:
            span.error = 1
            span.set_tag("error.message", result.error)
    return result
```

### Service Map
APM automatically builds a service map showing: upstream callers, downstream dependencies, error rates and latency on each edge. Critical for understanding blast radius during incidents.

---

## Log Management

### Log Ingestion

Logs flow through a **pipeline** — ordered processors that parse, enrich, and route them.

```
Raw log → Grok parser → Attribute remapper → Status remapper → Index / Archive
```

### Grok Parser — extract structured fields from raw logs

```
# Pattern to parse: 2026-03-30 10:23:45 ERROR [orders-api] Failed to process order 123
myservice_log_parser
  %{date("yyyy-MM-dd HH:mm:ss"):timestamp} %{word:level} \[%{word:service}\] %{data:message}
```

### Log-based Metrics — generate metrics from logs without storing every log

```hcl
resource "datadog_logs_metric" "order_errors" {
  name = "orders.errors"

  compute {
    aggregation_type = "count"
  }

  filter {
    query = "service:orders-api status:error"
  }

  group_by {
    path     = "@error.type"
    tag_name = "error_type"
  }
}
```

### Exclusion filters — reduce log storage costs

```hcl
resource "datadog_logs_index" "main" {
  name           = "main"
  daily_limit    = 300000000  # 300M logs/day

  exclusion_filter {
    name       = "drop-health-checks"
    is_enabled = true
    filter {
      query       = "service:nginx @http.url_details.path:/health"
      sample_rate = 1.0   # drop 100% of health check logs
    }
  }

  exclusion_filter {
    name       = "sample-debug-logs"
    is_enabled = true
    filter {
      query       = "status:debug"
      sample_rate = 0.9   # keep only 10% of debug logs
    }
  }
}
```

---

## SLOs

```hcl
# Monitor-based SLO — tracks uptime of a monitor
resource "datadog_service_level_objective" "orders_availability" {
  name        = "Orders API Availability"
  type        = "monitor"
  description = "99.9% of requests succeed over a 30-day rolling window"

  monitor_ids = [datadog_monitor.error_spike.id]

  thresholds {
    timeframe       = "30d"
    target          = 99.9
    warning         = 99.95
  }

  tags = ["service:orders-api", "env:prod"]
}

# Metric-based SLO — directly tracks good/total requests
resource "datadog_service_level_objective" "orders_latency" {
  name = "Orders API P95 Latency < 500ms"
  type = "metric"

  query {
    numerator   = "sum:trace.web.request.hits{service:orders-api,env:prod,http.status_code:200,@duration:<500000000}"
    denominator = "sum:trace.web.request.hits{service:orders-api,env:prod}"
  }

  thresholds {
    timeframe = "30d"
    target    = 99.0
    warning   = 99.5
  }

  tags = ["service:orders-api", "env:prod"]
}
```

---

## Synthetic Tests

```hcl
# API test — runs every minute from multiple locations
resource "datadog_synthetics_test" "checkout_api" {
  name      = "Checkout API — POST /orders"
  type      = "api"
  subtype   = "http"
  status    = "live"
  locations = ["aws:us-east-1", "aws:eu-west-1", "aws:ap-southeast-1"]
  message   = "Checkout API is failing! @pagerduty-p1"

  request_definition {
    method = "POST"
    url    = "https://api.example.com/orders"
    body   = jsonencode({ "product_id": "test-product", "quantity": 1 })
  }

  request_headers = {
    "Content-Type"  = "application/json"
    "Authorization" = "Bearer {{checkout_api_test_token}}"
  }

  assertion {
    type     = "statusCode"
    operator = "is"
    target   = "201"
  }

  assertion {
    type     = "responseTime"
    operator = "lessThan"
    target   = 2000   # ms
  }

  assertion {
    type     = "body"
    operator = "contains"
    target   = "orderId"
  }

  options_list {
    tick_every = 60   # run every 60 seconds
    retry {
      count    = 2
      interval = 300
    }
    monitor_options {
      renotify_interval = 120
    }
  }
}
```

---

## Azure Integration

```bash
# Install Azure integration via Datadog UI or CLI
# Grants Datadog a service principal with Reader + Monitoring Reader roles

# Key metrics collected:
# azure.vm.percentage_cpu
# azure.compute.virtual_machine_scale_sets.percentage_cpu
# azure.app_service.average_response_time
# azure.sql.dtu_consumption_percent
# azure.storage.transactions
# azure.network.application_gateways.throughput
```

---

## Common Interview Questions

<details>
<summary>What is the difference between a metric monitor, log monitor, and APM monitor?</summary>

- **Metric monitor**: Evaluates a time-series query against a numeric threshold. Evaluates every minute. Best for infrastructure health (CPU, memory, disk, network). The query aggregates data over a rolling window (`avg(last_5m)`). Fast to trigger, low noise, easy to reason about.

- **Log monitor**: Runs a log search query and counts matching events. Alert fires when the count exceeds a threshold. Best for: error rate alerts (count of `status:error` in 5 minutes), security events, specific patterns in application logs. Higher latency than metric monitors (log ingestion takes seconds to minutes).

- **APM monitor**: Built specifically for distributed trace data. Can alert on: error rate for a specific service/resource, p50/p75/p95/p99 latency percentiles, Apdex score. Directly tied to your service map and trace data, making it much easier to drill from alert → trace → root cause than a generic metric alert.

In practice: use APM monitors for service-level alerts, metric monitors for infrastructure, log monitors for specific business events or security signals.
</details>

<details>
<summary>How do you reduce alert noise and avoid alert fatigue in Datadog?</summary>

Alert fatigue happens when too many alerts fire, are too sensitive, or are not actionable. Strategies:

1. **Alert on symptoms, not causes**: Alert on "checkout error rate > 1%" not "database CPU > 80%". The symptom is what impacts users; CPU may be high for normal reasons.

2. **Composite monitors**: Combine conditions with AND logic. `high_error_rate && high_latency` reduces false positives from single-metric spikes.

3. **Anomaly detection vs. static thresholds**: For metrics with weekly seasonality (e.g., more traffic on weekdays), an anomaly monitor learns the baseline and alerts on deviations — avoids false positives from known patterns.

4. **`require_full_window: true`**: Don't alert if data is missing for part of the evaluation window — prevents alerts during deploy/restart.

5. **Appropriate evaluation windows**: Don't alert on a 1-minute spike; use `last_5m` or `last_10m` for most infrastructure metrics.

6. **Recovery thresholds**: Set a recovery threshold lower than the trigger threshold (e.g., trigger at 90% CPU, recover at 80%) to avoid flapping.

7. **Downtime schedules**: Mute alerts during planned maintenance windows.

8. **Severity routing**: P1 → PagerDuty (wake someone up). P2 → Slack channel. P3 → ticket. Not everything needs to page at 3am.
</details>

<details>
<summary>How do you control Datadog log costs?</summary>

Log costs in Datadog come from: **ingestion** (GB/day) and **retention** (indexed logs × days). Strategies:

1. **Exclusion filters**: Drop logs you never need — health check endpoints, verbose debug logs from known-healthy services, successful routine cron jobs. Use `sample_rate: 0.9` to keep 10% of debug logs rather than none (for debugging purposes).

2. **Log-based metrics**: Generate a count/distribution metric from logs (e.g., error counts by service) and then exclude the underlying logs from indexing. You keep the aggregate signal at metric cost, not log storage cost.

3. **Tiered retention**: Configure short retention for high-volume, low-value logs (e.g., access logs: 3 days) and longer retention for security/audit logs (15–30 days).

4. **Archives**: Send all logs to Azure Blob / S3 in compressed format for cheap long-term storage. Use Rehydration to pull them back into Datadog temporarily if needed for investigation.

5. **Sampling at the agent**: For very high-volume services, configure the Datadog Agent or log shipper to sample at the source before sending to Datadog.

6. **Structured logging**: Structured JSON logs parse more reliably, enabling better exclusion filters and log-based metrics — reducing the need to store everything to find anything.
</details>

<details>
<summary>How do tags work in Datadog and why are they important?</summary>

Tags are key-value pairs attached to every metric, log, trace, and event in Datadog. They are the primary mechanism for filtering, grouping, and correlating data across sources.

**Standard tag taxonomy** (apply consistently everywhere):
- `env:prod` / `env:staging` — separate environments in every query
- `service:orders-api` — correlate metrics, logs, and traces for the same service
- `version:1.2.3` — correlate deployments with metric changes
- `team:payments` — ownership and cost attribution

**Why consistency matters**: If your metric has `env:production` but your log pipeline emits `env:prod`, you can't build a dashboard that correlates both. Tag standardisation is the difference between a working observability platform and a disjointed collection of tools.

**Unified Service Tagging**: Datadog's recommended standard for applying `env`, `service`, and `version` consistently to metrics, traces, and logs — enabling connected views across all three signals for the same service. Set these as environment variables on every container:
```yaml
env:
  - name: DD_ENV
    value: prod
  - name: DD_SERVICE
    value: orders-api
  - name: DD_VERSION
    value: "1.2.3"
```
</details>

<details>
<summary>What are Synthetic tests and how do they differ from APM?</summary>

**APM (Distributed Tracing)**: Passive observability — instruments real production requests as they happen. Tells you what your service is doing right now based on actual user traffic. Zero overhead on test infrastructure. Cannot detect issues before users experience them, and cannot test from external locations.

**Synthetic tests**: Active probing — Datadog's infrastructure sends real HTTP requests or runs browser scripts to your endpoints on a schedule from ~40+ global locations. Detects issues even when there's no real user traffic (low-traffic hours, new regions, canary deployments). Can catch: service down, SSL certificate expired, API contract broken, performance regression, third-party dependency failure.

**In combination**: Synthetics provide the canary signal (is anything broken right now from the outside?), APM provides the diagnostic signal (why is it broken, which downstream calls are slow?). You configure a synthetic test failure to open a Datadog investigation that links directly to the relevant APM traces.

Common use in CI/CD: run synthetic tests as a post-deployment gate. If the production synthetic test fails within 5 minutes of a deploy, trigger an automatic rollback.
</details>
