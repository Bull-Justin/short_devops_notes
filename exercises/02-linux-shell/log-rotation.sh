#!/usr/bin/env bash
# log-rotation.sh — delete logs older than N days, compress recent ones
#
# Usage:
#   ./log-rotation.sh <log_directory> [delete_after_days] [compress_after_days]
#
# Example:
#   ./log-rotation.sh /var/log/myapp 7 1
#
# Add to crontab (runs daily at 02:00):
#   0 2 * * * /opt/scripts/log-rotation.sh /var/log/myapp >> /var/log/log-rotation.log 2>&1

set -euo pipefail

LOG_DIR="${1:?Usage: $0 <log_directory> [delete_after_days] [compress_after_days]}"
DELETE_AFTER_DAYS="${2:-7}"
COMPRESS_AFTER_DAYS="${3:-1}"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }

# ── Validation ───────────────────────────────────────────────────────────────
[[ -d "$LOG_DIR" ]] || { log "ERROR: '$LOG_DIR' is not a directory"; exit 1; }
command -v gzip &>/dev/null || { log "ERROR: gzip not found"; exit 1; }

log "=== Log rotation starting for: $LOG_DIR ==="
log "Delete after:   ${DELETE_AFTER_DAYS} days"
log "Compress after: ${COMPRESS_AFTER_DAYS} days"

# ── Step 1: Delete old compressed logs ───────────────────────────────────────
deleted=0
while IFS= read -r -d '' file; do
  size=$(du -sh "$file" 2>/dev/null | cut -f1)
  rm -f "$file"
  log "DELETED ($size): $file"
  (( deleted++ )) || true
done < <(find "$LOG_DIR" \
  -maxdepth 2 \
  \( -name "*.log" -o -name "*.log.gz" \) \
  -mtime "+${DELETE_AFTER_DAYS}" \
  -print0)

# ── Step 2: Compress recent uncompressed logs ─────────────────────────────────
compressed=0
while IFS= read -r -d '' file; do
  original_size=$(du -sh "$file" 2>/dev/null | cut -f1)
  if gzip -9 "$file"; then
    compressed_size=$(du -sh "${file}.gz" 2>/dev/null | cut -f1)
    log "COMPRESSED ($original_size → $compressed_size): ${file}.gz"
    (( compressed++ )) || true
  else
    log "WARNING: Failed to compress $file"
  fi
done < <(find "$LOG_DIR" \
  -maxdepth 2 \
  -name "*.log" \
  -not -name "*.gz" \
  -mtime "+${COMPRESS_AFTER_DAYS}" \
  -print0)

# ── Step 3: Report disk usage ─────────────────────────────────────────────────
log "---"
log "Done. Deleted: $deleted file(s), Compressed: $compressed file(s)"
log "Disk usage after rotation:"
df -h "$LOG_DIR" | while IFS= read -r line; do log "  $line"; done

# Show remaining files
remaining=$(find "$LOG_DIR" -maxdepth 2 \( -name "*.log" -o -name "*.log.gz" \) | wc -l)
log "Remaining log files: $remaining"
