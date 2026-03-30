#!/usr/bin/env bash
# acr-workflow.sh — Build, push to Azure Container Registry, pull, and run
#
# Prerequisites:
#   az login (or managed identity / service principal)
#   docker installed and running
#
# Usage: ./acr-workflow.sh <acr_name> <image_name> <tag>
# Example: ./acr-workflow.sh myregistry myapp v1.0.0

set -euo pipefail

ACR_NAME="${1:?Usage: $0 <acr_name> <image_name> <tag>}"
IMAGE_NAME="${2:?Usage: $0 <acr_name> <image_name> <tag>}"
TAG="${3:-latest}"
ACR_LOGIN_SERVER="${ACR_NAME}.azurecr.io"
FULL_IMAGE="${ACR_LOGIN_SERVER}/${IMAGE_NAME}:${TAG}"

echo "=== Azure Container Registry Workflow ==="
echo "ACR:   $ACR_LOGIN_SERVER"
echo "Image: $FULL_IMAGE"
echo ""

# ── Step 1: Create ACR (skip if it already exists) ────────────────────────────
echo "--- Step 1: Ensure ACR exists ---"
if ! az acr show -n "$ACR_NAME" &>/dev/null; then
  az acr create \
    --name "$ACR_NAME" \
    --resource-group rg-containers \   # adjust to your RG
    --sku Basic \
    --admin-enabled false              # use managed identity, not admin credentials
  echo "ACR created: $ACR_LOGIN_SERVER"
else
  echo "ACR already exists: $ACR_LOGIN_SERVER"
fi

# ── Step 2: Authenticate Docker to ACR ───────────────────────────────────────
echo ""
echo "--- Step 2: Authenticate to ACR ---"
# az acr login uses short-lived token from your current Azure CLI session
# For CI/CD pipelines, use managed identity or service principal instead:
#   az acr login --name "$ACR_NAME" --expose-token (then docker login with token)
az acr login --name "$ACR_NAME"

# ── Step 3: Build the image locally ──────────────────────────────────────────
echo ""
echo "--- Step 3: Build image ---"
CONTEXT_DIR="$(dirname "$0")/multistage"
docker build \
  --tag "$FULL_IMAGE" \
  --label "build.git-sha=$(git rev-parse --short HEAD 2>/dev/null || echo 'unknown')" \
  --label "build.date=$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --progress=plain \
  "$CONTEXT_DIR"

# Show image size
echo ""
echo "Image size:"
docker images "$FULL_IMAGE" --format "table {{.Repository}}\t{{.Tag}}\t{{.Size}}"

# ── Step 4: Scan for vulnerabilities before pushing ───────────────────────────
echo ""
echo "--- Step 4: Vulnerability scan (trivy) ---"
if command -v trivy &>/dev/null; then
  trivy image --exit-code 0 --severity HIGH,CRITICAL "$FULL_IMAGE"
else
  echo "trivy not installed — skipping scan (install: https://aquasecurity.github.io/trivy)"
fi

# ── Step 5: Push to ACR ───────────────────────────────────────────────────────
echo ""
echo "--- Step 5: Push to ACR ---"
docker push "$FULL_IMAGE"

# Also tag and push as 'latest' if this isn't already latest
if [[ "$TAG" != "latest" ]]; then
  docker tag "$FULL_IMAGE" "${ACR_LOGIN_SERVER}/${IMAGE_NAME}:latest"
  docker push "${ACR_LOGIN_SERVER}/${IMAGE_NAME}:latest"
fi

# ── Step 6: Verify the image in ACR ──────────────────────────────────────────
echo ""
echo "--- Step 6: Verify in ACR ---"
az acr repository show-tags \
  --name "$ACR_NAME" \
  --repository "$IMAGE_NAME" \
  --orderby time_desc \
  --output table

# ── Step 7: Pull and run ──────────────────────────────────────────────────────
echo ""
echo "--- Step 7: Pull and run ---"
# Remove local image to confirm we're genuinely pulling from ACR
docker rmi "$FULL_IMAGE" 2>/dev/null || true

docker pull "$FULL_IMAGE"

CONTAINER_ID=$(docker run \
  --detach \
  --rm \
  --name "test-${IMAGE_NAME}" \
  --publish 3000:3000 \
  "$FULL_IMAGE")

echo "Container running: $CONTAINER_ID"
sleep 2

echo ""
echo "Health check:"
curl -sf http://localhost:3000/health | python3 -m json.tool || echo "Health check failed"

# Cleanup
docker stop "test-${IMAGE_NAME}" 2>/dev/null || true
echo ""
echo "=== Workflow complete ==="
echo "Image available at: $FULL_IMAGE"
