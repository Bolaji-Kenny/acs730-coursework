#!/usr/bin/env bash
set -euo pipefail

label="$1"
host="$2"
start="$3"

while true; do
  code=$(curl -s -m 2 -o /dev/null -w '%{http_code}' "http://$host/" || true)

  if [[ "$code" == "200" ]]; then
    echo "$label: $(($(date +%s) - start)) seconds"
    exit 0
  fi

  if (( $(date +%s) - start >= 900 )); then
    echo "Timed out waiting for HTTP 200"
    exit 1
  fi

  sleep 2
done
