# 27. Linux Performance Troubleshooting

## Overview

When a system is slow or unresponsive, work through four resource dimensions: **CPU, Memory, Disk I/O, Network**. Each has specific tools and symptoms. The goal is to identify the bottleneck, not just observe that something is slow.

---

## The USE Method

For every resource, ask:
- **Utilization** - how busy is the resource? (%)
- **Saturation** - is work queued waiting for the resource?
- **Errors** - is the resource producing errors?

---

## CPU

```bash
# Overall CPU usage - interactive
top
htop           # better UI, per-process, color-coded

# One-shot snapshot
ps aux --sort=-%cpu | head -20

# Per-CPU breakdown (press 1 in top)
# look for: us (user), sy (kernel), wa (I/O wait), st (stolen by hypervisor)

# CPU load averages - compare to CPU count
# load avg 4.0 on a 4-core machine = 100% utilized, no queue
# load avg 8.0 on a 4-core machine = saturated, 2x overloaded
uptime
cat /proc/loadavg

# Find which process is burning CPU with function-level detail
perf top                        # live flamegraph-style view
perf record -g -p <PID> sleep 30 && perf report   # record + report

# Check if a process is stuck in a syscall
strace -p <PID> -c              # summary of syscall time
strace -p <PID>                 # live syscall stream

# Context switch rate (high = lots of thread contention or scheduling overhead)
vmstat 1        # cs column = context switches/sec
```

### Interpreting top output

```
%Cpu(s):  45.2 us,  3.1 sy,  0.0 ni, 48.3 id,  2.9 wa,  0.0 hi,  0.5 si
           |         |                  |          |
           user      kernel             idle       I/O wait (CPU waiting for disk)

High wa (>10%) = disk I/O bottleneck, not CPU bottleneck
High sy = lots of kernel/syscall work (network, filesystem ops)
High st = hypervisor is stealing cycles (noisy neighbor on cloud VM)
```

---

## Memory

```bash
# Overview
free -h
# available = memory actually usable, not just "free" (includes reclaimable cache)

# Detailed memory breakdown
cat /proc/meminfo

# Per-process memory
ps aux --sort=-%mem | head -20

# Virtual memory stats - swap usage, paging
vmstat 1
# si/so columns = swap in/swap out (non-zero = memory pressure)

# Memory map for a process
pmap -x <PID>

# OOM killer log - what got killed due to memory pressure
dmesg | grep -i "oom\|killed"
journalctl -k | grep -i oom

# Memory pressure without OOM: check for swap activity
iostat -x 1     # look for high utilization on the swap device
sar -B 1        # paging statistics
```

### Key memory concepts

```
RSS (Resident Set Size)  - physical RAM currently used by process
VSZ (Virtual Size)       - total virtual address space (includes mmap'd files, not all physical)
Shared memory            - pages shared between processes (libraries)
Buffer/cache             - kernel uses free RAM as disk cache; reported as "used" but reclaimable

OOM killer               - when RAM + swap exhausted, kernel kills the process with
                           highest oom_score. Containers killed appear as exit code 137.
```

---

## Disk I/O

```bash
# Disk utilization - key tool
iostat -x 1
# %util = how busy the device is (>80% = saturation likely)
# await = average I/O wait time in ms (>10ms = slow disk or overloaded)
# r/s, w/s = read/write operations per second

# Which process is causing disk I/O
iotop -o          # -o = only show processes with active I/O
pidstat -d 1      # per-process disk stats

# Check disk space and inodes
df -h             # space usage
df -i             # inode usage (full inodes = can't create files even with free space)

# Find large files
du -sh /* 2>/dev/null | sort -rh | head -20
find /var/log -size +100M -ls

# Disk latency test
dd if=/dev/zero of=/tmp/test bs=1M count=1000 oflag=direct
# oflag=direct bypasses page cache for accurate disk speed measurement
```

### I/O patterns to recognize

```
Sequential reads (backups, log writes)   - high throughput, low IOPS, normal await
Random reads (databases)                 - high IOPS, higher await, low throughput per op
Write-heavy with sync                    - causes high %util; consider async writes or write batching
NFS/remote filesystem                    - high await is expected; check network not local disk
```

---

## Network

```bash
# Interface stats - errors, drops, bandwidth
ip -s link
netstat -s          # protocol-level statistics (TCP retransmits, etc.)
ss -s               # socket summary

# Active connections
ss -tnp             # TCP connections with process info
ss -tnp state established
netstat -tnp        # older alternative

# Bandwidth usage per process
nethogs             # per-process bandwidth (like top for network)
iftop               # per-connection bandwidth

# Packet loss and latency
ping -c 100 <target>
mtr <target>        # combines ping + traceroute, shows per-hop loss

# TCP retransmits - sign of network congestion or packet loss
netstat -s | grep -i retransmit
ss -ti              # per-socket TCP info including retransmits

# Connection state counts
ss -tn | awk '{print $1}' | sort | uniq -c
# Many TIME_WAIT = connection churn (consider keepalives or connection pooling)
# Many CLOSE_WAIT = application not closing connections properly
```

---

## /proc Filesystem

```bash
# Everything about a running process
ls /proc/<PID>/
  fd/           - open file descriptors
  maps          - memory maps (libraries, heap, stack)
  status        - human-readable process status
  limits        - resource limits (ulimits)
  net/tcp       - TCP connections for this process namespace
  cgroup        - which cgroup the process belongs to
  environ       - environment variables

# System-wide kernel parameters
cat /proc/sys/vm/swappiness        # 0-100, how aggressively to swap
cat /proc/sys/net/core/somaxconn   # max listen backlog
cat /proc/sys/fs/file-max          # max open files system-wide
```

---

## sysctl - Kernel Tuning

```bash
# View current value
sysctl net.core.somaxconn
sysctl vm.swappiness

# Set at runtime (lost on reboot)
sysctl -w net.core.somaxconn=65535
sysctl -w vm.swappiness=10

# Persist across reboots
echo "net.core.somaxconn = 65535" >> /etc/sysctl.conf
echo "vm.swappiness = 10" >> /etc/sysctl.conf
sysctl -p    # reload from file

# Common tuning parameters for high-traffic servers
vm.swappiness = 10                        # prefer RAM over swap
net.core.somaxconn = 65535                # larger listen backlog
net.ipv4.tcp_max_syn_backlog = 65535      # more pending connections
net.ipv4.ip_local_port_range = 1024 65535 # more ephemeral ports
net.ipv4.tcp_fin_timeout = 15             # faster TIME_WAIT reclaim
fs.file-max = 2097152                     # max open file descriptors
```

---

## ulimits - Per-process Resource Limits

```bash
# View limits for current process
ulimit -a

# Common limits to check
ulimit -n    # open file descriptors (default 1024 - too low for servers)
ulimit -u    # max user processes

# Set for current shell session
ulimit -n 65536

# Persist for a service (systemd)
# In /etc/systemd/system/myservice.service:
[Service]
LimitNOFILE=65536
LimitNPROC=4096

# Container ulimits (docker run)
docker run --ulimit nofile=65536:65536 myimage
```

---

## Container-specific Performance

```bash
# Container resource usage
docker stats
kubectl top pods -n myns
kubectl top nodes

# Container OOM kill
kubectl describe pod <pod> | grep -A5 "Last State"
# OOMKilled: true -> container exceeded memory limit

# cgroup limits for a container
cat /sys/fs/cgroup/memory/docker/<container-id>/memory.limit_in_bytes
cat /sys/fs/cgroup/cpu/docker/<container-id>/cpu.cfs_quota_us

# Throttling - container hitting CPU limit
kubectl exec -it <pod> -- cat /sys/fs/cgroup/cpu/cpu.stat
# nr_throttled > 0 means the container is being CPU-throttled
```

---

## Flamegraphs

```bash
# Generate a CPU flamegraph with perf
perf record -F 99 -p <PID> -g -- sleep 30
perf script | stackcollapse-perf.pl | flamegraph.pl > flame.svg

# Or with async-profiler (Java/JVM)
./profiler.sh -d 30 -f flame.svg <PID>
```

A flamegraph shows the call stack hierarchy - wide bars = most time spent. Identify the widest bar near the top to find the hot path.

---

## Common Interview Questions

<details>
<summary>A server's load average is high but CPU utilization is low. What do you check?</summary>

Load average counts processes in **both** runnable (CPU) and **uninterruptible sleep** (I/O wait) states. High load with low CPU almost always means I/O bottleneck - processes are queued waiting for disk or network, not CPU.

Steps:
1. `vmstat 1` - check the `wa` (I/O wait) column. If high, disk or NFS is the bottleneck.
2. `iostat -x 1` - check `%util` and `await` on each block device. High await (>20ms) means slow disk or overloaded storage.
3. `iotop -o` - find which process is causing the I/O.
4. Check if it's network I/O: `ss -tnp` for many connections in ESTABLISHED/CLOSE_WAIT, or NFS mounts (`df -h` showing NFS paths, then `nfsstat`).

On cloud VMs: also check if you are hitting disk IOPS limits. Azure Standard SSD caps at ~500 IOPS - busting that limit causes exactly this symptom. Solution: upgrade to Premium SSD or switch to ephemeral OS disk for temp workloads.
</details>

<details>
<summary>A pod is being OOMKilled repeatedly. How do you diagnose and fix it?</summary>

**Diagnose:**
```bash
kubectl describe pod <pod>         # Last State: OOMKilled
kubectl top pod <pod> --containers # current memory usage
kubectl logs <pod> --previous      # logs from before the kill
```

**Root causes and fixes:**

1. **Memory limit too low**: The application's actual usage exceeds the configured limit. Fix: increase `resources.limits.memory`. But first confirm the memory usage is legitimate and not a leak.

2. **Memory leak**: Application usage grows continuously and never stabilizes. Fix: profile the application, fix the leak. Short-term: set a liveness probe that restarts the pod when memory exceeds a threshold, or schedule periodic pod recycling.

3. **Limit set but no request**: Without a request, the pod may be scheduled on a node that is already memory-constrained. Set `resources.requests.memory` equal to or close to the expected steady-state usage so the scheduler places the pod correctly.

4. **JVM heap not configured for container**: Java reads host memory, not cgroup limits, unless configured with `-XX:MaxRAMPercentage` or `-Xmx`. A JVM in a 512Mi container will try to allocate a heap based on the node's 16GB RAM. Fix: set `-XX:MaxRAMPercentage=75.0` to use 75% of cgroup memory limit.
</details>

<details>
<summary>How do you find what is consuming all available file descriptors on a Linux host?</summary>

```bash
# Check current system-wide usage vs limit
cat /proc/sys/fs/file-nr    # open, unused, max
# e.g.: 45000  0  100000 = 45k open, max 100k

# Per-process fd count (find the top consumers)
for pid in /proc/[0-9]*; do
    echo "$(ls $pid/fd 2>/dev/null | wc -l) $pid"
done | sort -rn | head -20

# What a specific process has open
ls -la /proc/<PID>/fd
lsof -p <PID>

# System-wide - all open files, sorted by process
lsof | awk '{print $1}' | sort | uniq -c | sort -rn | head -20
```

**Common causes:** Database connection pools not releasing connections, application opening log files or sockets without closing them, zombie processes still holding descriptors.

**Fix:** `ulimit -n 65536` for the process, or set `LimitNOFILE` in the systemd unit. Increase system max with `sysctl -w fs.file-max=2097152`. Then fix the underlying leak.
</details>
