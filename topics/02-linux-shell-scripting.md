# 2. Linux & Shell Scripting

## Key Concepts
- File permissions: `chmod`, `chown`, `umask`, sticky bit, setuid/setgid
- Process management: `ps`, `top`, `htop`, `kill`, `nice`, `systemctl`
- Filesystem: inodes, mount points, `/proc`, `/sys`, `df`, `du`, `lsblk`
- Networking tools: `netstat`/`ss`, `curl`, `wget`, `dig`, `nslookup`, `traceroute`, `tcpdump`
- `cron` / `crontab` — scheduling jobs
- `sed`, `awk`, `grep`, `xargs`, `find` — text processing pipeline
- Bash scripting: variables, loops, conditionals, functions, exit codes, traps
- `systemd` units and journalctl
- SSH: key pairs, `~/.ssh/config`, agent forwarding, tunneling, `scp`/`rsync`

## Hands-On Exercises
- [ ] Write a Bash script that tails a log, parses error lines, and sends an alert
- [ ] Set up a cron job that rotates logs older than 7 days
- [ ] Diagnose a high-CPU process and kill it gracefully vs. forcefully
- [ ] Create an SSH config that uses a bastion host to reach a private server

## Common Interview Questions
- What happens when you type `ls -l` and press Enter? (fork/exec, syscalls)
- How do you find which process is using port 8080?
- Explain the difference between a hard link and a soft link.
- What does `2>&1` mean?
