# Exercise: Diagnose a High-CPU Process and Kill It

## Objective
Find the process consuming the most CPU, investigate it, then terminate it gracefully first and forcefully if needed.

---

## Step 1 — Identify the High-CPU Process

```bash
# Real-time view — press P to sort by CPU, q to quit
top

# Or htop (more readable, if installed)
htop

# Non-interactive snapshot — top 10 by CPU
ps aux --sort=-%cpu | head -11

# Single-line with just PID, CPU%, command
ps aux --sort=-%cpu | awk 'NR==1 || $3>5.0 {printf "PID:%-8s CPU:%-6s CMD:%s\n", $2,$3,$11}'
```

## Step 2 — Investigate the Process

```bash
# Replace 1234 with the actual PID
PID=1234

# Who owns it, what's the full command
ps -p $PID -o pid,user,pcpu,pmem,vsz,rss,etime,comm,args

# How long has it been running, open files
lsof -p $PID | head -20

# Threads and their CPU usage
ps -p $PID -L -o pid,tid,pcpu,comm

# What system calls it's making right now (requires strace)
strace -p $PID -c -f 2>&1 &    # run for a few seconds
sleep 5
kill %1   # stop strace

# Network connections it has open
ss -p | grep "pid=$PID"

# Memory map
pmap $PID | tail -5
```

## Step 3 — Graceful Termination (SIGTERM)

SIGTERM gives the process a chance to clean up — flush buffers, close connections, write state.

```bash
# Send SIGTERM (signal 15) — polite shutdown request
kill $PID
# equivalent to:
kill -15 $PID
kill -SIGTERM $PID

# Watch whether it responds and exits
watch -n 1 "ps -p $PID -o pid,stat,pcpu,comm 2>/dev/null || echo 'Process gone'"

# Wait up to 10 seconds for graceful exit
timeout 10 bash -c "while kill -0 $PID 2>/dev/null; do sleep 1; done" \
  && echo "Process exited gracefully" \
  || echo "Process did not exit within 10s"
```

## Step 4 — Forceful Termination (SIGKILL)

SIGKILL cannot be caught or ignored. The kernel terminates the process immediately — no cleanup.

```bash
# Only use SIGKILL if SIGTERM didn't work
kill -9 $PID
# equivalent to:
kill -SIGKILL $PID

# Verify it's gone
ps -p $PID && echo "Still running" || echo "Process terminated"
```

## Step 5 — Kill All Processes Matching a Name

```bash
# Graceful — all processes named "python3"
pkill -SIGTERM python3

# Forceful
pkill -9 python3

# By exact command match
pkill -x "python3 worker.py"

# Preview what would be killed (dry run)
pgrep -la python3
```

## Key Differences: SIGTERM vs SIGKILL

| | SIGTERM (15) | SIGKILL (9) |
|---|---|---|
| Can be caught | Yes | No |
| Process cleanup | Yes — handlers run | No — immediate stop |
| Risk of data loss | Low | Higher (unflushed buffers) |
| When to use | Always try first | When SIGTERM is ignored |

## Simulate a High-CPU Process (for practice)

```bash
# Spin up a CPU burner (Ctrl+C to stop)
yes > /dev/null &
CPU_BURNER_PID=$!
echo "CPU burner PID: $CPU_BURNER_PID"

# Confirm it's eating CPU
top -bn1 | grep $CPU_BURNER_PID

# Kill gracefully
kill $CPU_BURNER_PID
wait $CPU_BURNER_PID 2>/dev/null
echo "Done"
```
