# Posture Benchmarking - Query Examples

Detailed GraphQL examples for each phase of the posture benchmarking workflow described in the parent [`SKILL.md`](../../SKILL.md).

## Contents

- [Phase 2: API Surface & Exposure Metrics](#phase-2-api-surface-exposure-metrics)
  - [2a. Total APIs and Classification Counts](#2a-total-apis-and-classification-counts)
  - [2b. Service Count per Environment](#2b-service-count-per-environment)
  - [2c. Mean Risk Score per Environment](#2c-mean-risk-score-per-environment)
- [Phase 3: Vulnerability Metrics](#phase-3-vulnerability-metrics)
  - [3a. Vulnerability Counts by Severity per Environment](#3a-vulnerability-counts-by-severity-per-environment)
  - [3b. Weighted Vulnerability Score](#3b-weighted-vulnerability-score)
- [Phase 4: Threat Activity Metrics](#phase-4-threat-activity-metrics)
- [Phase 5: Time-Series Trends](#phase-5-time-series-trends)
- [Key Queries Reference](#key-queries-reference)
  - [Batched API Surface Metrics (All Environments, Single Request)](#batched-api-surface-metrics-all-environments-single-request)
  - [Cross-Environment Vulnerability Matrix (Single Request)](#cross-environment-vulnerability-matrix-single-request)
  - [Threat Activity per Environment](#threat-activity-per-environment)
  - [Activity Logs for Change Tracking](#activity-logs-for-change-tracking)
  - [Time-Series API Count Trend](#time-series-api-count-trend)

## Phase 2: API Surface & Exposure Metrics

### 2a. Total APIs and Classification Counts

Use GraphQL aliases to batch multiple environment queries into a single request. This is the most efficient approach.

```graphql
query PostureAPISurface {
  crapiDemo_total: entities(
    scope: "API"
    between: {startTime: "$START", endTime: "$END"}
    filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "crapi-demo"}]
    limit: 0
    includeInactive: true
  ) { total }

  crapiDemo_shadow: entities(
    scope: "API"
    between: {startTime: "$START", endTime: "$END"}
    filterBy: [
      {keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "crapi-demo"},
      {keyExpression: {key: "isShadow"}, operator: EQUALS, type: ATTRIBUTE, value: "true"}
    ]
    limit: 0
    includeInactive: true
  ) { total }

  crapiDemo_external: entities(
    scope: "API"
    between: {startTime: "$START", endTime: "$END"}
    filterBy: [
      {keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "crapi-demo"},
      {keyExpression: {key: "isExternal"}, operator: EQUALS, type: ATTRIBUTE, value: "true"}
    ]
    limit: 0
    includeInactive: true
  ) { total }

  crapiDemo_unauth: entities(
    scope: "API"
    between: {startTime: "$START", endTime: "$END"}
    filterBy: [
      {keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "crapi-demo"},
      {keyExpression: {key: "isAuthenticated"}, operator: EQUALS, type: ATTRIBUTE, value: "false"}
    ]
    limit: 0
    includeInactive: true
  ) { total }

  crapiDemo_pii: entities(
    scope: "API"
    between: {startTime: "$START", endTime: "$END"}
    filterBy: [
      {keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "crapi-demo"},
      {keyExpression: {key: "hasPii"}, operator: EQUALS, type: ATTRIBUTE, value: "true"}
    ]
    limit: 0
    includeInactive: true
  ) { total }

  fintechApp_total: entities(
    scope: "API"
    between: {startTime: "$START", endTime: "$END"}
    filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "fintech-app"}]
    limit: 0
    includeInactive: true
  ) { total }

  fintechApp_shadow: entities(
    scope: "API"
    between: {startTime: "$START", endTime: "$END"}
    filterBy: [
      {keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "fintech-app"},
      {keyExpression: {key: "isShadow"}, operator: EQUALS, type: ATTRIBUTE, value: "true"}
    ]
    limit: 0
    includeInactive: true
  ) { total }

  # ... repeat for external, unauth, pii for fintech-app
  # ... repeat all five metrics for each additional environment
}
```

**Important**: Set `limit: 0` when you only need `total` counts. This avoids transferring result payloads.

### 2b. Service Count per Environment

```graphql
query PostureServiceCount {
  crapiDemo_services: entities(
    scope: "SERVICE"
    between: {startTime: "$START", endTime: "$END"}
    filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "crapi-demo"}]
    limit: 0
    includeInactive: true
  ) { total }

  fintechApp_services: entities(
    scope: "SERVICE"
    between: {startTime: "$START", endTime: "$END"}
    filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "fintech-app"}]
    limit: 0
    includeInactive: true
  ) { total }
}
```

### 2c. Mean Risk Score per Environment

Retrieve APIs with their risk scores, then compute the mean client-side. Fetch in batches if there are many APIs.

```graphql
query PostureRiskScores {
  crapiDemo_risk: entities(
    scope: "API"
    between: {startTime: "$START", endTime: "$END"}
    filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "crapi-demo"}]
    orderBy: [{direction: DESC, keyExpression: {key: "apiRiskScore"}}]
    limit: 500
    includeInactive: true
  ) {
    total
    results {
      riskScore: attribute(expression: {key: "apiRiskScore"})
      riskCategory: attribute(expression: {key: "apiRiskScoreCategory"})
    }
  }
}
```

Compute:
- **Mean risk score**: Average of all non-null `apiRiskScore` values.
- **High/Critical risk count**: Count of APIs where `apiRiskScoreCategory` is `HIGH` or `CRITICAL`.
- **Risk-scored API coverage**: Percentage of APIs that have a non-null, non-zero risk score (indicates sufficient observation data).

## Phase 3: Vulnerability Metrics

### 3a. Vulnerability Counts by Severity per Environment

Use the `groupBy` mechanism with environment filtering:

```graphql
query PostureVulns_CrapiDemo {
  vulnerabilitiesV3(
    limit: 10
    filter: {
      logicalFilter: {
        operator: AND
        filters: [
          {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}},
          {relationalFilter: {key: ENVIRONMENT_ID, operator: EQUALS, value: "crapi-demo"}}
        ]
      }
    }
    groupBy: [{key: SEVERITY}]
  ) {
    total
    results {
      severity: selection(key: SEVERITY) { value }
      count: aggregation(key: VULNERABILITY_ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

Alternatively, group by `ENVIRONMENT_ID` across all environments in a single query:

```graphql
query PostureVulnsByEnv {
  vulnerabilitiesV3(
    limit: 50
    filter: {
      relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}
    }
    groupBy: [{key: ENVIRONMENT_ID}, {key: SEVERITY}]
  ) {
    total
    results {
      environment: selection(key: ENVIRONMENT_ID) { value }
      severity: selection(key: SEVERITY) { value }
      count: aggregation(key: VULNERABILITY_ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

This returns the full environment x severity matrix in one call.

### 3b. Weighted Vulnerability Score

After collecting counts, compute a weighted vulnerability score per environment:

```
vulnScore = (criticalCount * 10) + (highCount * 5) + (mediumCount * 2) + (lowCount * 1) + (infoCount * 0.1)
```

Normalize by total API count to get a per-API vulnerability density:

```
vulnDensity = vulnScore / totalAPIs
```

## Phase 4: Threat Activity Metrics

```graphql
query PostureThreats {
  crapiDemo_threats: threatActivity(
    limit: 10
    filterBy: [
      {key: STATUS, operator: EQUALS, value: "ACTIVE"},
      {key: ENVIRONMENT, operator: EQUALS, value: "crapi-demo"}
    ]
  ) { total }

  crapiDemo_threats_high: threatActivity(
    limit: 10
    filterBy: [
      {key: STATUS, operator: EQUALS, value: "ACTIVE"},
      {key: ENVIRONMENT, operator: EQUALS, value: "crapi-demo"},
      {key: SEVERITY_LEVEL, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}
    ]
  ) { total }

  crapiDemo_threats_blocked: threatActivity(
    limit: 10
    filterBy: [
      {key: STATUS, operator: EQUALS, value: "ACTIVE"},
      {key: ENVIRONMENT, operator: EQUALS, value: "crapi-demo"},
      {key: IS_BLOCKED, operator: EQUALS, value: "true"}
    ]
  ) { total }

  # Repeat for each environment
}
```

## Phase 5: Time-Series Trends

When performing week-over-week or month-over-month comparisons, repeat the prior phases for each time window. Change only the `between` parameter.

For finer-grained trend lines, use the `explore` query with an `interval`:

```graphql
query PostureTrend {
  explore(
    context: API
    between: {startTime: "$TREND_START", endTime: "$TREND_END"}
    limit: 100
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

This produces a time-series of API counts bucketed by week and environment, useful for visualizing trends.

## Key Queries Reference

### Batched API Surface Metrics (All Environments, Single Request)

```graphql
query AllEnvSurface {
  crapiDemo_total: entities(scope: "API", between: {startTime: "$S", endTime: "$E"},
    filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "crapi-demo"}], limit: 0) { total }
  crapiDemo_shadow: entities(scope: "API", between: {startTime: "$S", endTime: "$E"},
    filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "crapi-demo"},
               {keyExpression: {key: "isShadow"}, operator: EQUALS, type: ATTRIBUTE, value: "true"}], limit: 0) { total }
  crapiDemo_external: entities(scope: "API", between: {startTime: "$S", endTime: "$E"},
    filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "crapi-demo"},
               {keyExpression: {key: "isExternal"}, operator: EQUALS, type: ATTRIBUTE, value: "true"}], limit: 0) { total }
  crapiDemo_unauth: entities(scope: "API", between: {startTime: "$S", endTime: "$E"},
    filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "crapi-demo"},
               {keyExpression: {key: "isAuthenticated"}, operator: EQUALS, type: ATTRIBUTE, value: "false"}], limit: 0) { total }
  crapiDemo_pii: entities(scope: "API", between: {startTime: "$S", endTime: "$E"},
    filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "crapi-demo"},
               {keyExpression: {key: "hasPii"}, operator: EQUALS, type: ATTRIBUTE, value: "true"}], limit: 0) { total }

  fintechApp_total: entities(scope: "API", between: {startTime: "$S", endTime: "$E"},
    filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "fintech-app"}], limit: 0) { total }
  fintechApp_shadow: entities(scope: "API", between: {startTime: "$S", endTime: "$E"},
    filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "fintech-app"},
               {keyExpression: {key: "isShadow"}, operator: EQUALS, type: ATTRIBUTE, value: "true"}], limit: 0) { total }
  fintechApp_external: entities(scope: "API", between: {startTime: "$S", endTime: "$E"},
    filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "fintech-app"},
               {keyExpression: {key: "isExternal"}, operator: EQUALS, type: ATTRIBUTE, value: "true"}], limit: 0) { total }
  fintechApp_unauth: entities(scope: "API", between: {startTime: "$S", endTime: "$E"},
    filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "fintech-app"},
               {keyExpression: {key: "isAuthenticated"}, operator: EQUALS, type: ATTRIBUTE, value: "false"}], limit: 0) { total }
  fintechApp_pii: entities(scope: "API", between: {startTime: "$S", endTime: "$E"},
    filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "fintech-app"},
               {keyExpression: {key: "hasPii"}, operator: EQUALS, type: ATTRIBUTE, value: "true"}], limit: 0) { total }

  # Extend with additional environments as needed
}
```

### Cross-Environment Vulnerability Matrix (Single Request)

```graphql
query VulnMatrix {
  vulnerabilitiesV3(
    limit: 100
    filter: {
      relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}
    }
    groupBy: [{key: ENVIRONMENT_ID}, {key: SEVERITY}]
  ) {
    total
    results {
      env: selection(key: ENVIRONMENT_ID) { value }
      severity: selection(key: SEVERITY) { value }
      count: aggregation(key: VULNERABILITY_ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

### Threat Activity per Environment

```graphql
query ThreatsByEnv {
  crapiDemo_active: threatActivity(limit: 1,
    filterBy: [{key: STATUS, operator: EQUALS, value: "ACTIVE"},
               {key: ENVIRONMENT, operator: EQUALS, value: "crapi-demo"}]) { total }
  crapiDemo_highSev: threatActivity(limit: 1,
    filterBy: [{key: STATUS, operator: EQUALS, value: "ACTIVE"},
               {key: ENVIRONMENT, operator: EQUALS, value: "crapi-demo"},
               {key: SEVERITY_LEVEL, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}]) { total }
  crapiDemo_blocked: threatActivity(limit: 1,
    filterBy: [{key: STATUS, operator: EQUALS, value: "ACTIVE"},
               {key: ENVIRONMENT, operator: EQUALS, value: "crapi-demo"},
               {key: IS_BLOCKED, operator: EQUALS, value: "true"}]) { total }

  fintechApp_active: threatActivity(limit: 1,
    filterBy: [{key: STATUS, operator: EQUALS, value: "ACTIVE"},
               {key: ENVIRONMENT, operator: EQUALS, value: "fintech-app"}]) { total }
  fintechApp_highSev: threatActivity(limit: 1,
    filterBy: [{key: STATUS, operator: EQUALS, value: "ACTIVE"},
               {key: ENVIRONMENT, operator: EQUALS, value: "fintech-app"},
               {key: SEVERITY_LEVEL, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}]) { total }
  fintechApp_blocked: threatActivity(limit: 1,
    filterBy: [{key: STATUS, operator: EQUALS, value: "ACTIVE"},
               {key: ENVIRONMENT, operator: EQUALS, value: "fintech-app"},
               {key: IS_BLOCKED, operator: EQUALS, value: "true"}]) { total }
}
```

### Activity Logs for Change Tracking

```graphql
query PostureChanges {
  activityLogs(between: {startTime: "$S", endTime: "$E"}) {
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

### Time-Series API Count Trend

```graphql
query APITrend {
  explore(
    context: API
    between: {startTime: "$TREND_START", endTime: "$TREND_END"}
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

See also: [parent SKILL.md](../../SKILL.md)
