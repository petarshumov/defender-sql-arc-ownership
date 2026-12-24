#!/usr/bin/env bash
set -euo pipefail

SUB="${1:?usage: activity-log.sh <subscription-id> <start-iso> <end-iso>}"
START="${2:?missing start, e.g. 2026-11-01T00:00:00Z}"
END="${3:?missing end, e.g. 2026-12-13T12:00:00Z}"

FILTER="eventTimestamp ge '$START' and eventTimestamp le '$END' and (resourceUri eq '/subscriptions/$SUB/providers/Microsoft.Security/pricings/SqlServerVirtualMachines' or resourceUri eq '/subscriptions/$SUB/providers/Microsoft.Security/pricings/SqlServers')"
ENC=$(python3 -c 'import sys,urllib.parse; print(urllib.parse.quote(sys.argv[1]))' "$FILTER")

az rest --method get \
  --url "https://management.azure.com/subscriptions/$SUB/providers/Microsoft.Insights/eventtypes/management/values?api-version=2015-04-01&\$filter=$ENC" \
  -o json
