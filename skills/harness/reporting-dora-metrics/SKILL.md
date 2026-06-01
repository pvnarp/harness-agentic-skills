---
name: reporting-dora-metrics
description: >-
  Generate DORA metrics and engineering performance reports using Harness Software Engineering
  Insights (SEI) via MCP. Track deployment frequency, lead time, change failure rate, and MTTR;
  pull AI usage / adoption / impact and business alignment data; drill into team and org tree
  detail. Use when asked about DORA metrics, deployment frequency, lead time, change failure rate,
  MTTR, engineering performance, or AI adoption metrics. Trigger phrases: DORA metrics, deployment
  frequency, lead time, change failure rate, MTTR, SEI, engineering metrics, AI adoption,
  AI usage, AI impact, team performance.
metadata:
  author: Harness
  version: 3.0.0
  mcp-server: harness/mcp-server
license: Apache-2.0
compatibility: Requires Harness MCP server (harness/mcp-server, formerly harness-mcp-v2)
---

# DORA Metrics

## What this skill uses

**Harness MCP tools:** `harness:harness_describe`, `harness:harness_get`, `harness:harness_list`
**Resource types:** `sei_ai_adoption`, `sei_ai_impact`, `sei_ai_raw_metric`, `sei_ai_usage`, `sei_business_alignment`, `sei_dora_metric`, `sei_metric`, `sei_org_tree`, `sei_productivity_metric`, `sei_team`, `sei_team_detail`
**References:** [`references/sei-metric-catalog.md`](references/sei-metric-catalog.md)

> **See also:** [`references/sei-metric-catalog.md`](references/sei-metric-catalog.md) - SEI metric catalog (live-probed enum values, granularity casing, common patterns).

Generate DORA metrics and broader engineering performance reports using Harness Software Engineering Insights (SEI). The SEI surface in MCP is consolidated: most metrics flow through the unified `sei_dora_metric` and `sei_metric` types, with separate types for AI metrics, productivity, business alignment, and team/org structure.

## SEI resource map

| Resource type | Purpose |
|---------------|---------|
| `sei_metric` | Generic SEI metric list (use to discover what's available) |
| `sei_productivity_metric` | Productivity-focused metrics (commits, PRs, review time) |
| `sei_dora_metric` | The four DORA metrics: deployment frequency, lead time, change failure rate, MTTR |
| `sei_team` | Team list and detail |
| `sei_team_detail` | Per-team metric detail rows |
| `sei_org_tree` | Org hierarchy structure |
| `sei_org_tree_detail` | Per-node metric detail in the org tree |
| `sei_business_alignment` | How engineering work maps to business priorities |
| `sei_ai_usage` | AI tool usage stats |
| `sei_ai_adoption` | AI tool adoption rates |
| `sei_ai_impact` | Measured impact of AI on engineering output |
| `sei_ai_raw_metric` | Raw AI metric rows for custom roll-ups |

## Instructions

### Step 1: Pull DORA metrics

`sei_dora_metric` is a single get; pass the metric you want via parameters. Inspect with `harness:harness_describe(resource_type='sei_dora_metric')` to see exact field names if unsure.

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "sei_dora_metric"
  org_id: "<org>"
  project_id: "<project>"
  params:
    metric: "deployment_frequency"      # or: "lead_time", "change_failure_rate", "mttr"
    time_range: "last_30_days"
    team_id: "<team>"                   # optional
```

For deeper drill-down (per-team, per-pipeline, per-deployment), use `sei_team_detail` or `sei_org_tree_detail`:

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "sei_team_detail"
  filters:
    metric: "deployment_frequency"
```

### Step 2: Productivity and broader metrics

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "sei_productivity_metric"
  org_id: "<org>"
  project_id: "<project>"
  params:
    metric: "<metric_name>"     # e.g. pr_merged_per_engineer, review_time, build_success_rate
```

Discover what metrics are available:

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "sei_metric"
```

### Step 3: Teams and org tree

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "sei_team"
```

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "sei_org_tree"
```

For per-team or per-node metric detail rows:

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "sei_team_detail"
  filters:
    team_id: "<team-id>"
```

### Step 4: AI metrics (optional but useful)

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "sei_ai_adoption"
  org_id: "<org>"
  project_id: "<project>"
```

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "sei_ai_usage"
```

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "sei_ai_impact"
```

For raw rows (custom analytics):

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "sei_ai_raw_metric"
```

### Step 5: Business alignment

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "sei_business_alignment"
```

## DORA Benchmarks

| Metric | Elite | High | Medium | Low |
|--------|-------|------|--------|-----|
| Deployment Frequency | Multiple/day | Weekly-Monthly | Monthly-6mo | 6mo+ |
| Lead Time | < 1 hour | 1 day-1 week | 1-6 months | 6mo+ |
| Change Failure Rate | < 5% | 5-10% | 10-15% | > 15% |
| MTTR | < 1 hour | < 1 day | 1 day-1 week | 1 week+ |

## Report Format

```
## DORA Metrics Report

**Period:** <date range>
**Team:** <team or org>

### Performance Summary

| Metric | Value | Rating | Trend |
|--------|-------|--------|-------|
| Deployment Frequency | X/week | High | Improving |
| Lead Time | X hours | Elite | Stable |
| Change Failure Rate | X% | Medium | Needs attention |
| MTTR | X hours | High | Improving |

### Overall Rating: <Elite/High/Medium/Low>

### AI Adoption (optional)

| Metric | Value |
|--------|-------|
| Adoption Rate | X% of engineers |
| Average AI-Assisted PRs | X/week |
| Estimated Impact | X% velocity uplift |

### Recommendations

1. CFR at X% - invest in test automation and code review
2. Lead time trending up - look at PR review bottlenecks
3. Consider feature flags to decouple deploy from release
```

## Examples

- "Show our DORA metrics for last 30 days" - `harness:harness_get sei_dora_metric` for each of the 4 metrics
- "How does the platform team compare to the rest of engineering?" - `sei_team_detail` filtered by team_id
- "Are we using AI tools effectively?" - `sei_ai_adoption` + `sei_ai_usage` + `sei_ai_impact`
- "Which teams have the worst MTTR?" - `sei_team_detail` filtered to MTTR, sorted

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/running-pipelines`](../running-pipelines/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/briefing-ciso`](../briefing-ciso/SKILL.md)
- [`/reviewing-security-posture`](../reviewing-security-posture/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/visualizing-pipelines`](../visualizing-pipelines/SKILL.md)

## Performance Notes

- `sei_dora_metric` returns a single metric per call; loop through the four metrics rather than asking for them all at once.
- For long time ranges, expect larger payloads. Most queries default to 30-day windows.
- `harness:harness_describe(resource_type='sei_dora_metric')` is the live source of truth for field names and supported time-range / metric values.

## Troubleshooting

- **No data returned** - verify SEI is enabled for the org and connectors (Git providers, CI tools, deployment systems) are configured. SEI builds metrics from those integrations.
- **Wrong metric names** - run `harness:harness_describe(resource_type='sei_dora_metric')` to see the exact metric values supported.
- **Missing AI metrics** - AI metrics require Harness AI integrations to be configured. Check `sei_ai_raw_metric` to see what raw data is flowing through.
