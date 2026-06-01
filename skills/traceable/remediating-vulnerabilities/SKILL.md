---
name: remediating-vulnerabilities
description: >-
  Close the find-fix-verify loop for API vulnerabilities. Queries vulnerability
  state, checks remediation status, verifies fixes by examining status changes,
  risk score movement, and threat activity cessation, then generates a
  verification report. Use when asked to verify a fix, check remediation status,
  track vulnerability lifecycle, measure MTTR, or detect regressions. Trigger
  phrases: "did the fix work", "verify remediation", "check if resolved",
  "remediation verification report", "reopened vulnerabilities", "MTTR".
metadata:
  author: Harness
  version: 1.0.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# Vulnerability Remediation Verification

## What this skill uses

**Traceable MCP tools:** `traceable-ai:get_display_urls`, `traceable-ai:get_query_time_range`, `traceable-ai:get_sample_spans_for_api_id`, `traceable-ai:get_threat_activity_timerange`, `traceable-ai:get_vuln_enum_filter_supported_values`

## Instructions

See `references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.

### Domain Context

#### The Find-Fix-Verify Loop

Remediation verification requires correlating data across three domains:

1. **Vulnerability state**: Did the vuln status change from OPEN/REOPENED to FIXED? Is it still detected?
2. **API risk posture**: Did the affected API's risk score decrease after the fix window?
3. **Threat activity**: Did attack attempts against the remediated vector stop or decline?

A fix is confirmed only when all three signals align. A status change alone is insufficient: the vuln might be marked fixed while the underlying weakness persists (detectable via continued threat activity or unchanged risk scores).

#### Vulnerability Status Lifecycle

```
OPEN --> UNDER_REVIEW --> FIXED
  |                        |
  +--> ACCEPTED_RISK       +--> REOPENED --> (back to OPEN)
  |
  +--> NOT_A_VULNERABILITY
```

Status enum values used in queries:
- `VULNERABILITY_STATUS_OPEN`
- `VULNERABILITY_STATUS_UNDER_REVIEW`
- `VULNERABILITY_STATUS_FIXED`
- `VULNERABILITY_STATUS_REOPENED`
- `VULNERABILITY_STATUS_ACCEPTED_RISK`
- `VULNERABILITY_STATUS_NOT_A_VULNERABILITY`

#### Key Timestamps

| Field | Meaning |
|-------|---------|
| `CREATED_TIMESTAMP_MILLIS` | When the vulnerability was first detected |
| `LAST_SEEN_TIMESTAMP_MILLIS` | Last time the vulnerability was observed in traffic/scans |
| `CLOSED_TIMESTAMP_MILLIS` | When the vulnerability was moved to a terminal status (fixed, accepted risk, etc.) |

The gap between `CLOSED_TIMESTAMP_MILLIS` and the current time indicates how recently the fix was applied. A fix applied within the last 24-48 hours needs closer scrutiny than one applied weeks ago.

### Key Attributes

#### VulnerabilityV3 Fields (Selection/Aggregation Pattern)

| Field | Use in This Skill |
|-------|-------------------|
| `VULNERABILITY_ID` | Identify specific vulns to track |
| `VULNERABILITY_TITLE` | Human-readable name for reports |
| `SEVERITY` | Filter by severity class |
| `STATUS` | Core field: tracks OPEN to FIXED transitions |
| `VULNERABILITY_CATEGORY` | Group by category for batch verification |
| `ENTITY_ID` / `ENTITY_NAME` | Link to the affected API |
| `API_ID` / `SERVICE_ID` | Filter vulns by API or service |
| `ENVIRONMENT_ID` | Scope verification to an environment |
| `CREATED_TIMESTAMP_MILLIS` | When the vuln was first found |
| `CLOSED_TIMESTAMP_MILLIS` | When the vuln was marked fixed |
| `LAST_SEEN_TIMESTAMP_MILLIS` | Last detection time (should stop after fix) |
| `DESCRIPTION` | Context for the vulnerability |
| `MITIGATION` | Recommended fix (compare against what was applied) |
| `IS_FALSE_POSITIVE` | Exclude false positives from verification scope |
| `API_RISK_CATEGORY` | Risk context of the affected API |
| `API_IS_EXTERNAL` | Exposure context |
| `API_IS_AUTHENTICATED` | Auth context |
| `API_HAS_SENSITIVE_DATA` | Data sensitivity context |

#### API Entity Fields (Entity/Attribute Pattern)

| Attribute | Use in This Skill |
|-----------|-------------------|
| `apiRiskScore` | Compare before/after remediation |
| `apiRiskScoreCategory` | Category-level change (e.g., HIGH to MEDIUM) |
| `riskImpactScore` | Check if impact factors changed |
| `riskLikelihoodScore` | Check if likelihood factors changed |
| `riskLikelihoodFactors` | Detailed breakdown of what changed |
| `numCalls` | Traffic volume (context for threat activity) |
| `securityEventsCount` | Security event count (should decrease) |

### Analysis Workflow

#### Phase 1: Identify the Remediation Target

Determine which vulnerability or set of vulnerabilities to verify. The user may provide:
- A specific vulnerability ID
- An API name or ID
- A service name or ID
- A severity class (e.g., "all critical vulns we fixed last week")
- A category (e.g., "all sqli fixes")

Run the appropriate query from the catalog (Query 2 for specific vuln, Query 3 for API, Query 4 for service). Record the current status, severity, and associated API ID for each vulnerability in scope.

#### Phase 2: Capture Pre-Fix Baseline (if not already available)

If the user is verifying a fix that was just deployed, capture the current state as the "post-fix" snapshot and compare against known prior state. If verifying prospectively (before the fix), capture:

1. **Vulnerability status distribution** (Query 5) for the affected API.
2. **API risk score** (Query 6) for the affected API.
3. **Active threat activity** (Query 7) against the affected API.

#### Phase 3: Verify Vulnerability Status Change

Re-run the vulnerability query after the fix window. Check:

| Check | Pass Condition | Fail Condition |
|-------|----------------|----------------|
| Status changed | `VULNERABILITY_STATUS_FIXED` | Still `OPEN` or `UNDER_REVIEW` |
| Closed timestamp present | `CLOSED_TIMESTAMP_MILLIS` > fix window start | Null or before fix window |
| Last seen stopped | `LAST_SEEN_TIMESTAMP_MILLIS` < fix window end | Still being detected post-fix |
| Not reopened | Status is not `REOPENED` | Vuln reopened after fix |

#### Phase 4: Verify Risk Score Reduction

Re-run Query 6 for the affected API. Compare:

| Metric | Expected Change | Interpretation |
|--------|----------------|----------------|
| `apiRiskScore` | Decreased | Fix reduced overall risk |
| `apiRiskScoreCategory` | Dropped a tier (e.g., HIGH to MEDIUM) | Significant improvement |
| `riskLikelihoodScore` | Decreased | Vulnerability removal reduced likelihood |
| `riskLikelihoodFactors` | Vuln-related factors reduced | Direct evidence fix lowered risk |
| `securityEventsCount` | Decreased or stable | Fewer attack signals |

Risk score changes may take 24-48 hours to propagate after the vuln status changes. If the score has not changed within 48 hours, investigate whether other open vulns on the same API are keeping the score elevated.

#### Phase 5: Verify Threat Activity Cessation

Re-run Query 7 for the affected API. Compare:

| Signal | Remediation Confirmed | Remediation Incomplete |
|--------|----------------------|----------------------|
| Threat activity count | Decreased or zero | Same or increased |
| Last seen timestamp | Before the fix window | After the fix window |
| New threat types | None related to the fixed vuln | Same attack type still detected |
| Events count | Declining trend | Stable or increasing |

If threat activity continues with the same attack type, the fix may be incomplete or the attacker is probing a different parameter. Use `traceable-ai:get_sample_spans_for_api_id` to inspect the request payloads.

#### Phase 6: Generate Verification Report

Assemble findings from Phases 3-5 into the output template below.

### Interpretation Guide

#### Verification Outcomes

| Outcome | Vuln Status | Risk Score | Threat Activity | Meaning |
|---------|------------|------------|-----------------|---------|
| Fully verified | FIXED | Decreased | Stopped/declined | Fix is confirmed. Close the ticket. |
| Partially verified | FIXED | Unchanged | Declined | Fix applied but other risk factors keep the score elevated. |
| Status-only fix | FIXED | Unchanged | Continues | Vuln marked fixed but the underlying weakness may persist. |
| Not yet effective | UNDER_REVIEW | Unchanged | Continues | Fix is in progress or has not yet deployed. |
| Failed remediation | OPEN/REOPENED | Unchanged/increased | Continues or increased | Fix did not work. Escalate. |
| Regression detected | REOPENED | Increased | Resumed | Vuln was fixed but came back. |

#### Risk Score Lag

After a vulnerability is marked fixed:
- The vulnerability count factor in the likelihood score updates within minutes.
- Traffic-based factors update as new traffic is observed, typically within hours.
- The composite score may take up to 48 hours to fully recalculate.

Do not flag a "failed" verification solely because the risk score has not changed within the first few hours.

## Examples

### Query 1: Open/Reopened Vulnerabilities (Current Backlog)

```graphql
query {
  vulnerabilitiesV3(limit: 50, filter: {
    relationalFilter: {key: STATUS, operator: IN, value: "[\"VULNERABILITY_STATUS_OPEN\",\"VULNERABILITY_STATUS_REOPENED\"]"}
  }, orderBy: [{key: SEVERITY, direction: DESC}]) {
    total
    count
    results {
      vulnId: selection(key: VULNERABILITY_ID) { value }
      title: selection(key: VULNERABILITY_TITLE) { value }
      severity: selection(key: SEVERITY) { value }
      status: selection(key: STATUS) { value }
      category: selection(key: VULNERABILITY_CATEGORY) { value }
      apiName: selection(key: ENTITY_NAME) { value }
      apiId: selection(key: ENTITY_ID) { value }
      serviceId: selection(key: SERVICE_ID) { value }
      envId: selection(key: ENVIRONMENT_ID) { value }
      created: selection(key: CREATED_TIMESTAMP_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_TIMESTAMP_MILLIS) { value }
    }
  }
}
```

### Query 2: Specific Vulnerability by ID

```graphql
query {
  vulnerabilitiesV3(limit: 1, filter: {
    relationalFilter: {key: VULNERABILITY_ID, operator: EQUALS, value: "<vuln-id>"}
  }) {
    total
    results {
      vulnId: selection(key: VULNERABILITY_ID) { value }
      title: selection(key: VULNERABILITY_TITLE) { value }
      severity: selection(key: SEVERITY) { value }
      status: selection(key: STATUS) { value }
      category: selection(key: VULNERABILITY_CATEGORY) { value }
      owasp: selection(key: OWASP_API_TOP10) { value }
      cwe: selection(key: CWE) { value }
      cve: selection(key: CVE) { value }
      cvss: selection(key: CVSS_SCORE) { value }
      description: selection(key: DESCRIPTION) { value }
      mitigation: selection(key: MITIGATION) { value }
      impact: selection(key: IMPACT) { value }
      apiName: selection(key: ENTITY_NAME) { value }
      apiId: selection(key: ENTITY_ID) { value }
      serviceId: selection(key: SERVICE_ID) { value }
      envId: selection(key: ENVIRONMENT_ID) { value }
      isExternal: selection(key: API_IS_EXTERNAL) { value }
      isAuthenticated: selection(key: API_IS_AUTHENTICATED) { value }
      hasSensitiveData: selection(key: API_HAS_SENSITIVE_DATA) { value }
      apiRisk: selection(key: API_RISK_CATEGORY) { value }
      isFalsePositive: selection(key: IS_FALSE_POSITIVE) { value }
      created: selection(key: CREATED_TIMESTAMP_MILLIS) { value }
      closed: selection(key: CLOSED_TIMESTAMP_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_TIMESTAMP_MILLIS) { value }
    }
  }
}
```

### Query 3: All Vulnerabilities for a Specific API

```graphql
query {
  vulnerabilitiesV3(limit: 50, filter: {
    relationalFilter: {key: ENTITY_ID, operator: EQUALS, value: "<api-id>"}
  }, orderBy: [{key: SEVERITY, direction: DESC}]) {
    total
    count
    results {
      vulnId: selection(key: VULNERABILITY_ID) { value }
      title: selection(key: VULNERABILITY_TITLE) { value }
      severity: selection(key: SEVERITY) { value }
      status: selection(key: STATUS) { value }
      category: selection(key: VULNERABILITY_CATEGORY) { value }
      created: selection(key: CREATED_TIMESTAMP_MILLIS) { value }
      closed: selection(key: CLOSED_TIMESTAMP_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_TIMESTAMP_MILLIS) { value }
    }
  }
}
```

### Query 6: API Risk Score Check

```graphql
query {
  entities(scope: "API", between: {startTime: "<start>", endTime: "<end>"},
    filterBy: [
      {keyExpression: {key: "id"}, operator: IN, value: ["<api-id>"], type: ATTRIBUTE},
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE}
    ],
    limit: 1, includeInactive: true) {
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      riskImpactScore: attribute(expression: {key: "riskImpactScore"})
      riskLikelihoodScore: attribute(expression: {key: "riskLikelihoodScore"})
      riskLikelihoodFactors: attribute(expression: {key: "riskLikelihoodFactors"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      hasPii: attribute(expression: {key: "hasPii"})
      securityEventsCount: metric(expression: {key: "securityEventsCount"}) { sum { value } }
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
    }
  }
}
```

### Query 7: Threat Activity Against an API

Call `traceable-ai:get_threat_activity_timerange` first for mandatory time filters.

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: START_TIME_MILLIS, operator: GREATER_THAN_OR_EQUAL_TO, value: "<startTimeMillis>", type: ATTRIBUTE},
    {key: START_TIME_MILLIS, operator: LESS_THAN, value: "<endTimeMillis>", type: ATTRIBUTE},
    {key: LAST_SEEN_MILLIS, operator: GREATER_THAN_OR_EQUAL_TO, value: "<startTimeMillis>", type: ATTRIBUTE},
    {key: LAST_SEEN_MILLIS, operator: LESS_THAN, value: "<endTimeMillis>", type: ATTRIBUTE},
    {key: ACTIVITY_STATUS, operator: NOT_IN, value: ["Internal", "Tagged", "Excluded"], type: ATTRIBUTE},
    {key: API_IDS, operator: EQUALS, value: "<api-id>", type: ATTRIBUTE}
  ], orderBy: [{key: LAST_SEEN_MILLIS, direction: DESC}]) {
    total
    results {
      id: selection(key: ID) { value type }
      threatType: selection(key: TYPE) { value type }
      behaviour: selection(key: BEHAVIOUR) { value type }
      severityLevel: selection(key: SEVERITY_LEVEL) { value type }
      eventsCount: selection(key: EVENTS_COUNT) { value type }
      isBlocked: selection(key: IS_BLOCKED) { value type }
      startTime: selection(key: START_TIME_MILLIS) { value type }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value type }
    }
  }
}
```

### Query 9: Reopened Vulnerabilities (Regression Detection)

```graphql
query {
  vulnerabilitiesV3(limit: 30, filter: {
    logicalFilter: {
      operator: AND
      filters: [
        {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_REOPENED"}},
        {relationalFilter: {key: SEVERITY, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}}
      ]
    }
  }, orderBy: [{key: LAST_SEEN_TIMESTAMP_MILLIS, direction: DESC}]) {
    total
    count
    results {
      vulnId: selection(key: VULNERABILITY_ID) { value }
      title: selection(key: VULNERABILITY_TITLE) { value }
      severity: selection(key: SEVERITY) { value }
      category: selection(key: VULNERABILITY_CATEGORY) { value }
      apiName: selection(key: ENTITY_NAME) { value }
      apiId: selection(key: ENTITY_ID) { value }
      created: selection(key: CREATED_TIMESTAMP_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_TIMESTAMP_MILLIS) { value }
    }
  }
}
```

### Query 11: Fixed Vulnerabilities with Closure Timeline (MTTR)

```graphql
query {
  vulnerabilitiesV3(limit: 50, filter: {
    logicalFilter: {
      operator: AND
      filters: [
        {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_FIXED"}},
        {relationalFilter: {key: SEVERITY, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}}
      ]
    }
  }, orderBy: [{key: CLOSED_TIMESTAMP_MILLIS, direction: DESC}]) {
    total
    count
    results {
      vulnId: selection(key: VULNERABILITY_ID) { value }
      title: selection(key: VULNERABILITY_TITLE) { value }
      severity: selection(key: SEVERITY) { value }
      category: selection(key: VULNERABILITY_CATEGORY) { value }
      apiName: selection(key: ENTITY_NAME) { value }
      created: selection(key: CREATED_TIMESTAMP_MILLIS) { value }
      closed: selection(key: CLOSED_TIMESTAMP_MILLIS) { value }
    }
  }
}
```

Compute MTTR per finding: `(CLOSED_TIMESTAMP_MILLIS - CREATED_TIMESTAMP_MILLIS) / (1000 * 60 * 60 * 24)` = days to fix.

### Output Template: Remediation Verification Report

```
## Remediation Verification Report
### Generated: <date>
### Scope: <vuln ID(s) / API / service / category>

### Summary

| Metric | Value |
|--------|-------|
| Vulnerabilities in scope | N |
| Verified fixed | N |
| Partially verified | N |
| Not yet effective | N |
| Failed / reopened | N |

### Verification Verdict: <CONFIRMED / PARTIAL / PENDING / FAILED>

### Vulnerability Status Check

| Vuln ID | Title | Severity | Pre-Fix Status | Post-Fix Status | Closed Date | Last Seen |
|---------|-------|----------|---------------|-----------------|-------------|-----------|
| <id> | <title> | CRITICAL | OPEN | FIXED | <date> | <date> |

### Risk Score Comparison

| API | Pre-Fix Score | Post-Fix Score | Change | Pre-Fix Category | Post-Fix Category |
|-----|--------------|----------------|--------|-----------------|------------------|
| <api-name> | 78 | 52 | -26 | HIGH | MEDIUM |

### Threat Activity Check

| API | Pre-Fix Threat Count | Post-Fix Threat Count | Last Threat Seen | Attack Type | Status |
|-----|---------------------|----------------------|-----------------|-------------|--------|
| <api-name> | 12 | 0 | <date> | SQL Injection | Ceased |

### Remaining Open Vulnerabilities on Affected APIs

| API | Open Vulns | Highest Severity | Categories |
|-----|-----------|-----------------|------------|
| <api-name> | 5 | HIGH | security_misconfiguration (3), authentication (2) |

### Recommendations

1. [Specific next steps based on verification outcome]
2. [Follow-up check timeline if applicable]
3. [Escalation notes if remediation failed]

### UI Links

- Vulnerability: <link from traceable-ai:get_display_urls>
- API: <link from traceable-ai:get_display_urls>
- Threat Activity: <link from traceable-ai:get_display_urls>
```

### Worked Example: End-to-End Verification

1. Call `traceable-ai:get_query_time_range` and `traceable-ai:get_vuln_enum_filter_supported_values`.
2. Run Query 2 (specific vuln ID) to get current status, severity, API ID, timestamps.
3. If status is `VULNERABILITY_STATUS_FIXED`, record the `CLOSED_TIMESTAMP_MILLIS`.
4. Run Query 3 (all vulns for the affected API) to see remaining open vulns.
5. Run Query 5 (status distribution) for the affected API.
6. Run Query 6 (API risk score) to get the current risk posture.
7. Call `traceable-ai:get_threat_activity_timerange`, then run Query 7 (threat activity for the API).
8. If threat activity exists for the same attack type, use `traceable-ai:get_sample_spans_for_api_id` to inspect live traffic.
9. Call `traceable-ai:get_display_urls` for the vuln ID, API ID, and any threat activity IDs found.
10. Assemble the verification report using the output template.

Total expected queries: 5-8 depending on whether threat activity and span inspection are needed.

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/assessing-risk`](../assessing-risk/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/engineering-deep-dive`](../engineering-deep-dive/SKILL.md)
- [`/prioritizing-findings`](../prioritizing-findings/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/managing-pull-requests`](../managing-pull-requests/SKILL.md)
- [`/going-incident-to-fix`](../going-incident-to-fix/SKILL.md)
- [`/briefing-ciso`](../briefing-ciso/SKILL.md)

## Performance Notes

- Use `limit: 1` when querying a specific vulnerability by ID.
- Use `groupBy: [{key: STATUS}]` for status distribution queries to get counts efficiently.
- When checking risk scores, a single API query with `limit: 1` is sufficient.
- For batch remediation verification, use `operator: IN` with multiple API IDs rather than running separate queries.

## Troubleshooting

1. **Not calling `traceable-ai:get_vuln_enum_filter_supported_values` before `vulnerabilitiesV3` queries.** Always call this MCP tool first.

2. **Checking risk score too soon after the fix.** Risk scores lag. Allow 24-48 hours before concluding the score did not change.

3. **Confusing FIXED with ACCEPTED_RISK.** Both are terminal statuses, but `ACCEPTED_RISK` means the vuln was deliberately left unfixed. Do not count accepted-risk findings as remediated.

4. **Ignoring remaining open vulns on the same API.** If an API had 10 vulns and 1 was fixed, the risk score may not change because the other 9 still contribute. Always check the full vuln list for the API.

5. **Not including the 4 mandatory time filters for threatActivity.** Call `traceable-ai:get_threat_activity_timerange` before every threatActivity query.

6. **Using `API_ID` instead of `API_IDS` in threatActivity filters.** The plural form `API_IDS` is required.

7. **Timestamp arithmetic errors.** `CREATED_TIMESTAMP_MILLIS`, `CLOSED_TIMESTAMP_MILLIS`, and `LAST_SEEN_TIMESTAMP_MILLIS` are all epoch milliseconds. For "last 7 days": `current_time_ms - (7 * 24 * 60 * 60 * 1000)`.

8. **Not checking for reopened vulns after declaring success.** A vuln can be FIXED today and REOPENED tomorrow. For high-severity fixes, recommend a follow-up check 7 days after the fix.

9. **VulnerabilityV3 filter values must be strings.** Even for the `IN` operator: `value: "[\"CRITICAL\",\"HIGH\"]"`.

10. **Assuming zero threat activity means the fix worked.** The API may simply have no traffic. Check `numCalls` to confirm the API is receiving traffic.
