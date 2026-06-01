---
name: analyzing-costs
description: Analyze cloud costs, find optimization opportunities, and track anomalies using Harness CCM via MCP. Use when user says "cloud costs", "analyze costs", "cost optimization", "reduce spending", "cost report", or asks about cloud bills.
metadata:
  author: Harness
  version: 2.0.0
  mcp-server: harness/mcp-server
license: Apache-2.0
compatibility: Requires Harness MCP server (harness/mcp-server, formerly harness-mcp-v2)
---

# Analyze Costs

## What this skill uses

**Harness MCP tools:** `harness:harness_execute`, `harness:harness_get`, `harness:harness_list`
**Resource types:** `cost_account_overview`, `cost_anomaly`, `cost_breakdown`, `cost_commitment`, `cost_perspective`, `cost_recommendation`, `cost_recommendation_detail`, `cost_recommendation_stats`, `cost_summary`, `cost_timeseries`

Analyze cloud costs and identify savings using Harness Cloud Cost Management (CCM) via MCP.

## Instructions

### Step 1: Get Cost Overview

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "cost_account_overview"
```

Returns total spend, provider breakdown, and trend vs previous period. (Note: this resource is `cost_account_overview` in the live registry; older docs may call it `cost_overview`.)

Or for a filtered roll-up:

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "cost_summary"
```

### Step 2: Get Cost Breakdown

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "cost_breakdown"
```

Multi-dimensional breakdown by service, environment, team, region.

### Step 3: Explore Perspectives

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "cost_perspective"
```

Then get detailed data for a specific perspective:

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "cost_perspective"
  resource_id: "<perspective_id>"
```

### Step 4: Get Cost Trends

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "cost_timeseries"
```

### Step 5: Get Optimization Recommendations

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "cost_recommendation"
```

For detailed recommendation info:

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "cost_recommendation_detail"
  resource_id: "<recommendation_id>"
```

Summary statistics:

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "cost_recommendation_stats"
```

### Step 6: Check for Anomalies

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "cost_anomaly"
```

To dismiss a known anomaly:

```
Call MCP tool: harness:harness_execute
Parameters:
  resource_type: "cost_anomaly"
  action: "ignore"
  resource_id: "<anomaly_id>"
```

### Step 7: Commitment Analysis

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "cost_commitment"
```

Returns commitment coverage, utilization, and savings for reserved instances and savings plans.

## Report Format

```
## Cloud Cost Analysis

**Period:** Last 30 Days

### Summary
| Provider | Spend | vs Previous |
|----------|-------|-------------|
| AWS      | $X    | +X%         |
| GCP      | $X    | +X%         |
| Azure    | $X    | -X%         |

### Top Recommendations
1. **Rightsize <resource>** - Save $X/month (95% confidence)
2. **Convert to Reserved** - Save $X/month
3. **Delete unused resources** - Save $X/month

### Anomalies
- <date>: <service> spiked $X above expected

### Actions
- [ ] Rightsize instance X
- [ ] Purchase reserved capacity
- [ ] Clean up unused volumes
```

## Cost Resource Types Reference

| Resource Type | Operations | Description |
|--------------|-----------|-------------|
| `cost_account_overview` | get | Account-level total spend summary |
| `cost_summary` | list, get | Filtered cost summary |
| `cost_timeseries` | list | Cost trends over time |
| `cost_breakdown` | list | Multi-dimensional breakdown |
| `cost_perspective` | list, get, create, update, delete, clone | Custom cost views |
| `cost_perspective_folder` | list, get, create, update, delete, move_perspectives | Perspective folders |
| `cost_recommendation` | list, get | Optimization suggestions; execute supports update_state, override_savings, create_jira_ticket, create_snow_ticket |
| `cost_recommendation_detail` | get | Detailed recommendation |
| `cost_recommendation_stats` | get | Summary statistics |
| `cost_anomaly` | list | Cost spikes; execute supports report_feedback |
| `cost_anomaly_summary` | get | Anomaly roll-up |
| `cost_category` | list, get, create, update, delete | Cost allocation categories |
| `cost_commitment` | get | Commitment coverage / utilization / savings |
| `cost_filter_value` | list | Available filter values |
| `unit_metric` | list, get, create, update, delete | Custom unit cost metrics |

## Examples

- "How much are we spending on cloud?" - Get cost_account_overview
- "Find $5,000 in monthly savings" - List cost_recommendation, prioritize by savings
- "Why did our bill spike last week?" - List cost_anomaly
- "Break down costs by team" - List cost_breakdown or cost_perspective
- "Are we using our reserved instances?" - Get cost_commitment

## Related skills

**Composes with** (skills commonly invoked together):
- [`/managing-iacm`](../managing-iacm/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/reporting-audit-events`](../reporting-audit-events/SKILL.md)

## Performance Notes

- Gather data from all relevant perspectives before drawing cost conclusions. Partial data leads to incorrect recommendations.
- Cross-reference recommendations with anomaly data to distinguish trends from spikes.
- Quality of cost analysis is more important than speed. Verify savings estimates before presenting.

## Troubleshooting

### No Cost Data
- Check cloud connectors are configured and syncing
- Initial sync takes 24-48 hours
- Verify billing access permissions (Cost Explorer, Billing API)

### No Recommendations
- Resources need sufficient usage history for analysis
- Small savings may be filtered out
- Check minimum running time requirements
