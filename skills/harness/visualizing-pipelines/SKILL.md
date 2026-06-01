---
name: visualizing-pipelines
description: >-
  Generate inline PNG charts and diagrams for Harness pipeline executions, services, and project
  health via MCP. Includes Gantt timelines, stage flow DAGs, project-health dashboards, pie/bar
  charts of execution status, deployment timeseries, and pipeline architecture diagrams. Activates
  via the include_visual=true flag on harness:harness_list, harness:harness_diagnose, and harness:harness_status. Use when
  asked for a visualization, chart, graph, dashboard, timeline, or "show me a picture of this".
  Trigger phrases: visualize, chart, graph, diagram, dashboard, Gantt, timeline, pie chart, bar
  chart, timeseries, architecture diagram, picture of pipeline.
metadata:
  author: Harness
  version: 1.0.0
  mcp-server: harness/mcp-server
license: Apache-2.0
compatibility: Requires Harness MCP server (harness/mcp-server, formerly harness-mcp-v2)
---

# Visualize Pipeline

## What this skill uses

**Harness MCP tools:** `harness:harness_describe`, `harness:harness_diagnose`, `harness:harness_list`, `harness:harness_status`
**Resource types:** `execution`

Harness MCP can return inline PNG charts alongside data responses. Use this when a user asks for a chart, dashboard, or visual rendering. Charts are produced server-side and embedded in the tool response.

## How it works

Visualizations don't have their own list/get/create operations. They activate via:
- `include_visual: true` on `harness:harness_list` and other tools that support charts
- `visual_type: "<type>"` to pick the chart kind

The `visual_*` resource types (listed below) are metadata only - they describe the chart kinds the server can produce. You don't call them directly.

## Available chart types

| `visual_type` value | Resource type | When to use |
|---------------------|---------------|-------------|
| `timeseries` | `visual_timeseries` | Daily / hourly execution counts over time |
| `pie` (default) | `visual_pie_chart` | Status breakdown (success/failed/running) |
| `bar` | `visual_bar_chart` | Counts grouped by pipeline / service / team |

Other resource types (read-only, surfaced via other calls):
- `visual_timeline` - Gantt view of pipeline stages on `harness:harness_diagnose`
- `visual_stage_flow` - DAG of stages on `harness:harness_diagnose`
- `visual_health_dashboard` - rolled-up project health on `harness:harness_status`
- `visual_architecture` - pipeline architecture diagram on `harness:harness_diagnose`

## Instructions

### Step 1: Pie chart of execution status

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "execution"
  org_id: "<org>"
  project_id: "<project>"
  include_visual: true
  visual_type: "pie"
```

Returns the execution list plus an inline PNG showing the status breakdown.

### Step 2: Bar chart by pipeline

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "execution"
  org_id: "<org>"
  project_id: "<project>"
  include_visual: true
  visual_type: "bar"
```

Same data, grouped by pipeline.

### Step 3: Timeseries

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "execution"
  org_id: "<org>"
  project_id: "<project>"
  include_visual: true
  visual_type: "timeseries"
```

Daily execution counts over the listed window.

### Step 4: Pipeline diagnose with visual timeline / DAG

`harness:harness_diagnose` automatically includes timeline (Gantt) and stage-flow (DAG) visuals when applicable:

```
Call MCP tool: harness:harness_diagnose
Parameters:
  url: "<execution URL>"
```

The response includes timing per stage (Gantt) and the stage dependency graph (DAG). For a focused view:

```
Call MCP tool: harness:harness_diagnose
Parameters:
  execution_id: "<execution_id>"
  org_id: "<org>"
  project_id: "<project>"
  include_visual: true
```

### Step 5: Project health dashboard

```
Call MCP tool: harness:harness_status
Parameters:
  org_id: "<org>"
  project_id: "<project>"
  include_visual: true
```

Returns a rolled-up dashboard with execution stats, service health, and delegate health.

## When to use which chart

| User question | Chart |
|---------------|-------|
| "How are we doing overall?" | `harness:harness_status include_visual=true` (dashboard) |
| "Pipeline success rate this week" | `pie` chart on execution list |
| "Which pipelines run most often?" | `bar` chart grouped by pipeline |
| "Trend of deploys over the last month" | `timeseries` |
| "Why did this execution take so long?" | `harness:harness_diagnose` (Gantt timeline) |
| "Show me the stage dependencies" | `harness:harness_diagnose` (DAG) |

## Examples

- "Show me a pie chart of pipeline status this week" -> `harness:harness_list execution include_visual=true visual_type=pie`
- "Visualize this failed execution" -> `harness:harness_diagnose url=<execution-url>` (auto-includes Gantt + DAG)
- "Project health dashboard for crAPI20" -> `harness:harness_status include_visual=true`
- "Bar chart of deploy counts by pipeline" -> `harness:harness_list execution include_visual=true visual_type=bar`
- "Pipeline architecture for the master CI/CD" -> `harness:harness_diagnose pipeline_id=master include_visual=true`

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/running-pipelines`](../running-pipelines/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/debugging-pipelines`](../debugging-pipelines/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/reporting-dora-metrics`](../reporting-dora-metrics/SKILL.md)

## Performance Notes

- Visuals add ~50-200ms to a response (server-side rendering). For large lists, paginate first and visualize a focused window rather than the whole set.
- The PNG is base64-embedded in the response. Tool consumers (Claude Code, Cursor, etc.) render it inline; raw API responses contain the data URL.
- Server caches visuals briefly per query; identical re-requests are cheaper.

## Troubleshooting

- **"include_visual ignored"** - the underlying tool may not support it. Check `harness:harness_describe(resource_type='execution')` or whichever resource you're visualizing - look for visualization hints in the tool's response.
- **Visual blank / corrupted** - verify the input data is non-empty. Visuals over an empty result set produce a placeholder.
- **Wrong chart kind** - `visual_type` must match what the resource supports. `execution` supports `pie`, `bar`, `timeseries`. Other resources may have different defaults.
