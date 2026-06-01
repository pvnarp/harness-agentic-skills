---
name: benchmarking-posture
description: >-
  Compare API security posture across environments, time periods, or both.
  Produces structured benchmark reports with composite posture scores, delta
  indicators, and trend analysis. Use when asked to compare environments,
  track posture over time, score or grade security posture, generate
  scorecards, or identify improving vs degrading areas. Trigger phrases:
  "compare posture", "benchmark environments", "security score", "week over
  week trend", "posture scorecard", "which environment is most at risk".
metadata:
  author: Harness
  version: 1.1.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# Security Posture Benchmarking

## What this skill uses

**Traceable MCP tools:** `traceable-ai:get_query_time_range`, `traceable-ai:get_threat_activity_timerange`, `traceable-ai:get_vuln_enum_filter_supported_values`

## Instructions

See `../references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.

> **Detailed GraphQL examples for every phase:** see [`references/query-examples.md`](references/query-examples.md).
> **Composite scoring methodology and target framework:** see [`references/scoring-methodology.md`](references/scoring-methodology.md).
> **Output report templates (comparison, trend, scorecard):** see [`references/report-templates.md`](references/report-templates.md).

### Domain Context

#### Environments in the Platform

The following environments exist in the Traceable instance. Any of them can be compared:

| Environment | Description |
|---|---|
| `crapi-demo` | OWASP crAPI demo application |
| `fintech-app` | Financial technology application |
| `traceable-sast-poc` | SAST proof-of-concept |
| `default` | Default/unclassified environment |
| `crapi-k8s` | crAPI on Kubernetes |
| `santosh-test` | Test environment |
| `test-multi-tenant-env-1` | Multi-tenant test |

#### Posture Metrics Taxonomy

A security posture snapshot consists of metrics drawn from six categories:

| Category | Metrics | Source |
|---|---|---|
| **API Surface** | Total APIs, total services | `entities(scope: "API")`, `entities(scope: "SERVICE")` |
| **Exposure** | Shadow API %, external API %, unauthenticated API % | `entities(scope: "API")` with boolean filters |
| **Data Risk** | PII-handling API % | `entities(scope: "API")` with `hasPii` filter |
| **Vulnerabilities** | Count by severity (CRITICAL/HIGH/MEDIUM/LOW/INFO), total open | `vulnerabilitiesV3` with `groupBy: SEVERITY` or `ENVIRONMENT_ID` |
| **Risk Score** | Mean API risk score, count of HIGH/CRITICAL risk APIs | `entities(scope: "API")` with `apiRiskScore`, `apiRiskScoreCategory` |
| **Threat Activity** | Active threat count, blocked %, high-severity threat count | `threatActivity` filtered by environment |

#### Environment Filtering

Filter any `entities` query to a specific environment:

```graphql
filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "crapi-demo"}]
```

Filter `vulnerabilitiesV3` by environment:

```graphql
filter: {
  relationalFilter: {key: ENVIRONMENT_ID, operator: EQUALS, value: "environment-name"}
}
```

Filter `threatActivity` by environment:

```graphql
filterBy: [{key: ENVIRONMENT, operator: EQUALS, value: "environment-name"}]
```

### MCP Tools

Key tools for this skill:

- `traceable-ai:get_query_time_range` (always call first)
- `traceable-ai:get_attribute_mappings(scope: "API")`
- `traceable-ai:get_vuln_enum_filter_supported_values` (before any `vulnerabilitiesV3` query)
- `traceable-ai:get_threat_activity_timerange` (before any `threatActivity` query)
- `traceable-ai:get_graphql_query_template_details(query_name, query_type)`
- `traceable-ai:execute_graphql_query(meta, query)`
- `traceable-ai:get_display_urls(scope, ids)` for UI links

### Step-by-Step Workflow

#### Phase 1: Determine Comparison Dimensions

1. **Identify what is being compared.** There are three comparison modes:
   - **Environment-to-environment**: Compare posture of environment A vs environment B (or across all environments) at the same point in time.
   - **Time-period-to-time-period**: Compare the same environment (or all environments) across two time windows, e.g., this week vs last week.
   - **Combined**: Compare multiple environments across multiple time periods (the full matrix).

2. **Establish the time window(s).**
   - For environment comparison at a single point in time, use a recent window (e.g., past 7 days or past 30 days).
   - For trend analysis, define two or more non-overlapping windows. Example for week-over-week:
     - Current week: `startTime = 7 days ago`, `endTime = now`
     - Previous week: `startTime = 14 days ago`, `endTime = 7 days ago`
   - For month-over-month, use 30-day windows.
   - All times must be ISO 8601 format: `"2025-06-01T00:00:00.000Z"`.

3. **Select target environments.** If the user specifies environments, use those. If they say "all environments" or do not specify, query all known environments.

#### Phase 2: Collect API Surface & Exposure Metrics

For each environment (and each time period if doing trend analysis), collect total APIs, shadow/external/unauth/PII counts, total services, and risk-score arrays. See [`references/query-examples.md`](references/query-examples.md) for the full GraphQL queries (`PostureAPISurface`, `PostureServiceCount`, `PostureRiskScores`).

Compute mean risk score, HIGH/CRITICAL risk count, and risk-scored API coverage from the returned arrays.

#### Phase 3: Collect Vulnerability Metrics

Run `PostureVulnsByEnv` (single query that groups by `ENVIRONMENT_ID` x `SEVERITY` across all environments) or per-environment `PostureVulns_<Env>` queries. Then compute the weighted vulnerability score and density per environment using the formulas in the scoring methodology reference.

#### Phase 4: Collect Threat Activity Metrics

Run `PostureThreats` to count active threats, high-severity threats, and blocked threats per environment.

#### Phase 5: Time-Series Trends

For trend analysis, repeat Phases 2-4 for each time window by changing the `between` parameter. For finer-grained trend lines, use the `explore` query with an `interval` (see `APITrend` example).

#### Phase 6: Compute Composite Posture Score

Use the formulas in [`references/scoring-methodology.md`](references/scoring-methodology.md):

1. Compute sub-scores for each of the six categories (Exposure 25%, Data Risk 15%, Vulnerability 30%, Risk 15%, Threat Activity 10%, Hygiene 5%).
2. Combine into a composite 0-100 score.
3. Map to a letter grade A-F.
4. If comparing two time periods, compute deltas for every metric and for the composite score.

#### Phase 7: Format and Present Results

Use the templates in [`references/report-templates.md`](references/report-templates.md). Always include:

1. **Summary statement**: One-sentence verdict.
2. **Comparison table**: Full metric-by-metric breakdown.
3. **Delta indicators**: For time-based comparisons, show improvement/degradation arrows.
4. **Top findings**: The 3-5 most significant observations.
5. **Recommendations**: Actionable next steps to improve posture in degrading areas.

## Examples

The full output templates (environment comparison, time trend, multi-environment scorecard) live in [`references/report-templates.md`](references/report-templates.md). Pick the template that matches the user's comparison mode and fill in the metric values from the queries in Phase 2-4.

Quick reference for which template applies:

| User intent | Template |
|---|---|
| "Compare env A vs env B" | Template 1: Environment Comparison Table |
| "Week over week", "trend", "before vs after" | Template 2: Time-Based Trend Report |
| "Score all environments", "scorecard", "ranking" | Template 3: Multi-Environment Scorecard |

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/inventorying-apis`](../inventorying-apis/SKILL.md)
- [`/assessing-risk`](../assessing-risk/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/analyzing-auth-coverage`](../analyzing-auth-coverage/SKILL.md)
- [`/analyzing-pii-exposure`](../analyzing-pii-exposure/SKILL.md)
- [`/tracking-api-changes`](../tracking-api-changes/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/briefing-ciso`](../briefing-ciso/SKILL.md)
- [`/reviewing-security-posture`](../reviewing-security-posture/SKILL.md)

## Performance Notes

- Set `limit: 0` when you only need `total` counts to avoid transferring result payloads.
- Use GraphQL aliases to batch multiple environment queries into a single request.
- Use `limit: 1` for `threatActivity` when you only need the `total` count.
- If an environment has more than 500 APIs, the risk score query will not return all results in one page. Either paginate with `offset` (0, 500, 1000, ...) or accept that the first 500 (ordered by highest risk) is a reasonable approximation.

## Troubleshooting

### Environments with Zero APIs

Some environments may have no APIs in the selected time window. When `totalAPIs = 0`:
- Set all percentage metrics to 0% (not division-by-zero).
- Set vulnerability density to 0.
- Set the composite score to "N/A, no API data" rather than a misleading 100.
- Note the empty environment in the report but do not rank it.

### Risk Scores are Often Null

Many APIs will have null or 0 risk scores, especially in low-traffic or newly discovered environments. When computing mean risk:
- Exclude null/0 values from the average.
- Report the "risk-scored coverage" percentage (how many APIs have a meaningful risk score).
- If fewer than 10% of APIs have risk scores, flag the risk sub-score as low-confidence.

### Time Range Mismatches

When comparing periods:
- Ensure both periods have the same duration. Comparing a 7-day window to a 30-day window produces misleading deltas.
- Use ISO 8601 timestamps with explicit timezone (use `Z` for UTC).
- For the `entities` query, the `between` parameter scopes which APIs are visible (those with activity in the window). A very narrow window may miss APIs that exist but had no traffic.

### VulnerabilityV3 Filter Value Format

Filter values for `vulnerabilitiesV3` are always strings, even for IN operators:
- Correct: `value: "[\"CRITICAL\",\"HIGH\"]"` (JSON-encoded string)
- Wrong: `value: ["CRITICAL", "HIGH"]` (native array, will fail)

### ThreatActivity Timeouts

The `threatActivity` query can timeout on large datasets. Always apply filters:
- Filter by `STATUS = ACTIVE` to exclude resolved threats.
- Filter by environment.
- Use `limit: 1` when you only need the `total` count.

### Composite Score Sensitivity

The composite score is sensitive to the vulnerability sub-score (30% weight). A single environment with many medium-severity vulnerabilities (common with the Sonar runtime detector) can skew the score heavily. When presenting results:
- Break out the sub-scores so the user can see what drives the composite.
- Note if a particular source (e.g., Sonar) dominates the vulnerability count.

### Comparing Different Environment Types

Not all environments are comparable. A production environment with 500 APIs will naturally have more vulnerabilities and threats than a test environment with 20 APIs. Always:
- Normalize metrics (use percentages and densities, not raw counts) for cross-environment comparison.
- Note the size disparity in the report.
- Consider comparing only environments of similar purpose (prod vs prod, test vs test).

### GraphQL Alias Naming

When using aliases in batched queries, alias names must be valid GraphQL identifiers (alphanumeric and underscores only). Environment names with hyphens must be converted:
- `crapi-demo` becomes alias prefix `crapiDemo_`
- `fintech-app` becomes alias prefix `fintechApp_`
- `test-multi-tenant-env-1` becomes alias prefix `testMultiTenantEnv1_`
