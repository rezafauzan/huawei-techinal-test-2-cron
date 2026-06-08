#!/bin/bash

set -euo pipefail

export TZ="Asia/Jakarta"

OUTPUT_DIR="/home/cron"
LOG_FILE="${OUTPUT_DIR}/automation.log"

mkdir -p "$OUTPUT_DIR"

find "$OUTPUT_DIR" \
  -type f \
  -name "cron_*.csv" \
  -mtime +30 \
  -print \
  -delete >> "$LOG_FILE" 2>&1

echo "[$(date '+%Y-%m-%d %H:%M:%S')] SUCCESS: cleanup completed" >> "$LOG_FILE"