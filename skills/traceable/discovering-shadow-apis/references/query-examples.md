# Shadow API Discovery - Query Examples

The full set of GraphQL queries for each step of the shadow/zombie API discovery workflow defined in the parent [`SKILL.md`](../../SKILL.md).

## Contents

- [Step 1: Get the Shadow API Count and Initial Inventory](#step-1-get-the-shadow-api-count-and-initial-inventory)
- [Step 2: Characterize High-Risk Shadow APIs](#step-2-characterize-high-risk-shadow-apis)
  - [2a: Shadow + External + PII (most critical)](#2a-shadow-external-pii-most-critical)
  - [2b: Shadow + Unauthenticated](#2b-shadow-unauthenticated)
  - [2c: Shadow + External + Unauthenticated + PII (highest-risk combination)](#2c-shadow-external-unauthenticated-pii-highest-risk-combination)
- [Step 3: Identify Zombie APIs](#step-3-identify-zombie-apis)
  - [3a: Shadow APIs with low traffic (potentially abandoned)](#3a-shadow-apis-with-low-traffic-potentially-abandoned)
  - [3b: Old shadow APIs sorted by creation time](#3b-old-shadow-apis-sorted-by-creation-time)
- [Step 4: Risk Assessment of Shadow APIs](#step-4-risk-assessment-of-shadow-apis)
  - [4a: Highest-risk shadow APIs by risk score](#4a-highest-risk-shadow-apis-by-risk-score)
  - [4b: Deep dive on a specific shadow API using `apiInsightByApiId`](#4b-deep-dive-on-a-specific-shadow-api-using-apiinsightbyapiid)
- [Step 5: Group Shadow APIs by Service and Environment](#step-5-group-shadow-apis-by-service-and-environment)
- [Step 6: Find Vulnerabilities on Shadow APIs](#step-6-find-vulnerabilities-on-shadow-apis)
- [Step 7: Check for Threat Activity Targeting Shadow APIs](#step-7-check-for-threat-activity-targeting-shadow-apis)

## Step 1: Get the Shadow API Count and Initial Inventory

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-03-09T23:59:59.000Z"}
    filterBy: [{keyExpression: {key: "isShadow"}, operator: EQUALS, value: "true", type: ATTRIBUTE}]
    limit: 100
    includeInactive: true
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      httpMethod: attribute(expression: {key: "httpMethod"})
      httpUrl: attribute(expression: {key: "httpUrl"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      hasPii: attribute(expression: {key: "hasPii"})
      apiDiscoveryState: attribute(expression: {key: "apiDiscoveryState"})
      discoverySources: attribute(expression: {key: "discoverySources"})
      isLearnt: attribute(expression: {key: "isLearnt"})
      createdTime: attribute(expression: {key: "createdTime"})
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
    }
  }
}
```

Use a wide time range (past year or more). If `total` exceeds `limit`, paginate with increasing `offset` values.

## Step 2: Characterize High-Risk Shadow APIs

### 2a: Shadow + External + PII (most critical)

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-03-09T23:59:59.000Z"}
    filterBy: [
      {keyExpression: {key: "isShadow"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
      {keyExpression: {key: "isExternal"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
      {keyExpression: {key: "hasPii"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
    ]
    limit: 100
    includeInactive: true
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      httpMethod: attribute(expression: {key: "httpMethod"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      actorCount: metric(expression: {key: "actorCount"}) { sum { value } }
      securityEventsCount: metric(expression: {key: "securityEventsCount"}) { sum { value } }
    }
  }
}
```

### 2b: Shadow + Unauthenticated

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-03-09T23:59:59.000Z"}
    filterBy: [
      {keyExpression: {key: "isShadow"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
      {keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: "false", type: ATTRIBUTE}
    ]
    limit: 100
    includeInactive: true
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      isExternal: attribute(expression: {key: "isExternal"})
      hasPii: attribute(expression: {key: "hasPii"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      actorCount: metric(expression: {key: "actorCount"}) { sum { value } }
    }
  }
}
```

### 2c: Shadow + External + Unauthenticated + PII (highest-risk combination)

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-03-09T23:59:59.000Z"}
    filterBy: [
      {keyExpression: {key: "isShadow"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
      {keyExpression: {key: "isExternal"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
      {keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: "false", type: ATTRIBUTE}
      {keyExpression: {key: "hasPii"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
    ]
    limit: 100
    includeInactive: true
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      httpMethod: attribute(expression: {key: "httpMethod"})
      httpUrl: attribute(expression: {key: "httpUrl"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      actorCount: metric(expression: {key: "actorCount"}) { sum { value } }
      securityEventsCount: metric(expression: {key: "securityEventsCount"}) { sum { value } }
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
    }
  }
}
```

## Step 3: Identify Zombie APIs

### 3a: Shadow APIs with low traffic (potentially abandoned)

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-03-09T23:59:59.000Z"}
    filterBy: [
      {keyExpression: {key: "isShadow"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
    ]
    orderBy: [{direction: ASC, keyExpression: {key: "numCalls"}}]
    limit: 50
    includeInactive: true
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      actorCount: metric(expression: {key: "actorCount"}) { sum { value } }
      errorCount: metric(expression: {key: "errorCount"}) { sum { value } }
      createdTime: attribute(expression: {key: "createdTime"})
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      hasPii: attribute(expression: {key: "hasPii"})
    }
  }
}
```

**Zombie heuristic**: Look for APIs where:
- `numCalls` is very low (e.g., < 100 in the time window)
- `createdTime` is old (discovered long ago)
- `lastCalledTime` is recent (still receiving traffic)
- `actorCount` is 1-2 (only a few consumers, possibly automated/legacy)
- `errorCount` / `numCalls` ratio is high (degraded functionality)

### 3b: Old shadow APIs sorted by creation time

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-03-09T23:59:59.000Z"}
    filterBy: [
      {keyExpression: {key: "isShadow"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
    ]
    orderBy: [{direction: ASC, keyExpression: {key: "createdTime"}}]
    limit: 50
    includeInactive: true
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      createdTime: attribute(expression: {key: "createdTime"})
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      actorCount: metric(expression: {key: "actorCount"}) { sum { value } }
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
    }
  }
}
```

## Step 4: Risk Assessment of Shadow APIs

### 4a: Highest-risk shadow APIs by risk score

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-03-09T23:59:59.000Z"}
    filterBy: [
      {keyExpression: {key: "isShadow"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
    ]
    orderBy: [{direction: DESC, keyExpression: {key: "apiRiskScore"}}]
    limit: 25
    includeInactive: true
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      httpMethod: attribute(expression: {key: "httpMethod"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      riskImpactScore: attribute(expression: {key: "riskImpactScore"})
      riskLikelihoodScore: attribute(expression: {key: "riskLikelihoodScore"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      hasPii: attribute(expression: {key: "hasPii"})
      threatScore: metric(expression: {key: "threatScore"}) { sum { value } }
      securityEventsCount: metric(expression: {key: "securityEventsCount"}) { sum { value } }
    }
  }
}
```

### 4b: Deep dive on a specific shadow API using `apiInsightByApiId`

```graphql
query {
  apiInsightByApiId(id: "<shadow-api-id-from-step-1>") {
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
    statusCodes { results { type count } }
    apiRiskData {
      apiRiskScore
      apiRiskScoreCategory
      riskImpactFactors
      riskLikelihoodFactors
    }
    openApiSpecYaml
    requestSchema
    responseSchema
  }
}
```

This returns the inferred OpenAPI spec (especially valuable for shadow APIs since they have no official spec), sensitive parameter details, and the full risk factor breakdown.

## Step 5: Group Shadow APIs by Service and Environment

Query all shadow APIs and aggregate by `serviceName` client-side. For each service, count: total shadow APIs, external, PII, unauthenticated, and average risk score. Services with the most or highest-risk shadow APIs should be flagged for governance review.

For a specific environment, add an environment filter:

```graphql
filterBy: [
  {keyExpression: {key: "isShadow"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
  {keyExpression: {key: "environment"}, operator: EQUALS, value: "<environment-name>", type: ATTRIBUTE}
]
```

## Step 6: Find Vulnerabilities on Shadow APIs

```graphql
query {
  vulnerabilitiesV3(
    limit: 50
    filter: {
      logicalFilter: {
        operator: AND
        filters: [
          {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}}
          {relationalFilter: {key: SEVERITY, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}}
        ]
      }
    }
  ) {
    total
    count
    results {
      vulnId: selection(key: VULNERABILITY_ID) { value }
      title: selection(key: VULNERABILITY_TITLE) { value }
      severity: selection(key: SEVERITY) { value }
      category: selection(key: VULNERABILITY_CATEGORY) { value }
      apiName: selection(key: ENTITY_NAME) { value }
      apiId: selection(key: ENTITY_ID) { value }
      apiDiscoveryState: selection(key: API_DISCOVERY_STATE) { value }
      apiIsExternal: selection(key: API_IS_EXTERNAL) { value }
      apiIsAuthenticated: selection(key: API_IS_AUTHENTICATED) { value }
      apiHasSensitiveData: selection(key: API_HAS_SENSITIVE_DATA) { value }
      apiRiskCategory: selection(key: API_RISK_CATEGORY) { value }
      description: selection(key: DESCRIPTION) { value }
      mitigation: selection(key: MITIGATION) { value }
    }
  }
}
```

Filter results client-side for entries where `apiDiscoveryState` indicates a shadow/undocumented state. For specific shadow API IDs from Step 1, query by `ENTITY_ID`:

```graphql
filter: {
  logicalFilter: {
    operator: AND
    filters: [
      {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}}
      {relationalFilter: {key: ENTITY_ID, operator: EQUALS, value: "<shadow-api-entity-id>"}}
    ]
  }
}
```

## Step 7: Check for Threat Activity Targeting Shadow APIs

```graphql
query {
  threatActivity(
    limit: 50
    filterBy: [
      {key: STATUS, operator: EQUALS, value: "ACTIVE"}
      {key: ANY_API_IS_SHADOW, operator: EQUALS, value: "true"}
    ]
  ) {
    total
    results {
      id: selection(key: ID) { value }
      type: selection(key: TYPE) { value }
      behaviour: selection(key: BEHAVIOUR) { value }
      severityLevel: selection(key: SEVERITY_LEVEL) { value }
      confidenceLevel: selection(key: CONFIDENCE_LEVEL) { value }
      apiName: selection(key: API_NAME) { value }
      apiId: selection(key: API_ID) { value }
      serviceName: selection(key: SERVICE_NAME) { value }
      environment: selection(key: ENVIRONMENT) { value }
      eventsCount: selection(key: EVENTS_COUNT) { value }
      isBlocked: selection(key: IS_BLOCKED) { value }
      startTime: selection(key: START_TIME_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value }
    }
  }
}
```

Any shadow API with active threat activity is a top-priority finding.

See also: [parent SKILL.md](../../SKILL.md)
