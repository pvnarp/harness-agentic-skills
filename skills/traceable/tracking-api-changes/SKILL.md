---
name: tracking-api-changes
description: >-
  Track changes to the API surface over time: new APIs appearing, APIs going
  dormant, risk score shifts, authentication changes, and service topology
  drift. Produces before-and-after comparisons for change review boards,
  drift detection workflows, and weekly change digests. Trigger phrases:
  "new APIs", "what changed", "drift detection", "weekly digest", "removed
  APIs", "risk score changes", "auth changes", "change report", "change
  review", "API delta".
metadata:
  author: Harness
  version: 1.0.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# API Change Tracking

## What this skill uses

**Traceable MCP tools:** `traceable-ai:get_display_urls`, `traceable-ai:get_query_time_range`, `traceable-ai:get_vuln_enum_filter_supported_values`

## Instructions

See `references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.
### Prerequisites

- **Before any `vulnerabilitiesV3` query** call `traceable-ai:get_vuln_enum_filter_supported_values` to fetch valid enum values for severity, status, category, etc. Filter values from prior conversations may be stale.


### Domain Context

#### Change-Relevant Entities

API changes are detected by comparing entity snapshots across two time windows. The key entities and their change-relevant attributes:

| Entity | Change-Relevant Attributes |
|--------|---------------------------|
| API | `createdTime`, `lastCalledTime`, `apiRiskScore`, `apiRiskScoreCategory`, `isAuthenticated`, `authTypes`, `isShadow`, `isExternal`, `hasPii`, `apiDiscoveryState` |
| SERVICE | `createdTime`, `lastCalledTime`, `numCalls`, `errorCount`, `threatScore` |
| DOMAIN | `createdTime`, `lastCalledTime`, `isExternal` |
| Vulnerability | `CREATED_TIMESTAMP_MILLIS`, `CLOSED_TIMESTAMP_MILLIS`, `STATUS`, `SEVERITY` |

#### How to Detect Changes

Traceable does not store a native change log for entity attributes. Instead, detect changes by:

1. **New discovery**: Filter APIs by `createdTime > cutoffDate` to find APIs first seen after a given date.
2. **Dormancy**: Filter APIs by `lastCalledTime < cutoffDate` to find APIs that stopped receiving traffic.
3. **Snapshot comparison**: Run the same query against two time windows and diff the results client-side.
4. **Vulnerability timeline**: Use `CREATED_TIMESTAMP_MILLIS` and `CLOSED_TIMESTAMP_MILLIS` on `vulnerabilitiesV3` to find newly opened or recently closed findings.
5. **Explore analytics**: Use the `explore` query with `interval` to produce time-bucketed counts for trend analysis.
6. **Activity logs**: Use `activityLogs` to surface platform configuration changes.

### Change Categories

#### 1. New API Discovery

APIs appearing for the first time within a review window. Every new API is a new attack surface element that needs classification, auth verification, and risk assessment.

**Detection method**: Filter by `createdTime > cutoffDate`.

**Key questions**: How many new APIs? Are any shadow? External-facing? Handling PII without authentication?

#### 2. API Dormancy / Removal

APIs that stopped receiving traffic. Dormant APIs are a risk because they often miss patching and monitoring.

**Detection method**: Filter by `lastCalledTime < cutoffDate`, or compare API ID sets across two time windows.

#### 3. Risk Score Changes

APIs whose risk score increased or decreased between two observation periods.

**Detection method**: Query APIs with risk scores in both time windows, then compute deltas client-side.

#### 4. Authentication Changes

APIs that gained or lost authentication, or changed authentication type. Losing auth on an external API is a high-severity change.

**Detection method**: Compare `isAuthenticated` and `authTypes` across two snapshots.

#### 5. Classification Drift

Changes in shadow status, external exposure, or PII handling.

**Detection method**: Compare boolean flags across two snapshots.

#### 6. Service and Domain Topology Changes

New services or domains appearing, existing ones going dormant.

**Detection method**: Compare service/domain lists across two time windows using `createdTime` filters or set differencing.

### Time Window Setup

All change tracking requires two time windows. Define them before running any queries.

```
Current window:  startTime_C = N days ago,  endTime_C = now
Previous window: startTime_P = 2N days ago, endTime_P = N days ago
```

For a weekly review: N = 7. For a daily review: N = 1. For a monthly review: N = 30.

All timestamps must be ISO 8601 with `.000Z` suffix (e.g., `"2026-03-03T00:00:00.000Z"`).

### Change Analysis Workflow

#### Daily Review Cadence

1. Call `traceable-ai:get_query_time_range` to get time boundaries.
2. Set `cutoffDate` to 24 hours ago.
3. Run Query 2 (New API Count by Classification) for a quick summary.
4. If new APIs exist, run Query 1 (New APIs Discovered) for details.
5. Run Query 6 (High-Risk New APIs) to flag anything needing immediate attention.
6. Present a brief daily change digest.

#### Weekly Review Cadence

1. Call `traceable-ai:get_query_time_range` to get time boundaries.
2. Define two 7-day windows: current week and previous week.
3. Run Query 12 (Surface-Level Change Summary) for the period comparison.
4. Run Query 5 (Risk Score Comparison) to identify APIs with shifting risk.
5. Run Query 1 (New APIs) and Query 3 (Dormant APIs) for inventory changes.
6. Run Query 7 (New Vulnerabilities) for vulnerability timeline.
7. Run Query 9 and Query 10 for service/domain topology changes.
8. Run Query 13 (Activity Logs) to correlate configuration changes.
9. Diff the results client-side and produce a weekly change report.

#### Monthly Review Cadence

Same as weekly, but with 30-day windows. Additionally:

1. Run Query 11 (API Count Trend) with `interval: {size: 7, units: DAYS}` for a 4-week trend line.
2. Include the vulnerability severity comparison (Query 8) for a month-over-month delta table.

### Interpretation Guide

#### What Changes Matter

| Change Type | Severity | Why It Matters |
|-------------|----------|----------------|
| New external + unauthenticated API | HIGH | Immediate attack surface expansion with no access control |
| New shadow API handling PII | HIGH | Undocumented endpoint processing sensitive data |
| Risk score increase > 20 points | MEDIUM-HIGH | Significant shift in risk profile |
| API lost authentication | HIGH | Previously protected endpoint is now open |
| New service in production environment | MEDIUM | Deployment event that may need security review |
| New domain (especially external) | MEDIUM | Network topology change affecting attack surface |
| Dormant external API with PII | MEDIUM | Still reachable but unmonitored |
| New critical/high vulnerability | HIGH | Active security weakness requiring remediation |
| API gained authentication | LOW (positive) | Remediation signal |
| Risk score decrease > 20 points | LOW (positive) | Improvement signal |

#### What to Escalate

Escalate to security leadership when:
- More than 5 new external unauthenticated APIs appear in a single review period
- Any API loses authentication (regression)
- A new service appears in production without a corresponding change request
- Critical/high vulnerability count increases week-over-week
- A previously internal API becomes external (network exposure change)

#### Interpreting the Diff

- **`entityId` present only in current snapshot**: New API. Check `createdTime` to confirm.
- **`entityId` present only in previous snapshot**: API went dormant or was removed.
- **`isAuthenticated` changed from `true` to `false`**: Auth regression. High priority.
- **`isAuthenticated` changed from `false` to `true`**: Auth remediation. Confirm with `authTypes`.
- **`isShadow` changed from `false` to `true`**: API lost its spec association.
- **`apiRiskScore` delta > 0**: Investigate the cause (new vulns, increased threats, lost auth).
- **`apiRiskScore` delta < 0**: Positive trend (remediation, added auth, reduced threats).

## Examples

### Query 1: New APIs Discovered in the Last N Days

```graphql
query NewAPIs {
  entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    limit: 100
    offset: 0
    includeInactive: true
    orderBy: [{direction: DESC, keyExpression: {key: "createdTime"}}]
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "createdTime"}, operator: GREATER_THAN, value: "{{cutoffDate}}", type: ATTRIBUTE}
    ]
  ) {
    total
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      httpMethod: attribute(expression: {key: "httpMethod"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      isShadow: attribute(expression: {key: "isShadow"})
      hasPii: attribute(expression: {key: "hasPii"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      authTypes: attribute(expression: {key: "authTypes"})
      createdTime: attribute(expression: {key: "createdTime"})
      discoverySources: attribute(expression: {key: "discoverySources"})
    }
  }
}
```

### Query 2: New API Count by Classification (Batched)

```graphql
query NewAPIBreakdown {
  newTotal: entities(scope: "API", between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}, limit: 0, includeInactive: true,
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "createdTime"}, operator: GREATER_THAN, value: "{{cutoffDate}}", type: ATTRIBUTE}
    ]) { total }

  newShadow: entities(scope: "API", between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}, limit: 0, includeInactive: true,
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "createdTime"}, operator: GREATER_THAN, value: "{{cutoffDate}}", type: ATTRIBUTE},
      {keyExpression: {key: "isShadow"}, operator: EQUALS, value: true, type: ATTRIBUTE}
    ]) { total }

  newExternal: entities(scope: "API", between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}, limit: 0, includeInactive: true,
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "createdTime"}, operator: GREATER_THAN, value: "{{cutoffDate}}", type: ATTRIBUTE},
      {keyExpression: {key: "isExternal"}, operator: EQUALS, value: true, type: ATTRIBUTE}
    ]) { total }

  newUnauth: entities(scope: "API", between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}, limit: 0, includeInactive: true,
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "createdTime"}, operator: GREATER_THAN, value: "{{cutoffDate}}", type: ATTRIBUTE},
      {keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: false, type: ATTRIBUTE}
    ]) { total }

  newPii: entities(scope: "API", between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}, limit: 0, includeInactive: true,
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "createdTime"}, operator: GREATER_THAN, value: "{{cutoffDate}}", type: ATTRIBUTE},
      {keyExpression: {key: "hasPii"}, operator: EQUALS, value: true, type: ATTRIBUTE}
    ]) { total }
}
```

### Query 3: Dormant APIs (No Recent Traffic)

```graphql
query DormantAPIs {
  entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    limit: 100
    offset: 0
    includeInactive: true
    orderBy: [{direction: ASC, keyExpression: {key: "lastCalledTime"}}]
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "lastCalledTime"}, operator: LESS_THAN, value: "{{cutoffDate}}", type: ATTRIBUTE}
    ]
  ) {
    total
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      hasPii: attribute(expression: {key: "hasPii"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
      createdTime: attribute(expression: {key: "createdTime"})
    }
  }
}
```

### Query 5: Risk Score Comparison (Two-Period)

```graphql
query RiskScoreComparison {
  current: entities(scope: "API", between: {startTime: "{{startTime_C}}", endTime: "{{endTime_C}}"}, limit: 500, includeInactive: true,
    orderBy: [{direction: DESC, keyExpression: {key: "apiRiskScore"}}],
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE}
    ]) {
    total
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
    }
  }

  previous: entities(scope: "API", between: {startTime: "{{startTime_P}}", endTime: "{{endTime_P}}"}, limit: 500, includeInactive: true,
    orderBy: [{direction: DESC, keyExpression: {key: "apiRiskScore"}}],
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE}
    ]) {
    total
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
    }
  }
}
```

### Query 7: New Vulnerabilities Opened in a Time Window

```graphql
query NewVulnerabilities {
  vulnerabilitiesV3(limit: 50, filter: {
    logicalFilter: {
      operator: AND
      filters: [
        {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}},
        {relationalFilter: {key: CREATED_TIMESTAMP_MILLIS, operator: GREATER_THAN_OR_EQUAL_TO, value: "{{cutoffMillis}}"}}
      ]
    }
  }) {
    total
    results {
      vulnId: selection(key: VULNERABILITY_ID) { value }
      title: selection(key: VULNERABILITY_TITLE) { value }
      severity: selection(key: SEVERITY) { value }
      category: selection(key: VULNERABILITY_CATEGORY) { value }
      apiName: selection(key: ENTITY_NAME) { value }
      apiId: selection(key: ENTITY_ID) { value }
      environment: selection(key: ENVIRONMENT_ID) { value }
      created: selection(key: CREATED_TIMESTAMP_MILLIS) { value }
    }
  }
}
```

### Query 9: New Services Discovered

```graphql
query NewServices {
  entities(scope: "SERVICE", between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}, limit: 100, includeInactive: true,
    orderBy: [{direction: DESC, keyExpression: {key: "createdTime"}}],
    filterBy: [{keyExpression: {key: "createdTime"}, operator: GREATER_THAN, value: "{{cutoffDate}}", type: ATTRIBUTE}]
  ) {
    total
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      environment: attribute(expression: {key: "environment"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      errorCount: metric(expression: {key: "errorCount"}) { sum { value } }
      threatScore: metric(expression: {key: "threatScore"}) { sum { value } }
      createdTime: attribute(expression: {key: "createdTime"})
      discoverySources: attribute(expression: {key: "discoverySources"})
    }
  }
}
```

### Query 11: API Count Time-Series Trend

```graphql
query APICountTrend {
  explore(
    context: API
    between: {startTime: "{{trendStart}}", endTime: "{{trendEnd}}"}
    limit: 200
    interval: {size: 7, units: DAYS}
    groupBy: {keyExpression: {key: "environment"}}
  ) {
    total
    results {
      intervalStart
      selection { type value }
    }
  }
}
```

### Query 13: Activity Logs (Platform Configuration Changes)

```graphql
query ConfigurationChanges {
  activityLogs(between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}) {
    results {
      id
      type
      subType
      timestamp
      actorId
      description
    }
  }
}
```

### Output Template 1: Daily Change Digest

```
## API Change Digest: {{date}}
### Review Period: {{startTime}} to {{endTime}}

| Change Type                  | Count |
|------------------------------|-------|
| New APIs discovered          | 12    |
|   of which: shadow           | 3     |
|   of which: external         | 5     |
|   of which: unauthenticated  | 2     |
|   of which: handling PII     | 4     |
| Dormant APIs (no traffic)    | 8     |
| New vulnerabilities (open)   | 15    |

### Requires Attention
1. **POST /api/v2/payments/refund** (fintech-app): New, external, unauthenticated, handles PII. Risk score: 82 (CRITICAL).
2. **GET /internal/debug/config** (crapi-demo): New shadow API on external domain. Risk score: 65 (HIGH).
```

### Output Template 2: Weekly Change Report

```
## API Change Report: Week of {{weekStart}}
### Comparing: {{previousPeriod}} vs {{currentPeriod}}

### Surface-Level Changes

| Metric                  | Previous | Current | Delta       | Direction  |
|-------------------------|----------|---------|-------------|------------|
| Total APIs              | 985      | 991     | +6 (+0.6%)  | GROWING    |
| Shadow APIs             | 255      | 259     | +4 (+1.6%)  | DEGRADING  |
| External APIs           | 218      | 220     | +2 (+0.9%)  | STABLE     |
| Unauthenticated APIs    | 219      | 221     | +2 (+0.9%)  | STABLE     |
| PII APIs                | 502      | 508     | +6 (+1.2%)  | GROWING    |
| Services                | 105      | 107     | +2          | GROWING    |

### New APIs (6)

| API Name                     | Service      | Env        | External | Auth | PII | Risk  |
|------------------------------|--------------|------------|----------|------|-----|-------|
| POST /api/v2/payments/refund | payment-svc  | fintech    | Yes      | No   | Yes | 82 CR |
| GET /api/v2/users/export     | user-svc     | fintech    | Yes      | Yes  | Yes | 45 MD |

### Risk Score Movers (Top 5 by absolute delta)

| API Name                     | Previous | Current | Delta | Direction  |
|------------------------------|----------|---------|-------|------------|
| POST /api/v1/auth/reset      | 35       | 72      | +37   | DEGRADING  |
| GET /api/v1/accounts         | 68       | 42      | -26   | IMPROVING  |

### Direction Legend
- IMPROVING: Change reduces risk or attack surface
- DEGRADING: Change increases risk or attack surface
- STABLE: Change within +/- 5% (not significant)
- GROWING: Neutral metric that increased
```

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/inventorying-apis`](../inventorying-apis/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/discovering-shadow-apis`](../discovering-shadow-apis/SKILL.md)
- [`/baselining-api-behavior`](../baselining-api-behavior/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/assessing-risk`](../assessing-risk/SKILL.md)
- [`/briefing-ciso`](../briefing-ciso/SKILL.md)

## Performance Notes

- Set `limit: 0` when you only need counts to avoid transferring result payloads.
- Use GraphQL aliases to batch current/previous period counts into a single request.
- Paginate both snapshots to completion for accurate diffing. If `total` > `limit`, increment `offset`.
- For `explore` trend queries, adjust `interval.size` and `interval.units` based on reporting cadence.
- Use `traceable-ai:get_display_urls` to generate links for new APIs, services, and vulnerabilities.

## Troubleshooting

1. **Narrow Time Windows Miss APIs.** The `between` parameter scopes visibility to APIs with activity in that window. Use `includeInactive: true` and wide enough windows.

2. **Risk Scores May Be Null.** Newly discovered APIs often have null risk scores. Do not treat null risk as "zero risk." Flag as "Risk score pending."

3. **`createdTime` Precision.** The `createdTime` records when Traceable first observed the API, not when it was deployed.

4. **Snapshot Diffing Requires Complete Data.** Both snapshots must be fully paginated for an accurate diff.

5. **Environment Filtering for Focused Reviews.** Add an environment filter to scope change tracking to a single environment, preventing test environment noise in production reports.

6. **Vulnerability Timestamps are Milliseconds.** `CREATED_TIMESTAMP_MILLIS` and `CLOSED_TIMESTAMP_MILLIS` are epoch milliseconds (not ISO strings). Convert your cutoff date accordingly.

7. **GraphQL Alias Naming.** Aliases must be valid GraphQL identifiers (alphanumeric and underscores only). Convert hyphens: `crapi-demo` becomes `crapiDemo_`.
