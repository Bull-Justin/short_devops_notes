# 7. Containers & Docker

## Images
- Dockerfile: `FROM`, `RUN`, `COPY`, `ADD`, `WORKDIR`, `ENV`, `ARG`, `EXPOSE`, `CMD`, `ENTRYPOINT`
- Layer caching — order instructions from least to most frequently changed
- Multi-stage builds — separate build and runtime stages to minimize image size
- `.dockerignore` — exclude files from build context
- Image tagging strategy: `latest` is unreliable; use SHA digests or semantic versions

## Containers
- Namespaces (PID, net, mnt, uts, ipc, user) — isolation
- cgroups — resource limits (CPU, memory)
- `docker run` flags: `-d`, `-p`, `-v`, `-e`, `--network`, `--restart`, `--cpus`, `--memory`
- Container networking modes: bridge, host, none, overlay

## Docker Compose
- `services`, `volumes`, `networks`
- `depends_on` (health checks vs. start order)
- Environment variable injection from `.env` files

## Registry
- Azure Container Registry (ACR): Basic/Standard/Premium, geo-replication, tasks
- Image scanning: Defender for Containers / Trivy
- Image signing (Notary v2 / cosign)

## Security
- Run as non-root user
- Read-only filesystem (`--read-only`)
- Drop capabilities (`--cap-drop ALL`)
- Don't store secrets in image layers or env vars — use secrets mounts

## Hands-On Exercises
- [ ] Write a multi-stage Dockerfile for a Node.js app; compare image sizes
- [ ] Build an image, push to ACR, pull and run it
- [ ] Set memory/CPU limits and observe OOM kills with `docker stats`

## Common Interview Questions
- What is the difference between `CMD` and `ENTRYPOINT`?
- How do you debug a container that exits immediately on start?
- What is a dangling image and how do you remove them?
- Explain the difference between bind mounts and volumes.
