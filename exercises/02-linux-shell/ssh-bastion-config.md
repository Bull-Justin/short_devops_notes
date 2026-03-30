# Exercise: SSH Config with Bastion Host

## Objective
Configure `~/.ssh/config` so you can `ssh private-server` directly — the SSH client automatically tunnels through the bastion without any extra flags.

---

## Scenario

```
Your laptop  →  bastion.example.com (public IP, port 22)
                    ↓ (SSH ProxyJump)
              10.0.1.50 (private subnet, no public IP)
```

---

## Step 1 — Generate SSH Key Pair (if needed)

```bash
# Ed25519 is preferred (smaller, faster, more secure than RSA)
ssh-keygen -t ed25519 -C "your@email.com" -f ~/.ssh/id_ed25519

# Copy public key to bastion
ssh-copy-id -i ~/.ssh/id_ed25519.pub user@bastion.example.com

# Copy public key to private server (via bastion since it has no public access)
ssh -J user@bastion.example.com user@10.0.1.50 \
  "mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys" < ~/.ssh/id_ed25519.pub
```

## Step 2 — Configure ~/.ssh/config

```
# ~/.ssh/config

# ── Bastion (jump host) ───────────────────────────────────────────────
Host bastion
    HostName          bastion.example.com
    User              azureuser
    Port              22
    IdentityFile      ~/.ssh/id_ed25519
    ServerAliveInterval  30
    ServerAliveCountMax  3

# ── Private server (accessed through bastion) ─────────────────────────
Host private-server
    HostName          10.0.1.50
    User              azureuser
    Port              22
    IdentityFile      ~/.ssh/id_ed25519
    ProxyJump         bastion          # SSH creates a tunnel through bastion first

# ── Wildcard for all 10.0.1.x servers in the private subnet ───────────
Host 10.0.1.*
    User              azureuser
    IdentityFile      ~/.ssh/id_ed25519
    ProxyJump         bastion
    StrictHostKeyChecking  accept-new  # auto-accept new hosts (use carefully)

# ── Azure Bastion alternative (native client) ─────────────────────────
# If using Azure Bastion (managed), use az network bastion ssh instead:
# az network bastion ssh \
#   --name MyBastion \
#   --resource-group MyRG \
#   --target-resource-id /subscriptions/.../virtualMachines/MyVM \
#   --auth-type ssh-key \
#   --username azureuser \
#   --ssh-key ~/.ssh/id_ed25519
```

## Step 3 — Verify the Connection

```bash
# Connect to private server through bastion transparently
ssh private-server

# Copy files to private server (SCP works with ProxyJump too)
scp localfile.txt private-server:/tmp/

# Rsync via bastion
rsync -avz --progress ./mydir/ private-server:/app/

# Test connectivity without a full shell
ssh private-server 'hostname && ip addr show eth0 | grep "inet "'
```

## Step 4 — SSH Agent Forwarding (for multi-hop without copying keys)

Agent forwarding lets the remote host use your local SSH keys without copying them there — useful for Git operations on the private server.

```bash
# Start ssh-agent and add your key
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/id_ed25519

# Connect with agent forwarding enabled
ssh -A private-server

# Or configure it in ~/.ssh/config
Host private-server
    ForwardAgent yes    # enables agent forwarding for this host only
```

> **Security note**: Only enable `ForwardAgent` for hosts you fully trust. A compromised host with agent forwarding active can use your keys to authenticate elsewhere.

## Step 5 — SSH Port Forwarding (bonus)

```bash
# Local forward: tunnel a remote DB port to localhost:5433
ssh -L 5433:db.internal:5432 private-server
# Now: psql -h localhost -p 5433 mydb

# Dynamic (SOCKS proxy): route browser traffic through the bastion
ssh -D 1080 bastion
# Configure browser to use SOCKS5 proxy at localhost:1080

# Remote forward: expose a local port through the remote server
ssh -R 8080:localhost:3000 private-server
# Anyone connecting to private-server:8080 reaches your localhost:3000
```

## File permissions (SSH is strict)

```bash
chmod 700 ~/.ssh
chmod 600 ~/.ssh/id_ed25519        # private key — only owner can read
chmod 644 ~/.ssh/id_ed25519.pub    # public key
chmod 600 ~/.ssh/config            # config file
chmod 600 ~/.ssh/authorized_keys   # on the server
```
