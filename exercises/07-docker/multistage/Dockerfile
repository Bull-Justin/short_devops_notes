# Multi-stage Dockerfile for a Node.js API
#
# Stage 1 (builder): installs ALL dependencies and compiles TypeScript
# Stage 2 (runtime): copies only the compiled output + prod dependencies
#
# Result: runtime image is ~200MB instead of ~900MB
#
# Build:   docker build -t myapp:latest .
# Run:     docker run -p 3000:3000 --env-file .env myapp:latest
# Inspect: docker images myapp  (compare builder vs final sizes)

# ── Stage 1: Builder ──────────────────────────────────────────────────────────
FROM node:20-alpine AS builder

WORKDIR /app

# Copy dependency manifests first — Docker layer cache means this layer
# is only invalidated when package.json or package-lock.json changes,
# not on every source code change.
COPY package.json package-lock.json ./

# Install ALL dependencies (including devDependencies for build tools)
RUN npm ci --ignore-scripts

# Copy source code (changes frequently — placed after npm install for cache efficiency)
COPY tsconfig.json ./
COPY src/ ./src/

# Compile TypeScript → dist/
RUN npm run build

# Prune devDependencies — only keep production deps for the final image
RUN npm prune --omit=dev

# ── Stage 2: Runtime ──────────────────────────────────────────────────────────
FROM node:20-alpine AS runtime

# Security: run as non-root user
# node:alpine includes a 'node' user (uid 1000) — use it
RUN apk add --no-cache dumb-init   # PID 1 signal handler / zombie reaper

WORKDIR /app

# Copy only what the running app needs:
#   - compiled JS from builder
#   - production node_modules from builder (already pruned)
#   - package.json (some frameworks read it at runtime)
COPY --from=builder --chown=node:node /app/dist ./dist
COPY --from=builder --chown=node:node /app/node_modules ./node_modules
COPY --from=builder --chown=node:node /app/package.json ./

USER node

EXPOSE 3000

ENV NODE_ENV=production

# dumb-init: proper signal forwarding to Node.js (handles SIGTERM gracefully)
ENTRYPOINT ["dumb-init", "--"]
CMD ["node", "dist/index.js"]
