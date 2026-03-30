# 3. Networking Fundamentals

## Key Concepts
- OSI model layers and what protocols live at each layer
- TCP vs. UDP — handshake, reliability, use cases
- IP addressing: subnetting, CIDR notation, private ranges (10.x, 172.16-31.x, 192.168.x)
- Subnetting math: how many hosts in a /24? /27? /30?
- DNS: A, AAAA, CNAME, MX, TXT, NS records; TTL; recursive vs. authoritative resolvers
- Load balancing: Layer 4 vs. Layer 7, round-robin, least connections, sticky sessions
- HTTP/HTTPS: status codes, headers, TLS handshake, SNI
- Firewalls: stateful vs. stateless, rules evaluation order
- NAT: SNAT, DNAT, PAT/masquerade
- BGP basics: AS numbers, route advertisement, path selection

## OSI Model

| Layer | Name | Protocols / Examples | Unit |
|-------|------|----------------------|------|
| 7 | Application | HTTP, HTTPS, DNS, SMTP, FTP, SSH | Data |
| 6 | Presentation | TLS/SSL, JPEG, gzip (encoding/encryption) | Data |
| 5 | Session | NetBIOS, RPC, SIP (session management) | Data |
| 4 | Transport | TCP, UDP - ports, segmentation, reliability | Segment |
| 3 | Network | IP, ICMP, BGP, OSPF - addressing and routing | Packet |
| 2 | Data Link | Ethernet, ARP, VLANs, MAC addresses | Frame |
| 1 | Physical | Cables, fiber, Wi-Fi signals, NICs | Bit |

**Memory aid**: "Please Do Not Throw Sausage Pizza Away" (Physical, Data Link, Network, Transport, Session, Presentation, Application)

## Firewalls by Layer

| Layer | Type | Sees | Examples | Azure equivalent |
|-------|------|------|----------|-----------------|
| **L3** | Packet filter | Source/dest IP, protocol | iptables (basic), router ACLs | NSG (network rules) |
| **L4** | Stateful firewall | L3 + TCP/UDP ports + connection state | iptables (stateful), AWS Security Groups | NSG, Azure Firewall network rules |
| **L7** | Application firewall / proxy | L4 + HTTP headers, URL path, TLS SNI, payload | NGINX, Squid, AWS WAF | Azure Firewall app rules, Application Gateway WAF |

### Layer 3 - Packet Filtering
Operates on IP headers only. No concept of connections - return traffic must be explicitly permitted.

### Layer 4 - Stateful Firewall
Tracks connection state (NEW, ESTABLISHED, RELATED). Return traffic for allowed outbound connections is automatically permitted - no explicit inbound rule needed.

### Layer 7 - Application Firewall / Proxy
Terminates the connection, decrypts TLS, inspects the full HTTP payload. Can filter by URL path, HTTP method, headers, body content. Used for WAF (SQLi, XSS detection), URL-based routing, auth-aware filtering. Higher CPU cost than L4.

### Stateful vs. Stateless

| | Stateful | Stateless |
|---|---|---|
| Tracks connections | Yes | No |
| Return traffic | Automatically allowed | Must write explicit rule |
| Throughput | Lower (maintains state table) | Higher |
| Use case | Default for most firewalls | High-speed ACLs on routers, DDoS mitigation |

### Layered Architecture

```
Internet
    |
[L7 WAF / App Gateway]  - blocks SQLi, XSS; routes by URL/host
    |
[L4 Firewall / NSG]     - allows only ports 80/443 inbound
    |
[L3 Route table / ACL]  - controls subnet-to-subnet routing
    |
[Application servers]
```

## Subnetting Quick Reference

| CIDR | Hosts | Netmask         |
|------|-------|-----------------|
| /24  | 254   | 255.255.255.0   |
| /25  | 126   | 255.255.255.128 |
| /26  | 62    | 255.255.255.192 |
| /27  | 30    | 255.255.255.224 |
| /28  | 14    | 255.255.255.240 |
| /29  | 6     | 255.255.255.248 |
| /30  | 2     | 255.255.255.252 |

## Common Interview Questions
- What is the difference between a Layer 3, Layer 4, and Layer 7 firewall?
- What is the difference between a router and a switch?
- Walk me through the DNS resolution process.
- A user can't reach a website - how do you debug it?
- What is ARP and what happens if an ARP table is full?
