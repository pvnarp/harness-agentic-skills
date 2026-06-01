# Step-by-step workflow detail

## Contents

  - [Step-by-Step Workflow](#step-by-step-workflow)

Detailed GraphQL queries and workflow for the [`/analyzing-auth-coverage`](../SKILL.md) skill. Pulled out of the main SKILL.md to keep it under 500 lines per Anthropic guidance.

### Step-by-Step Workflow

#### Step 1: Establish Baseline (Total API Inventory and Auth Coverage)

Get the total API count and the unauthenticated count:

```graphql
query {
  entities(scope: "API", between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-03-09T23:59:59.000Z"}, limit: 1) {
    total
  }
}
```

```graphql
query {
  entities(scope: "API", between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-03-09T23:59:59.000Z"},
    filterBy: [{keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: "false", type: ATTRIBUTE}],
    limit: 1) {
    total
  }
}
```

Calculate `unauthenticated / total * 100`. Anything above 10-15% warrants investigation. Above 20% is a significant gap.

#### Step 2: Inventory Unauthenticated APIs

```graphql
query {
  entities(scope: "API", between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-03-09T23:59:59.000Z"},
    filterBy: [{keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: "false", type: ATTRIBUTE}],
    limit: 50, offset: 0) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      httpMethod: attribute(expression: {key: "httpMethod"})
      httpUrl: attribute(expression: {key: "httpUrl"})
      serviceName: attribute(expression: {key: "serviceName"})
      domainName: attribute(expression: {key: "domainName"})
      environment: attribute(expression: {key: "environment"})
      isExternal: attribute(expression: {key: "isExternal"})
      hasPii: attribute(expression: {key: "hasPii"})
      isShadow: attribute(expression: {key: "isShadow"})
      isEncrypted: attribute(expression: {key: "isEncrypted"})
      authTypes: attribute(expression: {key: "authTypes"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      actorCount: metric(expression: {key: "actorCount"}) { sum { value } }
      piiTypes: attribute(expression: {key: "piiTypes"})
      createdTime: attribute(expression: {key: "createdTime"})
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
    }
  }
}
```

Paginate if `total` exceeds 50. Build four sub-lists:
1. APIs where `isExternal = true`
2. APIs where `hasPii = true`
3. APIs where `isShadow = true`
4. APIs where both `isExternal = true` AND `hasPii = true` (critical intersection)

#### Step 3: External + Unauthenticated APIs (Highest Risk)

```graphql
query {
  entities(scope: "API", between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-03-09T23:59:59.000Z"},
    filterBy: [
      {keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: "false", type: ATTRIBUTE},
      {keyExpression: {key: "isExternal"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
    ],
    orderBy: [{direction: DESC, keyExpression: {key: "apiRiskScore"}}],
    limit: 50) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      httpMethod: attribute(expression: {key: "httpMethod"})
      serviceName: attribute(expression: {key: "serviceName"})
      domainName: attribute(expression: {key: "domainName"})
      hasPii: attribute(expression: {key: "hasPii"})
      isShadow: attribute(expression: {key: "isShadow"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      actorCount: metric(expression: {key: "actorCount"}) { sum { value } }
      piiTypes: attribute(expression: {key: "piiTypes"})
      securityEventsCount: metric(expression: {key: "securityEventsCount"}) { sum { value } }
      threatScore: metric(expression: {key: "threatScore"}) { sum { value } }
    }
  }
}
```

Prioritize by: PII handling, high risk scores, high actor/call counts, shadow status.

#### Step 4: PII-Handling + Unauthenticated APIs

```graphql
query {
  entities(scope: "API", between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-03-09T23:59:59.000Z"},
    filterBy: [
      {keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: "false", type: ATTRIBUTE},
      {keyExpression: {key: "hasPii"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
    ],
    orderBy: [{direction: DESC, keyExpression: {key: "apiRiskScore"}}],
    limit: 50) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      httpMethod: attribute(expression: {key: "httpMethod"})
      serviceName: attribute(expression: {key: "serviceName"})
      isExternal: attribute(expression: {key: "isExternal"})
      isShadow: attribute(expression: {key: "isShadow"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      dataSetIds: attribute(expression: {key: "dataSetIds"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      actorCount: metric(expression: {key: "actorCount"}) { sum { value } }
    }
  }
}
```

Cross-reference `piiTypes` and `dataSetIds` with compliance requirements:
- PCI DSS data without auth = PCI violation
- HIPAA data without auth = HIPAA violation
- GDPR data without auth = GDPR violation

To resolve `dataSetIds`, query: `query { dataSets { id name description } }`

#### Step 5: Auth Type Distribution

Get authenticated APIs with their auth types:

```graphql
query {
  entities(scope: "API", between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-03-09T23:59:59.000Z"},
    filterBy: [{keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: "true", type: ATTRIBUTE}],
    limit: 50, offset: 0) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      authTypes: attribute(expression: {key: "authTypes"})
      serviceName: attribute(expression: {key: "serviceName"})
      isExternal: attribute(expression: {key: "isExternal"})
    }
  }
}
```

Paginate to get all authenticated APIs. Aggregate `authTypes` to build a distribution:

| Auth Type | Count | % of Authenticated APIs |
|-----------|-------|------------------------|
| Bearer/JWT | ? | ? |
| API Key | ? | ? |
| Basic Auth | ? | ? |
| OAuth | ? | ? |

Interpretation:
- **Basic Auth** on external APIs = red flag (base64 is not encryption)
- **Empty auth type** on authenticated API = classification not yet complete
- **Multiple auth types** on single API = possible inconsistent enforcement or bypass paths

#### Step 6: Authentication-Related Vulnerabilities

```graphql
query {
  vulnerabilitiesV3(limit: 50, filter: {
    logicalFilter: {
      operator: AND
      filters: [
        {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}},
        {relationalFilter: {key: VULNERABILITY_CATEGORY, operator: IN, value: "[\"authentication\",\"authorization\",\"access_control\"]"}}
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
      subCategory: selection(key: VULNERABILITY_SUB_CATEGORY) { value }
      apiName: selection(key: ENTITY_NAME) { value }
      apiId: selection(key: ENTITY_ID) { value }
      apiIsAuthenticated: selection(key: API_IS_AUTHENTICATED) { value }
      apiIsExternal: selection(key: API_IS_EXTERNAL) { value }
      apiHasSensitiveData: selection(key: API_HAS_SENSITIVE_DATA) { value }
      apiRiskCategory: selection(key: API_RISK_CATEGORY) { value }
      description: selection(key: DESCRIPTION) { value }
      mitigation: selection(key: MITIGATION) { value }
      impact: selection(key: IMPACT) { value }
      owasp: selection(key: OWASP) { value }
      owaspApi: selection(key: OWASP_API_TOP10) { value }
      cwe: selection(key: CWE) { value }
      cvssScore: selection(key: CVSS_SCORE) { value }
      created: selection(key: CREATED_TIMESTAMP_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_TIMESTAMP_MILLIS) { value }
    }
  }
}
```

**Severity breakdown:**

```graphql
query {
  vulnerabilitiesV3(limit: 10, filter: {
    logicalFilter: {
      operator: AND
      filters: [
        {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}},
        {relationalFilter: {key: VULNERABILITY_CATEGORY, operator: IN, value: "[\"authentication\",\"authorization\",\"access_control\"]"}}
      ]
    }
  }, groupBy: [{key: SEVERITY}]) {
    total
    results {
      severity: selection(key: SEVERITY) { value }
      count: aggregation(key: VULNERABILITY_ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

**Category breakdown:**

```graphql
query {
  vulnerabilitiesV3(limit: 10, filter: {
    logicalFilter: {
      operator: AND
      filters: [
        {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}},
        {relationalFilter: {key: VULNERABILITY_CATEGORY, operator: IN, value: "[\"authentication\",\"authorization\",\"access_control\"]"}}
      ]
    }
  }, groupBy: [{key: VULNERABILITY_CATEGORY}]) {
    total
    results {
      category: selection(key: VULNERABILITY_CATEGORY) { value }
      count: aggregation(key: VULNERABILITY_ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

Cross-reference OWASP mappings: expect API2 (Broken Authentication) and API1 (Broken Object Level Authorization).

#### Step 7: JWT-Specific Weaknesses

```graphql
query {
  vulnerabilitiesV3(limit: 50, filter: {
    logicalFilter: {
      operator: AND
      filters: [
        {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}},
        {relationalFilter: {key: VULNERABILITY_TITLE, operator: LIKE, value: "%JWT%"}}
      ]
    }
  }) {
    total
    count
    results {
      vulnId: selection(key: VULNERABILITY_ID) { value }
      title: selection(key: VULNERABILITY_TITLE) { value }
      severity: selection(key: SEVERITY) { value }
      apiName: selection(key: ENTITY_NAME) { value }
      apiId: selection(key: ENTITY_ID) { value }
      description: selection(key: DESCRIPTION) { value }
      mitigation: selection(key: MITIGATION) { value }
      apiIsExternal: selection(key: API_IS_EXTERNAL) { value }
    }
  }
}
```

Also search for Basic Auth vulnerabilities:

```graphql
{relationalFilter: {key: VULNERABILITY_TITLE, operator: LIKE, value: "%BASIC_AUTHENTICATION%"}}
```

Known vulnerability patterns:
- `JWT_TOKEN_EXPIRY_*`: JWT tokens with excessively long or no expiry
- `JWT_ALGO_WEAKNESS_*`: Weak signing algorithms (none, HS256 when RS256 expected)
- `BASIC_AUTHENTICATION_USED_*`: Basic auth in use (credentials base64-encoded)

#### Step 8: Threat Activity Targeting Unauthenticated APIs

```graphql
query {
  threatActivity(limit: 50, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"},
    {key: ANY_API_IS_AUTHENTICATED, operator: EQUALS, value: "false"}
  ]) {
    total
    results {
      id: selection(key: ID) { value }
      type: selection(key: TYPE) { value }
      behaviour: selection(key: BEHAVIOUR) { value }
      severityLevel: selection(key: SEVERITY_LEVEL) { value }
      confidenceLevel: selection(key: CONFIDENCE_LEVEL) { value }
      apiName: selection(key: API_NAME) { value }
      apiIsExternal: selection(key: API_IS_EXTERNAL) { value }
      serviceName: selection(key: SERVICE_NAME) { value }
      eventsCount: selection(key: EVENTS_COUNT) { value }
      isBlocked: selection(key: IS_BLOCKED) { value }
      startTime: selection(key: START_TIME_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value }
      userCountries: selection(key: USER_COUNTRIES) { value }
      ipReputationLevels: selection(key: IP_REPUTATION_LEVELS) { value }
    }
  }
}
```

Also query for authentication-family threats:

```graphql
query {
  threatActivity(limit: 50, filterBy: [
    {key: STATUS, operator: EQUALS, value: "ACTIVE"},
    {key: SECURITY_FAMILY, operator: EQUALS, value: "authentication"}
  ]) {
    total
    results {
      id: selection(key: ID) { value }
      type: selection(key: TYPE) { value }
      behaviour: selection(key: BEHAVIOUR) { value }
      severityLevel: selection(key: SEVERITY_LEVEL) { value }
      apiName: selection(key: API_NAME) { value }
      apiIsAuthenticated: selection(key: API_IS_AUTHENTICATED) { value }
      eventsCount: selection(key: EVENTS_COUNT) { value }
      isBlocked: selection(key: IS_BLOCKED) { value }
    }
  }
}
```

`isBlocked = false` on active threats means the attack is succeeding and requires immediate remediation.

#### Step 9: Session Management Assessment

```graphql
query { sessionIdentificationRulesV2 { results { id name enabled scope } } }
```

```graphql
query { userAttributionRulesV2 { results { id name enabled scope } } }
```

Interpretation:
- No or disabled session identification rules = cannot track sessions (hijacking/replay risk)
- No user attribution rules = cannot link API calls to specific users
- Gaps in session tracking on services with unauthenticated APIs are doubly concerning

#### Step 10: Deep Dive on Highest-Risk APIs

For top 5-10 APIs (external + unauthenticated + PII + high risk score), use `apiInsightByApiId`:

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
    statusCodes { results { type count } }
    apiRiskData {
      apiRiskScore
      apiRiskScoreCategory
      riskImpactFactors
      riskLikelihoodFactors
    }
    openApiSpecYaml
  }
}
```

Interpretation:
- `numUniqueIps` on unauthenticated API = how many distinct sources accessing it
- `responseSensitiveParams` = what sensitive data is returned without auth
- `statusCodes` showing mostly 200s = API is successfully serving data
- `openApiSpecYaml` = API contract for remediation planning



See also: [parent SKILL.md](../SKILL.md)
