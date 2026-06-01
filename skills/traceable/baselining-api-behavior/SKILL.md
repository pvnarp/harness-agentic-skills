---
name: baselining-api-behavior
description: >-
  Establish, review, and interpret API behavior baselines using Traceable's
  data. Covers traffic volume, error rates, latency, user behavior, data
  volume patterns, anomaly detection configuration, training model review,
  and deviation analysis. Use when asked about normal vs abnormal API
  behavior, traffic baselines, call volume spikes, error rate analysis,
  anomaly detection configs, or correlating anomalies with threats.
metadata:
  author: Harness
  version: 1.0.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# API Behavior Baselining & Anomaly Analysis

## What this skill uses

**Traceable MCP tools:** `traceable-ai:get_threat_activity_timerange`, `traceable-ai:get_vuln_enum_filter_supported_values`

## Instructions

Establish, review, and interpret API behavior baselines using Traceable's data. This skill covers building a picture of "normal" for an API or set of APIs (traffic volume, error rates, latency, user behavior, data volume patterns) and identifying deviations that signal security incidents, misconfigurations, or operational problems. It ties observed behavioral data to Traceable's anomaly detection engine and threat intelligence.

See `references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.
### Prerequisites

- **Before any `threatActivity` query** call `traceable-ai:get_threat_activity_timerange` to retrieve the four mandatory time filters (`START_TIME_MILLIS GTE`, `START_TIME_MILLIS LT`, `LAST_SEEN_MILLIS GTE`, `LAST_SEEN_MILLIS LT`). Skipping this returns `Bad Request`.
- **Before any `vulnerabilitiesV3` query** call `traceable-ai:get_vuln_enum_filter_supported_values` to fetch valid enum values for severity, status, category, etc. Filter values from prior conversations may be stale.


### Domain Context

#### What "Baselining" Means in Traceable

Traceable builds behavioral models from observed API traffic. When an API is "learnt" (`isLearnt: true`), the platform has accumulated enough traffic history to establish a statistical baseline. Anomaly detection rules then fire when observed behavior deviates from this baseline.

Baselining operates at multiple levels:

| Level | Scope | What It Measures |
|-------|-------|------------------|
| **API-level** | Individual endpoint | Call volume, error count, latency, actor count, bytes in/out |
| **Service-level** | All APIs in a service | Aggregate traffic, errors, threat score |
| **Environment-level** | All APIs in an environment | Cross-service behavioral norms |
| **Actor-level** | Individual consumer | Request patterns, geographic origin, device fingerprint |

#### Key Data Sources

1. **Entity attributes** (API entity): `numCalls`, `errorCount`, `exceptionCount`, `duration`, `actorCount`, `bytesReceived`, `bytesSent`, `lastCalledTime`
2. **`apiInsightByApiId`**: `numExecutions`, `numUniqueIps`, `numUniqueUsers`, `statusCodes` distribution
3. **`explore` query** (context: `API_TRACE`): time-series aggregation bucketed by intervals
4. **`spans` query**: individual API call records
5. **Anomaly detection configs**: rules that define anomalous behavior
6. **Training configs**: settings controlling behavioral model building
7. **`threatActivity`** with `ANOMALOUS_ATTRIBUTES`: detected anomalies linked to threats

#### Anomaly Detection Hierarchy

```
CUSTOMER (global defaults)
  +-- ENVIRONMENT
       +-- SERVICE
            +-- API
                 +-- BACKEND / BACKEND_API / PARAM
```

Lower scopes override higher scopes. Check `overriddenParentScopes` and `overridingChildrenScopes` fields on each rule config.

### Step-by-Step Workflow

#### Phase 1: Establish Current Baselines

**Step 1.1: Identify Target APIs**

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "{{start_time}}", endTime: "{{end_time}}"}
    filterBy: [
      {keyExpression: {key: "environment"}, operator: EQUALS, value: "{{environment}}", type: ATTRIBUTE}
    ]
    orderBy: [{direction: DESC, keyExpression: {key: "numCalls"}}]
    limit: 50
    includeInactive: true
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      isLearnt: attribute(expression: {key: "isLearnt"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      errorCount: metric(expression: {key: "errorCount"}) { sum { value } }
      exceptionCount: metric(expression: {key: "exceptionCount"}) { sum { value } }
      actorCount: metric(expression: {key: "actorCount"}) { sum { value } }
      duration: metric(expression: {key: "duration"}) { sum { value } }
      bytesReceived: metric(expression: {key: "bytesReceived"}) { sum { value } }
      bytesSent: metric(expression: {key: "bytesSent"}) { sum { value } }
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
    }
  }
}
```

**Derived metrics**:
- **Error rate** = `errorCount / numCalls` (flag if > 5% for most APIs, > 1% for critical)
- **Exception rate** = `exceptionCount / numCalls` (flag if > 1%)
- **Avg bytes per call** = `bytesReceived / numCalls` and `bytesSent / numCalls`
- **Staleness** = current time minus `lastCalledTime` (flag if > 24h for normally active APIs)

**Step 1.2: Deep Dive on Specific API**

```graphql
query {
  apiInsightByApiId(id: "{{api_id}}") {
    riskScore
    scoreCategory
    isLearnt
    summary
    numExecutions
    numUniqueIps
    numUniqueUsers
    totalParams
    numSensitiveLearntParams
    statusCodes {
      results { type count }
    }
    requestSensitiveParams {
      results { type dataTypeId count dataSetNames }
    }
    responseSensitiveParams {
      results { type dataTypeId count dataSetNames }
    }
    apiRiskData {
      apiRiskScore
      apiRiskScoreCategory
      riskImpactFactors
      riskLikelihoodFactors
    }
  }
}
```

**Interpretation**:
- Sudden jump in `numUniqueIps` with stable user counts = possible distributed bot activity
- Drop in `numUniqueUsers` = possible upstream outage
- `statusCodes` distribution: healthy APIs show 90%+ 2xx. Elevated 4xx = client issues or scanning. Elevated 5xx = backend problems.

**Step 1.3: Response Code Distribution Analysis**

| Status Code | Interpretation | Red Flag Threshold |
|-------------|----------------|-------------------|
| 401 | Auth failures, credential stuffing | > 10% |
| 403 | Authorization failures, privilege escalation | > 5% |
| 404 | Not found, path enumeration | > 20% |
| 429 | Rate limited, abuse indicator | Any presence |
| 5xx | Server errors, backend instability | > 2% |

#### Phase 2: Time-Series Analysis

**Step 2.1: Traffic Volume Over Time**

```graphql
query {
  explore(
    context: API_TRACE
    between: {startTime: "{{start_time}}", endTime: "{{end_time}}"}
    interval: {size: 1, units: HOURS}
    groupBy: {keys: ["apiId"]}
    filterBy: [
      {keyExpression: {key: "apiId"}, operator: EQUALS, value: "{{api_id}}", type: ATTRIBUTE}
    ]
    limit: 500
  ) {
    total
    results {
      intervalStart
      selection { type value }
    }
  }
}
```

**Step 2.2: Error Rate Over Time** -- add filter for `statusCode >= 500`. Run alongside Step 2.1 to compute error rate per interval.

**Step 2.3: Latency Over Time** -- similar explore query using the `duration` attribute.

**Choosing interval size**:

| Analysis Window | Recommended Interval |
|-----------------|---------------------|
| Last 1 hour | 5 MINUTES |
| Last 6 hours | 15 MINUTES |
| Last 24 hours | 1 HOURS |
| Last 7 days | 6 HOURS |
| Last 30 days | 1 DAYS |

#### Phase 3: User Behavior Patterns

**Step 3.1: Actor Analysis**

Query `entities(scope: "ACTOR")` ordered by `score` descending. Look for:
- Sudden increase in `actorCount` without business event
- Actors with status `MALICIOUS` or `SUSPICIOUS` showing high activity
- Geographic diversity shifts
- High concentration from single IP or small range
- IPs with poor reputation or high abuse velocity

**Step 3.2: Span-Level Forensics**

Query `spans` filtered by `apiId` for granular investigation. Note different attribute keys: `spanStatusCode` (not `statusCode`), `spanRequestMethod` (not `httpMethod`), `requestSize`, `responseSize`.

#### Phase 4: Data Volume Patterns

**Red flags**:
- Sudden increase in average response size = possible data exfiltration
- Sudden increase in average request size = possible payload injection
- Response size much larger than request size on APIs that should not return bulk data

#### Phase 5: Anomaly Detection Configuration Review

**Step 5.1: Global Anomaly Detection Configs**

```graphql
query {
  allScopedAnomalyDetectionConfig(configTypes: [
    MODSECURITY, API_DEFINITION_METADATA, API_STATE_BASED,
    CREDENTIAL_STUFFING, ACCOUNT_TAKEOVER, VOLUMETRIC,
    CUSTOM_RULES, GEN_AI, API_PROTECTION
  ]) {
    results {
      anomalyScope {
        scopeType
        environmentScope { id }
        serviceScope { id environmentScope { id } }
        apiScope { id serviceScope { id environmentScope { id } } }
      }
      anomalyDetectionConfigs {
        configType
        status { disabled }
        volumetricAnomalyDetectionConfig { name keyValuePairs { configKey configValue { value } } }
        apiStateBasedAnomalyDetectionConfig { name keyValuePairs { configKey configValue { value } } }
        credentialStuffingAnomalyDetectionConfig { name keyValuePairs { configKey configValue { value } } }
        modSecurityAnomalyDetectionConfig { name keyValuePairs { configKey configValue { value } } }
      }
    }
  }
}
```

**Step 5.2: Anomaly Rules for a Specific Scope**

```graphql
query {
  anomalyDetectionRuleConfigs(anomalyScope: {
    scopeType: ENVIRONMENT
    environmentScope: { id: "{{environment_id}}" }
  }) {
    results {
      ruleId
      ruleName
      ruleCategory
      anomalyDetectionType
      anomalyRuleSeverity
      configStatus { disabled }
      eventFamily
      eventDetails { description impact mitigation }
      subRuleConfigs {
        subRuleId
        subRuleName
        anomalyProtectionType
        anomalyRuleSeverity
        anomalySubRuleAction
        blockingEnabled
        configStatus { disabled }
      }
    }
  }
}
```

**Key fields to review**:

| Field | What to Look For |
|-------|-----------------|
| `configStatus.disabled` | `true` = rule is off. Check if intentional. |
| `anomalySubRuleAction` | MONITOR (log only), BLOCK (active), TESTING (evaluate), IGNORE (suppress) |
| `blockingEnabled` | Whether the sub-rule can actually block traffic |
| `anomalyRuleSeverity` | CRITICAL/HIGH rules should generally be enabled |

**Step 5.3: Training Configuration** -- query `allScopedTrainingConfigs` with config types: METADATA, SENSITIVE_DATA, SESSION, VOLUMETRIC, LOCAL_TRAINING.

**Step 5.4: Training Model** -- query `trainingModelJson` for `modelType: API_DEFINITION`. The `modelJsonString` reveals expected parameter names, types, value ranges, and learned URL patterns. Other model types: `API_NAMING`, `SESSION`, `VULNERABILITY`, `API_NAMING_DNA`.

#### Phase 6: Identifying Deviations from Baseline

**Step 6.1: Compare Current vs. Historical Metrics**

Run the entity query for two time windows (baseline vs. current):

| Metric | Flag Threshold |
|--------|---------------|
| numCalls | > +50% or < -50% |
| errorCount | > +100% |
| errorRate | > 2x baseline |
| actorCount | > +100% |
| duration | > +50% |
| bytesReceived | > +100% |
| bytesSent | > +100% |

**Step 6.2: Check for Anomaly-Tagged Threat Activity**

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"}
  ]) {
    total
    results {
      id: selection(key: ID) { value }
      type: selection(key: TYPE) { value }
      behaviour: selection(key: BEHAVIOUR) { value }
      severityLevel: selection(key: SEVERITY_LEVEL) { value }
      apiName: selection(key: API_NAME) { value }
      apiId: selection(key: API_ID) { value }
      anomalousAttributes: selection(key: ANOMALOUS_ATTRIBUTES) { value }
      eventsCount: selection(key: EVENTS_COUNT) { value }
      startTime: selection(key: START_TIME_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value }
    }
  }
}
```

The `ANOMALOUS_ATTRIBUTES` field contains details about which behavioral attributes triggered anomaly detection.

**Step 6.3: Filter Threat Activity by API**

Add `{key: API_ID, operator: EQUALS, value: "{{api_id}}"}` to focus on a specific API. Order by `LAST_SEEN_MILLIS DESC`.

#### Phase 7: Correlating Anomalies with Threats

**Cross-Reference Workflow**:
1. Anomaly detected -> Note API ID, time range, anomaly type
2. Check `threatActivity` filtered by API ID and time range
3. Extract `ACTOR_ENTITY_ID` from threat activity
4. Profile actor via `entities(scope: "ACTOR")`
5. Check `vulnerabilitiesV3` for open vulns on the same API
6. Check `IS_BLOCKED` and `blockingEnabled` for mitigation status

If the API has open critical/high vulnerabilities AND anomalous behavior, this is a high-priority finding.

### Key Enums Reference

**AnomalyDetectionConfigType**: MODSECURITY, API_DEFINITION_METADATA, API_STATE_BASED, CREDENTIAL_STUFFING, ACCOUNT_TAKEOVER, SESSION_DEFINITION_METADATA, BLOCKING_METADATA, CUSTOM_RULES, VOLUMETRIC, GEN_AI, API_PROTECTION

**AnomalySubRuleAction**: MONITOR, BLOCK, TESTING, IGNORE, DISABLE

**AnomalyRuleSeverity**: LOW, MEDIUM, HIGH, CRITICAL

**AnomalyEventFamily**: API_DEF, MODSEC, SESSION, CRED_STUFF, VOLUMETRIC, RATE_LIMITING, CUSTOM_SIGNATURE, MALICIOUS_SOURCES, GEN_AI

**TrainingConfigType**: METADATA, SENSITIVE_DATA, SESSION, API_NAMING, LOCAL_TRAINING, VOLUMETRIC, DEMO_APPLICATION, API_DISCOVERY

**TrainingModelType**: API_DEFINITION, API_NAMING, SESSION, VULNERABILITY, API_NAMING_DNA

## Examples

### Single-API Baseline Report

```
## API Behavior Baseline: {{api_name}}
**API ID**: {{api_id}}
**Service**: {{service_name}}
**Learning Status**: {{isLearnt}}
**Analysis Period**: {{start}} to {{end}}

### Traffic Summary
| Metric | Value |
|--------|-------|
| Total Calls | {{numCalls}} |
| Unique IPs | {{numUniqueIps}} |
| Unique Users | {{numUniqueUsers}} |
| Error Rate | {{error_rate}}% |
| Avg Duration | {{duration}}ms |

### Status Code Distribution
| Code | Count | Percentage | Assessment |
|------|-------|------------|------------|

### Anomaly Detection Status
| Rule Category | Status | Action | Severity |
|---------------|--------|--------|----------|

### Active Threats (if any)
| Threat | Type | Severity | Events | Last Seen |
|--------|------|----------|--------|-----------|
```

### Comparative Analysis Report

```
## Behavioral Deviation Report: {{api_name}}
**Baseline Period**: {{baseline_start}} to {{baseline_end}}
**Current Period**: {{current_start}} to {{current_end}}

### Metric Comparison
| Metric | Baseline | Current | Change | Status |
|--------|----------|---------|--------|--------|
| Call Volume | ... | ... | +X% | NORMAL / WARNING / ALERT |
| Error Rate | ... | ... | +X% | NORMAL / WARNING / ALERT |

### Deviations Detected
1. [Description, severity, correlation with threat activity]
```

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/inventorying-apis`](../inventorying-apis/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/tracking-api-changes`](../tracking-api-changes/SKILL.md)
- [`/investigating-threats`](../investigating-threats/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/investigating-threats`](../investigating-threats/SKILL.md)
- [`/responding-to-incidents`](../responding-to-incidents/SKILL.md)

## Performance Notes

- The `explore` query with intervals returns one result per time bucket per group key. Set `limit` high enough or paginate.
- Entity-level metrics are aggregated over the `between` window. Always use comparable windows for baseline comparisons.
- `threatActivity` can timeout on large datasets. Always filter by STATUS, API_ID, or time range.

## Troubleshooting

1. **`isLearnt` must be true for meaningful baselines.** If false, the API has insufficient traffic history. Anomaly detection rules may not fire.

2. **Time range selection matters.** A 1-hour window and 30-day window produce very different numbers. Use comparable windows for comparisons.

3. **Entity attributes vs span attributes use different keys.** Entity: `numCalls`, `errorCount`. SPAN: `spanStatusCode`, `spanRequestMethod`. API_TRACE: `statusCode`, `apiId`. Do not mix.

4. **Anomaly scope hierarchy requires full path.** API scope needs service scope which needs environment scope. Cannot query API scope without parents.

5. **Null/zero traffic metrics are normal.** Means no traffic in the queried window, not an error. Check `lastCalledTime` to verify expected activity.

6. **Anomaly rule overrides can be counterintuitive.** A rule enabled at environment level may be disabled at API level. Always check both `configStatus.disabled` and override fields.

7. **`explore` query pagination.** With 24 hourly buckets and groupBy, each API produces 24 result rows. Set `limit` accordingly.

8. **Status codes in `apiInsightByApiId`** return as strings in the `type` field, not integers.
