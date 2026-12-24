# Defender for SQL on Azure Arc: find the owner

Query pack and readback commands for tracing a Defender for SQL extension that keeps redeploying on an Azure Arc fleet. This is the companion material for [The day Defender for SQL kept deleting itself back into existence](https://pshumov.dev/blog/defender-for-sql-kept-coming-back/).

The short version: the extension is not the control. The subscription-scope `Microsoft.Security/pricings/SqlServerVirtualMachines` plan is. The confusing part is that `SqlServers` is a different plan and setting the wrong one to Free leaves the extension redeploying.

## Files

- `queries/arc-defender-extensions.kql`: extension census by name and publisher.
- `queries/arc-sql-agent-hosts.kql`: hosts carrying the free SQL inventory agent.
- `queries/arc-sql-instances.kql`: SQL-on-Arc instance records and Defender status.
- `queries/arc-sql-discovered-machines.kql`: machines with SQL discovered, the denominator.
- `scripts/read-plan.sh`: reads both SQL pricing plans and prints their tiers. One failed read does not stop the other.
- `scripts/activity-log.sh`: reads management activity for both plan resource URIs over a time window, one request per plan and paging through `nextLink`.

## Requirements

- Azure CLI with an authenticated session and read access to the subscription.
- `az extension add --name resource-graph` for `az graph query`.
- `python3` for the Activity Log filter encoding and paging.
- `jq` only if you want to post-process the JSON.

## Quick start

```bash
# 1. Read the two SQL plans by exact name
./scripts/read-plan.sh <subscription-id>

# 2. Run one Resource Graph query
az graph query -q "$(cat queries/arc-defender-extensions.kql)" --subscriptions <subscription-id> --first 1000 -o json

# 3. Read the management activity for the two plan resource URIs
./scripts/activity-log.sh <subscription-id> 2026-11-01T00:00:00Z 2026-12-13T12:00:00Z
```

Run each `.kql` file separately. The Resource Graph CLI executes one query per call, and `--first 1000` avoids the default 100-row unordered page.

The Activity Log accepts a start date no more than 90 days in the past. It does not support filtering on `operationName`; filter on the resource URI and classify locally. The script sends one `resourceUri` value per request because the Activity Log filter does not accept the parenthesised OR form, then follows `nextLink` until it is null.

## The trap

- `MicrosoftDefenderForSQL` is the extension **name**. Its publisher is `Microsoft.Azure.AzureDefenderForSQL`, its extension type is `AdvancedThreatProtection.Windows`. A query filtering only `properties.type` finds nothing and looks like the extension is gone.
- `SqlServers` and `SqlServerVirtualMachines` are separate Defender plans. `SqlServerVirtualMachines` is the SQL servers on machines plan. Read back the exact resource before changing a tier.
- A `GatewayTimeout` on the pricing PUT is not proof it failed. Read it back with GET and look at the extension activity.
- Azure Resource Graph is eventually consistent. Use direct ARM reads for the final extension state; the machine's extension list endpoint is the reliable receipt.
- The `sqlServerInstances` metadata objects are separate from the extension and do not disappear with it. Delete the parents if you want them gone; child databases and availability groups cascade.

## Cleanup order

1. Remove any subscription-scope deployIfNotExists assignment that could redeploy the extension.
2. Set `SqlServerVirtualMachines` to Free and read the tier back.
3. Delete the extensions from the machines and poll the list endpoint until they are absent.
4. Delete stale `sqlServerInstances` only if they are no longer wanted.
5. Recheck with direct ARM reads, not ARG alone. Check the next-day cost line.

## Scope

These are readback and query helpers, not a deployment tool. The scripts assume an authenticated Azure CLI session.

## License

MIT
