# Incident Response - Query Examples

Detailed GraphQL queries for each phase of the incident response workflow defined in the parent [`SKILL.md`](../../SKILL.md).

## Contents

- [Phase 1: IDENTIFY](#phase-1-identify)
  - [Query 1A: Critical and high-severity threat activities (last 24h)](#query-1a-critical-and-high-severity-threat-activities-last-24h)
  - [Query 1B: Threat activities for a known threat type](#query-1b-threat-activities-for-a-known-threat-type)
  - [Query 1C: Threat activity for a known actor or IP](#query-1c-threat-activity-for-a-known-actor-or-ip)
- [Phase 2: SCOPE](#phase-2-scope)
  - [Query 2A: Affected APIs with risk and data context](#query-2a-affected-apis-with-risk-and-data-context)
  - [Query 2B: Affected services (grouped view)](#query-2b-affected-services-grouped-view)
- [Phase 3: CONTAIN](#phase-3-contain)
  - [Query 3A: Unblocked threats on external APIs](#query-3a-unblocked-threats-on-external-apis)
  - [Query 3B: Shadow APIs in the blast radius](#query-3b-shadow-apis-in-the-blast-radius)
- [Phase 4: EVIDENCE](#phase-4-evidence)
  - [Step 4A: Sample spans for affected APIs](#step-4a-sample-spans-for-affected-apis)
  - [Step 4B: Actor entity details](#step-4b-actor-entity-details)
  - [Step 4C: Vulnerability overlap on attacked APIs](#step-4c-vulnerability-overlap-on-attacked-apis)
- [Phase 5: CORRELATE](#phase-5-correlate)
  - [Query 5A: All threat activities by the incident actor](#query-5a-all-threat-activities-by-the-incident-actor)
  - [Query 5B: Resolve an IP address to actor entities](#query-5b-resolve-an-ip-address-to-actor-entities)
  - [Query 5C: Other actors from the same country/ASN](#query-5c-other-actors-from-the-same-countryasn)

## Phase 1: IDENTIFY

### Query 1A: Critical and high-severity threat activities (last 24h)

```graphql
query {
  threatActivity(limit: 30, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"},
    {key: SEVERITY_LEVEL, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}
  ], orderBy: [{key: LAST_SEEN_MILLIS, direction: DESC}]) {
    total
    results {
      id: selection(key: ID) { value type }
      type: selection(key: TYPE) { value type }
      behaviour: selection(key: BEHAVIOUR) { value type }
      severityLevel: selection(key: SEVERITY_LEVEL) { value type }
      confidenceLevel: selection(key: CONFIDENCE_LEVEL) { value type }
      apiName: selection(key: API_NAME) { value type }
      apiUri: selection(key: API_URI) { value type }
      apiId: selection(key: API_ID) { value type }
      serviceName: selection(key: SERVICE_NAME) { value type }
      serviceId: selection(key: SERVICE_ID) { value type }
      environment: selection(key: ENVIRONMENT) { value type }
      eventsCount: selection(key: EVENTS_COUNT) { value type }
      isBlocked: selection(key: IS_BLOCKED) { value type }
      actorEntityId: selection(key: ACTOR_ENTITY_ID) { value type }
      startTime: selection(key: START_TIME_MILLIS) { value type }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value type }
      ipAddresses: selection(key: USER_IP_ADDRESSES) { value type }
      countries: selection(key: USER_COUNTRIES) { value type }
    }
  }
}
```

**Triage the results**: Focus on unblocked (`isBlocked: false`) activities first. Convert `START_TIME_MILLIS` and `LAST_SEEN_MILLIS` from epoch milliseconds to human-readable timestamps. Activities with high event counts and recent `lastSeen` timestamps are ongoing.

### Query 1B: Threat activities for a known threat type

If the user reports a specific attack type (e.g., "We're seeing SQL injection"), narrow immediately:

```graphql
query {
  threatActivity(limit: 30, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"},
    {key: TYPE, operator: EQUALS, value: "SQL_INJECTION"}
  ], orderBy: [{key: LAST_SEEN_MILLIS, direction: DESC}]) {
    total
    results {
      id: selection(key: ID) { value type }
      type: selection(key: TYPE) { value type }
      behaviour: selection(key: BEHAVIOUR) { value type }
      severityLevel: selection(key: SEVERITY_LEVEL) { value type }
      confidenceLevel: selection(key: CONFIDENCE_LEVEL) { value type }
      apiName: selection(key: API_NAME) { value type }
      apiId: selection(key: API_ID) { value type }
      serviceName: selection(key: SERVICE_NAME) { value type }
      eventsCount: selection(key: EVENTS_COUNT) { value type }
      isBlocked: selection(key: IS_BLOCKED) { value type }
      actorEntityId: selection(key: ACTOR_ENTITY_ID) { value type }
      startTime: selection(key: START_TIME_MILLIS) { value type }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value type }
      ipAddresses: selection(key: USER_IP_ADDRESSES) { value type }
    }
  }
}
```

Replace `SQL_INJECTION` with the reported type. Common incident types: `SQL_INJECTION`, `XSS`, `SSRF`, `CREDENTIAL_STUFFING`, `DATA_EXFILTRATION`, `BRUTE_FORCE`, `API_ABUSE`.

### Query 1C: Threat activity for a known actor or IP

```graphql
query {
  threatActivity(limit: 30, filterBy: [
    {key: ACTOR_ENTITY_ID, operator: EQUALS, value: "<actor-entity-id>"}
  ], orderBy: [{key: LAST_SEEN_MILLIS, direction: DESC}]) {
    total
    results {
      id: selection(key: ID) { value type }
      type: selection(key: TYPE) { value type }
      behaviour: selection(key: BEHAVIOUR) { value type }
      severityLevel: selection(key: SEVERITY_LEVEL) { value type }
      apiName: selection(key: API_NAME) { value type }
      apiId: selection(key: API_ID) { value type }
      apiUri: selection(key: API_URI) { value type }
      serviceName: selection(key: SERVICE_NAME) { value type }
      environment: selection(key: ENVIRONMENT) { value type }
      eventsCount: selection(key: EVENTS_COUNT) { value type }
      isBlocked: selection(key: IS_BLOCKED) { value type }
      startTime: selection(key: START_TIME_MILLIS) { value type }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value type }
    }
  }
}
```

## Phase 2: SCOPE

### Query 2A: Affected APIs with risk and data context

For each unique `apiId` from Phase 1, retrieve the API's security profile:

```graphql
query {
  entities(
    scope: "API",
    between: {startTime: "{{start}}", endTime: "{{end}}"},
    filterBy: [
      {keyExpression: {key: "id"}, operator: IN, value: "[\"<api-id-1>\",\"<api-id-2>\"]", type: ATTRIBUTE},
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE}
    ],
    limit: 50,
    includeInactive: true
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      httpMethod: attribute(expression: {key: "httpMethod"})
      httpUrl: attribute(expression: {key: "httpUrl"})
      serviceName: attribute(expression: {key: "serviceName"})
      serviceId: attribute(expression: {key: "serviceId"})
      domainName: attribute(expression: {key: "domainName"})
      environment: attribute(expression: {key: "environment"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      isShadow: attribute(expression: {key: "isShadow"})
      hasPii: attribute(expression: {key: "hasPii"})
      isEncrypted: attribute(expression: {key: "isEncrypted"})
      authTypes: attribute(expression: {key: "authTypes"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      dataTypeIds: attribute(expression: {key: "dataTypeIds"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      threatScore: metric(expression: {key: "threatScore"}) { sum { value } }
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      actorCount: metric(expression: {key: "actorCount"}) { sum { value } }
      errorCount: metric(expression: {key: "errorCount"}) { sum { value } }
    }
  }
}
```

**Flag high-impact combinations**:
- `isExternal: true` + `isAuthenticated: false` + `hasPii: true` = critical data exposure risk
- `isShadow: true` = undocumented API under attack, likely unmonitored
- `isEncrypted: false` = data in transit is visible to network observers

### Query 2B: Affected services (grouped view)

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"},
    {key: SEVERITY_LEVEL, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}
  ], groupBy: [{key: SERVICE_ID}]) {
    total
    results {
      serviceId: selection(key: SERVICE_ID) { value type }
      serviceName: selection(key: SERVICE_NAME) { value type }
      count: aggregation(key: ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

For each affected API that handles PII, use `traceable-ai:get_api_insights_for_api_id` MCP tool for full data exposure details.

## Phase 3: CONTAIN

### Query 3A: Unblocked threats on external APIs

```graphql
query {
  threatActivity(limit: 30, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"},
    {key: IS_BLOCKED, operator: EQUALS, value: "false"},
    {key: API_IS_EXTERNAL, operator: EQUALS, value: "true"},
    {key: SEVERITY_LEVEL, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}
  ], orderBy: [{key: SEVERITY_SCORE, direction: DESC}]) {
    total
    results {
      id: selection(key: ID) { value type }
      type: selection(key: TYPE) { value type }
      behaviour: selection(key: BEHAVIOUR) { value type }
      severityLevel: selection(key: SEVERITY_LEVEL) { value type }
      apiName: selection(key: API_NAME) { value type }
      apiId: selection(key: API_ID) { value type }
      apiIsAuthenticated: selection(key: API_IS_AUTHENTICATED) { value type }
      apiHasPii: selection(key: API_HAS_PII) { value type }
      apiRiskCategory: selection(key: API_RISK_CATEGORY) { value type }
      sensitiveDataTypes: selection(key: SENSITIVE_DATA_TYPES) { value type }
      eventsCount: selection(key: EVENTS_COUNT) { value type }
      actorEntityId: selection(key: ACTOR_ENTITY_ID) { value type }
      ipAddresses: selection(key: USER_IP_ADDRESSES) { value type }
      startTime: selection(key: START_TIME_MILLIS) { value type }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value type }
    }
  }
}
```

**Containment priority order**:

1. **Immediate**: External + unauthenticated + PII + unblocked + CRITICAL severity
2. **Urgent**: External + unblocked + HIGH severity (with or without PII)
3. **High**: Internal APIs with unblocked CRITICAL threats
4. **Monitor**: Blocked threats (detection is working, but verify blocking is consistent)

### Query 3B: Shadow APIs in the blast radius

```graphql
query {
  threatActivity(limit: 20, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"},
    {key: ANY_API_IS_SHADOW, operator: EQUALS, value: "true"}
  ], orderBy: [{key: SEVERITY_SCORE, direction: DESC}]) {
    total
    results {
      id: selection(key: ID) { value type }
      type: selection(key: TYPE) { value type }
      severityLevel: selection(key: SEVERITY_LEVEL) { value type }
      apiName: selection(key: API_NAME) { value type }
      apiId: selection(key: API_ID) { value type }
      serviceName: selection(key: SERVICE_NAME) { value type }
      eventsCount: selection(key: EVENTS_COUNT) { value type }
      isBlocked: selection(key: IS_BLOCKED) { value type }
    }
  }
}
```

## Phase 4: EVIDENCE

### Step 4A: Sample spans for affected APIs

Use `traceable-ai:get_sample_spans_for_api_id` MCP tool for each affected API. Look for:
- Injection payloads in request parameters or body
- Unusual User-Agent strings (automated tooling, scanners)
- Authentication tokens being reused across different IPs
- Response bodies containing error details, stack traces, or internal data
- Status codes: 200 on a known attack vector suggests successful exploitation

### Step 4B: Actor entity details

```graphql
query {
  entities(
    scope: "ACTOR",
    between: {startTime: "{{start}}", endTime: "{{end}}"},
    filterBy: [{keyExpression: {key: "id"}, operator: EQUALS, value: "<actor-entity-id>", type: ATTRIBUTE}],
    limit: 1,
    includeInactive: true
  ) {
    results {
      id
      actorId: attribute(expression: {key: "actorId"})
      actorIdType: attribute(expression: {key: "actorIdType"})
      score: attribute(expression: {key: "score"})
      scoreCategory: attribute(expression: {key: "scoreCategory"})
      status: attribute(expression: {key: "status"})
      country: attribute(expression: {key: "country"})
      city: attribute(expression: {key: "city"})
      ipAddress: attribute(expression: {key: "ipAddress"})
      ipAddresses: attribute(expression: {key: "ipAddresses"})
      mostSuspiciousIp: attribute(expression: {key: "mostSuspiciousIp"})
      mostSuspiciousIpReputation: attribute(expression: {key: "mostSuspiciousIpReputation"})
      mostSuspiciousIpReputationLevel: attribute(expression: {key: "mostSuspiciousIpReputationLevel"})
      mostSuspiciousIpCategories: attribute(expression: {key: "mostSuspiciousIpCategories"})
      mostSuspiciousIpConnectionType: attribute(expression: {key: "mostSuspiciousIpConnectionType"})
      mostSuspiciousIpAbuseVelocity: attribute(expression: {key: "mostSuspiciousIpAbuseVelocity"})
      hasIpExternal: attribute(expression: {key: "hasIpExternal"})
      environment: attribute(expression: {key: "environment"})
    }
  }
}
```

### Step 4C: Vulnerability overlap on attacked APIs

```graphql
query {
  vulnerabilitiesV3(
    limit: 30,
    filter: {
      logicalFilter: {
        operator: AND,
        filters: [
          {relationalFilter: {key: STATUS, operator: IN, value: "[\"VULNERABILITY_STATUS_OPEN\",\"VULNERABILITY_STATUS_REOPENED\"]"}},
          {relationalFilter: {key: ENTITY_ID, operator: IN, value: "[\"<api-id-1>\",\"<api-id-2>\"]"}},
          {relationalFilter: {key: SEVERITY, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}}
        ]
      }
    }
  ) {
    total
    results {
      vulnId: selection(key: VULNERABILITY_ID) { value }
      title: selection(key: VULNERABILITY_TITLE) { value }
      severity: selection(key: SEVERITY) { value }
      category: selection(key: VULNERABILITY_CATEGORY) { value }
      subCategory: selection(key: VULNERABILITY_SUB_CATEGORY) { value }
      description: selection(key: DESCRIPTION) { value }
      cwe: selection(key: CWE) { value }
      cve: selection(key: CVE) { value }
      cvssScore: selection(key: CVSS_SCORE) { value }
      owaspApiTop10: selection(key: OWASP_API_TOP10) { value }
      affectedPath: selection(key: AFFECTED_SPAN_PATH) { value }
      apiIsExternal: selection(key: API_IS_EXTERNAL) { value }
      apiIsAuthenticated: selection(key: API_IS_AUTHENTICATED) { value }
      apiHasSensitiveData: selection(key: API_HAS_SENSITIVE_DATA) { value }
      created: selection(key: CREATED_TIMESTAMP_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_TIMESTAMP_MILLIS) { value }
    }
  }
}
```

**Escalation rule**: If a threat activity type matches a vulnerability category on the same API (e.g., SQL injection threat + SQL injection vulnerability), treat this as confirmed exploitation until proven otherwise.

## Phase 5: CORRELATE

### Query 5A: All threat activities by the incident actor

```graphql
query {
  threatActivity(limit: 50, filterBy: [
    {key: ACTOR_ENTITY_ID, operator: EQUALS, value: "<actor-entity-id>"}
  ], orderBy: [{key: START_TIME_MILLIS, direction: ASC}]) {
    total
    results {
      id: selection(key: ID) { value type }
      type: selection(key: TYPE) { value type }
      behaviour: selection(key: BEHAVIOUR) { value type }
      severityLevel: selection(key: SEVERITY_LEVEL) { value type }
      apiName: selection(key: API_NAME) { value type }
      apiId: selection(key: API_ID) { value type }
      apiUri: selection(key: API_URI) { value type }
      serviceName: selection(key: SERVICE_NAME) { value type }
      environment: selection(key: ENVIRONMENT) { value type }
      eventsCount: selection(key: EVENTS_COUNT) { value type }
      isBlocked: selection(key: IS_BLOCKED) { value type }
      startTime: selection(key: START_TIME_MILLIS) { value type }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value type }
      ipAddresses: selection(key: USER_IP_ADDRESSES) { value type }
      countries: selection(key: USER_COUNTRIES) { value type }
    }
  }
}
```

**Pattern analysis** (ordered chronologically):
- **Reconnaissance**: Low-severity probes across many APIs early in the timeline
- **Targeting**: Focus narrows to specific APIs with higher-severity techniques
- **Exploitation**: Sustained high-severity activity against one endpoint
- **Lateral movement**: Shifting from one API/service to another after initial access
- **Data exfiltration**: High-volume reads from data-bearing APIs late in the timeline

### Query 5B: Resolve an IP address to actor entities

```graphql
query {
  entities(
    scope: "ACTOR",
    between: {startTime: "{{start}}", endTime: "{{end}}"},
    filterBy: [{keyExpression: {key: "ipAddress"}, operator: EQUALS, value: "<ip-address>", type: ATTRIBUTE}],
    limit: 10,
    includeInactive: true
  ) {
    total
    results {
      id
      actorId: attribute(expression: {key: "actorId"})
      actorIdType: attribute(expression: {key: "actorIdType"})
      score: attribute(expression: {key: "score"})
      scoreCategory: attribute(expression: {key: "scoreCategory"})
      status: attribute(expression: {key: "status"})
      country: attribute(expression: {key: "country"})
      ipAddresses: attribute(expression: {key: "ipAddresses"})
      mostSuspiciousIp: attribute(expression: {key: "mostSuspiciousIp"})
      mostSuspiciousIpReputation: attribute(expression: {key: "mostSuspiciousIpReputation"})
      mostSuspiciousIpReputationLevel: attribute(expression: {key: "mostSuspiciousIpReputationLevel"})
      hasIpExternal: attribute(expression: {key: "hasIpExternal"})
    }
  }
}
```

### Query 5C: Other actors from the same country/ASN

```graphql
query {
  entities(
    scope: "ACTOR",
    between: {startTime: "{{start}}", endTime: "{{end}}"},
    filterBy: [
      {keyExpression: {key: "status"}, operator: IN, value: "[\"SUSPICIOUS\",\"MALICIOUS\"]", type: ATTRIBUTE},
      {keyExpression: {key: "country"}, operator: EQUALS, value: "<country>", type: ATTRIBUTE}
    ],
    orderBy: [{direction: DESC, keyExpression: {key: "score"}}],
    limit: 20,
    includeInactive: true
  ) {
    total
    results {
      id
      actorId: attribute(expression: {key: "actorId"})
      actorIdType: attribute(expression: {key: "actorIdType"})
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

**Coordination indicators**:
- Multiple actors from the same country hitting the same APIs within a short window
- Similar attack patterns (same threat types and behaviors) across distinct actors
- Actors using IPs from the same ASN or hosting provider

See also: [parent SKILL.md](../../SKILL.md)
