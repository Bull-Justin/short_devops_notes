#!/usr/bin/env bash
# log-alert.sh — tail a log file, parse error lines, alert via Slack/Teams webhook
#
# Usage:
#   ./log-alert.sh <log_file> <webhook_url> [threshold] [window_seconds]
#
# Examples:
#   ./log-alert.sh /var/log/app/app.log https://hooks.slack.com/T.../B.../xxx
#   ./log-alert.sh /var/log/nginx/error.log https://hooks.slack.com/... 10 30

set -euo pipefail

LOG_FILE="${1:?Usage: $0 <log_file> <webhook_url> [threshold] [window_seconds]}"
WEBHOOK_URL="${2:?Usage: $0 <log_file> <webhook_url> [threshold] [window_seconds]}"
ALERT_THRESHOLD="${3:-5}"    # alert after this many matching lines in the window
WINDOW_SECONDS="${4:-60}"    # sliding window size in seconds
ERROR_PATTERN="ERROR|CRITICAL|FATAL|PANIC|Exception|Traceback"
COOLDOWN_SECONDS=120         # minimum seconds between repeat alerts

TMP_DIR=$(mktemp -d)
BUFFER_FILE="$TMP_DIR/errors.buf"
LAST_ALERT_FILE="$TMP_DIR/last_alert.ts"
touch "$BUFFER_FILE" "$LAST_ALERT_FILE"
echo "0" > "$LAST_ALERT_FILE"

cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT INT TERM

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >&2; }

send_alert() {
  local count="$1"
  local sample_lines="$2"
  local now
  now=$(date +%s)
  local last_alert
  last_alert=$(cat "$LAST_ALERT_FILE")

  # Enforce cooldown to avoid alert storms
  if (( now - last_alert < COOLDOWN_SECONDS )); then
    log "Suppressing alert (cooldown active, ${COOLDOWN_SECONDS}s between alerts)"
    return
  fi

  local hostname
  hostname=$(hostname -s)
  local payload
  # Escape double-quotes in sample_lines for JSON safety
  local escaped_sample
  escaped_sample=$(echo "$sample_lines" | sed 's/"/\\"/g' | head -5)

  payload=$(cat <<EOF
{
  "text": ":rotating_light: *Error Spike Alert* on \`${hostname}\`",
  "attachments": [{
    "color": "danger",
    "fields": [
      {"title": "Log File",   "value": "${LOG_FILE}",          "short": true},
      {"title": "Count",      "value": "${count} errors",      "short": true},
      {"title": "Window",     "value": "${WINDOW_SECONDS}s",   "short": true},
      {"title": "Threshold",  "value": "${ALERT_THRESHOLD}",   "short": true},
      {"title": "Sample",     "value": "\`\`\`${escaped_sample}\`\`\`", "short": false}
    ]
  }]
}
EOF
)

  if curl -s -f -X POST \
      -H 'Content-Type: application/json' \
      -d "$payload" \
      "$WEBHOOK_URL" > /dev/null; then
    echo "$now" > "$LAST_ALERT_FILE"
    log "Alert sent: $count errors in ${WINDOW_SECONDS}s window"
  else
    log "WARNING: Failed to send alert to webhook"
  fi
}

prune_buffer() {
  local cutoff=$(( $(date +%s) - WINDOW_SECONDS ))
  local tmp
  tmp=$(mktemp "$TMP_DIR/prune.XXXXXX")
  # Buffer lines are prefixed with unix timestamp
  awk -v cutoff="$cutoff" 'int($1) >= cutoff' "$BUFFER_FILE" > "$tmp"
  mv "$tmp" "$BUFFER_FILE"
}

log "Watching: $LOG_FILE"
log "Pattern:  $ERROR_PATTERN"
log "Alert if >= $ALERT_THRESHOLD matches in ${WINDOW_SECONDS}s"
log "Webhook:  $WEBHOOK_URL"
log "---"

# tail -F follows file renames (survives log rotation); -n 0 skips existing content
tail -F -n 0 "$LOG_FILE" 2>/dev/null | \
while IFS= read -r line; do
  if echo "$line" | grep -qE "$ERROR_PATTERN"; then
    echo "$(date +%s) $line" >> "$BUFFER_FILE"
    prune_buffer

    count=$(wc -l < "$BUFFER_FILE" | tr -d ' ')
    log "Error detected ($count in window): $line"

    if (( count >= ALERT_THRESHOLD )); then
      sample=$(awk '{$1=""; print $0}' "$BUFFER_FILE" | sed 's/^ //')
      send_alert "$count" "$sample"
      # Clear buffer after alerting so next burst is a fresh count
      > "$BUFFER_FILE"
    fi
  fi
done
