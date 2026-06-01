# Threat Investigation - Query Examples

This file contains the detailed step-by-step GraphQL queries for the 8 threat investigation workflows referenced in the parent [`SKILL.md`](../../SKILL.md). Each workflow is structured around a goal and a sequence of steps, each step pairing a GraphQL query with an interpretation guide.

## Contents

- [Workflow 1: Threat Landscape Overview](#workflow-1-threat-landscape-overview)
- [Workflow 2: Active Threat Investigation](#workflow-2-active-threat-investigation)
- [Workflow 3: Actor Investigation](#workflow-3-actor-investigation)
- [Workflow 4: API-Specific Threat Analysis](#workflow-4-api-specific-threat-analysis)
- [Workflow 5: Geographic Threat Analysis](#workflow-5-geographic-threat-analysis)
- [Workflow 6: IP Reputation Analysis](#workflow-6-ip-reputation-analysis)
- [Workflow 7: Correlation with Vulnerabilities](#workflow-7-correlation-with-vulnerabilities)
- [Workflow 8: Timeline Reconstruction](#workflow-8-timeline-reconstruction)

## Workflow 1: Threat Landscape Overview

**Goal**: Get a high-level picture of the current threat environment: threat count, severity distribution, and attack types.

**Step 1: Threat count by severity**

```graphql
query {
  threatActivity(limit: 10, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"}
  ], groupBy: [{key: SEVERITY_LEVEL}]) {
    total
    results {
      severity: selection(key: SEVERITY_LEVEL) { value }
      count: aggregation(key: ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

**Interpretation**: `total` gives the active threat activity count; grouped results break it down by severity. Focus on CRITICAL and HIGH first. If the total is large (thousands+), narrow subsequent queries with environment or service filters.

**Step 2: Threat count by type**

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"}
  ], groupBy: [{key: TYPE}]) {
    total
    results {
      type: selection(key: TYPE) { value }
      count: aggregation(key: ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

**Interpretation**: Shows the attack mix. Common patterns:
- Heavy SQL injection / XSS = classic web attacks, likely automated scanning
- Credential stuffing = account takeover attempts, check for exposed auth endpoints
- Data exfiltration = highest urgency, potential active breach
- Bot activity = scraping or automation abuse

**Step 3: Threat count by category**

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"}
  ], groupBy: [{key: CATEGORIES}]) {
    total
    results {
      category: selection(key: CATEGORIES) { value }
      count: aggregation(key: ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

**Step 4: Threats by environment**

```graphql
query {
  threatActivity(limit: 10, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"}
  ], groupBy: [{key: ENVIRONMENT}]) {
    total
    results {
      environment: selection(key: ENVIRONMENT) { value }
      count: aggregation(key: ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

**Interpretation**: Production threats are urgent. Staging/dev threats are often noise from testing. Always clarify which environment the user cares about.

**Step 5: Blocked vs unblocked breakdown**

```graphql
query {
  threatActivity(limit: 10, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"}
  ], groupBy: [{key: IS_BLOCKED}]) {
    total
    results {
      isBlocked: selection(key: IS_BLOCKED) { value }
      count: aggregation(key: ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

**Interpretation**: Unblocked threats represent the actual risk exposure. A high ratio of unblocked to blocked suggests gaps in enforcement policy.

## Workflow 2: Active Threat Investigation

**Goal**: Drill into specific active threats to understand their nature, targets, and actors.

**Step 1: List critical/high severity active threats**

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"},
    {key: SEVERITY_LEVEL, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}
  ], orderBy: [{key: LAST_SEEN_MILLIS, direction: DESC}]) {
    total
    results {
      id: selection(key: ID) { value }
      type: selection(key: TYPE) { value }
      behaviour: selection(key: BEHAVIOUR) { value }
      severityLevel: selection(key: SEVERITY_LEVEL) { value }
      confidenceLevel: selection(key: CONFIDENCE_LEVEL) { value }
      apiName: selection(key: API_NAME) { value }
      apiUri: selection(key: API_URI) { value }
      serviceName: selection(key: SERVICE_NAME) { value }
      environment: selection(key: ENVIRONMENT) { value }
      eventsCount: selection(key: EVENTS_COUNT) { value }
      isBlocked: selection(key: IS_BLOCKED) { value }
      actorEntityId: selection(key: ACTOR_ENTITY_ID) { value }
      startTime: selection(key: START_TIME_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value }
      ipAddresses: selection(key: USER_IP_ADDRESSES) { value }
      countries: selection(key: USER_COUNTRIES) { value }
    }
  }
}
```

**Interpretation**: Each result is a distinct threat activity. Key fields to assess:
- **eventsCount**: Higher counts mean sustained attacks, not one-off probes
- **isBlocked**: False means the attack traffic is reaching the application
- **confidenceLevel**: LOW confidence detections may be false positives. HIGH/CRITICAL confidence warrants immediate attention
- **startTime vs lastSeen**: The delta tells you how long the attack has been running
- **environment**: Confirm this is a production threat, not a test

**Step 2: Get threat details with API context**

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"},
    {key: SEVERITY_LEVEL, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}
  ], orderBy: [{key: SEVERITY_SCORE, direction: DESC}]) {
    total
    results {
      id: selection(key: ID) { value }
      type: selection(key: TYPE) { value }
      behaviour: selection(key: BEHAVIOUR) { value }
      severityLevel: selection(key: SEVERITY_LEVEL) { value }
      apiName: selection(key: API_NAME) { value }
      apiId: selection(key: API_ID) { value }
      apiIsExternal: selection(key: API_IS_EXTERNAL) { value }
      apiHasPii: selection(key: API_HAS_PII) { value }
      apiIsAuthenticated: selection(key: API_IS_AUTHENTICATED) { value }
      apiRiskCategory: selection(key: API_RISK_CATEGORY) { value }
      isAnyShadow: selection(key: ANY_API_IS_SHADOW) { value }
      sensitiveDataTypes: selection(key: SENSITIVE_DATA_TYPES) { value }
      eventsCount: selection(key: EVENTS_COUNT) { value }
      isBlocked: selection(key: IS_BLOCKED) { value }
    }
  }
}
```

**Interpretation**: API context fields reveal exposure severity:
- External API + not authenticated + has PII = highest-risk combination
- Shadow API under attack = unknown attack surface, highest urgency
- Sensitive data types involved = potential data breach implications
- API risk category already HIGH/CRITICAL = compound risk

**Step 3: Filter by specific threat type**

Replace `SQL_INJECTION` with the type of interest:

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"},
    {key: TYPE, operator: EQUALS, value: "SQL_INJECTION"}
  ], orderBy: [{key: LAST_SEEN_MILLIS, direction: DESC}]) {
    total
    results {
      id: selection(key: ID) { value }
      behaviour: selection(key: BEHAVIOUR) { value }
      severityLevel: selection(key: SEVERITY_LEVEL) { value }
      apiName: selection(key: API_NAME) { value }
      serviceName: selection(key: SERVICE_NAME) { value }
      actorEntityId: selection(key: ACTOR_ENTITY_ID) { value }
      eventsCount: selection(key: EVENTS_COUNT) { value }
      isBlocked: selection(key: IS_BLOCKED) { value }
      ipAddresses: selection(key: USER_IP_ADDRESSES) { value }
      startTime: selection(key: START_TIME_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value }
    }
  }
}
```

## Workflow 3: Actor Investigation

**Goal**: Identify and profile suspicious or malicious actors: who they are, where they originate, and what they are doing.

**Step 1: List malicious actors**

```graphql
query {
  entities(scope: "ACTOR", between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-12-31T23:59:59.000Z"},
    filterBy: [{keyExpression: {key: "status"}, operator: EQUALS, value: "MALICIOUS", type: ATTRIBUTE}],
    orderBy: [{direction: DESC, keyExpression: {key: "score"}}],
    limit: 20) {
    total
    results {
      id
      actorId: attribute(expression: {key: "actorId"})
      actorIdType: attribute(expression: {key: "actorIdType"})
      score: attribute(expression: {key: "score"})
      scoreCategory: attribute(expression: {key: "scoreCategory"})
      status: attribute(expression: {key: "status"})
      country: attribute(expression: {key: "country"})
      ipAddress: attribute(expression: {key: "ipAddress"})
      ipAddresses: attribute(expression: {key: "ipAddresses"})
      mostSuspiciousIp: attribute(expression: {key: "mostSuspiciousIp"})
      mostSuspiciousIpReputation: attribute(expression: {key: "mostSuspiciousIpReputation"})
      mostSuspiciousIpReputationLevel: attribute(expression: {key: "mostSuspiciousIpReputationLevel"})
      environment: attribute(expression: {key: "environment"})
    }
  }
}
```

**Interpretation**: Malicious actors are definitively classified by behavior. High scores (closer to 100) indicate more severe or persistent threats. The `actorIdType` tells you how the actor is identified. IP-based actors are less attributable than user-ID-based actors.

**Step 2: List suspicious actors (potential threats not yet confirmed)**

```graphql
query {
  entities(scope: "ACTOR", between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-12-31T23:59:59.000Z"},
    filterBy: [{keyExpression: {key: "status"}, operator: EQUALS, value: "SUSPICIOUS", type: ATTRIBUTE}],
    orderBy: [{direction: DESC, keyExpression: {key: "score"}}],
    limit: 20) {
    total
    results {
      id
      actorId: attribute(expression: {key: "actorId"})
      actorIdType: attribute(expression: {key: "actorIdType"})
      score: attribute(expression: {key: "score"})
      scoreCategory: attribute(expression: {key: "scoreCategory"})
      status: attribute(expression: {key: "status"})
      country: attribute(expression: {key: "country"})
      ipAddress: attribute(expression: {key: "ipAddress"})
      mostSuspiciousIp: attribute(expression: {key: "mostSuspiciousIp"})
      mostSuspiciousIpReputation: attribute(expression: {key: "mostSuspiciousIpReputation"})
      environment: attribute(expression: {key: "environment"})
    }
  }
}
```

**Step 3: Get threat activities for a specific actor**

Use the actor's entity ID from Step 1 or 2:

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: ACTOR_ENTITY_ID, operator: EQUALS, value: "<actor-entity-id>"}
  ], orderBy: [{key: LAST_SEEN_MILLIS, direction: DESC}]) {
    total
    results {
      id: selection(key: ID) { value }
      type: selection(key: TYPE) { value }
      behaviour: selection(key: BEHAVIOUR) { value }
      severityLevel: selection(key: SEVERITY_LEVEL) { value }
      apiName: selection(key: API_NAME) { value }
      apiUri: selection(key: API_URI) { value }
      serviceName: selection(key: SERVICE_NAME) { value }
      eventsCount: selection(key: EVENTS_COUNT) { value }
      isBlocked: selection(key: IS_BLOCKED) { value }
      startTime: selection(key: START_TIME_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value }
    }
  }
}
```

**Interpretation**: Shows all activity for one actor. Look for patterns:
- Hitting multiple APIs = reconnaissance or broad scanning
- Focused on one API with many events = targeted attack
- Multiple behavior types = sophisticated attacker trying different vectors
- Activities spanning a long time range = persistent threat

**Step 4: Actors grouped by country**

```graphql
query {
  entities(scope: "ACTOR", between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-12-31T23:59:59.000Z"},
    filterBy: [{keyExpression: {key: "status"}, operator: IN, value: "[\"SUSPICIOUS\",\"MALICIOUS\"]", type: ATTRIBUTE}],
    groupBy: [{keyExpression: {key: "country"}}],
    limit: 20) {
    total
    results {
      country: attribute(expression: {key: "country"})
    }
  }
}
```

Note: Actor groupBy support may vary. If groupBy is unsupported for ACTOR entities, fetch actors and aggregate client-side, or use threatActivity grouping (see Workflow 5).

## Workflow 4: API-Specific Threat Analysis

**Goal**: Understand the threat profile of a specific API endpoint or set of APIs.

**Step 1: Threats targeting a specific API**

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: API_ID, operator: EQUALS, value: "<api-id>"}
  ], orderBy: [{key: LAST_SEEN_MILLIS, direction: DESC}]) {
    total
    results {
      id: selection(key: ID) { value }
      type: selection(key: TYPE) { value }
      behaviour: selection(key: BEHAVIOUR) { value }
      severityLevel: selection(key: SEVERITY_LEVEL) { value }
      confidenceLevel: selection(key: CONFIDENCE_LEVEL) { value }
      actorEntityId: selection(key: ACTOR_ENTITY_ID) { value }
      eventsCount: selection(key: EVENTS_COUNT) { value }
      isBlocked: selection(key: IS_BLOCKED) { value }
      ipAddresses: selection(key: USER_IP_ADDRESSES) { value }
      countries: selection(key: USER_COUNTRIES) { value }
      startTime: selection(key: START_TIME_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value }
    }
  }
}
```

**Step 2: Threat types targeting this API (grouped)**

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: API_ID, operator: EQUALS, value: "<api-id>"}
  ], groupBy: [{key: TYPE}]) {
    total
    results {
      type: selection(key: TYPE) { value }
      count: aggregation(key: ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

**Step 3: Get the API's security context**

Use `apiInsightByApiId` to understand the API's risk profile alongside the threats:

```graphql
query {
  apiInsightByApiId(id: "<api-id>") {
    riskScore
    scoreCategory
    isLearnt
    summary
    numExecutions
    numUniqueIps
    numUniqueUsers
    totalParams
    numSensitiveLearntParams
    requestSensitiveParams { results { type dataTypeId count dataSetNames } }
    responseSensitiveParams { results { type dataTypeId count dataSetNames } }
    apiRiskData {
      apiRiskScore
      apiRiskScoreCategory
      riskImpactFactors
      riskLikelihoodFactors
    }
  }
}
```

**Interpretation**: Combine threat data with API insight:
- High risk score + active threats = confirmed high-priority issue
- Sensitive params in request/response + active data exfiltration threat = potential breach
- Many unique IPs + attack traffic = distributed attack (botnet or coordinated)
- Not yet learnt = Traceable's behavioral model is still building; detections may have lower confidence

**Step 4: Most targeted APIs**

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"}
  ], groupBy: [{key: API_ID}]) {
    total
    results {
      apiId: selection(key: API_ID) { value }
      apiName: selection(key: API_NAME) { value }
      count: aggregation(key: ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

**Step 5: Most targeted services**

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"}
  ], groupBy: [{key: SERVICE_ID}]) {
    total
    results {
      serviceId: selection(key: SERVICE_ID) { value }
      serviceName: selection(key: SERVICE_NAME) { value }
      count: aggregation(key: ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

## Workflow 5: Geographic Threat Analysis

**Goal**: Understand where attacks originate geographically.

**Step 1: Threat activities by country**

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"}
  ], groupBy: [{key: USER_COUNTRIES}]) {
    total
    results {
      country: selection(key: USER_COUNTRIES) { value }
      count: aggregation(key: ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

Note: USER_COUNTRIES is array-valued (an actor can span multiple countries via different IPs). GroupBy on array fields may produce per-element results.

**Step 2: Threats from a specific country**

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"},
    {key: USER_COUNTRIES, operator: EQUALS, value: "<country-name>"}
  ], orderBy: [{key: SEVERITY_SCORE, direction: DESC}]) {
    total
    results {
      id: selection(key: ID) { value }
      type: selection(key: TYPE) { value }
      behaviour: selection(key: BEHAVIOUR) { value }
      severityLevel: selection(key: SEVERITY_LEVEL) { value }
      apiName: selection(key: API_NAME) { value }
      actorEntityId: selection(key: ACTOR_ENTITY_ID) { value }
      eventsCount: selection(key: EVENTS_COUNT) { value }
      ipAddresses: selection(key: USER_IP_ADDRESSES) { value }
    }
  }
}
```

**Step 3: Malicious actors from a specific country**

```graphql
query {
  entities(scope: "ACTOR", between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-12-31T23:59:59.000Z"},
    filterBy: [
      {keyExpression: {key: "status"}, operator: IN, value: "[\"SUSPICIOUS\",\"MALICIOUS\"]", type: ATTRIBUTE},
      {keyExpression: {key: "country"}, operator: EQUALS, value: "<country-name>", type: ATTRIBUTE}
    ],
    orderBy: [{direction: DESC, keyExpression: {key: "score"}}],
    limit: 20) {
    total
    results {
      id
      actorId: attribute(expression: {key: "actorId"})
      score: attribute(expression: {key: "score"})
      scoreCategory: attribute(expression: {key: "scoreCategory"})
      status: attribute(expression: {key: "status"})
      ipAddress: attribute(expression: {key: "ipAddress"})
      mostSuspiciousIp: attribute(expression: {key: "mostSuspiciousIp"})
      mostSuspiciousIpReputation: attribute(expression: {key: "mostSuspiciousIpReputation"})
    }
  }
}
```

**Interpretation**: Geographic clustering of attacks may indicate:
- Targeted campaigns from specific nation-states
- Botnets concentrated in certain regions
- VPN/proxy usage if countries don't match expected user demographics
- Opportunities for region-based blocking policies

## Workflow 6: IP Reputation Analysis

**Goal**: Assess the reputation and risk profile of IPs involved in threat activity.

**Step 1: Threats by IP reputation level**

```graphql
query {
  threatActivity(limit: 10, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"}
  ], groupBy: [{key: IP_REPUTATION_LEVELS}]) {
    total
    results {
      reputationLevel: selection(key: IP_REPUTATION_LEVELS) { value }
      count: aggregation(key: ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

**Step 2: Threats by IP type**

```graphql
query {
  threatActivity(limit: 10, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"}
  ], groupBy: [{key: IP_TYPES}]) {
    total
    results {
      ipType: selection(key: IP_TYPES) { value }
      count: aggregation(key: ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

**Interpretation**: IP types reveal the infrastructure behind attacks:
- **Datacenter/hosting** IPs = likely automated attacks, bots, or scanners
- **Residential** IPs = could be compromised home devices (botnet) or real users
- **Tor exit nodes** = anonymized traffic, often malicious intent
- **VPN/proxy** IPs = hiding true origin

**Step 3: Threats from external IPs**

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"},
    {key: HAS_EXTERNAL_IP, operator: EQUALS, value: "true"}
  ], orderBy: [{key: SEVERITY_SCORE, direction: DESC}]) {
    total
    results {
      id: selection(key: ID) { value }
      type: selection(key: TYPE) { value }
      severityLevel: selection(key: SEVERITY_LEVEL) { value }
      apiName: selection(key: API_NAME) { value }
      ipAddresses: selection(key: USER_IP_ADDRESSES) { value }
      ipReputationLevels: selection(key: IP_REPUTATION_LEVELS) { value }
      ipAsns: selection(key: IP_ASNS) { value }
      ipOrganisations: selection(key: IP_ORGANISATIONS) { value }
      ipAbuseVelocities: selection(key: IP_ABUSE_VELOCITIES) { value }
      eventsCount: selection(key: EVENTS_COUNT) { value }
      isBlocked: selection(key: IS_BLOCKED) { value }
    }
  }
}
```

**Interpretation**: IP enrichment fields provide threat intelligence context:
- **IP_ASNS**: The autonomous system number. Identifies the hosting provider or ISP
- **IP_ORGANISATIONS**: The organization owning the IP range
- **IP_ABUSE_VELOCITIES**: How frequently the IP has been reported for abuse (HIGH = known bad actor)
- Combine ASN + organization + abuse velocity for a complete IP risk profile

**Step 4: Investigate a specific IP address via actor lookup**

```graphql
query {
  entities(scope: "ACTOR", between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-12-31T23:59:59.000Z"},
    filterBy: [{keyExpression: {key: "ipAddress"}, operator: EQUALS, value: "<ip-address>", type: ATTRIBUTE}],
    limit: 10) {
    total
    results {
      id
      actorId: attribute(expression: {key: "actorId"})
      actorIdType: attribute(expression: {key: "actorIdType"})
      score: attribute(expression: {key: "score"})
      scoreCategory: attribute(expression: {key: "scoreCategory"})
      status: attribute(expression: {key: "status"})
      country: attribute(expression: {key: "country"})
      city: attribute(expression: {key: "city"})
      ipAddresses: attribute(expression: {key: "ipAddresses"})
      mostSuspiciousIp: attribute(expression: {key: "mostSuspiciousIp"})
      mostSuspiciousIpReputation: attribute(expression: {key: "mostSuspiciousIpReputation"})
      mostSuspiciousIpReputationLevel: attribute(expression: {key: "mostSuspiciousIpReputationLevel"})
      mostSuspiciousIpCategories: attribute(expression: {key: "mostSuspiciousIpCategories"})
      mostSuspiciousIpConnectionType: attribute(expression: {key: "mostSuspiciousIpConnectionType"})
      mostSuspiciousIpAbuseVelocity: attribute(expression: {key: "mostSuspiciousIpAbuseVelocity"})
      hasIpExternal: attribute(expression: {key: "hasIpExternal"})
    }
  }
}
```

Then use the actor's entity ID to pull threat activities (see Workflow 3, Step 3).

## Workflow 7: Correlation with Vulnerabilities

**Goal**: Determine whether APIs under active attack also have known vulnerabilities - the most dangerous combination.

**Step 1: Identify the most-attacked APIs**

```graphql
query {
  threatActivity(limit: 10, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"},
    {key: SEVERITY_LEVEL, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}
  ], groupBy: [{key: API_ID}]) {
    total
    results {
      apiId: selection(key: API_ID) { value }
      apiName: selection(key: API_NAME) { value }
      count: aggregation(key: ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

**Step 2: For each attacked API, check for open vulnerabilities**

```graphql
query {
  vulnerabilitiesV3(limit: 20, filter: {
    logicalFilter: {
      operator: AND
      filters: [
        {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}},
        {relationalFilter: {key: ENTITY_ID, operator: EQUALS, value: "<api-id>"}},
        {relationalFilter: {key: SEVERITY, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}}
      ]
    }
  }) {
    total
    count
    results {
      vulnId: selection(key: VULNERABILITY_ID) { value }
      title: selection(key: VULNERABILITY_TITLE) { value }
      severity: selection(key: SEVERITY) { value }
      category: selection(key: VULNERABILITY_CATEGORY) { value }
      description: selection(key: DESCRIPTION) { value }
      owasp: selection(key: OWASP) { value }
      owaspApi: selection(key: OWASP_API_TOP10) { value }
      cwe: selection(key: CWE) { value }
    }
  }
}
```

**Step 3: Check if the threat type matches the vulnerability type**

Dangerous matches:
- SQL injection threat activity + SQL injection vulnerability on the same API = active exploitation likely
- Authentication attack + authentication vulnerability = account takeover risk
- SSRF threat activity + SSRF vulnerability = lateral movement risk
- Data exfiltration + API exposes PII without authentication = data breach in progress

When a threat type matches a vulnerability category on the same API, escalate immediately:
1. The attacker is probing a known weakness
2. The vulnerability may already be exploited
3. Remediation priority must be elevated to the highest level

**Step 4: Get the API's full risk context**

```graphql
query {
  apiInsightByApiId(id: "<api-id>") {
    riskScore
    scoreCategory
    isLearnt
    summary
    numExecutions
    numUniqueIps
    apiRiskData {
      apiRiskScore
      apiRiskScoreCategory
      riskImpactFactors
      riskLikelihoodFactors
    }
    requestSensitiveParams { results { type dataTypeId count dataSetNames } }
    responseSensitiveParams { results { type dataTypeId count dataSetNames } }
  }
}
```

## Workflow 8: Timeline Reconstruction

**Goal**: Build a chronological view of threat activity: when attacks started, how they evolved, and whether they remain active.

**Step 1: Recent threat activities ordered by time**

```graphql
query {
  threatActivity(limit: 30, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"}
  ], orderBy: [{key: LAST_SEEN_MILLIS, direction: DESC}]) {
    total
    results {
      id: selection(key: ID) { value }
      type: selection(key: TYPE) { value }
      behaviour: selection(key: BEHAVIOUR) { value }
      severityLevel: selection(key: SEVERITY_LEVEL) { value }
      apiName: selection(key: API_NAME) { value }
      actorEntityId: selection(key: ACTOR_ENTITY_ID) { value }
      eventsCount: selection(key: EVENTS_COUNT) { value }
      isBlocked: selection(key: IS_BLOCKED) { value }
      startTime: selection(key: START_TIME_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value }
    }
  }
}
```

**Interpretation**: Convert `START_TIME_MILLIS` and `LAST_SEEN_MILLIS` from epoch milliseconds to human-readable timestamps. The delta between start and last seen shows attack duration. Group by actor to check if one actor drives multiple activities.

**Step 2: Oldest active threats (persistent threats)**

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"}
  ], orderBy: [{key: START_TIME_MILLIS, direction: ASC}]) {
    total
    results {
      id: selection(key: ID) { value }
      type: selection(key: TYPE) { value }
      behaviour: selection(key: BEHAVIOUR) { value }
      severityLevel: selection(key: SEVERITY_LEVEL) { value }
      apiName: selection(key: API_NAME) { value }
      actorEntityId: selection(key: ACTOR_ENTITY_ID) { value }
      eventsCount: selection(key: EVENTS_COUNT) { value }
      startTime: selection(key: START_TIME_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value }
    }
  }
}
```

**Interpretation**: The oldest active threats are the most persistent. They may indicate:
- Advanced persistent threats (APTs) conducting long-term reconnaissance
- Automated scanners that have not been blocked
- Low-severity background noise that has been deprioritized

**Step 3: Reconstruct a specific actor's timeline**

```graphql
query {
  threatActivity(limit: 50, filterBy: [
    {key: ACTOR_ENTITY_ID, operator: EQUALS, value: "<actor-entity-id>"}
  ], orderBy: [{key: START_TIME_MILLIS, direction: ASC}]) {
    total
    results {
      id: selection(key: ID) { value }
      type: selection(key: TYPE) { value }
      behaviour: selection(key: BEHAVIOUR) { value }
      severityLevel: selection(key: SEVERITY_LEVEL) { value }
      apiName: selection(key: API_NAME) { value }
      eventsCount: selection(key: EVENTS_COUNT) { value }
      isBlocked: selection(key: IS_BLOCKED) { value }
      startTime: selection(key: START_TIME_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value }
    }
  }
}
```

**Interpretation**: The actor's timeline reveals attack methodology:
- **Reconnaissance phase**: Low-severity probes across many APIs early in the timeline
- **Targeting phase**: Focusing on specific APIs with higher-severity techniques
- **Exploitation phase**: Sustained high-severity activity against a specific endpoint
- **Escalation**: Moving from one API/service to another (lateral movement)

See also: [parent SKILL.md](../../SKILL.md)
