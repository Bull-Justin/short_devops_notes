# 8. Kubernetes

## Core Objects
- Pod, ReplicaSet, Deployment, StatefulSet, DaemonSet, Job, CronJob
- Service types: ClusterIP, NodePort, LoadBalancer, ExternalName
- Ingress + IngressController (NGINX, Azure Application Gateway Ingress Controller)
- ConfigMap, Secret (base64, not encrypted by default)
- PersistentVolume (PV) and PersistentVolumeClaim (PVC)
- Namespace — soft isolation; not a security boundary

## Scheduling & Resources
- `requests` vs. `limits` — scheduler uses requests; runtime enforces limits
- LimitRange and ResourceQuota
- Node affinity / pod affinity / anti-affinity
- Taints and tolerations
- Priority classes

## Networking
- CNI plugins (Calico, Azure CNI, Cilium)
- NetworkPolicy — default allow all; explicit deny with policies
- kube-proxy, iptables vs. IPVS mode
- CoreDNS — service discovery within cluster

## AKS-Specific
- System node pools vs. user node pools
- Cluster autoscaler + KEDA (event-driven autoscaling)
- Azure CNI vs. Kubenet
- Workload Identity (replaces AAD Pod Identity)
- Azure Key Vault CSI driver
- Managed node OS upgrades

## Security
- RBAC: ClusterRole, Role, ClusterRoleBinding, RoleBinding
- Pod Security Admission (replaces PSP)
- OPA Gatekeeper / Kyverno for policy enforcement
- Image pull secrets / ACR integration

## Observability
- `kubectl logs`, `kubectl exec`, `kubectl describe`, `kubectl events`
- Readiness vs. Liveness vs. Startup probes
- Container Insights → Log Analytics
- Prometheus + Grafana (Managed Prometheus in AKS)

## Hands-On Exercises
- [ ] Deploy a Deployment with 3 replicas, expose via Service, and roll out an update
- [ ] Write a NetworkPolicy that blocks all ingress except from a specific namespace
- [ ] Configure HPA based on CPU and observe scaling events
- [ ] Mount a Key Vault secret into a pod using the CSI driver

## Common Interview Questions
- What is the difference between a Deployment and a StatefulSet?
- How does Kubernetes handle pod restart vs. node failure?
- What happens when you delete a pod directly vs. scaling the Deployment to 0?
- How do you roll back a bad deployment?
- Explain how service discovery works inside a cluster.
