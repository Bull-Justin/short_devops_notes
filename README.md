# DevOps Interview Prep 

---

## Table of Contents

1. [Core DevOps Principles](#1-core-devops-principles)
2. [Linux & Shell Scripting](#2-linux--shell-scripting)
3. [Networking Fundamentals](#3-networking-fundamentals)
4. [Azure Networking](#4-azure-networking)
5. [Azure Core Services](#5-azure-core-services)
6. [Terraform & IaC](#6-terraform--iac)
7. [Containers & Docker](#7-containers--docker)
8. [Kubernetes](#8-kubernetes)
9. [CI/CD Pipelines](#9-cicd-pipelines)
10. [Git & Version Control](#10-git--version-control)
11. [Certificates & PKI](#11-certificates--pki)
12. [Secrets Management](#12-secrets-management)
13. [Monitoring, Logging & Observability](#13-monitoring-logging--observability)
14. [Security & DevSecOps](#14-security--devsecops)
15. [Python / Scripting for DevOps](#15-python--scripting-for-devops)
16. [Site Reliability Engineering (SRE)](#16-site-reliability-engineering-sre)
17. [Incident Management](#17-incident-management)
18. [Cost Optimization](#18-cost-optimization)
19. [Soft Skills & Behavioral Questions](#19-soft-skills--behavioral-questions)
20. [Azure Function Apps](#20-azure-function-apps)
21. [Azure Logic Apps](#21-azure-logic-apps)
22. [Azure Application Gateway](#22-azure-application-gateway)
23. [Azure Messaging & Event-Driven Services](#23-azure-messaging--event-driven-services)
24. [Datadog](#24-datadog)
25. [GitOps (Argo CD / Flux)](#25-gitops-argo-cd--flux)
26. [Helm](#26-helm)
27. [Linux Performance Troubleshooting](#27-linux-performance-troubleshooting)
28. [Disaster Recovery & Business Continuity](#28-disaster-recovery--business-continuity)
29. [Service Mesh & Advanced Kubernetes Networking](#29-service-mesh--advanced-kubernetes-networking)
30. [Database DevOps & State Management](#30-database-devops--state-management)
31. [Azure API Management (APIM)](#31-azure-api-management-apim)
32. [Study Schedule](#study-schedule)
33. [Tools Cheat Sheet](#tools-cheat-sheet)

---

## 1. Core DevOps Principles

### Key Concepts
- The Three Ways: Flow, Feedback, Continual Learning
- CALMS framework: Culture, Automation, Lean, Measurement, Sharing
- Shift-left testing - move quality checks earlier in the pipeline
- Immutable infrastructure vs. mutable infrastructure
- Blue/green, canary, and rolling deployments
- Mean Time to Recovery (MTTR) vs. Mean Time Between Failures (MTBF)
- Blameless postmortems
- "You build it, you run it" ownership model

### Common Questions

<details>
<summary>What is the difference between DevOps and traditional IT?</summary>

Traditional IT separates development (write code) and operations (run code) into silos with handoffs, long release cycles, and blame culture when things break. DevOps breaks down those silos - the same team builds, deploys, and operates the service. This drives faster feedback loops, shared ownership of reliability, and a culture where failure triggers learning rather than blame. True DevOps adoption is measured with DORA metrics: deployment frequency, lead time for changes, MTTR, and change failure rate.
</details>

<details>
<summary>How do you measure DevOps success? (DORA metrics)</summary>

DORA (DevOps Research and Assessment) identified four key metrics:
- **Deployment frequency**: How often you ship to production. Elite performers deploy multiple times per day.
- **Lead time for changes**: From code commit to running in production. Elite: less than one hour.
- **MTTR (Mean Time to Recover)**: How long to restore service after an incident. Elite: less than one hour.
- **Change failure rate**: Percentage of deployments that cause a production incident. Elite: 0–15%.

These metrics correlate with organizational performance. You can't game all four simultaneously - optimizing them forces you to fix underlying engineering practices.
</details>

<details>
<summary>What is the difference between continuous integration, delivery, and deployment?</summary>

- **CI (Continuous Integration)**: Every developer merges to a shared branch frequently. Each merge triggers an automated build and test suite, providing fast feedback on breakage.
- **CD (Continuous Delivery)**: Every successful build produces an artifact that is deployable to production at any time. Deployment to production still requires a manual approval gate.
- **CD (Continuous Deployment)**: No manual gate - every passing build is automatically deployed to production. Requires high confidence in automated testing and feature flags for risk management.
</details>

<details>
<summary>Describe a time you reduced toil through automation.</summary>

Frame with STAR. Key elements to hit:
- **Situation**: Identify the repetitive manual task (e.g., manual certificate renewals, provisioning dev environments by hand, updating config files across servers).
- **Task**: Quantify the before state - "2 hours per week across the team," "30-minute manual process per deployment."
- **Action**: Describe what you automated (Bash + cron, Python script, Terraform module, CI/CD pipeline step) and how you designed it.
- **Result**: Quantify the after state - "now runs in 5 minutes unattended, zero manual steps," "eliminated a class of human error that caused 2 incidents last quarter."

Bonus points: mention how you measured the toil before automating, and how you monitored the automation for reliability after.
</details>

---

## 2. Linux & Shell Scripting

### Key Concepts
- File permissions: `chmod`, `chown`, `umask`, sticky bit, setuid/setgid
- Process management: `ps`, `top`, `htop`, `kill`, `nice`, `systemctl`
- Filesystem: inodes, mount points, `/proc`, `/sys`, `df`, `du`, `lsblk`
- Networking tools: `netstat`/`ss`, `curl`, `wget`, `dig`, `nslookup`, `traceroute`, `tcpdump`
- `cron` / `crontab` - scheduling jobs
- `sed`, `awk`, `grep`, `xargs`, `find` - text processing pipeline
- Bash scripting: variables, loops, conditionals, functions, exit codes, traps
- `systemd` units and journalctl
- SSH: key pairs, `~/.ssh/config`, agent forwarding, tunneling, `scp`/`rsync`

### Hands-On Exercises

<details>
<summary>Write a Bash script that tails a log, parses error lines, and sends an alert</summary>

**Solution**: [`exercises/02-linux-shell/log-alert.sh`](exercises/02-linux-shell/log-alert.sh)

The script uses `tail -F` to follow the log in real-time (survives log rotation), pipes lines through `grep -E` for configurable error patterns, maintains a sliding time-window buffer using timestamps and `awk`, and sends a formatted Slack/Teams webhook payload once the error count exceeds a threshold.

Key concepts:
- `tail -F` vs `tail -f` - `-F` follows by filename and reopens the file after rotation
- `trap cleanup EXIT` - ensures temp files are deleted even on Ctrl+C
- Cooldown window prevents alert storms during sustained error spikes
- Buffer is cleared after each alert so the next burst is counted fresh

```bash
# Make executable and run
chmod +x exercises/02-linux-shell/log-alert.sh
./exercises/02-linux-shell/log-alert.sh /var/log/app/app.log https://hooks.slack.com/your-webhook

# Override defaults: alert after 10 errors in a 30s window
./exercises/02-linux-shell/log-alert.sh /var/log/app/app.log https://... 10 30

# Test it by injecting errors into a file in another terminal:
echo "2026-01-01 ERROR Something went wrong" >> /tmp/test.log
```
</details>

<details>
<summary>Set up a cron job that rotates logs older than 7 days</summary>

**Solution**: [`exercises/02-linux-shell/log-rotation.sh`](exercises/02-linux-shell/log-rotation.sh)

The script deletes `.log` and `.log.gz` files older than N days, compresses uncompressed logs older than 1 day with `gzip -9`, and reports disk usage before and after.

```bash
chmod +x exercises/02-linux-shell/log-rotation.sh

# Test run
./exercises/02-linux-shell/log-rotation.sh /var/log/myapp

# Add to crontab - runs at 02:00 daily, appends to a rotation log
crontab -e
# Add this line:
0 2 * * * /opt/scripts/log-rotation.sh /var/log/myapp >> /var/log/log-rotation.log 2>&1

# Verify it's registered
crontab -l

# Test cron syntax at https://crontab.guru or:
# 0 2 * * *  →  "At 02:00 every day"
```

For production, consider `logrotate` (the standard Linux tool) which handles signals to reload processes after rotation:
```
# /etc/logrotate.d/myapp
/var/log/myapp/*.log {
    daily
    rotate 7
    compress
    delaycompress
    missingok
    notifempty
    postrotate
        systemctl kill -s HUP myapp.service
    endscript
}
```
</details>

<details>
<summary>Diagnose a high-CPU process and kill it gracefully vs. forcefully</summary>

**Solution**: [`exercises/02-linux-shell/high-cpu-diagnosis.md`](exercises/02-linux-shell/high-cpu-diagnosis.md)

Full walkthrough covering:
1. Finding the offending process with `top`, `ps aux --sort=-%cpu`, and `htop`
2. Investigating it with `lsof`, `strace`, `pmap`, and `ss`
3. Graceful termination with `kill -SIGTERM` and a timeout wait loop
4. Forceful termination with `kill -9` when SIGTERM is ignored
5. A `yes > /dev/null &` one-liner to simulate a CPU burner for practice

Quick reference:
```bash
# Find top CPU consumer
ps aux --sort=-%cpu | head -5

# Graceful stop - gives process time to clean up
kill $PID                    # sends SIGTERM (15)

# Force stop - immediate, no cleanup
kill -9 $PID                 # sends SIGKILL (9)

# Kill all matching a name
pkill -SIGTERM python3
pkill -9 python3
```
</details>

<details>
<summary>Create an SSH config that uses a bastion host to reach a private server</summary>

**Solution**: [`exercises/02-linux-shell/ssh-bastion-config.md`](exercises/02-linux-shell/ssh-bastion-config.md)

Full guide covering:
1. Key pair generation with `ed25519`
2. `~/.ssh/config` with `ProxyJump` for transparent bastion tunneling
3. SCP and rsync through the bastion
4. SSH agent forwarding for multi-hop auth
5. Port forwarding (local, remote, dynamic SOCKS proxy)
6. Required file permissions

The key snippet - once this config is in place, `ssh private-server` tunnels through the bastion automatically:
```
Host bastion
    HostName    bastion.example.com
    User        azureuser
    IdentityFile ~/.ssh/id_ed25519

Host private-server
    HostName    10.0.1.50
    User        azureuser
    IdentityFile ~/.ssh/id_ed25519
    ProxyJump   bastion
```
</details>

### Common Questions

<details>
<summary>What happens when you type `ls -l` and press Enter?</summary>

1. The shell reads your input and tokenizes it into command (`ls`) and arguments (`-l`).
2. Shell checks if `ls` is a built-in, alias, or external command by searching `PATH`. `ls` is external - typically `/usr/bin/ls`.
3. Shell calls `fork()` to create a child process.
4. The child calls `execve("/usr/bin/ls", ["ls", "-l"], environ)` - replaces its memory image with the `ls` binary.
5. `ls` uses `openat()` / `getdents()` syscalls to read directory entries from the kernel.
6. For each entry, `ls -l` calls `stat()` to get metadata (permissions, size, timestamps, owner).
7. `ls` formats output and writes to stdout (fd 1), which is connected to the terminal via the shell.
8. `ls` exits with a return code; the shell calls `wait()` to reap the child and collect the exit status.
9. Shell displays the next prompt.
</details>

<details>
<summary>How do you find which process is using port 8080?</summary>

Several approaches, in order of preference:
```bash
ss -tlnp | grep :8080        # modern, preferred (iproute2)
netstat -tlnp | grep :8080   # older systems (net-tools)
lsof -i :8080                # shows process name, PID, and user
fuser 8080/tcp               # prints just the PID
```
Then use the PID to investigate: `ps -p <PID> -o comm,args,user,pid`
</details>

<details>
<summary>Explain the difference between a hard link and a soft link.</summary>

- **Hard link**: A directory entry that points directly to an inode. The original filename and the hard link share the same inode number. Deleting the original file doesn't remove the data - it just removes one directory entry. The data persists as long as any hard link to that inode exists. Hard links cannot span filesystems and cannot link to directories.
- **Soft link (symlink)**: A special file whose content is a path string pointing to another file. It has its own inode. If the target is deleted, the symlink becomes dangling (broken). Symlinks can span filesystems and can point to directories.

Verify with: `ls -li` (shows inode numbers) and `readlink -f <link>` (resolves the full symlink target).
</details>

<details>
<summary>What does `2>&1` mean?</summary>

It redirects file descriptor 2 (stderr) to wherever file descriptor 1 (stdout) currently points. The `&` before `1` tells the shell to interpret `1` as a file descriptor number, not a filename.

Order matters:
- `cmd > file 2>&1` - stdout goes to `file`, then stderr is redirected to the same destination as stdout (the file). **Both go to file.**
- `cmd 2>&1 > file` - stderr goes to the current stdout (the terminal), then stdout goes to `file`. **They go to different places.**

These two are NOT equivalent - a very common interview trap.
</details>

---

## 3. Networking Fundamentals

### Key Concepts
- OSI model layers and what protocols live at each layer
- TCP vs. UDP - handshake, reliability, use cases
- IP addressing: subnetting, CIDR notation, private ranges (10.x, 172.16-31.x, 192.168.x)
- Subnetting math: how many hosts in a /24? /27? /30?
- DNS: A, AAAA, CNAME, MX, TXT, NS records; TTL; recursive vs. authoritative resolvers
- Load balancing: Layer 4 vs. Layer 7, round-robin, least connections, sticky sessions
- HTTP/HTTPS: status codes, headers, TLS handshake, SNI
- Firewalls: stateful vs. stateless, rules evaluation order
- NAT: SNAT, DNAT, PAT/masquerade
- BGP basics: AS numbers, route advertisement, path selection

### OSI Model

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

**Why it matters in practice**: When debugging connectivity, work up the stack - check physical/L2 first, then routing (L3), then port reachability (L4), then the application (L7). Each layer adds its own header; each layer can be a failure point.

### Firewalls by Layer

Firewalls operate at different OSI layers. The higher the layer, the more context they have - and the more CPU they consume.

| Layer | Type | Sees | Examples | Azure equivalent |
|-------|------|------|----------|-----------------|
| **L3** | Packet filter | Source/dest IP, protocol | iptables (basic), ACLs on routers | NSG (network rules) |
| **L4** | Stateful firewall | L3 + TCP/UDP ports + connection state | iptables (stateful), AWS Security Groups | NSG (full), Azure Firewall network rules |
| **L7** | Application firewall / proxy | L4 + HTTP headers, URL path, TLS SNI, payload | NGINX, Squid, AWS WAF | Azure Firewall (app rules), Application Gateway WAF |

#### Layer 3 - Packet Filtering
Operates purely on IP headers. No concept of connections or sessions.

```
Rule: ALLOW src=10.0.1.0/24 dst=10.0.2.10 proto=TCP
Rule: DENY  src=any          dst=any        proto=any

Sees: IP header only
Does NOT see: which direction a connection was initiated
Problem: must allow return traffic explicitly (or use stateful L4)
```

#### Layer 4 - Stateful Firewall
Tracks connection state (NEW, ESTABLISHED, RELATED). Return traffic for allowed outbound connections is automatically permitted.

```
Rule: ALLOW NEW connections from 10.0.1.0/24 to 10.0.2.10:443
- Outbound SYN  → matches rule, creates connection table entry
- Inbound SYN-ACK → matched as ESTABLISHED, allowed automatically
- No explicit inbound rule needed for return traffic

Used by: iptables/nftables (default Linux firewall), AWS Security Groups,
         Azure NSGs, most hardware firewalls
```

#### Layer 7 - Application Firewall / Proxy
Terminates the connection and inspects the full HTTP/HTTPS payload. Can make decisions based on URL, headers, body, user identity.

```
What L7 can do that L4 cannot:
  - Block /admin/* but allow /api/*  (URL path filtering)
  - Allow GET but block POST         (HTTP method filtering)
  - Inspect JWT claims or API keys   (auth-aware filtering)
  - Detect SQL injection in query params (WAF)
  - Route based on Host: header      (virtual hosting)
  - Terminate TLS and inspect encrypted traffic

Cost: Must decrypt TLS, parse HTTP - much higher CPU than L4
      Adds latency (typically 1-5ms vs microseconds for L4)
```

#### How they combine in a typical architecture

```
Internet
    |
[L7 WAF / App Gateway]  - blocks SQLi, XSS, bad bots; routes by URL/host
    |
[L4 Firewall / NSG]     - allows only ports 80/443 inbound; blocks everything else
    |
[L3 Route table / ACL]  - controls which subnets can talk to which
    |
[Application servers]
```

In Azure this maps to:
- **L3**: Route tables (UDRs) directing traffic through the firewall
- **L4**: NSGs on subnets/NICs, Azure Firewall network rule collections
- **L7**: Azure Firewall application rule collections (FQDN filtering), Application Gateway WAF

#### Stateful vs. Stateless

| | Stateful | Stateless |
|---|---|---|
| Tracks connections | Yes | No |
| Return traffic | Automatically allowed | Must write explicit rule |
| Throughput | Lower (maintains state table) | Higher |
| Use case | Default for most firewalls | High-speed ACLs on routers, DDoS mitigation |
| Azure example | NSG, Azure Firewall | Basic router ACLs |

### Subnetting Quick Reference

| CIDR | Hosts | Netmask         |
|------|-------|-----------------|
| /24  | 254   | 255.255.255.0   |
| /25  | 126   | 255.255.255.128 |
| /26  | 62    | 255.255.255.192 |
| /27  | 30    | 255.255.255.224 |
| /28  | 14    | 255.255.255.240 |
| /29  | 6     | 255.255.255.248 |
| /30  | 2     | 255.255.255.252 |

### Common Questions

<details>
<summary>What is the difference between a Layer 3, Layer 4, and Layer 7 firewall?</summary>

**Layer 3 (packet filter)**: Makes decisions based solely on IP headers - source IP, destination IP, and protocol. Has no concept of connections or sessions. Return traffic must be explicitly permitted. Very fast but limited - you can't distinguish an initiated connection from an unsolicited inbound packet. Mostly used for coarse ACLs on routers.

**Layer 4 (stateful firewall)**: Tracks TCP/UDP connection state (NEW, ESTABLISHED, RELATED, INVALID). Once an outbound connection is allowed, return traffic is automatically permitted without an explicit inbound rule. This is what most people mean by "firewall" - iptables, AWS Security Groups, Azure NSGs. Sees source/dest IP + port + connection direction.

**Layer 7 (application firewall / proxy)**: Terminates the TCP connection, decrypts TLS, and inspects the full HTTP payload. Can make decisions based on URL path, HTTP method, headers, cookies, request body. This is where WAF rules live - SQLi detection, XSS blocking, rate limiting per user. Much higher CPU cost than L4; typically adds a few milliseconds of latency. Examples: Azure Application Gateway WAF, NGINX, AWS WAF.

**In practice they layer**: An NSG (L4) blocks everything except port 443, then Application Gateway (L7) terminates TLS and applies WAF rules, then routes to the correct backend pool based on URL path. You use both because L4 is cheap/fast for bulk traffic filtering, L7 is necessary for application-aware decisions.
</details>

<details>
<summary>What is the difference between a router and a switch?</summary>

- **Switch** operates at Layer 2 (Data Link). It forwards frames based on MAC addresses within a single network segment/VLAN. It maintains a MAC address table (CAM table) learned from traffic. Broadcasts are flooded to all ports in a VLAN.
- **Router** operates at Layer 3 (Network). It forwards packets based on IP addresses between different networks. It maintains a routing table and makes forwarding decisions based on longest-prefix match. Routers create broadcast domain boundaries - broadcast traffic does not cross a router.

Modern "Layer 3 switches" combine both: they can route between VLANs (inter-VLAN routing) at hardware speed.
</details>

<details>
<summary>Walk me through the DNS resolution process.</summary>

When a client queries `app.example.com`:
1. Check local cache - browser cache, then OS resolver cache.
2. If not cached, query the local DNS resolver (configured via `/etc/resolv.conf` or DHCP).
3. If the resolver doesn't have it cached, it starts recursive resolution:
   - a. Query a root nameserver (`.`) → returns NS records for the `.com` TLD.
   - b. Query the `.com` TLD nameserver → returns NS records for `example.com`.
   - c. Query `example.com`'s authoritative nameserver → returns the A record for `app.example.com`.
4. The resolver caches the result (respecting the TTL) and returns it to the client.
5. The client caches it locally and opens a TCP/IP connection to the returned IP.
</details>

<details>
<summary>A user can't reach a website - how do you debug it?</summary>

Work down the OSI stack systematically:
1. **DNS**: `dig app.example.com` - is it resolving? Is the returned IP correct?
2. **Network/routing**: `ping <IP>` - is the host reachable? `traceroute <IP>` - where does the path drop?
3. **Port/service**: `curl -v https://app.example.com` - is port 443 open? Does the TLS handshake complete?
4. **Application**: Check the HTTP status code. 502/503 = upstream or app issue. 403 = auth or firewall. 404 = routing/config.
5. **Certificate**: `openssl s_client -connect app.example.com:443` - is the cert valid, trusted, and not expired?
6. **Scope**: Is it just this user, this network, or everyone? Isolates client-side issues (proxy settings, local firewall, DNS override).
</details>

<details>
<summary>What is ARP and what happens if an ARP table is full?</summary>

ARP (Address Resolution Protocol) maps IP addresses to MAC addresses on a local network segment. When a host wants to send a packet to an IP on the same subnet, it broadcasts an ARP request ("Who has 192.168.1.10? Tell 192.168.1.1"). The owner replies with its MAC address. The sender caches this mapping in its ARP table with a TTL.

If the ARP table fills up (common on large flat networks or under ARP flooding/spoofing attacks): new entries cannot be added, causing connectivity failures to new hosts. The kernel evicts entries based on age or drops new requests. This is why large flat Layer 2 networks are a design anti-pattern - subnetting and routing reduce the ARP domain size. In Azure and other cloud environments, ARP is handled transparently by the SDN fabric; VMs don't perform raw ARP across subnets.
</details>

---

## 4. Azure Networking

### Virtual Networks (VNet)
- Address spaces, subnets, and delegation
- System routes vs. user-defined routes (UDR)
- VNet peering: local vs. global, gateway transit
- Hub-and-spoke topology

### Network Security Groups (NSG)
- Inbound/outbound rules, priority order (lower = higher priority)
- Augmented security rules (service tags, ASGs)
- NSG flow logs → Log Analytics / Traffic Analytics
- Effective security rules (NIC-level vs. subnet-level merge)

### Azure Firewall
- DNAT, network, and application rule collections
- Threat intelligence filtering
- Forced tunneling and policy inheritance (Azure Firewall Manager)

### Load Balancing in Azure

| Service              | Layer | Use Case                                  |
|----------------------|-------|-------------------------------------------|
| Azure Load Balancer  | L4    | Internal/external TCP/UDP load balancing  |
| Application Gateway  | L7    | HTTP/HTTPS, WAF, URL routing, SSL offload |
| Azure Front Door     | L7    | Global CDN + WAF + HTTP load balancing    |
| Traffic Manager      | DNS   | Global DNS-based routing, failover        |

### DNS
- Azure DNS public zones vs. private zones
- Private DNS resolver (inbound/outbound endpoints)
- Split-horizon DNS

### Connectivity
- VPN Gateway: site-to-site (IPSec/IKE), point-to-site (OpenVPN/IKEv2), active-active
- ExpressRoute: private peering, Microsoft peering, Global Reach
- Azure Bastion - RDP/SSH without public IP
- Private Endpoints vs. Service Endpoints - differences in data path and DNS

### Network Watcher
- IP flow verify, Next Hop, Connection Troubleshoot
- Packet capture, Connection Monitor

### Common Questions

<details>
<summary>What is the difference between a Service Endpoint and a Private Endpoint?</summary>

- **Service Endpoint**: Extends your VNet's identity to an Azure service over the Microsoft backbone. Traffic still exits to the service's *public* IP - it just travels on Microsoft's private network rather than the internet. The service can restrict access to specific subnets via its firewall rules. No private IP is allocated in your VNet. DNS still resolves to the public IP.
- **Private Endpoint**: Places a NIC with a private IP from your VNet directly into the Azure service. Traffic never uses a public IP and never leaves the Microsoft backbone. DNS must be updated to resolve the service FQDN to the private IP (requires Private DNS zone integration). Supports access from on-premises over VPN/ExpressRoute.

Key practical differences: Private Endpoints work from on-premises; Service Endpoints do not. Private Endpoints prevent data exfiltration to other tenants' storage accounts (because a deny-all public rule blocks them); Service Endpoints alone do not provide this guarantee.
</details>

<details>
<summary>How does VNet peering differ from a VPN Gateway connection?</summary>

| | VNet Peering | VPN Gateway |
|---|---|---|
| Transport | Microsoft backbone (private) | IPSec/IKE encrypted tunnel |
| Latency | Same as intra-VNet (very low) | Higher (encryption overhead + gateway) |
| Bandwidth | High (no gateway bottleneck) | Capped by gateway SKU |
| Encryption | None needed (stays on MS fabric) | Yes, IPSec |
| Transitivity | Non-transitive by default | Supports transit routing |
| Cost | Charged per GB transferred | Gateway hourly cost + data transfer |
| Use case | VNet-to-VNet in Azure | Hybrid (Azure ↔ on-premises / other cloud) |

Use peering for Azure VNet-to-VNet connectivity. Use VPN Gateway for connecting to on-premises networks or other clouds.
</details>

<details>
<summary>How would you design a hub-and-spoke network for 10 workload VNets?</summary>

**Hub VNet** (shared services):
- Azure Firewall or NVA - centralized egress and east-west inspection
- VPN/ExpressRoute Gateway - on-premises connectivity with gateway transit enabled
- Azure Bastion - secure RDP/SSH without public IPs
- Private DNS Resolver - inbound/outbound endpoints; all Private DNS zones linked here

**Spoke VNets** (one per workload/team):
- Peered to hub with `allowForwardedTraffic: true` and `useRemoteGateways: true`
- Each spoke subnet has a UDR with `0.0.0.0/0 → Azure Firewall private IP` to force all traffic through the hub for inspection
- No direct peering between spokes - all spoke-to-spoke traffic hairpins through the hub firewall

**Governance**:
- Azure Policy to enforce UDR attachment and block direct internet egress from spokes
- Firewall Policy with rule collection groups per workload team
- Private DNS zones for each PaaS service, linked to the hub VNet
</details>

<details>
<summary>Where does an NSG take precedence - the subnet or the NIC?</summary>

Neither "overrides" the other - both NSGs are evaluated and **both must allow** the traffic for it to pass. Evaluation order:

- **Inbound**: Subnet NSG evaluated first, then NIC NSG.
- **Outbound**: NIC NSG evaluated first, then subnet NSG.

If either NSG has a Deny rule that matches the traffic, it is dropped - regardless of what the other NSG says. A Deny at the subnet level cannot be overridden by an Allow at the NIC level.

The most useful debugging tool is **Effective Security Rules** in the Azure portal or CLI (`az network nic list-effective-nsg`), which shows the merged result for a given NIC including both NSG levels and system default rules.
</details>

<details>
<summary>How does Azure Route Server work and when would you use it?</summary>

Azure Route Server is a managed BGP endpoint that lives inside your VNet. You peer your NVA (firewall, SD-WAN appliance, etc.) with Route Server using BGP. Route Server then automatically propagates routes learned from the NVA to all VNets peered to the hub (and vice versa) - eliminating the need to manually create and maintain UDRs as routes change.

**When to use it**: When you have a third-party NVA that dynamically advertises routes (e.g., Palo Alto, Fortinet, Cisco SD-WAN) and you want those routes automatically reflected in Azure without managing hundreds of static UDRs. Also used for BGP-based active-active NVA designs where route injection must be dynamic.

Without Route Server, adding a new on-premises subnet means manually updating UDRs in every spoke VNet. With Route Server, the NVA advertises the new prefix via BGP and it propagates automatically.
</details>

---

## 5. Azure Core Services

### Identity & Access
- Azure AD / Entra ID: tenants, directories, B2B vs. B2C
- RBAC: management plane vs. data plane, built-in roles, custom roles
- Managed Identities: system-assigned vs. user-assigned
- Conditional Access policies
- Privileged Identity Management (PIM) - JIT access

### Compute
- VMs: availability sets vs. availability zones vs. scale sets (VMSS)
- Azure Kubernetes Service (AKS) - covered in [§8 Kubernetes](#8-kubernetes)
- App Service plans: Free/Shared/Basic/Standard/Premium/Isolated (ASE)
- Azure Functions: consumption plan vs. premium plan vs. dedicated
- Container Instances (ACI) - serverless containers

### Storage
- Blob storage: tiers (Hot/Cool/Archive), lifecycle management, versioning
- Azure Files: SMB/NFS, Azure File Sync
- Managed disks: Standard HDD/SSD, Premium SSD, Ultra Disk
- Storage account redundancy: LRS, ZRS, GRS, GZRS, RA-GRS

### Key Vault
- Secrets, Keys (RSA/EC), Certificates
- Soft delete, purge protection
- Access policies vs. RBAC
- Key Vault Firewall and private endpoint integration

### Resource Organization
- Management groups → Subscriptions → Resource groups → Resources
- Azure Policy: audit, deny, deployIfNotExists, modify effects
- Blueprints (deprecated) / Azure Landing Zones

### Common Questions

<details>
<summary>What is the difference between a system-assigned and user-assigned managed identity?</summary>

- **System-assigned**: Created and lifecycle-bound to a specific Azure resource (e.g., a VM or Function App). When the resource is deleted, the identity is automatically deleted. One-to-one relationship - one identity per resource. Simple to use for single-resource scenarios.
- **User-assigned**: Created as a standalone Azure resource with its own lifecycle. Can be assigned to multiple resources simultaneously. Persists independently of any assigned resource. Useful when multiple resources need the same permissions - e.g., 10 VMs that all need to read from the same Key Vault. Assign one user-assigned identity to all 10 and grant that identity the role once, rather than granting 10 separate system-assigned identities individually.

Choose user-assigned when: sharing an identity across resources, pre-provisioning identity before the resource exists, or managing identity separately from infrastructure.
</details>

<details>
<summary>How do you restrict a storage account to only allow traffic from specific VNets?</summary>

Two complementary approaches:

**Service Endpoint (simpler, stays on public IP):**
1. Enable `Microsoft.Storage` service endpoint on the target subnet.
2. Add the subnet to the storage account's firewall allowlist.
3. Set the storage account's default network action to `Deny`.

**Private Endpoint (preferred for zero public exposure):**
1. Disable public network access on the storage account entirely.
2. Create a private endpoint in your VNet - this allocates a private IP for the storage account.
3. Create a Private DNS zone (`privatelink.blob.core.windows.net`) and link it to your VNet so the FQDN resolves to the private IP instead of the public one.
4. On-premises clients access it via VPN/ExpressRoute + custom DNS forwarding to the private resolver.

Private Endpoint is preferred when you need on-premises access, zero public surface, or protection against cross-tenant data exfiltration.
</details>

<details>
<summary>Explain the Azure resource hierarchy and how policies cascade.</summary>

The hierarchy top-to-bottom: **Management Groups → Subscriptions → Resource Groups → Resources**

Azure Policy assignments at any level are inherited by all child scopes:
- A policy assigned at a Management Group applies to every subscription, resource group, and resource beneath it.
- A policy assigned at a Subscription applies to all resource groups and resources in that subscription.
- **Deny effects are absolute** - a Deny at a parent scope cannot be overridden by a child scope. A subscription cannot opt out of a Management Group-level deny.
- **Audit and DeployIfNotExists** effects generate compliance data but don't block; Deny blocks the operation at ARM layer before it reaches the resource provider.

This enables a central platform team to enforce guardrails (e.g., "no public IP on VMs," "all storage must use HTTPS only") across the entire organization while allowing teams to self-service within those boundaries.
</details>

<details>
<summary>How would you grant a VM access to Key Vault without storing credentials?</summary>

1. **Enable a system-assigned managed identity** on the VM (one checkbox in the portal, or `identity { type = "SystemAssigned" }` in Terraform).
2. **Grant the identity a role on Key Vault** - e.g., `Key Vault Secrets User` (read secrets) using Azure RBAC, scoped to the specific vault or secret.
3. **In application code**, use `DefaultAzureCredential` from the Azure SDK. On the VM, it automatically requests a token from the Instance Metadata Service (IMDS) at `169.254.169.254` using the managed identity - no credentials needed in code, config files, or environment variables.

The token is short-lived and automatically refreshed. There are no secrets to rotate, no credentials to leak, and Azure AD audit logs record every access. This is the recommended pattern for any Azure workload accessing other Azure services.
</details>

---

## 6. Terraform & IaC

### Terraform Core Workflow
- `init` → `plan` → `apply` → `destroy`
- State file: local vs. remote backend (Azure Blob, S3, Terraform Cloud)
- State locking - prevents concurrent operations
- `terraform import` - bring existing resources under management
- `terraform state` commands: `list`, `show`, `mv`, `rm`

### HCL Syntax
- `variable`, `local`, `output` blocks
- `resource`, `data`, `module` blocks
- `count` vs. `for_each` - prefer `for_each` for maps/sets
- `dynamic` blocks
- `lifecycle` meta-arguments: `create_before_destroy`, `prevent_destroy`, `ignore_changes`
- `depends_on` - explicit dependency override

### Modules
- Root module vs. child modules
- Module sources: local, Git, Terraform Registry
- Module versioning and pinning
- Input variable validation blocks

### Providers
- Provider version constraints (`~>`, `>=`)
- Multiple provider configurations with aliases
- Provider authentication (env vars, managed identity, service principal)

### State Management
- Remote state data source (`terraform_remote_state`)
- Workspace isolation (`terraform workspace`)
- Separating state by environment vs. by component

### Terraform in CI/CD
- `terraform fmt -check` and `terraform validate` as PR gates
- `tflint`, `checkov`, `tfsec` for linting and security scanning
- Plan output as PR comment (Atlantis, Spacelift, GitHub Actions)
- Drift detection - scheduled plan with notification on non-empty diff

### Common Patterns

```hcl
# for_each over a map
resource "azurerm_resource_group" "rg" {
  for_each = var.resource_groups
  name     = each.key
  location = each.value.location
}

# Conditional resource creation
resource "azurerm_public_ip" "pip" {
  count = var.create_public_ip ? 1 : 0
  ...
}

# Dynamic block
dynamic "ingress" {
  for_each = var.ingress_rules
  content {
    from_port = ingress.value.from_port
    to_port   = ingress.value.to_port
    protocol  = ingress.value.protocol
  }
}
```

### Hands-On Exercises

<details>
<summary>Deploy a hub VNet + two spoke VNets with peering using modules</summary>

**Solution**: [`exercises/06-terraform/hub-spoke/`](exercises/06-terraform/hub-spoke/)

```
hub-spoke/
├── main.tf          # root module - wires hub + spoke modules together
├── variables.tf     # location, environment, spoke map
├── outputs.tf       # hub/spoke VNet IDs
└── modules/
    ├── hub/         # hub VNet + GatewaySubnet, AzureFirewallSubnet, AzureBastionSubnet
    └── spoke/       # spoke VNet + workload subnet + bidirectional peering
```

The root `main.tf` uses `for_each` over `var.spokes` (a map) so you can add or remove spokes without affecting others. Each spoke module creates both sides of the peering (spoke→hub and hub→spoke) so they're managed together.

```bash
cd exercises/06-terraform/hub-spoke
terraform init
terraform plan
terraform apply   # deploys hub + 2 spoke VNets with peering
```

Try adding a third spoke without destroying the existing ones:
```hcl
# In terraform.tfvars or variables.tf default:
spokes = {
  app  = { address_space = "10.1.0.0/16" }
  data = { address_space = "10.2.0.0/16" }
  mgmt = { address_space = "10.3.0.0/16" }  # new - only this is created
}
```
</details>

<details>
<summary>Store state in Azure Blob with locking; simulate a concurrent apply</summary>

**Solution**: [`exercises/06-terraform/remote-state/`](exercises/06-terraform/remote-state/)

Files:
- `backend.tf` - azurerm backend configuration with blob storage
- `simulate-locking.md` - step-by-step guide to observe lock collision

How Azure Blob locking works: when `terraform apply` starts, it acquires an exclusive **blob lease** on the `.tfstate` file. A second concurrent apply immediately fails with "Error acquiring the state lock" - it cannot corrupt the state because it can't acquire the lease.

```bash
# Setup storage account (one-time)
az storage account create -n tfstate$RANDOM -g rg-tfstate --sku Standard_LRS
az storage container create -n tfstate --account-name <name>

# Simulate lock collision: run two applies simultaneously
terraform apply -auto-approve &     # Terminal 1
terraform apply -auto-approve       # Terminal 2 - fails with lock error

# Inspect the lease
az storage blob show --container-name tfstate \
  --name "hub-spoke/dev.tfstate" --account-name <name> \
  --query "properties.lease"
```
</details>

<details>
<summary>Use `for_each` to deploy N VMs from a map variable</summary>

**Solution**: [`exercises/06-terraform/for-each-vms/`](exercises/06-terraform/for-each-vms/)

```
for-each-vms/
├── main.tf       # azurerm_linux_virtual_machine with for_each
└── variables.tf  # var.virtual_machines: map of VM name → config object
```

The key pattern - one NIC and one VM per map entry, addressed by a stable key:
```hcl
resource "azurerm_linux_virtual_machine" "vm" {
  for_each = var.virtual_machines
  name     = "vm-${each.key}"
  size     = each.value.size
  ...
}
```

Exercise: start with `web-01` and `web-02` deployed. Remove `web-01` from the map and run `terraform plan`. Observe that **only** `web-01` is destroyed - `web-02` is untouched. Then try the same with `count` using a list and removing index 0 - observe the cascading destroy/recreate.

```bash
cd exercises/06-terraform/for-each-vms
terraform init
terraform apply -var="default_ssh_public_key=$(cat ~/.ssh/id_ed25519.pub)"
```
</details>

<details>
<summary>Run `terraform plan` in a GitHub Actions workflow and post output as a PR comment</summary>

**Solution**: [`exercises/06-terraform/github-actions/terraform-plan.yml`](exercises/06-terraform/github-actions/terraform-plan.yml)

Copy this file to `.github/workflows/terraform-plan.yml` in your repo. The workflow:

1. Triggers on PRs that touch `.tf` or `.tfvars` files
2. Authenticates to Azure via **OIDC** - no stored client secrets
3. Runs `fmt -check`, `validate`, and `tfsec` as fast early gates
4. Runs `terraform plan` and captures output to a file
5. Posts a formatted comment on the PR with a status table and collapsible plan output
6. Deletes the previous plan comment on each new push (no stale comments)

Required GitHub secrets: `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`

Required Azure setup (one-time):
```bash
# Create App Registration with federated credential for GitHub Actions
az ad app create --display-name "github-terraform"
az ad app federated-credential create --id <app-id> --parameters '{
  "name": "github-actions",
  "issuer": "https://token.actions.githubusercontent.com",
  "subject": "repo:your-org/your-repo:ref:refs/heads/main",
  "audiences": ["api://AzureADTokenExchange"]
}'
```
</details>

### Common Questions

<details>
<summary>What is the difference between `count` and `for_each`?</summary>

- **`count`**: Takes an integer. Creates N copies of the resource, indexed `[0]...[N-1]`. Problem: if you remove an item from the middle of the list, Terraform recalculates all indices - it may want to destroy and recreate everything after that index. This is very destructive for production resources.
- **`for_each`**: Takes a map or set of strings. Creates one resource per key, addressed as `resource_type.name["key"]`. Removing one key only affects that specific resource - all others are untouched.

```hcl
# count - fragile with lists
resource "azurerm_subnet" "subnets" {
  count = length(var.subnet_names)
  name  = var.subnet_names[count.index]
}

# for_each - stable with maps
resource "azurerm_subnet" "subnets" {
  for_each = var.subnets  # map of name → config
  name     = each.key
  address_prefixes = [each.value.cidr]
}
```

**Rule**: Prefer `for_each` for almost all real-world use cases. Use `count` only for simple "create this resource or not" patterns: `count = var.enabled ? 1 : 0`.
</details>

<details>
<summary>How do you handle secrets in Terraform?</summary>

Never put secrets in `.tf` files or commit them to VCS. Options in order of preference:

1. **Environment variables**: `TF_VAR_db_password=secret terraform apply` - Terraform reads them automatically. Pulled from CI/CD secret store at runtime, never stored in code.
2. **`-var` flag**: `terraform apply -var="db_password=$DB_PASS"` - same principle, explicit injection.
3. **Data source from Key Vault**: Use `azurerm_key_vault_secret` data source to read the secret at apply time. Keeps it out of VCS but it still ends up in state.
4. **Mark variables as `sensitive = true`**: Terraform redacts them from plan/apply terminal output, but they still exist in state.

**State file is the main risk** - it stores all resource attributes in plaintext, including anything Terraform received from the provider. Mitigations:
- Use a remote backend with encryption at rest (Azure Blob with CMK, Terraform Cloud with encryption).
- Restrict IAM access to the state storage as tightly as production access.
- Consider using `terraform_data` or null resources to avoid writing secrets to state at all.
</details>

<details>
<summary>What happens if someone manually changes a resource that Terraform manages?</summary>

This is called **configuration drift**. On the next `terraform plan`, Terraform refreshes its state by querying the actual cloud API and compares the result to the desired configuration in your `.tf` files. It will produce a diff showing the manual change and plan to revert it back to the declared configuration. Running `terraform apply` will overwrite the manual change.

To handle this well:
- **Detect drift proactively**: Run scheduled `terraform plan` in CI (e.g., nightly) and alert on any non-empty plan. This catches drift before it causes an incident.
- **`terraform refresh`**: Manually sync state to reality without applying - useful to understand what drifted.
- **If the manual change is correct**: Update the `.tf` file to match it instead of letting Terraform revert it.
- **`ignore_changes` lifecycle**: Use sparingly when a resource attribute is intentionally managed outside Terraform (e.g., auto-scaling instance count).
</details>

<details>
<summary>How would you refactor a large monolithic Terraform config into modules?</summary>

1. **Identify logical groupings**: Networking, compute, databases, IAM - each becomes a module.
2. **Create module directories**: `modules/networking/`, `modules/compute/`, etc.
3. **Move resources**: Cut resources from root config into the module. Parameterize inputs via `variable` blocks. Expose outputs via `output` blocks.
4. **Replace in root config**: Add `module "networking" { source = "./modules/networking" ... }` blocks.
5. **Migrate state**: Run `terraform state mv <old_address> <new_address>` for each resource moved into a module. The new address format is `module.networking.azurerm_virtual_network.main`. This tells Terraform the resource already exists under the new address - preventing a destroy/recreate cycle.
6. **Verify**: Run `terraform plan` and confirm the output shows **no changes**. Any unexpected changes mean a state mv was missed or incorrect.

**Key risk**: If state migration is wrong, Terraform attempts to delete real resources. Always back up state before refactoring: `terraform state pull > backup.tfstate`.
</details>

<details>
<summary>How do you handle state when you need to rename a resource?</summary>

Use `terraform state mv` to rename the resource address in the state file before updating the `.tf` file:

```bash
# 1. Move the state entry to the new address
terraform state mv azurerm_virtual_network.old_name azurerm_virtual_network.new_name

# 2. Update the resource block name in your .tf file to match

# 3. Verify - plan should show no changes
terraform plan
```

Without `state mv`, Terraform sees the old name as "deleted" (destroy) and the new name as "new" (create) - resulting in a destroy/recreate of the actual cloud resource.

For resources in modules: `terraform state mv module.old_module.azurerm_vnet.main module.new_module.azurerm_vnet.main`.
</details>

---

## 7. Containers & Docker

### Images
- Dockerfile: `FROM`, `RUN`, `COPY`, `ADD`, `WORKDIR`, `ENV`, `ARG`, `EXPOSE`, `CMD`, `ENTRYPOINT`
- Layer caching - order instructions from least to most frequently changed
- Multi-stage builds - separate build and runtime stages to minimize image size
- `.dockerignore` - exclude files from build context
- Image tagging strategy: `latest` is unreliable; use SHA digests or semantic versions

### Containers
- Namespaces (PID, net, mnt, uts, ipc, user) - isolation
- cgroups - resource limits (CPU, memory)
- `docker run` flags: `-d`, `-p`, `-v`, `-e`, `--network`, `--restart`, `--cpus`, `--memory`
- Container networking modes: bridge, host, none, overlay

### Docker Compose
- `services`, `volumes`, `networks`
- `depends_on` (health checks vs. start order)
- Environment variable injection from `.env` files

### Registry
- Azure Container Registry (ACR): Basic/Standard/Premium, geo-replication, tasks
- Image scanning: Defender for Containers / Trivy
- Image signing (Notary v2 / cosign)

### Security
- Run as non-root user
- Read-only filesystem (`--read-only`)
- Drop capabilities (`--cap-drop ALL`)
- Don't store secrets in image layers or env vars - use secrets mounts

### Hands-On Exercises

<details>
<summary>Write a multi-stage Dockerfile for a Node.js app; compare image sizes</summary>

**Solution**: [`exercises/07-docker/multistage/`](exercises/07-docker/multistage/)

```
multistage/
├── Dockerfile    # two-stage: builder (full Node + devDeps) → runtime (prod only)
├── app.js        # simple HTTP server with graceful shutdown
└── package.json
```

The Dockerfile uses two `FROM` stages:
- **builder**: installs all dependencies (including devDependencies), compiles TypeScript
- **runtime**: copies only `dist/` + production `node_modules` from builder, runs as non-root

```bash
cd exercises/07-docker/multistage

# Build and compare sizes
docker build --target builder -t myapp:builder .
docker build -t myapp:runtime .
docker images myapp

# REPOSITORY   TAG       SIZE
# myapp        runtime   ~95MB   ← only what's needed to run
# myapp        builder   ~450MB  ← everything including build tools
```

Key techniques in the Dockerfile:
- Dependency manifests copied before source code (layer cache efficiency)
- `npm prune --omit=dev` in builder stage before the copy
- `dumb-init` as PID 1 for correct signal forwarding
- `--chown=node:node` on `COPY --from=builder` to set ownership in one layer
</details>

<details>
<summary>Build an image, push to ACR, pull and run it</summary>

**Solution**: [`exercises/07-docker/acr-workflow.sh`](exercises/07-docker/acr-workflow.sh)

Full end-to-end script covering: create ACR → authenticate → build → scan with Trivy → push → verify in registry → pull and run with a health check.

```bash
chmod +x exercises/07-docker/acr-workflow.sh
./exercises/07-docker/acr-workflow.sh myregistry myapp v1.0.0
```

Key commands the script demonstrates:
```bash
# Authenticate Docker to ACR (uses your az login session)
az acr login --name myregistry

# Build with labels for traceability
docker build -t myregistry.azurecr.io/myapp:v1.0.0 \
  --label "build.git-sha=$(git rev-parse --short HEAD)" .

# Push
docker push myregistry.azurecr.io/myapp:v1.0.0

# Verify tags in registry
az acr repository show-tags --name myregistry --repository myapp --orderby time_desc

# For CI/CD pipelines - use managed identity instead of az login:
# az acr build --registry myregistry --image myapp:v1.0.0 .
# (builds in the cloud, no local Docker needed)
```
</details>

<details>
<summary>Set memory/CPU limits and observe OOM kills with `docker stats`</summary>

**Solution**: [`exercises/07-docker/resource-limits.sh`](exercises/07-docker/resource-limits.sh)

The script demonstrates three scenarios:

1. **OOM kill**: Container limited to 50MB tries to allocate 200MB → kernel sends SIGKILL → `docker inspect` shows `OOMKilled: true`, exit code 137
2. **CPU limiting**: Infinite loop limited to 0.5 cores → `docker stats` shows ~50% CPU vs ~100% without a limit
3. **Live monitoring**: Shows the `docker stats` format string for a custom dashboard view

```bash
chmod +x exercises/07-docker/resource-limits.sh
./exercises/07-docker/resource-limits.sh

# Manual OOM experiment:
docker run --rm --memory 50m --memory-swap 50m python:3.12-alpine \
  python3 -c "x = []; [x.append(b'a'*10**7) for _ in range(100)]"
# → Killed (exit code 137)

# Watch live:
docker stats --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}/{{.MemLimit}}"
```
</details>

### Common Questions

<details>
<summary>What is the difference between `CMD` and `ENTRYPOINT`?</summary>

- **`ENTRYPOINT`**: Defines the executable that always runs. Cannot be overridden by arguments passed to `docker run` (only with the `--entrypoint` flag). Sets the container's "main process."
- **`CMD`**: Provides default arguments to `ENTRYPOINT`, or if no `ENTRYPOINT` is defined, the default command to run. Can be overridden by appending arguments to `docker run`.

**Best practice - use both together:**
```dockerfile
ENTRYPOINT ["nginx"]   # always runs nginx
CMD ["-g", "daemon off;"]  # default args, overridable
```
This lets you run `docker run myimage -c /custom/nginx.conf` to override args without changing the entrypoint.

**Exec form vs shell form:**
- Exec form: `["executable", "arg"]` - process receives signals directly (PID 1 gets SIGTERM).
- Shell form: `executable arg` - runs via `/bin/sh -c`, so your process is a child of sh and won't receive signals properly. Always prefer exec form for `ENTRYPOINT`.
</details>

<details>
<summary>How do you debug a container that exits immediately on start?</summary>

1. **Check logs**: `docker logs <container_id>` - view output before the exit. Often shows the error clearly.
2. **Inspect exit code**: `docker inspect <container_id> --format='{{.State.ExitCode}}'` - exit code 1 = app error, 127 = binary not found, 137 = OOM killed (SIGKILL), 143 = SIGTERM.
3. **Override the entrypoint**: `docker run --rm -it --entrypoint /bin/sh myimage` - get a shell inside the exact image to investigate manually.
4. **Check environment**: Missing required env vars are a very common cause. Verify with `docker run --rm myimage env`.
5. **Common causes**:
   - Entrypoint binary not found (wrong path, wrong architecture - e.g., amd64 image on arm64)
   - Missing config file or required mount
   - Permissions issue on the entrypoint script (not executable)
   - Application exiting immediately because a required service (DB, config endpoint) is unreachable
</details>

<details>
<summary>What is a dangling image and how do you remove them?</summary>

A dangling image is an image layer with no tag and no reference from any other image or running container. They are orphans left behind by builds - e.g., when you rebuild with the same tag (`myapp:latest`), the old layers lose their tag but remain on disk.

```bash
# List dangling images
docker images -f dangling=true

# Remove only dangling images
docker image prune

# Full cleanup: dangling images + stopped containers + unused networks + build cache
docker system prune

# Nuclear option (also removes unused tagged images)
docker system prune -a
```

In CI pipelines, dangling images accumulate quickly and can fill disk. Add `docker image prune -f` as a post-build step or run it on a schedule.
</details>

<details>
<summary>Explain the difference between bind mounts and volumes.</summary>

| | Bind Mount | Volume |
|---|---|---|
| Storage location | Specific host path (must exist) | Docker-managed (`/var/lib/docker/volumes/`) |
| Portability | Host-dependent | Portable across hosts |
| Performance (macOS/Windows) | Slower (file sync overhead) | Better (native I/O) |
| Management | Via host filesystem tools | Via Docker CLI (`docker volume`) |
| Best for | Development (mount source code) | Production persistent data |

**Bind mount example:**
```bash
docker run -v /host/src:/app/src myimage   # any host change reflects instantly in container
```

**Volume example:**
```bash
docker run -v mydata:/var/lib/postgresql/data postgres   # Docker manages the storage
```

For production, prefer named volumes - they're managed, portable, and easier to back up (`docker run --volumes-from` or `docker volume backup` patterns). Bind mounts are ideal in development for live-reloading source code without rebuilding the image.
</details>

---

## 8. Kubernetes

### Core Objects
- Pod, ReplicaSet, Deployment, StatefulSet, DaemonSet, Job, CronJob
- Service types: ClusterIP, NodePort, LoadBalancer, ExternalName
- Ingress + IngressController (NGINX, Azure Application Gateway Ingress Controller)
- ConfigMap, Secret (base64, not encrypted by default)
- PersistentVolume (PV) and PersistentVolumeClaim (PVC)
- Namespace - soft isolation; not a security boundary

### Scheduling & Resources
- `requests` vs. `limits` - scheduler uses requests; runtime enforces limits
- LimitRange and ResourceQuota
- Node affinity / pod affinity / anti-affinity
- Taints and tolerations
- Priority classes

### Networking
- CNI plugins (Calico, Azure CNI, Cilium)
- NetworkPolicy - default allow all; explicit deny with policies
- kube-proxy, iptables vs. IPVS mode
- CoreDNS - service discovery within cluster

### AKS-Specific
- System node pools vs. user node pools
- Cluster autoscaler + KEDA (event-driven autoscaling)
- Azure CNI vs. Kubenet
- Workload Identity (replaces AAD Pod Identity)
- Azure Key Vault CSI driver
- Managed node OS upgrades

### Security
- RBAC: ClusterRole, Role, ClusterRoleBinding, RoleBinding
- Pod Security Admission (replaces PSP)
- OPA Gatekeeper / Kyverno for policy enforcement
- Image pull secrets / ACR integration

### Observability
- `kubectl logs`, `kubectl exec`, `kubectl describe`, `kubectl events`
- Readiness vs. Liveness vs. Startup probes
- Container Insights → Log Analytics
- Prometheus + Grafana (Managed Prometheus in AKS)

### Hands-On Exercises

<details>
<summary>Deploy a Deployment with 3 replicas, expose via Service, and roll out an update</summary>

**Solution**: [`exercises/08-kubernetes/deployment-and-service.yaml`](exercises/08-kubernetes/deployment-and-service.yaml)

The manifest creates: Namespace → Deployment (3 replicas, rolling update strategy, readiness + liveness probes, topology spread) → ClusterIP Service.

```bash
kubectl apply -f exercises/08-kubernetes/deployment-and-service.yaml

# Watch pods come up
kubectl get pods -n demo -w

# Trigger a rolling update (new image version)
kubectl set image deployment/myapp app=nginx:1.27-alpine -n demo
kubectl annotate deployment myapp -n demo kubernetes.io/change-cause="Update to nginx 1.27"

# Watch the rolling update happen - one pod replaced at a time
kubectl rollout status deployment/myapp -n demo

# View history
kubectl rollout history deployment/myapp -n demo

# Rollback
kubectl rollout undo deployment/myapp -n demo

# Test the Service from inside the cluster
kubectl run curl -n demo --image=curlimages/curl --restart=Never -it --rm \
  -- curl -s http://myapp/
```

Key things to observe: with `maxUnavailable: 0`, the replica count goes to 4 during the update (3 old + 1 new) before old pods are terminated - this ensures zero downtime.
</details>

<details>
<summary>Write a NetworkPolicy that blocks all ingress except from a specific namespace</summary>

**Solution**: [`exercises/08-kubernetes/network-policy.yaml`](exercises/08-kubernetes/network-policy.yaml)

The manifest creates three policies:
1. `default-deny-all` - denies all ingress AND egress to every pod in the `backend` namespace
2. `allow-ingress-from-frontend` - opens port 8080 only from pods in the `frontend` namespace (and kube-system for health checks)
3. `allow-egress-api` - permits DNS (UDP/TCP 53) and egress to the `database` namespace on 5432

```bash
kubectl apply -f exercises/08-kubernetes/network-policy.yaml

# Test: allowed path (frontend → backend)
kubectl run test-allowed -n frontend --image=curlimages/curl --restart=Never -it --rm \
  -- curl --max-time 5 http://api-server.backend.svc.cluster.local:8080
# Expected: HTTP response

# Test: denied path (default namespace → backend)
kubectl run test-denied -n default --image=curlimages/curl --restart=Never -it --rm \
  -- curl --max-time 5 http://api-server.backend.svc.cluster.local:8080
# Expected: curl: (28) Connection timed out
```

> NetworkPolicy requires a CNI that supports it. In AKS, you must use **Azure CNI** or **Cilium** - Kubenet does not enforce NetworkPolicy.
</details>

<details>
<summary>Configure HPA based on CPU and observe scaling events</summary>

**Solution**: [`exercises/08-kubernetes/hpa.yaml`](exercises/08-kubernetes/hpa.yaml)

The manifest creates a Deployment (no `replicas` field - HPA owns this) + HPA v2 that scales between 2 and 10 pods targeting 50% CPU utilisation, with conservative scale-down behaviour (5-minute stabilisation window).

```bash
kubectl apply -f exercises/08-kubernetes/hpa.yaml

# Watch HPA status - TARGETS shows current/desired CPU%
kubectl get hpa myapp -n demo -w

# Generate load to trigger scale-up (run in a separate terminal)
kubectl run load -n demo --image=busybox --restart=Never -it --rm \
  -- sh -c "while true; do wget -q -O- http://myapp/; done"

# Watch pods being added
kubectl get pods -n demo -w

# See scaling events
kubectl describe hpa myapp -n demo | grep -A5 "Events:"

# Stop load and observe scale-down (takes ~5 min due to stabilisation window)
kubectl delete pod load -n demo
```

Common issue: `<unknown>/50%` in TARGETS means Metrics Server is not running or pods are missing `resources.requests.cpu`. HPA calculates utilisation as `actual_cpu / requests_cpu × 100`.
</details>

<details>
<summary>Mount a Key Vault secret into a pod using the CSI driver</summary>

**Solution**: [`exercises/08-kubernetes/keyvault-csi/`](exercises/08-kubernetes/keyvault-csi/)

```
keyvault-csi/
├── secretproviderclass.yaml   # maps Key Vault secrets to mount paths + K8s Secret sync
└── pod-with-secret.yaml       # ServiceAccount (with Workload Identity) + Pod with CSI volume
```

The `SecretProviderClass` tells the driver which vault, which secrets, and optionally syncs them into a Kubernetes Secret for env var injection. The Pod uses a `csi` volume that mounts secrets as files at `/mnt/secrets/`.

```bash
# Replace placeholders in both files first:
# <managed-identity-client-id>, <azure-tenant-id>, my-keyvault

kubectl apply -f exercises/08-kubernetes/keyvault-csi/secretproviderclass.yaml
kubectl apply -f exercises/08-kubernetes/keyvault-csi/pod-with-secret.yaml

# Verify secrets are mounted as files
kubectl exec -n demo myapp-pod -- ls /mnt/secrets/
kubectl exec -n demo myapp-pod -- cat /mnt/secrets/db-password

# Verify env vars (from synced Kubernetes Secret)
kubectl exec -n demo myapp-pod -- env | grep DB_PASSWORD

# Debug if pod won't start
kubectl describe pod myapp-pod -n demo | grep -A20 "Events:"
```

The two-file approach (SecretProviderClass + Pod) is the production pattern. The SecretProviderClass is owned by the platform team; the Pod is owned by the application team.
</details>

### Common Questions

<details>
<summary>What is the difference between a Deployment and a StatefulSet?</summary>

- **Deployment**: Manages stateless pods. Pods are interchangeable - they can be created, deleted, or rescheduled to any node without consequence. Pods get random names (e.g., `myapp-6d8f9b-xkp2q`). Rolling updates replace pods in any order. Scale up and down freely.
- **StatefulSet**: Manages stateful pods where identity matters. Each pod has a **stable, persistent identity**: stable network name (`myapp-0`, `myapp-1`, ...), a PVC bound to that specific pod that persists across restarts, and ordered startup/shutdown (`myapp-0` is always ready before `myapp-1` starts). Pods are replaced in-place with the same name and storage.

Use StatefulSets for: databases (MySQL, PostgreSQL), message brokers (Kafka, RabbitMQ), distributed systems (Zookeeper, Elasticsearch, Cassandra) - anything where pod identity or persistent ordered storage is required.
</details>

<details>
<summary>How does Kubernetes handle pod restart vs. node failure?</summary>

**Pod crash (container exits non-zero):**
The kubelet on the node detects the container exit and applies the pod's `restartPolicy` (default: `Always`). It restarts the container with exponential backoff: 10s, 20s, 40s, up to 5 minutes between attempts. `CrashLoopBackOff` status indicates repeated failures. The pod stays on the same node; no rescheduling occurs.

**Node failure:**
1. The node stops sending heartbeats to the API server.
2. After `node-monitor-grace-period` (~40s default), the node is marked `NotReady`.
3. After `pod-eviction-timeout` (~5 min default), the node controller marks pods on that node as `Terminating` and the ReplicaSet controller creates replacement pods on healthy nodes.

**Important nuance for StatefulSets**: StatefulSet pods on a failed node are *not* automatically rescheduled until the node is confirmed deleted or you force-delete the pod (`kubectl delete pod --force --grace-period=0`). This prevents split-brain scenarios where two instances of a stateful pod could run simultaneously with the same persistent volume.
</details>

<details>
<summary>What happens when you delete a pod directly vs. scaling the Deployment to 0?</summary>

**Delete a pod directly (`kubectl delete pod myapp-abc`):**
The pod is terminated. The ReplicaSet controller immediately detects that the actual pod count dropped below the desired count and creates a replacement. The pod is replaced automatically - effective downtime is only the time for scheduling + container startup.

**Scale Deployment to 0 (`kubectl scale deployment myapp --replicas=0`):**
Sets `replicas: 0` in the Deployment spec. The ReplicaSet controller terminates all pods and does *not* create replacements - because 0 is the desired state. The Deployment and ReplicaSet objects remain. Scale back with `kubectl scale deployment myapp --replicas=3`.

Use scaling to 0 for: planned maintenance, cost savings in dev environments, or temporarily disabling a service. Do not use it as a "restart" mechanism - use `kubectl rollout restart deployment/myapp` for that (performs a rolling restart without downtime).
</details>

<details>
<summary>How do you roll back a bad deployment?</summary>

```bash
# View rollout history with change-cause annotations
kubectl rollout history deployment/myapp

# Roll back to the previous revision
kubectl rollout undo deployment/myapp

# Roll back to a specific revision
kubectl rollout undo deployment/myapp --to-revision=3

# Watch rollback progress
kubectl rollout status deployment/myapp

# Verify - check which image is now running
kubectl describe deployment myapp | grep Image
```

Kubernetes keeps a configurable number of old ReplicaSets (controlled by `spec.revisionHistoryLimit`, default 10). Rolling back simply scales the old ReplicaSet back up to the desired count and scales the current broken one down to zero. The rollback itself follows the same rolling update strategy (maxUnavailable, maxSurge).

**Pro tip**: Annotate deployments with `kubernetes.io/change-cause` to make history readable: `kubectl annotate deployment myapp kubernetes.io/change-cause="deploy v1.2.3 - add feature X"`.
</details>

<details>
<summary>Explain how service discovery works inside a cluster.</summary>

Kubernetes uses **CoreDNS** as the cluster DNS server. The flow:

1. Every Service object gets a DNS A record: `<service-name>.<namespace>.svc.cluster.local` → resolves to the Service's ClusterIP.
2. When a pod does a DNS lookup for `myservice` (within the same namespace), its `/etc/resolv.conf` points to CoreDNS, which resolves it to the ClusterIP.
3. The ClusterIP is a virtual IP - no process listens on it directly. Instead, **kube-proxy** maintains iptables (or IPVS) rules on every node that DNAT traffic hitting the ClusterIP to one of the healthy pod IPs selected by the Service's label selector.
4. The **Endpoints** (or **EndpointSlice**) controller keeps the list of healthy pod IPs up to date. When a pod fails its readiness probe, it's removed from the endpoints and stops receiving traffic.

For headless services (`clusterIP: None`): DNS returns the individual pod IPs directly instead of a VIP - used by StatefulSets so clients can connect to specific pods by name.
</details>

---

## 9. CI/CD Pipelines

### Concepts
- CI: every commit triggers build + test; fast feedback
- CD (Delivery): artifact is always in a deployable state; manual gate to prod
- CD (Deployment): automated all the way to production
- Artifact promotion: build once, promote the same artifact through environments
- Feature flags / dark launches as an alternative to branching strategies
- GitOps: Git as the source of truth; operator reconciles desired vs. actual state (ArgoCD, Flux)

### Azure DevOps
- Pipelines as code: `azure-pipelines.yml`
- Stages, jobs, steps, tasks
- Variable groups and Key Vault linking
- Environments with approval gates and deployment strategies
- Service connections (OIDC/workload identity federation preferred over SP secrets)
- Artifacts feed for NuGet/npm/Docker packages
- Branch policies: required reviewers, build validation, comment resolution

### GitHub Actions
- Workflow, job, step, action
- `on:` triggers: push, pull_request, schedule, workflow_dispatch
- Reusable workflows (`workflow_call`) and composite actions
- OIDC authentication to Azure - no stored secrets
- Environments with protection rules
- Self-hosted vs. GitHub-hosted runners

### Best Practices
- Pin action versions to SHAs (supply-chain security)
- Cache dependencies (`actions/cache`)
- Fail fast on lint/test before running expensive builds
- Never put secrets in pipeline YAML - use secret stores
- Scan IaC and container images in pipeline

### Common Questions

<details>
<summary>What is the difference between a build pipeline and a release pipeline?</summary>

- **Build pipeline (CI)**: Triggered by code commits. Compiles code, runs unit and integration tests, performs static analysis and security scanning, then builds and publishes a versioned, immutable artifact (container image, NuGet package, zip). Runs on every commit to provide fast feedback. The artifact does not change between environments.
- **Release pipeline (CD)**: Takes a versioned artifact from the build pipeline and deploys it through environments (dev → staging → prod). Manages environment-specific configuration, approval gates, deployment strategies (blue/green, canary), and post-deploy smoke tests. The artifact is promoted - not rebuilt - through environments.

**Key principle**: Build once, deploy everywhere. Rebuilding the artifact per environment introduces the risk that dev and prod contain different binaries. Artifact promotion ensures you test exactly what you ship.
</details>

<details>
<summary>How would you prevent a bad deployment from reaching production?</summary>

Defense in depth - each layer catches different failure modes:

1. **Automated tests in CI**: Unit, integration, and e2e tests block the pipeline if they fail. Fail fast before anything is built or deployed.
2. **IaC and security scanning**: checkov/tfsec, container image scanning (Trivy), and SAST block on policy violations before deployment.
3. **Progressive environments**: Deploy dev → staging → prod with automated smoke tests and health checks as gates between each.
4. **Approval gates**: Required human sign-off before production deployment (especially for high-risk changes).
5. **Deployment strategies**:
   - *Canary*: Route 5–10% of production traffic to the new version, monitor error rate and latency, auto-promote or roll back based on metrics.
   - *Blue/green*: Deploy alongside current version, switch traffic instantly, rollback by pointing back.
6. **Feature flags**: Decouple deployment from release - ship code disabled, enable for internal users first, then progressively roll out.
7. **Automated rollback**: If post-deploy health check fails, automatically revert to the previous version.
</details>

<details>
<summary>How do you share pipeline configuration across many repos?</summary>

**Azure DevOps - YAML Templates:**
```yaml
# In shared repo: templates/build.yml
steps:
  - task: Docker@2
    inputs:
      command: build

# In consuming repo: azure-pipelines.yml
extends:
  template: templates/build.yml@shared-templates
  parameters:
    imageName: myapp
```
Enforced via "required template" branch policies - pipelines that don't extend the approved template are blocked.

**GitHub Actions - Reusable Workflows:**
```yaml
# In shared repo: .github/workflows/build.yml
on:
  workflow_call:
    inputs:
      image-name:
        required: true
        type: string

# In consuming repo
jobs:
  build:
    uses: my-org/shared-workflows/.github/workflows/build.yml@main
    with:
      image-name: myapp
```
For step-level reuse: composite actions published to the same org. Both approaches let you update pipeline standards centrally - update the template once, all consumers pick it up on next run.
</details>

<details>
<summary>How do you authenticate a pipeline to Azure without storing a client secret?</summary>

Use **OIDC (Workload Identity Federation)** - the modern, secret-free approach:

1. In Azure AD, create a federated credential on an App Registration (or user-assigned managed identity) that trusts OIDC tokens issued by your CI/CD platform (GitHub Actions or Azure DevOps).
2. The pipeline requests a short-lived OIDC token from the platform's token endpoint.
3. The pipeline exchanges that token for an Azure access token via `az login --federated-token` or the platform's Azure login action.
4. No client secret or certificate is stored anywhere - the trust relationship is declarative configuration in Azure AD.

**GitHub Actions:**
```yaml
- uses: azure/login@v2
  with:
    client-id: ${{ secrets.AZURE_CLIENT_ID }}
    tenant-id: ${{ secrets.AZURE_TENANT_ID }}
    subscription-id: ${{ secrets.AZURE_SUBSCRIPTION_ID }}
    # No client-secret needed - uses OIDC
```

**Azure DevOps**: Create a Workload Identity Federation service connection in Project Settings. The token exchange happens transparently.

Tokens are short-lived (minutes), scoped to the specific pipeline run, and there's nothing to rotate or leak.
</details>

---

## 10. Git & Version Control

### Key Concepts
- `merge` vs. `rebase` vs. `squash` - when to use each
- `cherry-pick`, `bisect`, `reflog`
- Branching strategies: trunk-based development, Gitflow, GitHub Flow
- Merge conflicts - how to resolve and how to prevent
- `git reset` (soft/mixed/hard) vs. `git revert`
- Hooks: `pre-commit`, `commit-msg`, `pre-push`
- Monorepo vs. polyrepo trade-offs
- Protected branches and CODEOWNERS

### Common Questions

<details>
<summary>What is the difference between `git merge` and `git rebase`?</summary>

- **`git merge`**: Creates a new merge commit with two parents - the tip of the current branch and the tip of the merged branch. Preserves full history exactly as it happened, including the branching points. Non-destructive (no commits are rewritten). The resulting history is a DAG (directed acyclic graph), which some find harder to read.
- **`git rebase`**: Replays commits from your branch on top of the target branch, as if you had branched from its current tip. Results in a clean linear history with no merge commits. Each rebased commit gets a new SHA (history is rewritten). **Never rebase commits that have been pushed to a shared branch** - it rewrites history and causes problems for anyone who based work on those commits.

**Rule of thumb:**
- Use `merge` to integrate shared/public branches (feature → main): preserves history, safe.
- Use `rebase` locally to keep a feature branch up to date with main before opening a PR: gives a clean base, easier review.
- Interactive rebase (`git rebase -i`) to clean up local commits (squash, fixup, reword) before sharing.
</details>

<details>
<summary>How do you undo the last commit without losing changes?</summary>

```bash
git reset --soft HEAD~1   # moves HEAD back one commit, keeps changes staged
git reset HEAD~1          # (--mixed, default) keeps changes in working tree, unstaged
git reset --hard HEAD~1   # DESTRUCTIVE - discards all changes permanently
```

For already-pushed commits, prefer `git revert HEAD` instead - it creates a new commit that undoes the changes, preserving history (safe for shared branches). `git reset` rewrites history and should only be used on commits that haven't been pushed.
</details>

<details>
<summary>Your colleague force-pushed to main and overwrote your commit - how do you recover it?</summary>

Git never truly deletes commits immediately - they stay in the reflog for 30–90 days.

**On your own machine** (if you had the commit locally):
```bash
git reflog                         # find your commit's SHA in the local history
git checkout -b recovery <SHA>     # create a branch at that commit
git push origin recovery           # push to remote for safety
```

**From a remote clone** that still had your commit:
```bash
git log origin/main@{1}            # @{1} = previous state of the remote ref
# or
git fetch --all
git reflog show origin/main        # shows every position origin/main has been at
```

**If nobody has the commit anymore**: It may be gone if it was only in the colleague's local reflog and they've already garbage collected. This is why force-pushing to shared branches is dangerous and should be protected against with branch protection rules (`--force` blocked on main/master).
</details>

<details>
<summary>What is a detached HEAD state?</summary>

HEAD normally points to a **branch name** (e.g., `refs/heads/main`), which in turn points to the latest commit on that branch. In detached HEAD state, HEAD points directly to a **commit SHA** instead of a branch.

**How you get there:**
```bash
git checkout abc1234        # checkout a specific commit
git checkout v1.0.0         # checkout a tag
git checkout origin/main    # checkout a remote branch without creating a local one
```

**The risk**: Any commits you make in this state are not on any branch. They're reachable only via reflog and will be garbage collected after ~30 days unless you create a branch:
```bash
git checkout -b new-branch    # save your work to a branch before leaving detached HEAD
```

**Practical use**: Detached HEAD is fine for read-only exploration (browsing old commits, running old code). Just don't make commits you intend to keep without creating a branch first.
</details>

---

## 11. Certificates & PKI

### Fundamentals
- Asymmetric cryptography: public key encrypts, private key decrypts (or sign/verify)
- X.509 certificate structure: Subject, Issuer, SANs, validity period, public key, signature
- Certificate chain: leaf → intermediate CA(s) → root CA
- Trust store - OS / browser / JVM trust anchors
- Certificate transparency (CT) logs

### Certificate Lifecycle

```
1. Generate private key (RSA 2048/4096 or ECDSA P-256/P-384)
2. Create Certificate Signing Request (CSR) - embeds public key + metadata
3. CA validates identity and signs CSR → issues certificate
4. Install certificate + private key on server
5. Monitor expiry, renew before expiry (typically 30–60 days before)
6. Rotate and revoke old certificate (CRL / OCSP)
```

### Creating Certificates with OpenSSL

```bash
# Generate private key
openssl genrsa -out server.key 4096

# Create CSR
openssl req -new -key server.key -out server.csr \
  -subj "/CN=myapp.example.com/O=MyOrg/C=US"

# Self-signed (dev only)
openssl req -x509 -newkey rsa:4096 -keyout key.pem -out cert.pem \
  -days 365 -nodes -subj "/CN=localhost"

# Inspect a certificate
openssl x509 -in cert.pem -text -noout

# Check expiry
openssl x509 -enddate -noout -in cert.pem

# Verify chain
openssl verify -CAfile ca-bundle.crt server.crt

# Test TLS handshake
openssl s_client -connect myapp.example.com:443 -servername myapp.example.com
```

### Let's Encrypt / ACME
- ACME protocol: HTTP-01, DNS-01, TLS-ALPN-01 challenge types
- `certbot` - automated issuance and renewal
- DNS-01 required for wildcard certs
- Auto-renewal via cron/systemd timer: `certbot renew --quiet`
- 90-day cert lifetime forces automation

### Azure Key Vault Certificates
- Key Vault can act as subscriber to DigiCert / GlobalSign (auto-renewal)
- Or import externally signed certs
- Certificate policy controls key type, validity, issuer, auto-rotation
- Notification via EventGrid on `CertificateNearExpiry`
- Reference in App Service / AKS via Key Vault CSI or managed certificate

### mTLS (Mutual TLS)
- Both client and server present certificates
- Used for service-to-service auth (Istio, App Gateway, API Management)

### Certificate Rotation Checklist
- [ ] New cert issued and validated before old cert expires
- [ ] Old cert revoked (OCSP/CRL updated)
- [ ] All consuming services reloaded (zero-downtime reload vs. restart)
- [ ] Monitoring alert cleared; new expiry date in monitoring

### Common Questions

<details>
<summary>What is the difference between a CA-signed and a self-signed certificate?</summary>

- **Self-signed**: The certificate is signed by its own private key - it is its own issuer. Any client must be explicitly configured to trust it (add to trust store). Not trusted by default by browsers, OS, JVMs, or curl. Fine for internal dev/test environments; never for internet-facing or production services where clients are not under your control.
- **CA-signed**: Signed by a Certificate Authority whose root certificate is pre-installed in the client's trust store (browser, OS, JVM all ship with a curated list of trusted root CAs). The chain of trust: your leaf cert → zero or more intermediate CAs → root CA (in the trust store). Clients trust your cert automatically because they already trust the root CA that signed it.

When you install a CA-signed cert, you must include the **full chain** (leaf + intermediates) on your server so clients can build the path to a root they trust. Omitting the intermediate is a very common misconfiguration that causes "certificate not trusted" errors on some clients but not others (those that cached the intermediate).
</details>

<details>
<summary>Walk me through the TLS handshake.</summary>

**TLS 1.3** (current standard, simplified):
1. **ClientHello**: Client sends supported TLS versions, cipher suites, a random nonce, and a DH key share for each supported group.
2. **ServerHello**: Server selects the cipher suite and TLS version, sends its own DH key share. Both sides can now independently derive the shared secret (no RSA key exchange in TLS 1.3 - forward secrecy is built in).
3. **Server Certificate + CertificateVerify**: Server sends its X.509 certificate chain. Client verifies: valid CA signature, not expired, CN/SAN matches the hostname, chain traces to a trusted root. Server proves it holds the private key by signing a hash of the handshake transcript.
4. **Finished messages**: Both sides exchange a MAC over the entire handshake transcript to confirm nothing was tampered with.
5. **Application data**: Symmetric encryption begins using keys derived from the DH exchange.

TLS 1.3 achieves this in **1 round trip** (vs. TLS 1.2's 2), reducing connection latency. Session resumption (0-RTT) can reduce it further at the cost of replay attack risk.
</details>

<details>
<summary>What is certificate pinning and what are the risks?</summary>

Certificate pinning hardcodes an expected certificate fingerprint or public key hash in a client application. The client rejects any certificate that doesn't match, even if it's otherwise valid and signed by a trusted CA. Used in mobile apps and high-security APIs to prevent MITM attacks using fraudulently issued certificates (a CA being compromised and issuing a cert for your domain to an attacker).

**Risks and failure modes:**
- If the pinned certificate expires or must be rotated (security incident, CA compromise, renewal), every client using that app version will fail until it updates. This has caused high-profile outages (Twitter, WhatsApp, Spotify).
- Pinning breaks corporate TLS inspection proxies, which issue their own certificates to inspect HTTPS traffic - employees on corporate networks may be unable to use your app.
- Static pins in old app versions (that users haven't updated) become a permanent operational hazard.

**Mitigations if you must use it:**
- Pin the **public key of an intermediate CA**, not the leaf certificate - keys rotate less frequently than certs.
- Always pin at least **two keys** (primary + backup) so you can rotate without breaking clients.
- Set a short `max-age` on HPKP if using HTTP-based pinning (now deprecated).
</details>

<details>
<summary>How would you automate certificate renewal for 200 services?</summary>

The approach depends on where the certs live:

**Kubernetes (preferred):**
Deploy `cert-manager`. It watches `Certificate` CRDs, automatically requests/renews certs from Let's Encrypt (or your internal CA), stores them as Kubernetes Secrets, and can trigger pod reload via annotations. Zero manual intervention.
```yaml
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: myapp-tls
spec:
  secretName: myapp-tls-secret
  issuerRef:
    name: letsencrypt-prod
    kind: ClusterIssuer
  dnsNames:
    - myapp.example.com
```

**Azure Key Vault (non-Kubernetes):**
Configure Key Vault certificates with auto-renewal via DigiCert or GlobalSign integration. Subscribe to the `CertificateNearExpiry` EventGrid event to trigger a function that rotates the cert in consuming services (App Service, Application Gateway, etc.).

**VM-based services:**
Run `certbot renew` on a schedule (cron/systemd timer). Use `--deploy-hook` to reload the service after renewal. Centralize with Ansible if managing many servers.

**Cross-cutting concern - expiry monitoring:**
Run a scheduled job that scans all cert expiries and alerts at 30 days and 7 days. A cert that expires silently is the real failure mode - automation helps, but monitoring catches gaps.
</details>

<details>
<summary>What is OCSP stapling?</summary>

**Background**: OCSP (Online Certificate Status Protocol) lets clients check if a certificate has been revoked before trusting it. Without stapling, the client must make a separate HTTP request to the CA's OCSP responder for every new TLS connection - adding latency and creating a privacy issue (the CA learns every site you visit and when).

**OCSP Stapling**: The web server fetches a signed, time-stamped OCSP response from the CA proactively and "staples" it to the TLS handshake. The client receives the revocation status inline - no extra round trip, no privacy leak, and no dependency on the CA's OCSP responder being available.

The stapled response is signed by the CA so clients can verify it hasn't been tampered with even though it came from the server.

**Nginx configuration:**
```nginx
ssl_stapling on;
ssl_stapling_verify on;
resolver 8.8.8.8 valid=300s;   # DNS resolver for fetching OCSP response
ssl_trusted_certificate /etc/nginx/ca-bundle.crt;  # chain for verification
```

**Must-Staple**: An X.509 extension that tells clients to reject the connection if no OCSP response is stapled - provides hard guarantees but can cause outages if the server fails to fetch a fresh response.
</details>

---

## 12. Secrets Management

### Core Principles
- Never store secrets in code, environment variables (in plain Dockerfiles), or CI pipeline YAML
- Secret rotation - how do apps handle secret reload without restart?
- Zero-trust: least-privilege access, time-bounded tokens, audit logs

### Azure Key Vault
- Secrets, Keys, Certificates - distinct object types
- Versioning - applications should reference by name, not version (to pick up rotation)
- Access with managed identity (preferred) or service principal
- Key Vault references in App Service / Azure Functions (`@Microsoft.KeyVault(...)`)
- CSI driver in AKS - mounts secrets as files or env vars

### HashiCorp Vault
- Dynamic secrets: Vault generates short-lived credentials (DB, cloud, SSH)
- Auth methods: AppRole, Kubernetes (JWT), OIDC, AWS IAM
- Policies: path-based ACL
- Secret engines: KV v2, database, PKI, transit (encryption-as-a-service)
- Agent sidecar / Vault Injector for Kubernetes

### Best Practices
- Rotate all secrets regularly (automate it)
- Separate secrets by environment - prod vault ≠ dev vault
- Alert on secret access anomalies
- Use short-lived tokens (OIDC/JWT) over long-lived static credentials

---

## 13. Monitoring, Logging & Observability

### The Three Pillars

| Pillar  | Tool Examples                 | What It Answers           |
|---------|-------------------------------|---------------------------|
| Metrics | Prometheus, Azure Monitor     | Is the system healthy?    |
| Logs    | ELK, Log Analytics, Loki      | What happened and when?   |
| Traces  | Jaeger, Application Insights  | Where is the slowness?    |

### Azure Monitor Stack
- Log Analytics workspace - central log repository (KQL query language)
- Azure Monitor Metrics - time-series, 93-day retention
- Application Insights - APM, distributed tracing, live metrics
- Container Insights - AKS pod/node metrics and logs
- Diagnostic settings - route resource logs to Log Analytics / Storage / Event Hub
- Alerts: metric alerts, log query alerts, activity log alerts

### KQL Basics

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

### SLIs, SLOs, SLAs
- SLI: what you measure (e.g., request success rate)
- SLO: target for the SLI (e.g., 99.9% over 30 days)
- SLA: contractual commitment (typically less ambitious than internal SLO)
- Error budget: `1 - SLO` - how much failure is allowed

### Alerting Principles
- Alert on symptoms, not causes (page on high error rate, not high CPU)
- Every alert should be actionable
- Minimize noise - alert fatigue is a real failure mode
- Runbooks linked from every alert

---

## 14. Security & DevSecOps

### Shift-Left Security
- Pre-commit hooks: secret scanning (git-secrets, truffleHog, gitleaks)
- SAST: static analysis in PR (SonarQube, Semgrep, CodeQL)
- Dependency scanning: Dependabot, Snyk, OWASP Dependency-Check
- Container image scanning: Trivy, Clair, Defender for Containers
- IaC scanning: checkov, tfsec, Terrascan

### Zero Trust Principles
- Verify explicitly - authenticate and authorize every request
- Use least privilege - JIT access, minimal permissions
- Assume breach - segment networks, encrypt in transit and at rest, monitor everything

### Azure Security
- Microsoft Defender for Cloud - posture management (CSPM) + workload protection (CWPP)
- Defender for Containers, Defender for Servers
- Azure Policy for compliance guardrails
- Microsoft Sentinel - cloud-native SIEM/SOAR
- Just-in-time VM access (Defender for Servers)

### Common Vulnerability Classes
- Injection (SQL, command, LDAP)
- Broken authentication / misconfigured IAM
- Sensitive data exposure (unencrypted storage, plaintext secrets)
- Insecure deserialization
- Vulnerable and outdated components
- Security misconfiguration (default credentials, open S3 buckets)

### Common Questions

<details>
<summary>What is RBAC and how does it differ from ABAC?</summary>

- **RBAC (Role-Based Access Control)**: Permissions are assigned to roles, and roles are assigned to identities (users, groups, service principals). Access decisions are: "Does this identity have a role that permits this action on this resource?" Simple, auditable, and easy to reason about. Azure RBAC is pure RBAC - you assign built-in or custom roles scoped to a management group, subscription, resource group, or individual resource.
- **ABAC (Attribute-Based Access Control)**: Access decisions consider attributes of the identity, the resource, the action, and the environment. Enables fine-grained policies that RBAC can't express - e.g., "allow read access to blobs tagged `classification=public` only" or "allow access only between 9am–5pm from corporate IPs." Azure Storage supports ABAC via role assignment conditions on blob index tags.

In practice, Azure uses RBAC as the foundation with ABAC conditions as an optional refinement layer. In an interview, the key distinction to land is: RBAC grants access based on *who you are* (role); ABAC grants access based on *who you are + what you're accessing + when/where*.
</details>

<details>
<summary>How would you detect if a service account's credentials were leaked?</summary>

**Detection signals:**
1. **Anomalous access patterns**: SIEM (Microsoft Sentinel) correlation rules alerting on access from unexpected IP ranges, geolocations, or times of day inconsistent with the service's normal behavior.
2. **Volume anomalies**: Sudden spike in API calls, data reads, or egress volume from the service principal - potential data exfiltration.
3. **Azure AD sign-in logs**: Filter by service principal. Look for successful auth from unexpected locations or following a burst of failed attempts (credential stuffing).
4. **Key Vault audit logs**: Alert when a secret is accessed by a principal that shouldn't need it, or accessed outside normal hours.
5. **Secret scanning tools**: gitleaks, GitHub secret scanning, truffleHog scanning Git history for accidentally committed credentials.

**Immediate response:**
1. Rotate/revoke the credential immediately - don't wait to confirm the breach.
2. Revoke all active sessions issued with that credential.
3. Review audit logs for the access window between credential issuance and discovery.
4. Treat everything the credential could have accessed as potentially compromised.
5. Postmortem: how did it leak? Improve controls (managed identity instead of SP secret, secret scanning in CI, vault-based injection).
</details>

<details>
<summary>What tools do you use in a CI pipeline to enforce security?</summary>

Stage them earliest-to-latest to fail fast on the cheapest checks:

| Stage | Tool | What It Catches |
|---|---|---|
| Pre-commit / PR | gitleaks, truffleHog | Secrets and credentials in code |
| PR | Semgrep, CodeQL, SonarQube | SAST - code-level vulnerabilities (injection, etc.) |
| PR | Dependabot, Snyk | Vulnerable dependencies |
| PR | checkov, tfsec, Terrascan | IaC misconfigurations (open ports, no encryption, etc.) |
| Build | Trivy, Grype | CVEs in container base images and packages |
| Post-build | Trivy, Defender for Containers | Image scanning before pushing to registry |
| Deploy gate | OPA/Gatekeeper, Azure Policy | Policy enforcement at deploy time |

**Philosophy**: Every tool that runs before the build provides free feedback with no deployment risk. Tools that run against the built artifact (image scanning) catch what static analysis missed. Tools at deploy time are the last line of defense and should rarely be the first time something is caught.
</details>

<details>
<summary>Explain the principle of least privilege in the context of a Kubernetes cluster.</summary>

Least privilege in Kubernetes means every component gets only the access it needs - nothing more:

**RBAC:**
- Create specific `Role` objects with only the verbs and resources required (e.g., `get,list,watch` on `pods` in one namespace). Avoid `cluster-admin` except for cluster operators.
- Use `RoleBinding` (namespace-scoped) rather than `ClusterRoleBinding` unless cluster-wide access is genuinely required.
- Audit RBAC regularly: `kubectl auth can-i --list --as=system:serviceaccount:namespace:sa-name`

**Workload Identity:**
- Each pod should have its own Kubernetes service account - never use the `default` service account for workloads.
- Use Workload Identity (AKS) to bind a service account to a specific Azure managed identity with only the Azure RBAC roles it needs, scoped to specific resources.

**Pod-level:**
```yaml
securityContext:
  runAsNonRoot: true
  runAsUser: 1000
  allowPrivilegeEscalation: false
  readOnlyRootFilesystem: true
  capabilities:
    drop: ["ALL"]
```

**Network:**
- Default-deny all ingress and egress with a NetworkPolicy, then explicitly allow only required paths. A pod that processes payments should not be able to make arbitrary outbound connections.

**Namespaces:** Separate workloads (and teams) by namespace, apply ResourceQuotas and RBAC per namespace - limits blast radius if one workload is compromised.
</details>

---

## 15. Python / Scripting for DevOps

### Key Concepts
- `subprocess` - run shell commands from Python
- `boto3` / `azure-sdk-for-python` - cloud API automation
- `requests` - HTTP calls to APIs
- `argparse` - CLI argument parsing
- `logging` module - structured logs
- `pathlib` / `os` - file system operations
- Virtual environments (`venv`, `poetry`)
- Common DevOps use cases: auto-tagging resources, cleaning up stale branches, querying cost APIs, parsing JSON/YAML configs

### Useful Libraries

| Library              | Use Case                        |
|----------------------|---------------------------------|
| `azure-identity`     | Managed identity / OIDC auth    |
| `azure-mgmt-compute` | VM management                   |
| `azure-mgmt-network` | VNet/NSG management             |
| `PyYAML`             | Parse Kubernetes manifests      |
| `Jinja2`             | Template rendering               |
| `click`              | Clean CLI tools                 |
| `rich`               | Pretty terminal output          |

### Hands-On Exercise

<details>
<summary>Write a script that queries all Azure VMs across subscriptions, checks if monitoring is enabled, and outputs a CSV report</summary>

**Solution**: [`exercises/15-python/vm-monitoring-report.py`](exercises/15-python/vm-monitoring-report.py)

The script uses `DefaultAzureCredential` (works with `az login` locally and managed identity in CI/CD), iterates all accessible subscriptions, queries every VM with `expand=instanceView,extensions` to get power state and installed extensions in one API call, then checks for known monitoring agent extension types (AMA, MMA, OMS).

```bash
# Install dependencies
pip install azure-identity azure-mgmt-compute azure-mgmt-subscription

# Run against all accessible subscriptions
python3 exercises/15-python/vm-monitoring-report.py

# Run against specific subscriptions
python3 exercises/15-python/vm-monitoring-report.py \
  --subscriptions xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx

# Custom output path
python3 exercises/15-python/vm-monitoring-report.py --output /tmp/report.csv
```

Sample output (CSV):
```
subscription_name,resource_group,vm_name,location,os_type,power_state,monitoring_agent,monitoring_status
prod-subscription,rg-web,vm-web-01,eastus,Linux,running,AzureMonitorLinuxAgent,Enabled
prod-subscription,rg-web,vm-web-02,eastus,Linux,deallocated,None,Not enabled
dev-subscription,rg-dev,vm-dev-01,westus,Windows,running,MMAExtension,Enabled
```

Console summary:
```
=== Monitoring Coverage Summary ===
Total VMs:       47
Monitoring ON:   39  (83.0%)
Monitoring OFF:  8   (17.0%)

VMs without monitoring agent:
  [prod-subscription] rg-web/vm-web-02 (eastus, deallocated)
  ...
```

Key patterns in the script:
- `DefaultAzureCredential` - works locally (`az login`) and in CI/CD (managed identity, env vars)
- `@dataclass` for the row schema - `fields()` introspection drives both the CSV header and row serialisation with no duplication
- `expand=instanceView,extensions` in a single API call avoids N+1 requests per VM
- Graceful per-subscription error handling - one inaccessible subscription doesn't abort the whole run
</details>

---

## 16. Site Reliability Engineering (SRE)

### Key Concepts
- Toil: manual, repetitive, automatable work - track and reduce it
- DORA metrics: deployment frequency, lead time for changes, MTTR, change failure rate
- Capacity planning: headroom targets, load testing, autoscaling
- Chaos engineering: controlled fault injection (Chaos Monkey, Azure Chaos Studio)
- Postmortem process: timeline, root cause, contributing factors, action items (no blame)
- On-call: escalation policies, runbooks, on-call handoff

### Common Questions

<details>
<summary>How do you decide what to automate vs. tolerate as toil?</summary>

Google's SRE book recommends keeping toil below 50% of a team's time - beyond that, morale and reliability both suffer. A framework for deciding:

A task is toil if it is:
- **Manual**: Requires a human to do it each time.
- **Repetitive**: Done again and again without meaningful variation.
- **Automatable**: Could be done reliably by a machine without judgment.
- **O(n) with growth**: Doubling the service doubles this work.

If all four are true, automate it. **Priority-order** by: frequency × time per occurrence × risk of human error under pressure. Quick wins: anything done daily. High-value targets: low-frequency but high-stakes operations (failovers, DR tests, certificate renewals) - humans make the most mistakes under pressure, so these are worth automating even if rare.

**What to tolerate**: One-off migrations, work that requires genuine judgment, anything where automation would be more complex and risky than the manual process. Not all repetitive work is worth automating - the engineering cost must be weighed against the frequency and risk.
</details>

<details>
<summary>Describe your on-call process. How do you write a good runbook?</summary>

**On-call process:**
1. Alert fires via PagerDuty/OpsGenie - on-call engineer acknowledges within SLA (typically 5 min for P0, 15 min for P1).
2. Assess severity → declare incident if warranted → open incident channel.
3. Follow runbook: triage, mitigate, communicate.
4. Resolve → confirm metrics return to baseline → close incident.
5. Postmortem within 48 hours for P0/P1.

**Good runbook structure:**
1. **What is this alert?** Plain-English description of the condition that fired it.
2. **Customer impact**: Who is affected, how severely, what they see.
3. **Immediate triage**: Specific commands to run to verify the issue and its scope.
4. **Common causes and fixes**: Each cause listed with step-by-step remediation a new engineer can follow at 3am.
5. **Escalation path**: Named people or teams to call if you can't resolve it in X minutes.
6. **Links**: Relevant dashboards, logs, upstream dependencies, previous postmortems.

**Markers of a bad runbook**: Requires tribal knowledge ("check the thing in the dev portal"), assumes familiarity with the system, was written once and never updated, too long to read under stress. A good runbook reduces cognitive load - the engineer should follow steps, not think.
</details>

<details>
<summary>What is an error budget and how do you spend it?</summary>

**Error budget** = `1 - SLO`. If your availability SLO is 99.9% over a 30-day window, your error budget is 0.1% = ~43.8 minutes of allowable downtime per month. It's a quantification of how much unreliability is acceptable given the agreed service level.

**How to spend it wisely:**
- When the **budget is healthy**: The team has headroom to take more risk - deploy more frequently, experiment with new features, schedule maintenance windows, absorb planned downtime.
- When the **budget is depleted**: Freeze risky deployments. The team shifts to reliability work (improving monitoring, fixing flaky systems, adding redundancy) until the budget recovers.

**Why it matters organizationally**: It depoliticizes the tension between product teams (want to ship features fast) and platform/ops (want stability). Both teams agree upfront to the SLO. When the budget is gone, it's an objective signal - not an ops team saying no - that reliability work must take priority. The error budget converts an argument into a data-driven conversation.

**Common pitfall**: SLOs that are too ambitious (99.99%) leave no budget for planned maintenance or experiments, creating a perverse incentive to lie about incidents.
</details>

<details>
<summary>How would you approach load testing a new service before launch?</summary>

**Define targets first:**
- What is the expected peak RPS/concurrency at launch? At 3x launch growth?
- What are the latency SLOs (p50, p95, p99)?
- What is the acceptable error rate under peak load?

**Test phases:**
1. **Baseline test**: Single user, confirm the service works correctly and establishes a baseline latency.
2. **Soak test**: Sustained moderate load (e.g., 50% of expected peak) over 2–4 hours - catches memory leaks, connection pool exhaustion, DB connection leaks, disk fill.
3. **Load test**: Ramp to expected peak load, hold for 30 min. Verify SLOs are met.
4. **Stress test**: Continue ramping beyond peak until failure. Identify the breaking point and - critically - the failure mode. Does it degrade gracefully or crash hard? Does it self-recover?
5. **Spike test**: Sudden 10x burst over 30 seconds. Tests autoscaling response time and queue depth behavior.

**Key metrics to watch:** p50/p95/p99 latency, error rate, CPU/memory/connection pool utilization, autoscaling events, downstream service impact (don't forget dependencies - your service may be fine but it might be hammering a shared database).

**Tools**: k6, Locust, Artillery, JMeter, Azure Load Testing (managed service, integrates with CI/CD).
</details>

---

## 17. Incident Management

### Key Concepts
- Severity levels (P0–P4) and corresponding response times
- Incident commander role - coordinates response, not necessarily fixes
- Communication: status page updates, stakeholder notifications, internal Slack bridge
- War room protocol
- Postmortem vs. root cause analysis (RCA): postmortem is broader, includes contributing factors
- Action items: immediate mitigations vs. long-term fixes
- Runbook-driven response - reduces cognitive load under pressure

### Common Questions

<details>
<summary>Walk me through how you handle a production outage.</summary>

1. **Detect**: Alert fires, user report comes in, or automated health check fails. Don't wait to be sure - start the process early.
2. **Acknowledge and mobilize**: Claim the incident. Open an incident Slack channel or bridge. Page the relevant on-call engineers. Assign an incident commander (IC) if it's P0/P1 - the IC coordinates, doesn't fix.
3. **Assess severity**: P0 (complete outage, all users affected) vs. P1 (degraded, partial impact) determines escalation chain, communication cadence, and who gets paged.
4. **Communicate early**: Update the status page and notify stakeholders within the first 5–10 minutes - even if you have no root cause. "We are investigating elevated error rates affecting checkout. Updates every 15 minutes." Silence is worse than uncertainty.
5. **Mitigate before diagnosing**: Can you roll back the last deployment? Reroute traffic? Restart a service? Restore from backup? **Restore service first**, then investigate why. Every minute of downtime costs more than a temporary mitigation.
6. **Narrow the timeline**: Correlate with recent changes - deployments, config changes, infra changes, upstream dependency issues. "It started at 14:32, the last deploy was at 14:28" is a strong signal.
7. **Resolve and verify**: Confirm metrics return to normal baselines. Close the incident. Monitor for recurrence for 30 minutes.
8. **Postmortem**: Within 24–48 hours, while memory is fresh. Document timeline, contributing factors, and concrete action items with owners and due dates.
</details>

<details>
<summary>How do you communicate during an incident to non-technical stakeholders?</summary>

**Translate impact, not symptoms.** Instead of: "The Kafka consumer group lag is 50,000 messages and pods are OOMKilling" - say: "Customers are not receiving order confirmation emails. We've identified the cause and are working to restore service. Estimated resolution: 30 minutes."

**Cadence**: Update every 15–30 minutes even if there's nothing new to report. "Still investigating, no new findings, next update in 15 minutes." Silence causes stakeholders to assume the worst and start escalating, which interrupts engineers who are trying to fix the problem.

**Designate a communications lead**: One person (not the engineer debugging) handles all stakeholder communication. This keeps engineers focused on resolution and ensures consistent messaging.

**Structure for each update:**
1. Current customer impact (what users experience)
2. What you know (confirmed cause or leading hypothesis)
3. What you're doing about it
4. Next update time / estimated resolution (if known)

**After resolution**: A brief summary - what happened, why, what you're doing to prevent recurrence. Non-technical stakeholders don't need the full postmortem, but they do need confidence that it won't happen again.
</details>

<details>
<summary>What makes a good vs. bad postmortem?</summary>

**Good postmortem:**
- **Blameless**: Focuses on systems, processes, and conditions - not individuals. "The engineer made a mistake" is never the root cause; the question is why the system allowed the mistake to have that impact.
- **Detailed timeline**: Minute-by-minute reconstruction of what happened, what was observed, what actions were taken. Built from logs, not memory.
- **Multiple contributing factors**: Real incidents have 5–7 contributing factors. Finding all of them (not just the trigger) is what prevents recurrence.
- **Concrete action items**: Each item has a specific owner, clear definition of done, and a due date. "Improve monitoring" is not an action item. "Add an alert that fires when consumer lag exceeds 10,000 for more than 2 minutes, assigned to @alice, due 2026-04-15" is.
- **Published and accessible**: The whole organization can read it and learn from it.

**Bad postmortem:**
- Blames a person ("engineer X made an error").
- Root cause is "human error" with no follow-up on why the system made the error easy to make and costly.
- Action items are vague, have no owner, or have no deadline - they will never be completed.
- Written two weeks after the incident when memory has faded.
- Treated as a compliance checkbox rather than a learning opportunity.

**The test of a good postmortem**: Would a new engineer, reading it a year from now, understand exactly what happened, why it happened, and what changed as a result?
</details>

---

## 18. Cost Optimization

### Key Concepts
- Right-sizing: match VM/node SKU to actual CPU/memory usage (Azure Advisor)
- Reserved instances vs. spot/preemptible vs. on-demand
- Autoscaling - scale down aggressively outside business hours
- Storage lifecycle policies - move data to Cool/Archive tier
- Delete unused resources: unattached disks, orphaned NICs, idle load balancers
- FinOps: tag everything; chargeback/showback to teams
- Azure Cost Management: budgets, alerts, cost analysis

---

## 19. Soft Skills & Behavioral Questions

### STAR Format
Structure answers as: **Situation → Task → Action → Result**

### Common Themes
- **Ownership**: Tell me about a time you went beyond your role to fix a problem.
- **Conflict**: Tell me about a time you disagreed with a decision. How did you handle it?
- **Failure**: Tell me about a deployment that went wrong. What did you learn?
- **Prioritization**: How do you handle multiple urgent incidents simultaneously?
- **Collaboration**: How do you work with development teams to improve deployability?
- **Continuous improvement**: How do you stay current with rapidly changing DevOps tooling?

### Questions to Ask the Interviewer
- What does the on-call rotation look like?
- How is toil tracked and reduced on the team?
- What is the current deployment frequency and MTTR for production?
- What does the incident postmortem process look like?
- How much time does the team spend on new features vs. maintenance?

---

## 20. Azure Function Apps

### Overview
Azure Functions is a serverless compute platform - you write code, Azure manages the infrastructure. Functions scale automatically from zero, and you pay only for execution time (consumption plan).

### Hosting Plans

| Plan | Cold Start | Scale | Max Duration | Best For |
|---|---|---|---|---|
| **Consumption** | Yes (~1–3s) | 0 → 200 instances auto | 10 min | Infrequent/unpredictable traffic |
| **Premium (EP)** | No (pre-warmed) | 1 → 100 instances, VNET | Unlimited | Low-latency, VNet integration |
| **Dedicated (App Service)** | No | Manual/autoscale | Unlimited | Predictable load, shared infra cost |
| **Container Apps** | Configurable | Event-driven | Unlimited | Custom runtimes, microservices |

**Key decision driver**: If you need VNet integration + no cold starts → Premium. If cost matters more than latency → Consumption.

### Triggers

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

#### Timer Trigger - NCRONTAB format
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

### Bindings

Bindings declaratively connect a function to other services - no SDK boilerplate needed.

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

### Durable Functions

Durable Functions adds stateful orchestration using event sourcing - state is checkpointed to Azure Storage.

```csharp
// Fan-out / Fan-in - parallel execution
var tasks = items.Select(item =>
    context.CallActivityAsync<Result>("ProcessItem", item));
var results = await Task.WhenAll(tasks);  // wait for all parallel tasks

// Human Interaction / Approval - wait for external event
await context.CreateTimer(deadline, CancellationToken.None);
var approved = await context.WaitForExternalEvent<bool>("ApprovalResponse");
if (!approved) throw new InvalidOperationException("Request denied");
```

### Deployment Slots

```bash
# Deploy to staging slot
az functionapp deployment source config-zip \
  --resource-group rg-myapp --name myfunctionapp \
  --slot staging --src build.zip

# Swap staging → production (instant, no downtime)
az functionapp deployment slot swap \
  --resource-group rg-myapp --name myfunctionapp \
  --slot staging --target-slot production
```

**Slot-sticky settings**: Mark connection strings as "deployment slot settings" so they stay with the slot through swaps (prevents staging from pointing at production data).

### Terraform Example

```hcl
resource "azurerm_linux_function_app" "api" {
  name                       = "func-myapp-${var.environment}"
  resource_group_name        = azurerm_resource_group.main.name
  location                   = var.location
  storage_account_name       = azurerm_storage_account.functions.name
  storage_account_access_key = azurerm_storage_account.functions.primary_access_key
  service_plan_id            = azurerm_service_plan.premium.id

  identity { type = "SystemAssigned" }

  site_config {
    application_stack {
      dotnet_version              = "8.0"
      use_dotnet_isolated_runtime = true
    }
    application_insights_connection_string = azurerm_application_insights.main.connection_string
  }

  app_settings = {
    "ENVIRONMENT"            = var.environment
    "SERVICE_BUS_CONNECTION" = "@Microsoft.KeyVault(VaultName=${azurerm_key_vault.main.name};SecretName=servicebus-conn)"
  }

  lifecycle {
    ignore_changes = [app_settings["WEBSITE_RUN_FROM_PACKAGE"]]
  }
}
```

### Common Questions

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

2. **Managed Identity + SDK**: Grant the Function App's managed identity direct access to the resource (e.g., Storage Blob Data Reader on a storage account). Use `DefaultAzureCredential` in code - no connection strings at all.

3. **App settings directly** (acceptable for non-sensitive config, not secrets): Values are encrypted at rest but visible in the portal to anyone with Contributor access.

Never hardcode secrets in code or `local.settings.json` committed to VCS.
</details>

<details>
<summary>What are Durable Functions and when would you use them?</summary>

Durable Functions is an extension that adds **stateful orchestration** to the serverless model. It uses event sourcing - every step's input/output is checkpointed to Azure Storage, so the orchestration can resume after a crash without rerunning completed steps.

**When to use:**
- **Long-running workflows** that exceed the 10-minute consumption plan limit
- **Fan-out/fan-in** - dispatch 1,000 parallel tasks and wait for all results without managing queues manually
- **Human interaction** - pause a workflow and wait for an external event (approval email response, webhook callback) for hours or days
- **Stateful workflows** - multi-step processes where each step depends on the previous

**When NOT to use**: Simple request/response APIs, short-lived operations, or cases where a simple queue-triggered function handles the use case.
</details>

<details>
<summary>How do deployment slots work and why are they useful?</summary>

Each Function App (Premium/Dedicated) can have multiple named slots (e.g., `staging`, `canary`) that run as separate instances with their own URL and settings. A **swap** exchanges the content and most settings between two slots instantly - it's a pointer swap at the platform level, not a redeployment.

**Zero-downtime deployment flow:**
1. Deploy new version to `staging` slot
2. Warm up staging - run smoke tests, let instances pre-load caches
3. Swap `staging` ↔ `production` - instant, no downtime, old production is now in staging
4. If something is wrong: swap back immediately (rollback in seconds)

**Slot-sticky settings**: Connection strings that should NOT swap (e.g., DB connection string pointing to the production database) are marked as "deployment slot settings" - they stay with their slot through swaps.
</details>

---

## 21. Azure Logic Apps

### Overview
Logic Apps is a low-code/no-code workflow automation platform. You build workflows visually (or in JSON) by connecting **triggers** and **actions** from a library of 400+ connectors (Office 365, Salesforce, SAP, databases, HTTP, Service Bus, etc.).

### Standard vs. Consumption

| | Consumption | Standard |
|---|---|---|
| Hosting | Multi-tenant (shared) | Single-tenant (dedicated) |
| Pricing | Per action execution | Per vCPU/hour (like Functions Premium) |
| VNet integration | No | Yes |
| Stateless workflows | No | Yes (faster, no storage checkpointing) |
| Private endpoint | No | Yes |
| Built-in connectors | Managed only | Built-in (in-process, faster) + managed |
| Dev tools | Portal only | Portal + VS Code + Azure CLI |

### Core Concepts

Every workflow starts with exactly one **trigger** (Recurrence, HTTP Request, Service Bus, Blob created, email arrived). **Actions** are the steps that follow (HTTP calls, conditions, loops, connector actions).

**Expression language:**
```
@{triggerBody()?['orderId']}               → read from trigger payload
@{utcNow()}                                → current UTC timestamp
@{concat('Order-', variables('orderId'))}  → string concat
@{if(equals(body('GetStatus'), 'failed'), 'FAILED', 'OK')}
```

### Error Handling

```json
// Run After - control what happens when a previous action fails
"Send_Failure_Alert": {
  "type": "Http",
  "runAfter": {
    "Process_Order": ["Failed", "TimedOut", "Skipped"]
  }
}
```

```json
// Retry policy - exponential backoff
"HTTP_CallExternalAPI": {
  "retryPolicy": {
    "type": "exponential",
    "count": 4,
    "interval": "PT5S",
    "maximumInterval": "PT1H"
  }
}
```

```json
// Scope blocks - try/catch equivalent
"Try_Block": { "type": "Scope", "actions": { ... } },
"Catch_Block": {
  "type": "Scope",
  "runAfter": { "Try_Block": ["Failed"] },
  "actions": { "Log_Error": { ... }, "Send_Alert": { ... } }
}
```

### Managed Identity Authentication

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

### Common Questions

<details>
<summary>What is the difference between Logic Apps Consumption and Standard?</summary>

**Consumption (multi-tenant):**
- Runs on shared Microsoft infrastructure
- Billed per action execution (~$0.000025/action)
- No VNet integration - cannot reach private endpoints
- Good for: simple integration workflows, low-volume, quick prototyping

**Standard (single-tenant):**
- Runs on dedicated App Service infrastructure (like Functions Premium)
- Billed per vCPU-hour regardless of executions
- Full VNet integration - can reach private databases, APIs on private subnets
- Built-in connectors run in-process (faster, no extra charge per execution)
- Stateless workflow mode - no Storage checkpointing, lower latency
- Local development with VS Code extension
- Good for: enterprise workloads, VNet-integrated workflows, high-volume automation

The decision almost always comes down to: **Does the workflow need to reach private resources?** → Standard. Otherwise → Consumption.
</details>

<details>
<summary>How do you handle errors and retries in Logic Apps?</summary>

Three layers of error handling:

1. **Retry policy on individual actions**: Configure `retryPolicy` (fixed, exponential, or none) on any HTTP or connector action. Exponential backoff is the default for transient failures.

2. **`runAfter` conditions**: Control which prior action statuses cause a downstream action to execute. Setting `runAfter: ["Failed", "TimedOut"]` creates a catch-block equivalent - the action only runs if the preceding one failed.

3. **Scope blocks as try/catch**: Wrap a group of actions in a `Scope`. Add a second scope with `runAfter: { "Try_Scope": ["Failed"] }` as the catch block. This gives you structured error handling across multiple steps - log the error, send an alert, write to a dead-letter queue.

For idempotency: ensure actions inside retry loops are safe to repeat (use upsert not insert, use idempotency keys on HTTP calls).
</details>

<details>
<summary>When would you choose Logic Apps over Azure Functions?</summary>

**Choose Logic Apps when:**
- The workflow is primarily connecting existing services (email, Office 365, Salesforce, SAP) via pre-built connectors
- Non-developers need to maintain or modify the workflow (visual designer)
- Long-running human-in-the-loop workflows (wait for email approval)

**Choose Functions when:**
- Significant custom business logic that would be messy in expression language
- Complex data transformation (parsing custom formats, cryptography)
- Performance-sensitive code where function startup time matters
- Strong typing and IDE support are important

**Hybrid pattern**: Logic Apps orchestrates the overall workflow; Azure Functions handles steps requiring real code. This is common in enterprise integration - Logic App as the integration backbone, Functions for compute-heavy steps.
</details>

---

## 22. Azure Application Gateway

### Overview
Application Gateway is a Layer 7 (HTTP/HTTPS) load balancer and application delivery controller. It inspects HTTP requests and makes routing decisions based on URL path, hostname, headers, and cookies - unlike Azure Load Balancer which operates at Layer 4 (TCP/UDP).

### Key Components

```
Client → Frontend IP → Listener → Rule → Backend Pool
                                      ↘ HTTP Settings → Health Probe
```

| Component | Purpose |
|---|---|
| **Frontend IP** | Public or private IP the gateway listens on |
| **Listener** | Port + protocol + hostname + TLS cert |
| **Request routing rule** | Maps a listener to a backend pool + HTTP settings |
| **Backend pool** | Target VMs, VMSS, App Services, IPs, FQDNs |
| **HTTP settings** | Backend protocol, port, session affinity, timeout |
| **Health probe** | HTTP probe to determine backend health |
| **WAF policy** | OWASP core rule set + custom rules |

### SKUs

| SKU | WAF | Autoscaling |
|---|---|---|
| Standard_v2 | No | Yes (0–125 units) |
| WAF_v2 | Yes | Yes (0–125 units) |

Always use v2 SKUs - v1 is legacy with no autoscaling and no zone redundancy.

### Path-Based Routing

```
/api/*      → backend: api-servers
/static/*   → backend: cdn-origin
/*          → backend: web-servers (default)
```

### TLS Termination vs. End-to-End TLS

```
TLS termination:    Client --HTTPS--> App Gateway --HTTP--> Backend
End-to-end TLS:     Client --HTTPS--> App Gateway --HTTPS--> Backend
```

TLS termination is simpler; end-to-end TLS is required when backend traffic must also be encrypted (e.g., compliance requirements outside a VNet).

### WAF Configuration

```hcl
waf_configuration {
  enabled          = true
  firewall_mode    = "Prevention"   # Detection mode for initial rollout
  rule_set_type    = "OWASP"
  rule_set_version = "3.2"

  # Disable specific rule causing false positives
  disabled_rule_group {
    rule_group_name = "REQUEST-942-APPLICATION-ATTACK-SQLI"
    rules           = [942100, 942110]
  }

  # Exclude a header from inspection
  exclusion {
    match_variable          = "RequestHeaderNames"
    selector_match_operator = "Equals"
    selector                = "Authorization"
  }
}
```

### Health Probes

```hcl
probe {
  name                = "api-health-probe"
  protocol            = "Http"
  path                = "/health"
  interval            = 15
  timeout             = 10
  unhealthy_threshold = 3
  match { status_code = ["200-399"] }
}
```

### Autoscaling

```hcl
autoscale_configuration {
  min_capacity = 2    # always keep 2 units warm (avoids cold-start latency)
  max_capacity = 10
}
```

One capacity unit ≈ 2,500 persistent connections, 2.22 Mbps throughput, 10 requests/second.

### AGIC - AKS Integration

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: myapp-ingress
  annotations:
    kubernetes.io/ingress.class: azure/application-gateway
    appgw.ingress.kubernetes.io/ssl-redirect: "true"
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
```

### Common Questions

<details>
<summary>What is the difference between Application Gateway and Azure Load Balancer?</summary>

- **Azure Load Balancer (L4)**: Operates at the transport layer. Routes TCP/UDP traffic based on IP address and port. No visibility into HTTP headers, URLs, or cookies. Very high throughput, very low latency. Used for non-HTTP workloads or when you just need TCP distribution.

- **Application Gateway (L7)**: Operates at the application layer. Understands HTTP/HTTPS fully - can route based on URL path, hostname, headers, cookies. Provides TLS termination, SSL offload, cookie-based session affinity, WAF, connection draining, and custom health probes. Slightly higher latency than L4, but essential for any HTTP workload that needs more than round-robin.

The pattern in Azure: Application Gateway (L7) sits in front for HTTP traffic with WAF; Azure Load Balancer (L4) is used internally for non-HTTP services or as a second tier behind Application Gateway for distributing to backend VMs.
</details>

<details>
<summary>How does WAF mode detection vs. prevention differ, and when would you switch?</summary>

- **Detection mode**: WAF evaluates all requests against the rule set and logs violations, but does NOT block any requests. Use this when first enabling WAF on an existing application, after upgrading the rule set version, or when troubleshooting false positives.

- **Prevention mode**: WAF actively blocks requests that match rules. A blocked request returns a 403 to the client and is logged. Use this in production once you've confirmed your false positive rate is acceptable.

**Rollout process:**
1. Enable WAF in Detection mode
2. Monitor `ApplicationGatewayFirewallLog` for 2–4 weeks of normal traffic
3. Identify false positives (legitimate traffic being flagged)
4. Add exclusions or disable specific rules
5. Switch to Prevention mode
6. Monitor for unexpected 403 errors after switching
</details>

<details>
<summary>How do you achieve zero-downtime certificate rotation on Application Gateway?</summary>

The safest approach: **Key Vault integration + managed identity**.

1. Store the TLS certificate in Azure Key Vault as a certificate object. Key Vault handles auto-renewal via DigiCert/GlobalSign integration.
2. Reference the Key Vault certificate in the Application Gateway listener by its Key Vault secret ID.
3. Grant the Application Gateway's managed identity the `Key Vault Secrets User` role on the vault.
4. When the certificate in Key Vault is rotated/renewed, Application Gateway picks up the new version automatically on the next 4-hour sync cycle.

The gateway serves the old cert until the new one is synced - no downtime, no manual steps.
</details>

<details>
<summary>How does session affinity work and when should you avoid it?</summary>

Application Gateway session affinity uses a gateway-managed cookie (`ApplicationGatewayAffinity`) to pin a client session to a specific backend instance. The first request routes to any available backend; subsequent requests from the same client go to the same backend as long as the cookie is present.

**When it's needed**: Legacy applications that store session state in local memory (in-process session) and can't share state between instances.

**When to avoid it**: It undermines load balancing - if 80% of active sessions are pinned to one backend and it's overloaded, the gateway can't rebalance them.

**Better alternative**: Externalize session state to Redis (Azure Cache for Redis) so any backend instance can serve any request. This enables true stateless scaling.
</details>

---

## 23. Azure Messaging & Event-Driven Services

### Overview

| Service | Pattern | Throughput | Ordering | Retention | Use Case |
|---|---|---|---|---|---|
| **Service Bus** | Message broker | Moderate | FIFO (sessions) | Up to 14 days | Reliable command/task routing |
| **Event Grid** | Event routing | Millions/sec | No guarantee | 24 hours | React to Azure resource events |
| **Event Hubs** | Event streaming | Millions/sec | Per-partition | Up to 90 days | Telemetry, log streaming, Kafka |

### Azure Service Bus

```
Queue:  Producer → [Queue] → Consumer
        (point-to-point, competing consumers)

Topic:  Producer → [Topic] → [Subscription A] → Consumer A
                           → [Subscription B] → Consumer B
        (publish/subscribe, fan-out)
```

**Key features:**
- **Dead-letter queue (DLQ)**: Messages that fail processing move to `$DeadLetterQueue`. Always monitor DLQ size.
- **Sessions**: Guarantee FIFO ordering for a group of related messages (e.g., all messages for the same order ID).
- **Message lock**: Consumer holds a lock (default 60s). Must complete/abandon/dead-letter before lock expires.
- **Duplicate detection**: Idempotent message IDs; Service Bus discards duplicates within a configurable window.

```python
from azure.servicebus import ServiceBusClient, ServiceBusMessage
from azure.identity import DefaultAzureCredential

credential = DefaultAzureCredential()

# Receive (process and complete)
with ServiceBusClient("mybus.servicebus.windows.net", credential) as client:
    with client.get_queue_receiver("orders", max_wait_time=5) as receiver:
        for msg in receiver:
            try:
                process_order(str(msg))
                receiver.complete_message(msg)   # remove from queue
            except Exception:
                receiver.abandon_message(msg)    # return to queue for retry
```

### Azure Event Grid

Event Grid routes **events** (something happened) from publishers to subscribers. Events are small (<1MB), fire-and-forget, routed based on event type and subject filters.

**Built-in sources**: Azure Resource Manager, Blob Storage, Container Registry, Key Vault, Service Bus DLQ threshold, Custom topics

**Delivery targets**: Azure Functions, Logic Apps, Event Hubs, Service Bus, Storage Queue, Webhooks

```hcl
resource "azurerm_eventgrid_event_subscription" "blob_created" {
  name  = "blob-created-subscription"
  scope = azurerm_storage_account.images.id

  included_event_types = ["Microsoft.Storage.BlobCreated"]

  subject_filter {
    subject_begins_with = "/blobServices/default/containers/uploads/"
    subject_ends_with   = ".jpg"
  }

  azure_function_endpoint {
    function_id = "${azurerm_linux_function_app.processor.id}/functions/ProcessImage"
  }

  retry_policy {
    max_delivery_attempts = 30
    event_time_to_live    = 1440   # minutes (24 hours)
  }
}
```

### Azure Event Hubs

Event Hubs is a high-throughput event **streaming** platform (Apache Kafka-compatible). It retains events for 1–90 days and supports replay.

**Key concepts:**
- **Partition**: Events in a partition are ordered. Partition count is fixed at creation.
- **Consumer group**: Independent view of the stream - multiple groups can read the same stream independently.
- **Throughput units (TUs)**: 1 TU = 1 MB/s ingress, 2 MB/s egress.
- **Capture**: Automatically archive events to Blob Storage or Data Lake in Avro format.

```python
# Event Hubs is Kafka-compatible - point existing Kafka producers at the Event Hubs endpoint
producer = KafkaProducer(
    bootstrap_servers=["myeventhubs.servicebus.windows.net:9093"],
    security_protocol="SASL_SSL",
    sasl_mechanism="PLAIN",
    sasl_plain_username="$ConnectionString",
    sasl_plain_password=connection_string,
)
```

### Choosing Between the Three

```
Is ordering and reliable delivery important?
  → Messages are commands (do this thing)?
    → Point-to-point → Service Bus Queue
    → Fan-out (multiple consumers) → Service Bus Topic/Subscription

Is this a notification about something that happened?
  → Low volume, reactive (Azure resource events, Key Vault alerts)?
    → Event Grid
  → High volume, streaming, need replay or Kafka compatibility?
    → Event Hubs
```

### Common Questions

<details>
<summary>What is the difference between Service Bus and Event Hubs?</summary>

**Service Bus** is a traditional message broker:
- Designed for reliable **command delivery** - each message is processed once and acknowledged
- Supports complex routing (topics, subscriptions, filters), sessions for ordering, DLQ, scheduled messages
- Consumer holds a lock on the message; must complete or abandon it
- After a message is consumed and completed, it's gone
- Use for: microservice communication, task queues, workflow steps

**Event Hubs** is a streaming platform:
- Designed for **high-throughput event ingestion** (millions of events/second)
- Events are retained for days/weeks and can be replayed
- Multiple consumer groups read independently at their own pace (cursor-based)
- Kafka-compatible - drop-in replacement for Kafka in many scenarios
- Use for: telemetry, log aggregation, clickstream, IoT data pipelines, real-time analytics

The key distinction: Service Bus is about **processing** (each message consumed once, acknowledged, deleted). Event Hubs is about **streaming** (events retained, multiple readers, replay possible).
</details>

<details>
<summary>What is a dead-letter queue and how do you handle it in production?</summary>

A dead-letter queue (DLQ) is a sub-queue where Service Bus moves messages that cannot be delivered after the maximum delivery count, have expired (TTL exceeded), or were explicitly dead-lettered by the consumer.

**In production:**
1. **Monitor DLQ depth**: Alert when DLQ size > 0 (or > threshold for noisy queues). An unmonitored DLQ silently swallows failures.
2. **Include diagnostic info**: When dead-lettering a message in code, include the reason and description so you know why it failed.
3. **DLQ processor**: A separate Function App or worker reads the DLQ, logs details, attempts remediation or human review, then either resubmits to the main queue or archives to storage.
4. **Never ignore**: Messages in the DLQ represent lost work - a payment that wasn't processed, an order that wasn't fulfilled.

```python
receiver.dead_letter_message(
    msg,
    reason="SchemaValidationFailed",
    error_description=f"Missing required field 'customerId': {str(validation_error)}"
)
```
</details>

<details>
<summary>How does Event Grid retry delivery and what happens when it fails?</summary>

Event Grid retries delivery with **exponential backoff** over up to **24 hours** (configurable). The retry schedule:
- 10 seconds → 30 seconds → 1 minute → 5 minutes → 10 minutes → 30 minutes → 1 hour

A delivery attempt is considered failed if the subscriber returns a non-2xx HTTP status, times out (30 seconds), or is unreachable.

If all retries are exhausted, the event is either:
- **Dropped** (default) - silently discarded
- **Dead-lettered** to a Storage Blob container (if configured)

**Best practices:**
- Always configure a dead-letter storage container for production subscriptions
- Make subscribers **idempotent** - Event Grid guarantees at-least-once delivery, not exactly-once
- Return 200 quickly from the subscriber endpoint; do real work asynchronously
</details>

---

## 24. Datadog

### Overview

| Product | Purpose |
|---|---|
| **Infrastructure Monitoring** | Host/container/cloud metrics, live process view |
| **APM & Distributed Tracing** | Request traces, service maps, profiling |
| **Log Management** | Ingestion, parsing, search, alerts on logs |
| **Synthetics** | API and browser tests run on a schedule from global locations |
| **Monitors & Alerts** | Threshold, anomaly, forecast, composite alerts → PagerDuty/Slack |
| **Dashboards** | Custom visualisations, SLO tracking |
| **Security (CSPM/SIEM)** | Cloud posture management, threat detection |

### Agent

```bash
# Install on Ubuntu/Debian
DD_API_KEY="<api-key>" DD_SITE="datadoghq.com" bash -c \
  "$(curl -L https://s3.amazonaws.com/dd-agent-bootstrap/bootstrap.sh)"

# Key directories
/etc/datadog-agent/datadog.yaml       # main config
/etc/datadog-agent/conf.d/            # integration configs
```

```bash
# Kubernetes (DaemonSet via Helm)
helm install datadog datadog/datadog \
  --set datadog.apiKey="$DD_API_KEY" \
  --set datadog.logs.enabled=true \
  --set datadog.logs.containerCollectAll=true \
  --set datadog.apm.portEnabled=true \
  --set clusterAgent.enabled=true \
  --namespace datadog --create-namespace
```

The **Cluster Agent** aggregates cluster-level data (Events, HPA metrics, Kubernetes state) from a single pod rather than every node - reduces API server load at scale.

### Metric Types

| Type | Description | Example |
|---|---|---|
| **Gauge** | Instantaneous value | CPU %, memory used |
| **Count** | Number of events in a time window | Requests per minute |
| **Rate** | Count per second (normalised) | system.net.bytes_sent |
| **Histogram** | Distribution (p50, p95, p99, max, avg) | Request duration |
| **Distribution** | Global percentile across all hosts | Same but accurate across fleet |
| **Set** | Count of unique values | Unique active users |

### DogStatsD - Custom Metrics

```python
from datadog import initialize, statsd

initialize(statsd_host="localhost", statsd_port=8125)

statsd.gauge("app.db.connection_pool.size", pool.size, tags=["env:prod", "service:orders"])
statsd.increment("app.orders.processed", tags=["env:prod", "status:success"])

with statsd.timed("app.order.processing_time_ms", tags=["env:prod"]):
    process_order(order)

statsd.distribution("app.api.response_time", duration_ms, tags=["endpoint:/checkout"])
```

### Monitors & Alerts

```hcl
resource "datadog_monitor" "high_cpu" {
  name    = "High CPU on {{host.name}}"
  type    = "metric alert"
  message = <<-EOT
    CPU usage critically high on {{host.name}}: {{value}}%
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
  no_data_timeframe = 10
  renotify_interval = 60
  tags = ["env:prod", "team:platform"]
}
```

```hcl
# Composite monitor - alert only when BOTH conditions are true
resource "datadog_monitor" "composite_degraded" {
  name  = "orders-api Degraded - high errors AND high latency"
  type  = "composite"
  query = "${datadog_monitor.high_error_rate.id} && ${datadog_monitor.high_latency.id}"
  tags  = ["service:orders-api", "env:prod"]
}
```

### APM & Distributed Tracing

```bash
# Auto-instrumentation (Python)
pip install ddtrace
DD_ENV=prod DD_SERVICE=orders-api DD_VERSION=1.2.3 ddtrace-run python app.py
```

```python
from ddtrace import tracer

@tracer.wrap(service="orders-api", resource="process_payment")
def process_payment(order_id: str) -> dict:
    with tracer.trace("payment.validate", resource=order_id) as span:
        span.set_tag("order.id", order_id)
        result = validate_payment(order_id)
        if result.error:
            span.error = 1
            span.set_tag("error.message", result.error)
    return result
```

### Log Management

```
Raw log → Grok parser → Attribute remapper → Status remapper → Index / Archive
```

```hcl
# Log-based metrics - generate metrics from logs without storing every log
resource "datadog_logs_metric" "order_errors" {
  name = "orders.errors"
  compute { aggregation_type = "count" }
  filter  { query = "service:orders-api status:error" }
  group_by { path = "@error.type"; tag_name = "error_type" }
}

# Exclusion filters - reduce storage costs
resource "datadog_logs_index" "main" {
  name = "main"
  exclusion_filter {
    name       = "drop-health-checks"
    is_enabled = true
    filter {
      query       = "service:nginx @http.url_details.path:/health"
      sample_rate = 1.0   # drop 100% of health check logs
    }
  }
}
```

### SLOs

```hcl
resource "datadog_service_level_objective" "orders_availability" {
  name        = "Orders API Availability"
  type        = "monitor"
  monitor_ids = [datadog_monitor.error_spike.id]
  thresholds {
    timeframe = "30d"
    target    = 99.9
    warning   = 99.95
  }
  tags = ["service:orders-api", "env:prod"]
}
```

### Synthetic Tests

```hcl
resource "datadog_synthetics_test" "checkout_api" {
  name      = "Checkout API - POST /orders"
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

  assertion { type = "statusCode"; operator = "is"; target = "201" }
  assertion { type = "responseTime"; operator = "lessThan"; target = 2000 }

  options_list {
    tick_every = 60
    retry { count = 2; interval = 300 }
  }
}
```

### Common Questions

<details>
<summary>What is the difference between a metric monitor, log monitor, and APM monitor?</summary>

- **Metric monitor**: Evaluates a time-series query against a numeric threshold. Evaluates every minute. Best for infrastructure health (CPU, memory, disk, network). Fast to trigger, low noise, easy to reason about.

- **Log monitor**: Runs a log search query and counts matching events. Alert fires when the count exceeds a threshold. Best for: error rate alerts, security events, specific patterns in application logs. Higher latency than metric monitors (log ingestion takes seconds to minutes).

- **APM monitor**: Built specifically for distributed trace data. Can alert on: error rate for a specific service/resource, p50/p75/p95/p99 latency percentiles, Apdex score. Directly tied to your service map and trace data, making it much easier to drill from alert → trace → root cause.

In practice: use APM monitors for service-level alerts, metric monitors for infrastructure, log monitors for specific business events or security signals.
</details>

<details>
<summary>How do you reduce alert noise and avoid alert fatigue in Datadog?</summary>

Alert fatigue happens when too many alerts fire, are too sensitive, or are not actionable. Strategies:

1. **Alert on symptoms, not causes**: Alert on "checkout error rate > 1%" not "database CPU > 80%". The symptom is what impacts users; CPU may be high for normal reasons.

2. **Composite monitors**: Combine conditions with AND logic. `high_error_rate && high_latency` reduces false positives from single-metric spikes.

3. **Anomaly detection vs. static thresholds**: For metrics with weekly seasonality, an anomaly monitor learns the baseline and alerts on deviations.

4. **Appropriate evaluation windows**: Don't alert on a 1-minute spike; use `last_5m` or `last_10m` for most infrastructure metrics.

5. **Recovery thresholds**: Set a recovery threshold lower than the trigger (e.g., trigger at 90% CPU, recover at 80%) to avoid flapping.

6. **Downtime schedules**: Mute alerts during planned maintenance windows.

7. **Severity routing**: P1 → PagerDuty (wake someone up). P2 → Slack channel. P3 → ticket. Not everything needs to page at 3am.
</details>

<details>
<summary>How do you control Datadog log costs?</summary>

Log costs come from: **ingestion** (GB/day) and **retention** (indexed logs × days). Strategies:

1. **Exclusion filters**: Drop logs you never need - health check endpoints, verbose debug logs, successful routine cron jobs. Sample debug logs at 10% rather than keeping 100%.

2. **Log-based metrics**: Generate a count/distribution metric from logs and exclude the underlying logs from indexing. You keep the aggregate signal at metric cost.

3. **Tiered retention**: Short retention for high-volume, low-value logs (access logs: 3 days); longer for security/audit logs (15–30 days).

4. **Archives**: Send all logs to Azure Blob / S3 in compressed format for cheap long-term storage. Use Rehydration to pull them back into Datadog temporarily for investigation.

5. **Structured logging**: Structured JSON logs enable better exclusion filters and log-based metrics - reducing the need to store everything to find anything.
</details>

<details>
<summary>How do tags work in Datadog and why are they important?</summary>

Tags are key-value pairs attached to every metric, log, trace, and event in Datadog. They are the primary mechanism for filtering, grouping, and correlating data across sources.

**Standard tag taxonomy** (apply consistently everywhere):
- `env:prod` / `env:staging` - separate environments in every query
- `service:orders-api` - correlate metrics, logs, and traces for the same service
- `version:1.2.3` - correlate deployments with metric changes
- `team:payments` - ownership and cost attribution

**Why consistency matters**: If your metric has `env:production` but your log pipeline emits `env:prod`, you can't build a dashboard that correlates both. Tag standardisation is the difference between a working observability platform and a disjointed collection of tools.

**Unified Service Tagging**: Apply `env`, `service`, and `version` consistently as environment variables on every container:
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

**APM (Distributed Tracing)**: Passive observability - instruments real production requests as they happen. Tells you what your service is doing right now based on actual user traffic. Cannot detect issues before users experience them.

**Synthetic tests**: Active probing - Datadog's infrastructure sends real HTTP requests or runs browser scripts to your endpoints on a schedule from 40+ global locations. Detects issues even when there's no real user traffic (low-traffic hours, new regions, canary deployments). Can catch: service down, SSL certificate expired, API contract broken, performance regression.

**In combination**: Synthetics provide the canary signal (is anything broken from the outside?), APM provides the diagnostic signal (why is it broken?).

Common use in CI/CD: run synthetic tests as a post-deployment gate. If the production synthetic test fails within 5 minutes of a deploy, trigger an automatic rollback.
</details>

---

## 25. GitOps (Argo CD / Flux)

### Overview

GitOps is a deployment model where Git is the single source of truth for both application code and infrastructure state. A GitOps operator running in the cluster continuously reconciles actual cluster state against the desired state declared in Git.

```
Developer pushes to Git
        |
  [CI pipeline]  -- builds image, updates manifest in Git
        |
  [GitOps operator]  -- detects Git change, applies to cluster
        |
  [Kubernetes cluster]  -- actual state converges to desired state
```

**Key properties:**
- Deployments happen by merging a PR, not running `kubectl apply`
- The cluster state is always reproducible from Git
- Drift is automatically detected and corrected
- Rollback = revert a commit

### Argo CD

| Concept | Description |
|---|---|
| **Application** | Maps a Git source (repo + path) to a cluster destination (namespace) |
| **Project** | Groups applications, enforces RBAC and source/destination restrictions |
| **Sync** | The act of applying Git state to the cluster |
| **Health** | Whether deployed resources are actually healthy (not just applied) |
| **Drift** | Difference between Git state and live cluster state |

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: orders-api
  namespace: argocd
spec:
  project: production
  source:
    repoURL: https://github.com/myorg/k8s-manifests
    targetRevision: main
    path: apps/orders-api/overlays/prod
  destination:
    server: https://kubernetes.default.svc
    namespace: orders
  syncPolicy:
    automated:
      prune: true       # delete resources removed from Git
      selfHeal: true    # revert manual kubectl changes
    retry:
      limit: 3
      backoff:
        duration: 5s
        factor: 2
        maxDuration: 3m
```

### ApplicationSet - Multi-cluster / Multi-env deployments

```yaml
apiVersion: argoproj.io/v1alpha1
kind: ApplicationSet
metadata:
  name: orders-api
  namespace: argocd
spec:
  generators:
    - list:
        elements:
          - cluster: aks-prod-eastus
            url: https://aks-prod-eastus.example.com
            env: prod
          - cluster: aks-staging-eastus
            url: https://aks-staging-eastus.example.com
            env: staging
  template:
    metadata:
      name: "orders-api-{{env}}"
    spec:
      project: default
      source:
        repoURL: https://github.com/myorg/k8s-manifests
        targetRevision: main
        path: "apps/orders-api/overlays/{{env}}"
      destination:
        server: "{{url}}"
        namespace: orders
      syncPolicy:
        automated:
          prune: true
          selfHeal: true
```

### Sync Waves - Ordering within an application

```yaml
# Database migration job runs before the application deployment
metadata:
  annotations:
    argocd.argoproj.io/sync-wave: "-1"   # negative = earlier wave
```

### Flux

Flux v2 is a CNCF GitOps toolkit composed of independent controllers. More modular than Argo CD.

| Controller | Purpose |
|---|---|
| **source-controller** | Watches Git repos, Helm repos, OCI registries for changes |
| **kustomize-controller** | Applies Kustomize manifests from source |
| **helm-controller** | Manages Helm releases declaratively |
| **image-automation-controller** | Updates image tags in Git when new images are pushed |

### Secrets in GitOps

You cannot store plaintext secrets in Git. Two main patterns:

**Sealed Secrets**: Encrypt with a cluster-specific public key. Only the cluster controller can decrypt.
```bash
kubectl create secret generic db-password \
  --from-literal=password=supersecret \
  --dry-run=client -o yaml | \
  kubeseal --controller-name=sealed-secrets --format yaml > db-password-sealed.yaml
```

**External Secrets Operator (ESO)**: Pull from Azure Key Vault at runtime - nothing sensitive in Git.
```yaml
apiVersion: external-secrets.io/v1beta1
kind: ExternalSecret
metadata:
  name: db-password
  namespace: orders
spec:
  refreshInterval: 1h
  secretStoreRef:
    name: azure-keyvault
    kind: ClusterSecretStore
  target:
    name: db-password
  data:
    - secretKey: password
      remoteRef:
        key: orders-db-password
```

### Argo CD vs. Flux

| | Argo CD | Flux |
|---|---|---|
| UI | Rich built-in UI | No built-in UI (use Weave GitOps) |
| Architecture | Single monolithic controller | Modular toolkit of controllers |
| ApplicationSets | Yes (built-in) | Requires separate tooling |
| Image automation | Separate (Argo CD Image Updater) | Built-in image-automation-controller |
| Best for | Teams wanting full GitOps platform with UI | Teams wanting composable, lightweight primitives |

### Common Interview Questions

<details>
<summary>What is the difference between GitOps and traditional CI/CD push-based deployments?</summary>

**Push-based (traditional CI/CD):**
- The CI pipeline has credentials to the cluster and runs `kubectl apply` or `helm upgrade` directly
- The cluster state is only updated when the pipeline runs
- If someone runs `kubectl apply` manually, there is no correction mechanism
- Credentials for every target environment must be stored in the CI system

**Pull-based (GitOps):**
- An operator running *inside* the cluster watches Git and applies changes
- The cluster credentials never leave the cluster
- Drift is continuously detected and corrected (self-healing)
- Rollback is a git revert - you get full audit trail from Git history
- The pipeline only writes to Git; it never touches the cluster directly

The key security benefit: blast radius of a compromised CI system is limited to Git access, not direct cluster access.
</details>

<details>
<summary>How do you handle secrets in a GitOps workflow where everything is committed to Git?</summary>

You never commit plaintext secrets. Two main approaches:

**Sealed Secrets**: Encrypt secrets with the cluster's public key before committing. Only the cluster's Sealed Secrets controller can decrypt them. Downside: if the controller's private key is lost, all sealed secrets must be re-created.

**External Secrets Operator (ESO)**: Store secrets in an external vault (Azure Key Vault, AWS Secrets Manager, HashiCorp Vault) and commit only an ExternalSecret manifest that describes *which* secret to pull and *where* to put it. The ESO controller fetches and syncs the actual secret at runtime. Nothing sensitive is in Git at all.

For most production environments: use ESO with Azure Key Vault + Workload Identity so the pod authenticates to Key Vault without any stored credentials.
</details>

<details>
<summary>What is an ApplicationSet in Argo CD and when would you use it?</summary>

An ApplicationSet is a template that generates multiple Argo CD Applications from a single definition. Instead of creating one Application manifest per environment per cluster, you define generators that produce the variations.

**Common generators:** List (explicit environments), Cluster (every registered cluster), Git (every directory = an app), Matrix (every app x every cluster).

Without ApplicationSets, managing 10 apps x 5 clusters = 50 Application manifests to maintain. With ApplicationSets, that's 1 ApplicationSet manifest. Use it any time you deploy the same application to multiple environments or clusters.
</details>

---

## 26. Helm

### Overview

Helm is the package manager for Kubernetes. A **chart** is a collection of YAML templates that describe a set of Kubernetes resources. Helm renders the templates with user-supplied values and applies them to a cluster.

```
Chart (templates + values) + Values (overrides) = Rendered Manifests -> kubectl apply
```

### Chart Structure

```
mychart/
  Chart.yaml          # chart metadata (name, version, appVersion)
  values.yaml         # default values
  charts/             # chart dependencies (sub-charts)
  templates/
    deployment.yaml
    service.yaml
    _helpers.tpl      # named templates / partials
    NOTES.txt         # printed to user after install
```

### Chart.yaml

```yaml
apiVersion: v2
name: orders-api
version: 1.4.0          # chart version - bump when chart changes
appVersion: "2.1.0"     # version of the application being packaged
dependencies:
  - name: redis
    version: "18.x.x"
    repository: https://charts.bitnami.com/bitnami
    condition: redis.enabled
```

### Templates (Go templating)

```yaml
spec:
  replicas: {{ .Values.replicaCount }}
  template:
    spec:
      containers:
        - name: {{ .Chart.Name }}
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag | default .Chart.AppVersion }}"
          resources:
            {{- toYaml .Values.resources | nindent 12 }}
          {{- if .Values.config.secretName }}
          envFrom:
            - secretRef:
                name: {{ .Values.config.secretName }}
          {{- end }}
```

### CLI Reference

```bash
helm repo add bitnami https://charts.bitnami.com/bitnami && helm repo update

# Upgrade (install if not exists) - use this in CI/CD, not helm install
helm upgrade --install orders-api ./orders-api \
  --namespace orders --create-namespace \
  --values values-prod.yaml \
  --set image.tag=v2.1.3 \
  --atomic \        # roll back automatically if upgrade fails
  --timeout 5m \
  --wait

helm list -n orders
helm history orders-api -n orders
helm rollback orders-api 1 -n orders

# Dry run - see rendered templates without applying
helm template orders-api ./orders-api --values values-prod.yaml

# Diff before upgrading (requires helm-diff plugin)
helm diff upgrade orders-api ./orders-api --values values-prod.yaml
```

### Values Override Hierarchy

```
1. values.yaml (chart defaults)
2. -f / --values file(s)       - higher priority
3. --set flags                 - highest priority

# Pattern: per-environment files + per-deploy --set
helm upgrade --install orders-api ./orders-api \
  -f values-prod.yaml \
  --set image.tag=$GIT_SHA
```

### Secrets in Helm

```bash
# Preferred: don't pass secrets through Helm at all
# Pre-create secrets via External Secrets Operator, then reference by name:
helm upgrade --install orders-api ./orders-api \
  --set config.secretName=orders-api-secrets
```

### Common Interview Questions

<details>
<summary>What is the difference between helm install and helm upgrade --install?</summary>

`helm install` fails if the release already exists. `helm upgrade --install` is idempotent - it installs if the release doesn't exist, upgrades if it does. In CI/CD pipelines, always use `helm upgrade --install` so the same command works on first deploy and subsequent updates.

`--atomic` is another important flag: if the upgrade fails (pods don't become ready within the timeout), Helm automatically rolls back to the previous revision. Without `--atomic`, a failed upgrade leaves the release in a broken state that must be manually rolled back.
</details>

<details>
<summary>How does Helm track release state and what is a Helm release?</summary>

A Helm release is a named instance of a chart deployed to a cluster. Helm stores release metadata (chart version, values used, rendered manifests, revision history) as Kubernetes Secrets in the release's namespace. Each `helm upgrade` creates a new revision secret.

`helm history` shows all revisions. `helm rollback` re-applies manifests from a previous revision's secret. Release state is stored in the cluster, not on the local machine - any CI runner with cluster access can manage the release.

In Helm v3 (current), there are no Tiller server-side components. This eliminated the Helm v2 security concern where Tiller had cluster-admin privileges.
</details>

<details>
<summary>What is the difference between chart version and appVersion?</summary>

- **version** (chart version): The version of the Helm chart itself - templates, default values, chart configuration. Increment when you change the chart's structure or defaults.
- **appVersion**: The version of the application being packaged. Informational only - Helm doesn't use it for any logic. By convention, `image.tag` defaults to `appVersion` when not overridden.

You can bump the chart version (fix a template bug) without changing the appVersion (application code unchanged). Or bump appVersion when releasing a new application version while keeping the same chart structure.
</details>

---

## 27. Linux Performance Troubleshooting

### The USE Method

For every resource, ask:
- **Utilization** - how busy is the resource? (%)
- **Saturation** - is work queued waiting for the resource?
- **Errors** - is the resource producing errors?

Work through four resource dimensions: **CPU, Memory, Disk I/O, Network**.

### CPU

```bash
top / htop                             # interactive overview
ps aux --sort=-%cpu | head -20         # one-shot snapshot
uptime                                 # load averages vs. CPU count

# Interpreting top:
# us=user  sy=kernel  wa=I/O wait  st=stolen by hypervisor
# High wa (>10%) = disk bottleneck   High st = noisy neighbor on cloud VM

perf top                               # live function-level CPU usage
strace -p <PID> -c                     # which syscalls consume time
vmstat 1                               # cs column = context switches/sec
```

### Memory

```bash
free -h                                # "available" = actually usable (includes reclaimable cache)
vmstat 1                               # si/so = swap in/out (non-zero = memory pressure)
dmesg | grep -i oom                    # OOM killer log
pmap -x <PID>                          # memory map for a process

# Key concepts:
# RSS = physical RAM in use   VSZ = virtual address space
# OOM killer kills highest oom_score process; containers appear as exit code 137
```

### Disk I/O

```bash
iostat -x 1        # %util >80% = saturation; await >10ms = slow disk
iotop -o           # which process is causing I/O
df -h && df -i     # space and inode usage (full inodes = can't create files)
```

### Network

```bash
ss -tnp                                # active TCP connections with process
netstat -s | grep -i retransmit        # TCP retransmits = congestion or loss
mtr <target>                           # per-hop packet loss (ping + traceroute)

# Connection state analysis:
ss -tn | awk '{print $1}' | sort | uniq -c
# Many TIME_WAIT = connection churn (use keepalives/connection pooling)
# Many CLOSE_WAIT = app not closing connections properly
```

### sysctl - Kernel Tuning

```bash
sysctl -w vm.swappiness=10                        # prefer RAM over swap
sysctl -w net.core.somaxconn=65535                # larger listen backlog
sysctl -w net.ipv4.ip_local_port_range="1024 65535"
echo "vm.swappiness = 10" >> /etc/sysctl.conf && sysctl -p   # persist
```

### Container Performance

```bash
kubectl top pods -n myns && kubectl top nodes
kubectl describe pod <pod> | grep -A5 "Last State"    # OOMKilled: true
kubectl exec -it <pod> -- cat /sys/fs/cgroup/cpu/cpu.stat
# nr_throttled > 0 = container hitting CPU limit
```

**JVM in containers**: Java reads host memory by default. Set `-XX:MaxRAMPercentage=75.0` so the JVM respects cgroup limits.

### Common Interview Questions

<details>
<summary>A server's load average is high but CPU utilization is low. What do you check?</summary>

Load average counts processes in **both** runnable (CPU) and **uninterruptible sleep** (I/O wait) states. High load with low CPU almost always means I/O bottleneck.

Steps:
1. `vmstat 1` - check the `wa` (I/O wait) column
2. `iostat -x 1` - check `%util` and `await` on each block device. High await (>20ms) = slow disk
3. `iotop -o` - find which process is causing the I/O
4. On cloud VMs: check if hitting disk IOPS limits (Azure Standard SSD caps ~500 IOPS). Solution: upgrade to Premium SSD.
</details>

<details>
<summary>A pod is being OOMKilled repeatedly. How do you diagnose and fix it?</summary>

```bash
kubectl describe pod <pod>          # Last State: OOMKilled
kubectl top pod <pod> --containers  # current memory usage
kubectl logs <pod> --previous       # logs from before the kill
```

**Root causes:**
1. **Limit too low**: Raise `resources.limits.memory` - but confirm usage is legitimate first.
2. **Memory leak**: Usage grows continuously. Profile and fix the leak. Short-term: liveness probe that restarts when memory threshold exceeded.
3. **No request set**: Pod scheduled on already-constrained node. Set `resources.requests.memory` to match expected steady-state.
4. **JVM heap**: Java ignores cgroup limits without `-XX:MaxRAMPercentage=75.0`. A 512Mi container with default JVM allocates heap based on node's 16GB.
</details>

<details>
<summary>How do you find what is consuming all available file descriptors on a Linux host?</summary>

```bash
cat /proc/sys/fs/file-nr    # open, unused, max

# Per-process fd count
for pid in /proc/[0-9]*; do
    echo "$(ls $pid/fd 2>/dev/null | wc -l) $pid"
done | sort -rn | head -20

lsof -p <PID>    # what a specific process has open
```

**Common causes:** Connection pools not releasing, app opening files/sockets without closing, zombie processes holding descriptors.

**Fix:** `ulimit -n 65536`, or `LimitNOFILE=65536` in the systemd unit, `sysctl -w fs.file-max=2097152` for system-wide. Then fix the underlying leak.
</details>

---

## 28. Disaster Recovery & Business Continuity

### RTO and RPO

| Metric | Definition | Example |
|---|---|---|
| **RTO** (Recovery Time Objective) | Maximum acceptable downtime | "Back online within 4 hours" |
| **RPO** (Recovery Point Objective) | Maximum acceptable data loss | "Lose at most 1 hour of transactions" |
| **RTA** (Recovery Time Actual) | How long recovery actually took | Measured during DR test |

```
RPO 0        = synchronous replication (adds latency, expensive)
RPO minutes  = async replication (Cosmos DB, Azure SQL geo-replication)
RTO minutes  = active-active multi-region (both regions serve traffic)
RTO hours    = active-passive with automated failover
RTO days     = backup restore (only for non-critical systems)
```

### DR Tiers

| Tier | Strategy | RTO | RPO | Cost |
|---|---|---|---|---|
| **Active-Active** | Traffic from 2+ regions simultaneously | Seconds | Near-zero | Highest |
| **Active-Passive (Warm)** | Standby running but not serving | Minutes | Minutes | High |
| **Active-Passive (Cold)** | Standby provisioned but off | Hours | Hours | Medium |
| **Backup & Restore** | Restore from backup on new infra | Hours-Days | Hours-Days | Lowest |

### Azure DR Services

**Azure Site Recovery (ASR)**: Replicates VMs to a secondary region. Supports test failover into an isolated VNet (validate DR without affecting production).

**Azure Backup**:
```bash
az backup vault create --resource-group rg-backup --name mybackupvault --location eastus
az backup protection enable-for-vm --resource-group rg-prod \
  --vault-name mybackupvault --vm myvm --policy-name DefaultPolicy
```

### Database DR

```hcl
# Auto-Failover Group - automatic DNS failover, no connection string change needed
resource "azurerm_sql_failover_group" "orders" {
  name      = "orders-failover-group"
  server_name = azurerm_sql_server.primary.name

  partner_servers { id = azurerm_sql_server.secondary.id }

  read_write_endpoint_failover_policy {
    mode          = "Automatic"
    grace_minutes = 60
  }
}
```

Applications connect to `<failover-group>.database.windows.net` - always points to the current primary.

**Cosmos DB**: Set `multiple_write_locations_enabled = true` for active-active with near-zero RPO.

### Kubernetes DR (Velero)

```bash
# Daily backup schedule
velero schedule create daily-backup \
  --schedule="0 1 * * *" \
  --include-namespaces orders,payments \
  --ttl 720h

# Restore into a different cluster
velero restore create --from-backup prod-backup
```

### Chaos Engineering

Test your DR plan before a real disaster does.

```
Principles:
1. Define steady-state (normal behavior metrics)
2. Hypothesize the system maintains steady-state during the experiment
3. Introduce failure (kill a node, slow network, corrupt dependency)
4. Compare actual vs. steady-state - fix any gaps
```

**Game days**: Scheduled exercises where the team practices the DR runbook under realistic conditions. Measures actual RTA vs. target RTO.

### Common Interview Questions

<details>
<summary>What is the difference between RTO and RPO and how do you design toward them?</summary>

**RPO (Recovery Point Objective)** is maximum data loss acceptable - measured in time. It determines your replication/backup frequency.

**RTO (Recovery Time Objective)** is maximum acceptable downtime. It determines your failover infrastructure investment.

**Design choices:**
- RPO near-zero: synchronous replication (both regions acknowledge before client response). Adds latency. Use for financial transactions.
- RPO minutes: async replication (Cosmos DB, Azure SQL geo-replication). Low overhead.
- RTO near-zero: active-active - both regions serve traffic, routing switches instantly (Azure Front Door).
- RTO hours: active-passive with pre-provisioned standby.
- RTO days: backup restore - only acceptable for non-critical systems.

Cost scales with ambition: active-active with near-zero RPO/RTO can cost 2-3x a single-region deployment. Always get business sign-off on the cost.
</details>

<details>
<summary>How do you test a DR plan without affecting production?</summary>

**Methods (ascending value):**

1. **Tabletop exercise**: Walk through the runbook verbally. Identify gaps in documentation and ownership. Low risk, limited value.

2. **Test failover (ASR)**: Azure Site Recovery supports test failover into an isolated VNet. Primary continues serving traffic.

3. **Velero restore test**: Restore a namespace backup into a separate test cluster. Validate the application starts with restored data.

4. **Chaos Engineering game day**: Deliberately kill a component in production during low-traffic hours. Highest value - measures whether your runbook actually works.

**Key principle**: Measure RTA (Recovery Time Actual) during every test. If RTA > RTO, you have a gap to fix. An untested DR plan is not a DR plan.
</details>

---

## 29. Service Mesh & Advanced Kubernetes Networking

### Overview

A service mesh moves network concerns (mTLS, retries, circuit breaking, observability) out of application code into a dedicated infrastructure layer. Every service gets a sidecar proxy (Envoy) injected - all inter-service traffic flows through these proxies.

```
Without mesh: Service A --HTTP--> Service B

With mesh:    Service A --> [Envoy sidecar] --mTLS--> [Envoy sidecar] --> Service B
                                   |                         |
                             [Istiod/Control Plane]
```

### Why a Service Mesh

| Problem | Mesh Solution |
|---|---|
| Every service reinvents retry/timeout logic | Configure once in mesh, apply everywhere |
| TLS between services requires cert management per app | mTLS automatic, zero app changes |
| No visibility into inter-service traffic | Automatic traces, metrics per service-to-service call |
| Hard to enforce which services can talk to which | Authorization policies in the mesh |
| Traffic splitting for canary requires app logic | Mesh weight-based routing |

### Istio - Traffic Management

```yaml
# VirtualService - canary: 10% to v2, 90% to v1
apiVersion: networking.istio.io/v1beta1
kind: VirtualService
metadata:
  name: orders-api
spec:
  hosts: [orders-api]
  http:
    - route:
        - destination:
            host: orders-api
            subset: v1
          weight: 90
        - destination:
            host: orders-api
            subset: v2
          weight: 10
      timeout: 5s
      retries:
        attempts: 3
        perTryTimeout: 2s
        retryOn: 5xx,reset,connect-failure
```

```yaml
# DestinationRule - circuit breaker
apiVersion: networking.istio.io/v1beta1
kind: DestinationRule
metadata:
  name: orders-api
spec:
  host: orders-api
  trafficPolicy:
    outlierDetection:
      consecutive5xxErrors: 5
      interval: 30s
      baseEjectionTime: 30s
      maxEjectionPercent: 50
```

### mTLS

```yaml
# Enforce strict mTLS mesh-wide
apiVersion: security.istio.io/v1beta1
kind: PeerAuthentication
metadata:
  name: default
  namespace: istio-system
spec:
  mtls:
    mode: STRICT
```

### Authorization Policy - Zero Trust

```yaml
# Only payments-api can call orders-api
apiVersion: security.istio.io/v1beta1
kind: AuthorizationPolicy
metadata:
  name: orders-api-authz
  namespace: orders
spec:
  selector:
    matchLabels:
      app: orders-api
  action: ALLOW
  rules:
    - from:
        - source:
            principals:
              - "cluster.local/ns/payments/sa/payments-api"
      to:
        - operation:
            methods: ["GET", "POST"]
```

### When to Use a Service Mesh

**Use when:** Many microservices, need consistent mTLS/retries/timeouts, compliance requires in-cluster encryption, need per-service-to-service observability.

**Don't use when:** 3-5 services (overhead not worth it), team is still learning Kubernetes basics, tight resource budget (sidecars add ~50MB RAM per pod).

### Common Interview Questions

<details>
<summary>What is mTLS and how does a service mesh implement it?</summary>

**mTLS (mutual TLS)**: Both client and server present certificates. In standard TLS, only the server presents a certificate. In mTLS, both sides prove their identity.

**How Istio implements it:**
1. Istiod acts as a CA - issues a certificate to every pod's sidecar based on its Kubernetes service account (SPIFFE identity: `spiffe://cluster.local/ns/orders/sa/orders-api`)
2. Certificates rotate automatically (default 24 hours)
3. When Service A calls Service B, both sidecars perform mTLS - applications send plaintext to their local sidecar; the sidecar handles encryption

**Why it matters**: Without mTLS, any compromised pod can send traffic to any other pod. With mTLS + AuthorizationPolicy, a compromised pod can't call other services without a valid certificate for an authorized service account.
</details>

<details>
<summary>What is circuit breaking and how is it configured in Istio?</summary>

Circuit breaking stops sending requests to a failing backend, giving it time to recover.

**States:** Closed (normal) -> Open (failing fast, no wait for timeout) -> Half-open (probe to check recovery)

```yaml
outlierDetection:
  consecutive5xxErrors: 5    # open circuit after 5 consecutive 5xx
  interval: 30s
  baseEjectionTime: 30s
  maxEjectionPercent: 50     # don't eject more than 50% of backends
```

**Why it matters**: Without circuit breaking, a slow downstream cascades - the caller's thread pool exhausts, its callers pile up, and so on. Circuit breaking limits the blast radius of a dependency failure.
</details>

---

## 30. Database DevOps & State Management

### Schema Migrations

Treat database changes like code changes - versioned, reviewed, applied via CI/CD.

```
migrations/
  V1__create_orders_table.sql
  V2__add_customer_id_index.sql
  V3__add_status_column.sql
```

```bash
# Flyway - run pending migrations
flyway -url=jdbc:postgresql://localhost:5432/orders \
       -user=orders_user -password=$DB_PASSWORD migrate

flyway info      # check which migrations have been applied
flyway validate  # detect if applied migrations were modified
```

```yaml
# In CI/CD - run migrations before deploying the app
- name: Run database migrations
  run: |
    flyway -url="${{ secrets.DATABASE_URL }}" \
           -user="${{ secrets.DB_USER }}" \
           -password="${{ secrets.DB_PASSWORD }}" \
           -locations=filesystem:./migrations migrate
```

### Zero-Downtime Migration Patterns

Schema changes must be backward compatible - old and new app versions run simultaneously during a rolling deployment.

**Expand-Contract Pattern:**

```
Phase 1 - Expand: ALTER TABLE orders ADD COLUMN customer_ref VARCHAR(50);
          (nullable, old app ignores it)

Phase 2 - Migrate: UPDATE orders SET customer_ref = customer_id::text WHERE customer_ref IS NULL;
          (new app writes to both columns)

Phase 3 - Contract: ALTER TABLE orders DROP COLUMN customer_id;
          (only after all old app instances gone)
```

### Safe vs. Unsafe Operations

| Operation | Safe for zero-downtime | Notes |
|---|---|---|
| Add nullable column | Yes | Old code ignores it |
| Add index | Yes (CONCURRENTLY) | `CREATE INDEX CONCURRENTLY` - no lock |
| Add NOT NULL constraint | No | Locks table, fails if nulls exist |
| Rename column | No | Old app uses old name |
| Change column type | No | Table rewrite + lock |

### Connection Pooling

```python
# SQLAlchemy
engine = create_engine(
    "postgresql+psycopg2://user:pass@db:5432/orders",
    pool_size=10,
    max_overflow=20,
    pool_recycle=1800,
    pool_pre_ping=True,    # verify connection health before use
)
```

**PgBouncer**: Dedicated pooler between app and PostgreSQL. Transaction pooling mode: hundreds of app connections share ~25 real DB connections.

```ini
[pgbouncer]
pool_mode = transaction
max_client_conn = 1000
default_pool_size = 25
```

### Persistent Volumes in Kubernetes

```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: premium-ssd
provisioner: disk.csi.azure.com
parameters:
  skuName: Premium_LRS
reclaimPolicy: Retain
allowVolumeExpansion: true
```

Use **StatefulSets** (not Deployments) for databases - they provide stable pod names, stable network identities, and ordered pod creation/deletion.

### Common Interview Questions

<details>
<summary>How do you handle database migrations in a zero-downtime deployment?</summary>

Zero-downtime deployments require that schema changes are backward compatible - the old application version must still work with the new schema while the rolling update is in progress.

**The expand-contract pattern:**

1. **Expand** (migration before new app): Add new columns as nullable. Create indexes with CONCURRENTLY. Never remove or rename yet. Old app ignores new columns.
2. **Dual-write** (new app deployed): New app writes to both old and new structures. Background job backfills existing rows.
3. **Contract** (cleanup migration after old app gone): Drop old columns/tables. Add NOT NULL constraints.

**What NOT to do:** Rename a column in one step (old app breaks), add NOT NULL without a default (old app can't insert), drop a column while old app reads it, run migration and deployment atomically (if deploy fails after migration, rollback is hard).

Always `EXPLAIN ANALYZE` on production-sized data - a 10-second migration on dev might lock a production table for 10 minutes.
</details>

<details>
<summary>What is connection pooling and why does it matter for cloud applications?</summary>

Every database connection costs: a backend process (~5-10MB RAM), authentication, TCP + TLS negotiation. At 100 req/s without pooling = 100 new connections/s. PostgreSQL defaults to 100 max connections total.

Connection pooling maintains pre-opened connections. Requests borrow one, use it, return it. Pool size is far smaller than concurrent requests.

**Cloud-specific issue**: AKS pods auto-scale. If each pod maintains 10 connections and you scale to 100 pods, you have 1,000 connections - hitting database limits. PgBouncer or Azure SQL's built-in pooling is essential at scale.

**PgBouncer modes**: Session (one connection per client session - doesn't save much), Transaction (released after each transaction - best for most apps), Statement (released after each statement - breaks multi-statement transactions).
</details>

---

## 31. Azure API Management (APIM)

### Overview

Azure API Management is a fully managed API gateway. It sits in front of your backend APIs and provides authentication, rate limiting, transformation, caching, developer portal, and observability - without changing backend code.

```
Client --> [APIM Gateway] --> Backend API
              |
         [Policies: auth, rate limit, transform, cache]
         [Developer Portal]
```

### Core Concepts

| Concept | Description |
|---|---|
| **API** | Represents a backend service with operations (endpoints) |
| **Product** | Groups APIs with a subscription policy |
| **Subscription** | A key that grants access to a Product |
| **Policy** | XML rules applied at gateway, API, operation, or product scope |
| **Named value** | Key-value store for secrets/config referenced in policies |

### Terraform

```hcl
resource "azurerm_api_management" "main" {
  name                = "apim-${var.app_name}-${var.environment}"
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  publisher_name      = "My Company"
  publisher_email     = "api-team@company.com"
  sku_name            = "Standard_1"
  identity { type = "SystemAssigned" }
}
```

### Policies

Policies execute at four points: `inbound` (before backend), `backend` (forwarding), `outbound` (before client), `on-error`.

```xml
<!-- JWT validation -->
<inbound>
  <validate-jwt header-name="Authorization" failed-validation-httpcode="401">
    <openid-config url="https://login.microsoftonline.com/{tenant}/v2.0/.well-known/openid-configuration" />
    <required-claims>
      <claim name="aud"><value>api://orders-api-client-id</value></claim>
    </required-claims>
  </validate-jwt>
  <base />
</inbound>
```

```xml
<!-- Rate limiting -->
<inbound>
  <rate-limit calls="100" renewal-period="60" />
  <rate-limit-by-key calls="50" renewal-period="60"
                     counter-key="@(context.Request.IpAddress)" />
  <quota calls="10000" renewal-period="2592000" />
  <base />
</inbound>
```

```xml
<!-- Caching -->
<inbound>
  <cache-lookup vary-by-developer="false" vary-by-developer-groups="false">
    <vary-by-query-parameter>status</vary-by-query-parameter>
  </cache-lookup>
  <base />
</inbound>
<outbound>
  <cache-store duration="300" />
  <base />
</outbound>
```

### Named Values (Key Vault-backed secrets)

```hcl
resource "azurerm_api_management_named_value" "backend_api_key" {
  name                = "backend-api-key"
  api_management_name = azurerm_api_management.main.name
  display_name        = "Backend API Key"
  secret              = true
  value_from_key_vault {
    secret_id = azurerm_key_vault_secret.backend_api_key.id
  }
}
```

Reference in policy: `<value>{{backend-api-key}}</value>`

### Monitoring (KQL)

```kql
// Error rate by API
ApiManagementGatewayLogs
| where TimeGenerated > ago(1h)
| summarize Total = count(), Errors = countif(ResponseCode >= 400) by ApiId
| extend ErrorRate = round(100.0 * Errors / Total, 2)
| order by ErrorRate desc
```

### Common Interview Questions

<details>
<summary>What is the difference between an API Gateway and a load balancer?</summary>

A **load balancer** distributes traffic across identical backend instances. It doesn't understand the API contract, authentication, or business logic.

An **API Gateway** understands the API contract and adds:
- **Authentication/authorization**: Validate JWT tokens, API keys, OAuth flows before reaching backends
- **Rate limiting and quotas**: Per-client, per-product usage enforcement
- **Request/response transformation**: Reshape payloads, add/remove headers
- **API versioning**: Route v1 and v2 clients to different backends
- **Developer experience**: Self-service portal, documentation, subscription management

In Azure: **APIM** handles auth, throttling, routing logic. **Azure Load Balancer or AKS ingress** distributes load across backend instances behind it. Use both.
</details>

<details>
<summary>How do you handle authentication in APIM?</summary>

Three main patterns:

1. **Subscription key** (simplest): Client sends `Ocp-Apim-Subscription-Key` header. Good for partner API access with per-client usage tracking. Not for end-user authentication.

2. **JWT validation** (most common): Client authenticates with Entra ID, gets a JWT. APIM validates signature, expiry, audience, and claims via `validate-jwt` policy. No auth server round-trip per request - validation is cryptographic.

3. **Client certificate (mTLS)**: Client presents a certificate; APIM validates against trusted CA. For machine-to-machine where both sides are controlled.

For internal service-to-service: use managed identity. The calling service gets a token via `DefaultAzureCredential` and sends it as a Bearer token to APIM.
</details>

---

## Study Schedule

| Week | Topics |
|------|--------|
| 1 | Linux (#2), Linux Performance (#27), Networking Fundamentals (#3) |
| 2 | Azure Networking (#4), Azure Core Services (#5) |
| 3 | Terraform (#6), Containers & Docker (#7) |
| 4 | Kubernetes (#8), Helm (#26), CI/CD (#9) |
| 5 | GitOps (#25), Service Mesh (#29), Git (#10) |
| 6 | Certificates (#11), Secrets Management (#12), Security/DevSecOps (#14) |
| 7 | Monitoring/Observability (#13), Datadog (#24), SRE (#16) |
| 8 | Azure Function Apps (#20), Logic Apps (#21), Application Gateway (#22) |
| 9 | Messaging Services (#23), API Management (#31), Database DevOps (#30) |
| 10 | Disaster Recovery (#28), Incident Management (#17), Cost Optimization (#18) |
| 11 | Python Scripting (#15), Behavioral (#19), Core DevOps Principles (#1) |
| 12 | Mock interviews, review weak areas, hands-on labs |

---

## Tools Cheat Sheet

| Category      | Tools / Services                                          |
|---------------|-----------------------------------------------------------|
| IaC           | Terraform, Bicep, ARM, Pulumi                             |
| Containers    | Docker, containerd, Podman                                |
| Orchestration | Kubernetes, AKS, Helm                                     |
| CI/CD         | Azure DevOps, GitHub Actions, Argo CD, Flux               |
| Secrets       | Azure Key Vault, HashiCorp Vault, SOPS                    |
| Certs         | OpenSSL, certbot, Azure Key Vault, cert-manager           |
| Monitoring    | Azure Monitor, Prometheus, Grafana, Application Insights, Datadog |
| Logging       | Log Analytics (KQL), ELK, Loki, Datadog Log Management    |
| Security      | Defender for Cloud, Trivy, checkov, gitleaks, Sentinel    |
| Scripting     | Bash, Python, PowerShell                                  |
| Networking    | Azure Firewall, NSG, Application Gateway, Front Door      |
| Messaging     | Service Bus, Event Grid, Event Hubs                       |
| Serverless    | Azure Functions, Logic Apps                               |
| API Gateway   | Azure API Management (APIM)                               |
| GitOps        | Argo CD, Flux, Sealed Secrets, External Secrets Operator  |
| Helm          | Helm, helm-diff, helm-secrets, Artifact Hub               |
| Service Mesh  | Istio, Linkerd, Envoy                                     |
| DB Migrations | Flyway, Liquibase, PgBouncer                              |
| DR / Backup   | Azure Site Recovery, Azure Backup, Velero, Chaos Studio   |
