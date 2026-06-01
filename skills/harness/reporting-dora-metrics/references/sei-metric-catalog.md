# SEI metric catalog

Live-probed catalog of valid metric values for the Harness SEI surface. Used by `/reporting-dora-metrics`. The exact `metric` enum values aren't always obvious from the high-level docs, so this is the canonical list.

## Contents

- [`sei_dora_metric` (the four DORA metrics)](#seidorametric-the-four-dora-metrics)
  - [Required filters / params (all required)](#required-filters-params-all-required)
  - [`metric` enum values](#metric-enum-values)
  - [`granularity` enum values](#granularity-enum-values)
  - [Example call](#example-call)
  - [Reading the response](#reading-the-response)
- [`sei_productivity_metric`](#seiproductivitymetric)
  - [Filters](#filters)
  - [`feature_type` enum values](#featuretype-enum-values)
  - [`granularity` enum values](#granularity-enum-values)
  - [Example](#example)
- [`sei_metric` (top-level metric catalog)](#seimetric-top-level-metric-catalog)
- [Other SEI resources](#other-sei-resources)
- [Common patterns](#common-patterns)
  - [Full DORA report for a team](#full-dora-report-for-a-team)
  - [Org-wide DORA roll-up](#org-wide-dora-roll-up)
  - [AI-adoption + DORA correlation](#ai-adoption-dora-correlation)
- [DORA benchmarks (industry standard)](#dora-benchmarks-industry-standard)
- [Common errors](#common-errors)
- [See also](#see-also)

## `sei_dora_metric` (the four DORA metrics)

**Resource type:** `sei_dora_metric`
**Scope:** project
**Operation:** `get` (POST)

### Required filters / params (all required)

| Filter | Description | Format |
|--------|-------------|--------|
| `metric` | Which DORA metric to fetch | enum (see below) |
| `team_ref_id` | Team reference identifier | string |
| `date_start` | Start date for the metric window | YYYY-MM-DD |
| `date_end` | End date for the metric window | YYYY-MM-DD |
| `granularity` | Time bucket size | enum (see below) |

### `metric` enum values

| Value | Returns |
|-------|---------|
| `deployment_frequency` | Deploys per period |
| `deployment_frequency_drilldown` | Per-deploy detail rows |
| `change_failure_rate` | Failed deploys / total deploys (%) |
| `change_failure_rate_drilldown` | Per-failed-deploy detail rows |
| `mttr` | Mean time to recovery |
| `lead_time` | Lead time for changes |

### `granularity` enum values

`weekly`, `monthly`, `quarterly`, `yearly` (lowercase).

### Example call

```
harness:harness_get resource_type=sei_dora_metric
  org_id=<org>
  project_id=<project>
  filters:
    metric: deployment_frequency
    team_ref_id: <team-ref-id>
    date_start: 2026-04-01
    date_end: 2026-04-30
    granularity: weekly
```

### Reading the response

`deployment_frequency` returns aggregate counts per granularity bucket. The `_drilldown` variants return one row per individual deployment, keyed by deploy timestamp + pipeline + commit. Use the aggregate to score the team (Elite/High/Medium/Low) and the drilldown to investigate outliers.

## `sei_productivity_metric`

**Resource type:** `sei_productivity_metric`
**Scope:** project
**Operation:** `get` (POST)

### Filters

| Filter | Description | Format |
|--------|-------------|--------|
| `team_ref_id` | Team identifier | string |
| `date_start` / `date_end` | Window | YYYY-MM-DD |
| `feature_type` | Productivity feature | enum (see below) |
| `granularity` | Time bucket | enum |

### `feature_type` enum values

| Value | Returns |
|-------|---------|
| `PR_VELOCITY` | PR throughput / cycle time |

(More feature types are likely to ship over time. Re-check via `harness:harness_describe(resource_type='sei_productivity_metric')`.)

### `granularity` enum values

`WEEKLY`, `MONTHLY` (uppercase here, unlike DORA  -  backend inconsistency).

### Example

```
harness:harness_get resource_type=sei_productivity_metric
  org_id=<org>
  project_id=<project>
  filters:
    team_ref_id: <team>
    feature_type: PR_VELOCITY
    date_start: 2026-04-01
    date_end: 2026-04-30
    granularity: WEEKLY
```

## `sei_metric` (top-level metric catalog)

**Scope:** account
**Operation:** `list` (GET)

Lists every SEI metric registered in the account. Use this for discovery when you don't know which metric to ask for.

```
harness:harness_list resource_type=sei_metric resource_scope=account
```

Returns: metric identifiers, display names, categories, descriptions. The granular `metric` enum on `sei_dora_metric` and `sei_productivity_metric` is a subset of what `sei_metric` advertises.

## Other SEI resources

| Resource type | Scope | Common use |
|---------------|-------|------------|
| `sei_team` | account | List teams in the account |
| `sei_team_detail` | account | Per-team detail rows (members, projects, scores) |
| `sei_org_tree` | account | Org hierarchy structure |
| `sei_org_tree_detail` | account | Detail per org-tree node |
| `sei_business_alignment` | account | How engineering output maps to business outcomes |
| `sei_ai_usage` | account | AI tool usage stats |
| `sei_ai_adoption` | account | AI tool adoption rates |
| `sei_ai_impact` | account | Measured AI impact on output |
| `sei_ai_raw_metric` | account | Raw AI metric rows (for custom roll-ups) |

These are mostly `list` / `get` only  -  no creates. Use them to enrich a DORA report (e.g. correlate AI adoption with deployment frequency).

## Common patterns

### Full DORA report for a team

```python
metrics = ["deployment_frequency", "change_failure_rate", "mttr", "lead_time"]
for m in metrics:
    harness:harness_get(
        resource_type="sei_dora_metric",
        org_id="<org>", project_id="<project>",
        filters={
            "metric": m,
            "team_ref_id": "<team>",
            "date_start": "2026-04-01",
            "date_end": "2026-04-30",
            "granularity": "weekly"
        }
    )
```

Loop the four metrics rather than asking for them all at once  -  `sei_dora_metric` returns one metric per call.

### Org-wide DORA roll-up

```python
# Step 1: list teams
teams = harness:harness_list(resource_type="sei_team", resource_scope="account")

# Step 2: pull DORA per team
for team in teams:
    for metric in ["deployment_frequency", "lead_time", "change_failure_rate", "mttr"]:
        harness:harness_get(...)

# Step 3: aggregate client-side into Elite / High / Medium / Low buckets
```

### AI-adoption + DORA correlation

```python
ai_adoption = harness:harness_get(resource_type="sei_ai_adoption", resource_scope="account", ...)
ai_impact = harness:harness_get(resource_type="sei_ai_impact", resource_scope="account", ...)
dora = harness:harness_get(resource_type="sei_dora_metric", filters={"metric": "deployment_frequency", ...})
# Correlate adoption % with deploy frequency change over the same window
```

## DORA benchmarks (industry standard)

| Metric | Elite | High | Medium | Low |
|--------|-------|------|--------|-----|
| Deployment Frequency | Multiple/day | Weekly-Monthly | Monthly-6mo | 6mo+ |
| Lead Time | < 1 hour | 1 day-1 week | 1-6 months | 6mo+ |
| Change Failure Rate | < 5% | 5-10% | 10-15% | > 15% |
| MTTR | < 1 hour | < 1 day | 1 day-1 week | 1 week+ |

Use these to label team performance in reports rather than just emitting raw numbers.

## Common errors

| Error | Cause | Fix |
|-------|-------|-----|
| `teamRefId: must not be null` | Missing `team_ref_id` filter | Resolve via `sei_team` list |
| `dateStart: must not be null` / `dateEnd: must not be null` | Missing window | Pass YYYY-MM-DD strings |
| `granularity: invalid granularity type` | Wrong case | DORA uses lowercase (`weekly`); productivity uses uppercase (`WEEKLY`) |
| `does not support account scope. Supported scopes: project` | DORA / productivity called at account scope | Pass org_id + project_id |
| Empty data despite valid call | Connectors not configured | Check Harness git/CI/deployment integrations are connected |

## See also

- `/reporting-dora-metrics` skill  -  full DORA + AI metrics walkthrough
- Harness MCP `mcp-tools-cheatsheet.md`  -  generic tool reference
