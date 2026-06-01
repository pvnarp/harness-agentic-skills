# Step-by-step workflow detail

## Contents

  - [Step-by-Step Workflow](#step-by-step-workflow)

Detailed GraphQL queries and workflow for the [`/analyzing-pii-exposure`](../SKILL.md) skill. Pulled out of the main SKILL.md to keep it under 500 lines per Anthropic guidance.

### Step-by-Step Workflow

#### Step 1: Establish the PII Landscape

**Query 1A: Count and list APIs with PII**

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-12-31T23:59:59.000Z"}
    filterBy: [{keyExpression: {key: "hasPii"}, operator: EQUALS, value: "true", type: ATTRIBUTE}]
    limit: 100
    includeInactive: true
    offset: 0
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      isShadow: attribute(expression: {key: "isShadow"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      dataSetIds: attribute(expression: {key: "dataSetIds"})
      dataTypeIds: attribute(expression: {key: "dataTypeIds"})
      sensitivity: attribute(expression: {key: "sensitivity"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
    }
  }
}
```

Paginate if `total` exceeds `limit`.

**Query 1B: Get reference data (all data types and data sets)**

```graphql
query { dataTypes { results { id name description sensitivity } } }
```

```graphql
query { dataSets { results { id name description } } }
```

Build lookup maps: `dataTypeId -> {name, description, sensitivity}` and `dataSetId -> {name, description}`.

#### Step 2: PII by Compliance Framework

Filter by `dataSetIds` using the DataSet ID from Step 1B:

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-12-31T23:59:59.000Z"}
    filterBy: [
      {keyExpression: {key: "hasPii"}, operator: EQUALS, value: "true", type: ATTRIBUTE},
      {keyExpression: {key: "dataSetIds"}, operator: IN, value: "<HIPAA_DATASET_ID>", type: ATTRIBUTE}
    ]
    limit: 100
    includeInactive: true
    offset: 0
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      dataSetIds: attribute(expression: {key: "dataSetIds"})
      requestPiiTypes: attribute(expression: {key: "requestPiiTypes"})
      responsePiiTypes: attribute(expression: {key: "responsePiiTypes"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
    }
  }
}
```

Replace `<HIPAA_DATASET_ID>` with the actual UUID. Repeat for each framework. Alternatively, retrieve all PII APIs and group client-side by `dataSetIds`.

#### Step 3: PII in Requests vs Responses

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-12-31T23:59:59.000Z"}
    filterBy: [{keyExpression: {key: "hasPii"}, operator: EQUALS, value: "true", type: ATTRIBUTE}]
    limit: 100
    includeInactive: true
    offset: 0
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      requestPiiTypes: attribute(expression: {key: "requestPiiTypes"})
      responsePiiTypes: attribute(expression: {key: "responsePiiTypes"})
      requestDataTypeIds: attribute(expression: {key: "requestDataTypeIds"})
      responseDataTypeIds: attribute(expression: {key: "responseDataTypeIds"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      sensitivity: attribute(expression: {key: "sensitivity"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
    }
  }
}
```

Interpretation:
- `responsePiiTypes` non-empty = **leaking** PII. Prioritize for data minimization.
- `requestPiiTypes` non-empty = **collecting** PII. Data processing and storage obligations.
- PII in both directions = highest concern.

**Per-API sensitive parameter detail** via `apiInsightByApiId`:

```graphql
query {
  apiInsightByApiId(id: "<API_ID>") {
    riskScore
    scoreCategory
    numExecutions
    totalParams
    numSensitiveLearntParams
    requestSensitiveParams {
      results { type dataTypeId count dataSetNames }
    }
    responseSensitiveParams {
      results { type dataTypeId count dataSetNames }
    }
  }
}
```

Fields in sensitive params:
- `type`: Human-readable name (e.g., "Email", "Credit Card Number")
- `dataTypeId`: Machine ID. Resolve via DataType lookup.
- `count`: How many distinct parameters carry this data type.
- `dataSetNames`: Compliance frameworks (e.g., `["Sensitive Personal Info", "HIPAA"]`).

#### Step 4: External and Unauthenticated APIs with PII

**4A: External + unauthenticated + PII (critical risk triad):**

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-12-31T23:59:59.000Z"}
    filterBy: [
      {keyExpression: {key: "hasPii"}, operator: EQUALS, value: "true", type: ATTRIBUTE},
      {keyExpression: {key: "isExternal"}, operator: EQUALS, value: "true", type: ATTRIBUTE},
      {keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: "false", type: ATTRIBUTE}
    ]
    limit: 100
    includeInactive: true
    offset: 0
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      dataSetIds: attribute(expression: {key: "dataSetIds"})
      responsePiiTypes: attribute(expression: {key: "responsePiiTypes"})
      requestPiiTypes: attribute(expression: {key: "requestPiiTypes"})
      sensitivity: attribute(expression: {key: "sensitivity"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
    }
  }
}
```

**Priority interpretation:**
1. External + Unauthenticated + PII = CRITICAL. Immediate remediation.
2. External + Authenticated + PII = HIGH. Authentication bypass could expose data.
3. Internal + Unauthenticated + PII = MEDIUM. Lateral movement risk.
4. Internal + Authenticated + PII = LOWER. Still needs data governance.

#### Step 5: Shadow APIs with PII

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-12-31T23:59:59.000Z"}
    filterBy: [
      {keyExpression: {key: "hasPii"}, operator: EQUALS, value: "true", type: ATTRIBUTE},
      {keyExpression: {key: "isShadow"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
    ]
    limit: 100
    includeInactive: true
    offset: 0
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      dataSetIds: attribute(expression: {key: "dataSetIds"})
      sensitivity: attribute(expression: {key: "sensitivity"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      createdTime: attribute(expression: {key: "createdTime"})
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      discoverySources: attribute(expression: {key: "discoverySources"})
    }
  }
}
```

Recently discovered shadow APIs with PII may indicate new deployments bypassing governance. High-traffic shadow APIs with PII have greater blast radius.

#### Step 6: Data Type Classification Details

```graphql
query { dataTypes { results { id name description sensitivity } } }
```

```graphql
query { dataSets { results { id name description } } }
```

Group data types by their associated data sets to show compliance mapping:

```
HIPAA:
  - Medical Record Number (sensitivity: 9)
  - Health Insurance ID (sensitivity: 8)

PCI DSS:
  - Credit Card Number (sensitivity: 9)
  - CVV (sensitivity: 9)

GDPR:
  - Email Address (sensitivity: 5)
  - IP Address (sensitivity: 4)
```

#### Step 7: Compliance Gap Analysis

**7A: Data Compliance vulnerabilities:**

```graphql
query {
  vulnerabilitiesV3(
    limit: 50
    filter: {
      logicalFilter: {
        operator: AND
        filters: [
          {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}},
          {relationalFilter: {key: VULNERABILITY_CATEGORY, operator: EQUALS, value: "Data Compliance"}}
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
      subCategory: selection(key: VULNERABILITY_SUB_CATEGORY) { value }
      apiName: selection(key: ENTITY_NAME) { value }
      apiId: selection(key: ENTITY_ID) { value }
      description: selection(key: DESCRIPTION) { value }
      created: selection(key: CREATED_TIMESTAMP_MILLIS) { value }
    }
  }
}
```

**7B: Excessive data exposure:**

```graphql
filter: {
  logicalFilter: {
    operator: AND
    filters: [
      {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}},
      {relationalFilter: {key: VULNERABILITY_SUB_CATEGORY, operator: LIKE, value: "%EXCESSIVE_DATA_EXPOSURE%"}}
    ]
  }
}
```

**7C: Sensitive data in query parameters (URL exposure):**

```graphql
{relationalFilter: {key: VULNERABILITY_SUB_CATEGORY, operator: LIKE, value: "%QUERY_PARAM_CONTAINS_SENSITIVE_DATA%"}}
```

**7D: Sensitive data in cookies:**

```graphql
{relationalFilter: {key: VULNERABILITY_SUB_CATEGORY, operator: LIKE, value: "%PERSISTENT_COOKIE_CONTAINS_SENSITIVE_DATA%"}}
```

Combine vulnerability data with PII surface data:
- APIs with PII AND compliance vulnerabilities = compliance gaps requiring action.
- Excessive data exposure = API returns more sensitive data than necessary (violates GDPR Article 5(1)(c), HIPAA Minimum Necessary Rule).
- Query param sensitive data = PII in URLs is logged in server logs, browser history, proxy logs, CDN caches.
- Persistent cookie sensitive data = PII stored in cookies persists beyond the session.

#### Step 8: Per-API PII Deep Dive

Combine `apiInsightByApiId`, `vulnerabilitiesV3` by entity ID, and `entities` by API ID to produce:

1. API Identity: Name, URL, method, service, domain, environment.
2. Access Profile: External? Authenticated? Encrypted? Auth types?
3. PII Summary: Types, direction (request/response), compliance frameworks.
4. Sensitive Parameter Detail: Parameters, data types, occurrence counts.
5. Compliance Mapping: Frameworks from `dataSetNames`.
6. Risk Context: Score, impact/likelihood, sensitivity score.
7. Vulnerability Context: Open vulnerabilities, especially data compliance.
8. Traffic Context: Call volume, unique consumers, status codes.



See also: [parent SKILL.md](../SKILL.md)
