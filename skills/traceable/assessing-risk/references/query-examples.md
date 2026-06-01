# Risk Assessment - Query Examples

Detailed GraphQL queries for each step of the API risk assessment workflow defined in the parent [`SKILL.md`](../../SKILL.md).

## Contents

- [Step 1: Risk Posture Overview](#step-1-risk-posture-overview)
- [Step 2: Drill Down into Highest-Risk APIs](#step-2-drill-down-into-highest-risk-apis)
- [Step 3: Correlate with Vulnerability Data](#step-3-correlate-with-vulnerability-data)
  - [Vulnerability severity breakdown](#vulnerability-severity-breakdown)
  - [Vulnerabilities for a specific API](#vulnerabilities-for-a-specific-api)
  - [Vulnerability counts grouped by API and severity](#vulnerability-counts-grouped-by-api-and-severity)
- [Step 4: Correlate with Threat Activity](#step-4-correlate-with-threat-activity)
- [Step 5: Identify High-Risk Patterns](#step-5-identify-high-risk-patterns)
  - [Unauthenticated external APIs with PII (the worst combination)](#unauthenticated-external-apis-with-pii-the-worst-combination)
  - [Shadow API risk](#shadow-api-risk)
- [Step 6: Service-Level Risk Aggregation (Optional)](#step-6-service-level-risk-aggregation-optional)

## Step 1: Risk Posture Overview

```graphql
query RiskPostureOverview {
  entities(
    scope: "API"
    between: {startTime: "{{START_TIME}}", endTime: "{{END_TIME}}"}
    limit: 1000
    includeInactive: true
    orderBy: [{direction: DESC, keyExpression: {key: "apiRiskScore"}}]
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      isShadow: attribute(expression: {key: "isShadow"})
      hasPii: attribute(expression: {key: "hasPii"})
      isEncrypted: attribute(expression: {key: "isEncrypted"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      securityEventsCount: metric(expression: {key: "securityEventsCount"}) { sum { value } }
    }
  }
}
```

From the results, compute:
1. Total API count
2. Count per risk category (CRITICAL / HIGH / MEDIUM / LOW / null)
3. Percentage of APIs that are external, unauthenticated, shadow, or handling PII
4. The top 10-20 highest-risk APIs by score

## Step 2: Drill Down into Highest-Risk APIs

For each high-risk API, query `apiInsightByApiId`:

```graphql
query ApiRiskDrillDown {
  apiInsightByApiId(id: "{{API_ID}}") {
    riskScore
    scoreCategory
    isLearnt
    summary
    numExecutions
    numUniqueIps
    numUniqueUsers
    totalParams
    numSensitiveLearntParams
    requestSensitiveParams {
      results {
        type
        dataTypeId
        count
        dataSetNames
      }
    }
    responseSensitiveParams {
      results {
        type
        dataTypeId
        count
        dataSetNames
      }
    }
    statusCodes {
      results {
        type
        count
      }
    }
    apiRiskData {
      apiRiskScore
      apiRiskScoreCategory
      riskImpactScore
      riskLikelihoodScore
      riskImpactScoreCategory
      riskLikelihoodScoreCategory
      riskImpactFactors {
        name
        score
      }
      riskLikelihoodFactors {
        name
        score
      }
    }
  }
}
```

This returns:
- `riskImpactFactors`: Array of `{name, score}` pairs showing what drives impact
- `riskLikelihoodFactors`: Array of `{name, score}` pairs showing what drives likelihood
- Sensitive parameter details tied to compliance frameworks (PCI DSS, HIPAA, etc.)
- Traffic volume and unique consumer counts

## Step 3: Correlate with Vulnerability Data

### Vulnerability severity breakdown

```graphql
query VulnerabilitySeverityBreakdown {
  vulnerabilitiesV3(
    limit: 10
    filter: {
      relationalFilter: {
        key: STATUS
        operator: EQUALS
        value: "VULNERABILITY_STATUS_OPEN"
      }
    }
    groupBy: [{key: SEVERITY}]
  ) {
    total
    count
    results {
      severity: selection(key: SEVERITY) { value }
      count: aggregation(key: VULNERABILITY_ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

### Vulnerabilities for a specific API

```graphql
query VulnerabilitiesForApi {
  vulnerabilitiesV3(
    limit: 50
    filter: {
      logicalFilter: {
        operator: AND
        filters: [
          {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}}
          {relationalFilter: {key: ENTITY_ID, operator: EQUALS, value: "{{API_ID}}"}}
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
      owasp: selection(key: OWASP_API_TOP10) { value }
      cwe: selection(key: CWE) { value }
      description: selection(key: DESCRIPTION) { value }
      mitigation: selection(key: MITIGATION) { value }
      created: selection(key: CREATED_TIMESTAMP_MILLIS) { value }
    }
  }
}
```

### Vulnerability counts grouped by API and severity

```graphql
query VulnsByApiAndSeverity {
  vulnerabilitiesV3(
    limit: 100
    filter: {
      logicalFilter: {
        operator: AND
        filters: [
          {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}}
          {relationalFilter: {key: SEVERITY, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}}
        ]
      }
    }
    groupBy: [{key: ENTITY_NAME}, {key: SEVERITY}]
  ) {
    total
    count
    results {
      apiName: selection(key: ENTITY_NAME) { value }
      severity: selection(key: SEVERITY) { value }
      count: aggregation(key: VULNERABILITY_ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

## Step 4: Correlate with Threat Activity

```graphql
query ActiveThreats {
  threatActivity(
    limit: 50
    filterBy: [
      {key: STATUS, operator: EQUALS, value: "ACTIVE"}
    ]
    orderBy: [{key: SEVERITY_SCORE, direction: DESC}]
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
      eventsCount: selection(key: EVENTS_COUNT) { value }
      isBlocked: selection(key: IS_BLOCKED) { value }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value }
      ipAddresses: selection(key: USER_IP_ADDRESSES) { value }
      countries: selection(key: USER_COUNTRIES) { value }
    }
  }
}
```

For threat activity targeting a specific API:

```graphql
query ThreatsForApi {
  threatActivity(
    limit: 50
    filterBy: [
      {key: STATUS, operator: EQUALS, value: "ACTIVE"}
      {key: API_ID, operator: EQUALS, value: "{{API_ID}}"}
    ]
  ) {
    total
    results {
      type: selection(key: TYPE) { value }
      behaviour: selection(key: BEHAVIOUR) { value }
      severityLevel: selection(key: SEVERITY_LEVEL) { value }
      eventsCount: selection(key: EVENTS_COUNT) { value }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value }
    }
  }
}
```

## Step 5: Identify High-Risk Patterns

### Unauthenticated external APIs with PII (the worst combination)

```graphql
query HighRiskPatterns {
  entities(
    scope: "API"
    between: {startTime: "{{START_TIME}}", endTime: "{{END_TIME}}"}
    filterBy: [
      {keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: "false", type: ATTRIBUTE}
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
      serviceName: attribute(expression: {key: "serviceName"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      isShadow: attribute(expression: {key: "isShadow"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      securityEventsCount: metric(expression: {key: "securityEventsCount"}) { sum { value } }
    }
  }
}
```

### Shadow API risk

```graphql
query ShadowApiRisk {
  entities(
    scope: "API"
    between: {startTime: "{{START_TIME}}", endTime: "{{END_TIME}}"}
    filterBy: [
      {keyExpression: {key: "isShadow"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
    ]
    orderBy: [{direction: DESC, keyExpression: {key: "apiRiskScore"}}]
    limit: 50
    includeInactive: true
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      hasPii: attribute(expression: {key: "hasPii"})
      createdTime: attribute(expression: {key: "createdTime"})
    }
  }
}
```

## Step 6: Service-Level Risk Aggregation (Optional)

Roll up risk to the service level for team-oriented reporting. Query APIs grouped by service, then aggregate risk scores client-side:

```graphql
query ServiceRiskRollup {
  entities(
    scope: "API"
    between: {startTime: "{{START_TIME}}", endTime: "{{END_TIME}}"}
    orderBy: [{direction: DESC, keyExpression: {key: "apiRiskScore"}}]
    limit: 1000
    includeInactive: true
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      hasPii: attribute(expression: {key: "hasPii"})
    }
  }
}
```

Aggregate client-side:
- Per-service: count of CRITICAL/HIGH/MEDIUM/LOW APIs
- Per-service: max risk score, average risk score
- Per-service: count of external, unauthenticated, PII-handling APIs
- Rank services by highest max risk score or by count of critical APIs

See also: [parent SKILL.md](../../SKILL.md)
