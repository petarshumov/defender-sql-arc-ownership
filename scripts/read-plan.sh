#!/usr/bin/env bash
set -euo pipefail

SUB="${1:?usage: read-plan.sh <subscription-id>}"
BASE="https://management.azure.com/subscriptions/$SUB/providers/Microsoft.Security/pricings"

for plan in SqlServerVirtualMachines SqlServers; do
  printf '%-28s ' "$plan"
  az rest --method get \
    --url "$BASE/$plan?api-version=2024-01-01" \
    --query 'properties.pricingTier' -o tsv
done
