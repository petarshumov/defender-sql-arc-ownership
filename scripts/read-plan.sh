#!/usr/bin/env bash
set -uo pipefail

SUB="${1:?usage: read-plan.sh <subscription-id>}"
BASE="https://management.azure.com/subscriptions/$SUB/providers/Microsoft.Security/pricings"
status=0

for plan in SqlServerVirtualMachines SqlServers; do
  printf '%-28s ' "$plan"
  if out=$(az rest --method get \
    --url "$BASE/$plan?api-version=2024-01-01" \
    --query 'properties.pricingTier' -o tsv 2>/dev/null); then
    printf '%s\n' "$out"
  else
    printf 'ERROR\n'
    status=1
  fi
done

exit "$status"
