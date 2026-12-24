#!/usr/bin/env bash
set -uo pipefail

SUB="${1:?usage: activity-log.sh <subscription-id> <start-iso> <end-iso>}"
START="${2:?missing start, e.g. 2026-11-01T00:00:00Z}"
END="${3:?missing end, e.g. 2026-12-13T12:00:00Z}"
BASE="https://management.azure.com/subscriptions/$SUB/providers/Microsoft.Insights/eventtypes/management/values?api-version=2015-04-01"

for plan in SqlServerVirtualMachines SqlServers; do
  FILTER="eventTimestamp ge '$START' and eventTimestamp le '$END' and resourceUri eq '/subscriptions/$SUB/providers/Microsoft.Security/pricings/$plan'"
  ENC=$(python3 -c 'import sys,urllib.parse; print(urllib.parse.quote(sys.argv[1]))' "$FILTER")
  url="$BASE&\$filter=$ENC"
  while [ -n "$url" ]; do
    page=$(az rest --method get --url "$url" -o json) || exit 1
    printf '%s\n' "$page"
    url=$(printf '%s' "$page" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("nextLink") or "")')
  done
done
