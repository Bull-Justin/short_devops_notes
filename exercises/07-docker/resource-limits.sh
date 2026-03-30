#!/usr/bin/env bash
# resource-limits.sh — Demonstrate Docker CPU/memory limits and OOM kills
#
# This script runs several containers with different resource constraints
# so you can observe the behaviour with docker stats.

set -euo pipefail

echo "=== Docker Resource Limits Demo ==="

# ── Part 1: Memory limit and OOM kill ────────────────────────────────────────
echo ""
echo "--- Part 1: OOM Kill ---"
echo "Starting a container limited to 50MB that tries to allocate 200MB..."

# python3 script that allocates memory in 10MB chunks until killed
CONTAINER=$(docker run --detach \
  --name oom-demo \
  --memory 50m \            # hard memory limit
  --memory-swap 50m \       # disable swap (memory == memory-swap means no swap)
  python:3.12-alpine \
  python3 -c "
import time, sys
chunks = []
while True:
    chunks.append(b'x' * (10 * 1024 * 1024))   # allocate 10MB
    print(f'Allocated {len(chunks) * 10}MB', flush=True)
    time.sleep(0.5)
")

echo "Container ID: $CONTAINER"
echo ""
echo "Watching stats (Ctrl+C after a few seconds)..."
sleep 3

# Show stats snapshot
docker stats --no-stream --format \
  "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}" oom-demo || true

# Wait for OOM kill
echo ""
echo "Waiting for OOM kill..."
timeout 15 bash -c "
  while docker inspect --format '{{.State.Running}}' oom-demo 2>/dev/null | grep -q true; do
    sleep 1
  done
" || true

# Inspect what happened
docker inspect --format \
  'Exit Code: {{.State.ExitCode}} | OOMKilled: {{.State.OOMKilled}}' \
  oom-demo 2>/dev/null || true

# Exit code 137 = killed by signal 9 (SIGKILL from OOM killer)
echo "(Exit code 137 = OOM killed by kernel)"
docker rm oom-demo 2>/dev/null || true

# ── Part 2: CPU limit ────────────────────────────────────────────────────────
echo ""
echo "--- Part 2: CPU Limiting ---"
echo "Starting a CPU-intensive container limited to 0.5 cores..."

docker run --detach \
  --name cpu-demo \
  --cpus 0.5 \              # limit to 50% of one CPU
  --memory 128m \
  alpine \
  sh -c "while true; do :; done"   # infinite loop = 100% CPU usage

sleep 2
echo "Stats with 0.5 CPU limit (should see ~50% CPU):"
docker stats --no-stream --format \
  "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}" cpu-demo

docker rm -f cpu-demo

# Without limit for comparison:
echo ""
echo "Same workload with NO cpu limit (should see ~100% CPU):"
docker run --detach --name cpu-unlimited alpine \
  sh -c "while true; do :; done"
sleep 2
docker stats --no-stream --format \
  "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}" cpu-unlimited
docker rm -f cpu-unlimited

# ── Part 3: Live stats monitoring ────────────────────────────────────────────
echo ""
echo "--- Part 3: Live Monitoring ---"
echo "Starting a realistic workload container to monitor live..."
docker run --detach \
  --name monitored-app \
  --cpus 1 \
  --memory 256m \
  --memory-reservation 128m \   # soft limit — Docker tries to stay under this
  nginx:alpine

echo ""
echo "Run this to watch live stats:"
echo "  docker stats monitored-app"
echo ""
echo "Or watch all running containers:"
echo "  docker stats"
echo ""
echo "Cleanup:"
echo "  docker rm -f monitored-app"

# Reference: useful docker stats format string
echo ""
echo "Custom stats format:"
echo '  docker stats --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}/{{.MemLimit}}\t{{.NetIO}}\t{{.BlockIO}}"'
