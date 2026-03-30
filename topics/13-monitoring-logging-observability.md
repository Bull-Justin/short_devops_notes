# 13. Monitoring, Logging & Observability

## The Three Pillars

| Pillar  | Tool Examples                 | What It Answers           |
|---------|-------------------------------|---------------------------|
| Metrics | Prometheus, Azure Monitor     | Is the system healthy?    |
| Logs    | ELK, Log Analytics, Loki      | What happened and when?   |
| Traces  | Jaeger, Application Insights  | Where is the slowness?    |

## Azure Monitor Stack
- Log Analytics workspace — central log repository (KQL query language)
- Azure Monitor Metrics — time-series, 93-day retention
- Application Insights — APM, distributed tracing, live metrics
- Container Insights — AKS pod/node metrics and logs
- Diagnostic settings — route resource logs to Log Analytics / Storage / Event Hub
- Alerts: metric alerts, log query alerts, activity log alerts

## KQL Basics

```kql
// Recent errors
AzureDiagnostics
| where TimeGenerated > ago(1h)
| where Level == "Error"
| summarize count() by Resource, bin(TimeGenerated, 5m)
| order by TimeGenerated desc

// P99 latency
requests
| summarize percentile(duration, 99) by bin(timestamp, 5m)
```

## SLIs, SLOs, SLAs
- SLI: what you measure (e.g., request success rate)
- SLO: target for the SLI (e.g., 99.9% over 30 days)
- SLA: contractual commitment (typically less ambitious than internal SLO)
- Error budget: `1 - SLO` — how much failure is allowed

## Alerting Principles
- Alert on symptoms, not causes (page on high error rate, not high CPU)
- Every alert should be actionable
- Minimize noise — alert fatigue is a real failure mode
- Runbooks linked from every alert
