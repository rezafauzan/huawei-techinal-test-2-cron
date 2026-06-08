#!/bin/bash

set -euo pipefail

export TZ="Asia/Jakarta"

BASE_URL="http://localhost:8888"
ENDPOINT="/users"
OUTPUT_DIR="/home/cron"

DATE_PART=$(date +"%m%d%Y")
HOUR_PART=$(date +"%H.00")
OUTPUT_FILE="${OUTPUT_DIR}/cron_${DATE_PART}_${HOUR_PART}.csv"
TEMP_JSON="/tmp/cron_collect_users_${DATE_PART}_${HOUR_PART}.json"

mkdir -p "$OUTPUT_DIR"

HTTP_CODE=$(curl -sS -w "%{http_code}" \
  -o "$TEMP_JSON" \
  "${BASE_URL}${ENDPOINT}")

if [ "$HTTP_CODE" != "200" ]; then
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: API returned HTTP $HTTP_CODE" >> "${OUTPUT_DIR}/automation.log"
  exit 1
fi

python3 <<PYTHON
import json
import csv
import sys

temp_json = "$TEMP_JSON"
output_file = "$OUTPUT_FILE"

with open(temp_json, "r", encoding="utf-8") as f:
    payload = json.load(f)

if not payload.get("success"):
    raise Exception("API response success=false")

rows = payload.get("result", [])

fieldnames = ["id", "first_name", "last_name", "email", "address", "phone"]

with open(output_file, "w", newline="", encoding="utf-8") as csvfile:
    writer = csv.DictWriter(csvfile, fieldnames=fieldnames)
    writer.writeheader()

    for row in rows:
        writer.writerow({
            "id": row.get("id", ""),
            "first_name": row.get("first_name", ""),
            "last_name": row.get("last_name", ""),
            "email": row.get("email", ""),
            "address": row.get("address", ""),
            "phone": row.get("phone", "")
        })
PYTHON

rm -f "$TEMP_JSON"

echo "[$(date '+%Y-%m-%d %H:%M:%S')] SUCCESS: collected data to $OUTPUT_FILE" >> "${OUTPUT_DIR}/automation.log"