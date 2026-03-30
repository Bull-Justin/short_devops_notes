# 4. Azure Networking

## Virtual Networks (VNet)
- Address spaces, subnets, and delegation
- System routes vs. user-defined routes (UDR)
- VNet peering: local vs. global, gateway transit
- Hub-and-spoke topology

## Network Security Groups (NSG)
- Inbound/outbound rules, priority order (lower = higher priority)
- Augmented security rules (service tags, ASGs)
- NSG flow logs → Log Analytics / Traffic Analytics
- Effective security rules (NIC-level vs. subnet-level merge)

## Azure Firewall
- DNAT, network, and application rule collections
- Threat intelligence filtering
- Forced tunneling and policy inheritance (Azure Firewall Manager)

## Load Balancing in Azure

| Service              | Layer | Use Case                                  |
|----------------------|-------|-------------------------------------------|
| Azure Load Balancer  | L4    | Internal/external TCP/UDP load balancing  |
| Application Gateway  | L7    | HTTP/HTTPS, WAF, URL routing, SSL offload |
| Azure Front Door     | L7    | Global CDN + WAF + HTTP load balancing    |
| Traffic Manager      | DNS   | Global DNS-based routing, failover        |

## DNS
- Azure DNS public zones vs. private zones
- Private DNS resolver (inbound/outbound endpoints)
- Split-horizon DNS

## Connectivity
- VPN Gateway: site-to-site (IPSec/IKE), point-to-site (OpenVPN/IKEv2), active-active
- ExpressRoute: private peering, Microsoft peering, Global Reach
- Azure Bastion — RDP/SSH without public IP
- Private Endpoints vs. Service Endpoints — differences in data path and DNS

## Network Watcher
- IP flow verify, Next Hop, Connection Troubleshoot
- Packet capture, Connection Monitor

## Common Interview Questions
- What is the difference between a Service Endpoint and a Private Endpoint?
- How does VNet peering differ from a VPN Gateway connection?
- How would you design a hub-and-spoke network for 10 workload VNets?
- Where does an NSG take precedence — the subnet or the NIC?
- How does Azure Route Server work and when would you use it?
