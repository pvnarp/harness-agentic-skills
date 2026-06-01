# API Inventory - Query Examples

The complete catalog of GraphQL queries used by the API inventory workflow defined in the parent [`SKILL.md`](../../SKILL.md). Each example is self-contained: paste the query into `traceable-ai:execute_graphql_query`, substitute the templated time variables, and use the result as described in the parent skill.

## Contents

- [1. Full inventory counts (batched in one request)](#1-full-inventory-counts-batched-in-one-request)
- [2. API category breakdown (batched boolean flag counts)](#2-api-category-breakdown-batched-boolean-flag-counts)
- [3. Risk distribution by category](#3-risk-distribution-by-category)
- [4. Full API inventory listing](#4-full-api-inventory-listing)
- [5. Shadow APIs](#5-shadow-apis)
- [6. High-risk compound filter: Unauthenticated + External + PII](#6-high-risk-compound-filter-unauthenticated-external-pii)
- [7. Service listing](#7-service-listing)
- [8. Domain listing](#8-domain-listing)
- [9. Highest risk APIs](#9-highest-risk-apis)
- [10. Newly discovered APIs (growth analysis)](#10-newly-discovered-apis-growth-analysis)

## 1. Full inventory counts (batched in one request)

Get total APIs, services, and domains in a single call.

```graphql
query InventoryCounts {
  apis: entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    limit: 1
    includeInactive: true
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE}
    ]
  ) {
    total
  }
  services: entities(
    scope: "SERVICE"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    limit: 1
    includeInactive: true
  ) {
    total
  }
  domains: entities(
    scope: "DOMAIN"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    limit: 1
    includeInactive: true
  ) {
    total
  }
}
```

## 2. API category breakdown (batched boolean flag counts)

```graphql
query ApiCategoryBreakdown {
  shadow: entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "isShadow"}, operator: EQUALS, value: true, type: ATTRIBUTE}
    ]
    limit: 1
    includeInactive: true
  ) {
    total
  }
  external: entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "isExternal"}, operator: EQUALS, value: true, type: ATTRIBUTE}
    ]
    limit: 1
    includeInactive: true
  ) {
    total
  }
  hasPii: entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "hasPii"}, operator: EQUALS, value: true, type: ATTRIBUTE}
    ]
    limit: 1
    includeInactive: true
  ) {
    total
  }
  unauthenticated: entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: false, type: ATTRIBUTE}
    ]
    limit: 1
    includeInactive: true
  ) {
    total
  }
  genAi: entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "isGenAi"}, operator: EQUALS, value: true, type: ATTRIBUTE}
    ]
    limit: 1
    includeInactive: true
  ) {
    total
  }
}
```

## 3. Risk distribution by category

```graphql
query RiskDistribution {
  critical: entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "riskScoreCategory"}, operator: EQUALS, value: "CRITICAL", type: ATTRIBUTE}
    ]
    limit: 1
    includeInactive: true
  ) {
    total
  }
  high: entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "riskScoreCategory"}, operator: EQUALS, value: "HIGH", type: ATTRIBUTE}
    ]
    limit: 1
    includeInactive: true
  ) {
    total
  }
  medium: entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "riskScoreCategory"}, operator: EQUALS, value: "MEDIUM", type: ATTRIBUTE}
    ]
    limit: 1
    includeInactive: true
  ) {
    total
  }
  low: entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "riskScoreCategory"}, operator: EQUALS, value: "LOW", type: ATTRIBUTE}
    ]
    limit: 1
    includeInactive: true
  ) {
    total
  }
}
```

## 4. Full API inventory listing

```graphql
query FullApiInventory {
  entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    limit: 100
    offset: 0
    includeInactive: true
    orderBy: [{direction: DESC, keyExpression: {key: "riskScore"}}]
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE}
    ]
  ) {
    total
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      httpMethod: attribute(expression: {key: "httpMethod"})
      httpUrl: attribute(expression: {key: "httpUrl"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      domainName: attribute(expression: {key: "domainName"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      isShadow: attribute(expression: {key: "isShadow"})
      hasPii: attribute(expression: {key: "hasPii"})
      isEncrypted: attribute(expression: {key: "isEncrypted"})
      isGenAi: attribute(expression: {key: "isGenAi"})
      riskScore: attribute(expression: {key: "riskScore"})
      riskScoreCategory: attribute(expression: {key: "riskScoreCategory"})
      authTypes: attribute(expression: {key: "authTypes"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      actorCount: metric(expression: {key: "actorCount"}) { sum { value } }
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
      createdTime: attribute(expression: {key: "createdTime"})
      apiDiscoveryState: attribute(expression: {key: "apiDiscoveryState"})
    }
  }
}
```

**Pagination note**: If `total` is greater than `limit`, increment `offset` by `limit` and repeat the query until all pages are retrieved.

## 5. Shadow APIs

```graphql
query ShadowApis {
  entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "isShadow"}, operator: EQUALS, value: true, type: ATTRIBUTE}
    ]
    limit: 100
    offset: 0
    includeInactive: true
    orderBy: [{direction: DESC, keyExpression: {key: "riskScore"}}]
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
      riskScore: attribute(expression: {key: "riskScore"})
      riskScoreCategory: attribute(expression: {key: "riskScoreCategory"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      createdTime: attribute(expression: {key: "createdTime"})
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
      discoverySources: attribute(expression: {key: "discoverySources"})
    }
  }
}
```

## 6. High-risk compound filter: Unauthenticated + External + PII

```graphql
query HighRiskUnauthExternalPii {
  entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: false, type: ATTRIBUTE},
      {keyExpression: {key: "isExternal"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "hasPii"}, operator: EQUALS, value: true, type: ATTRIBUTE}
    ]
    limit: 100
    offset: 0
    includeInactive: true
    orderBy: [{direction: DESC, keyExpression: {key: "riskScore"}}]
  ) {
    total
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      riskScore: attribute(expression: {key: "riskScore"})
      riskScoreCategory: attribute(expression: {key: "riskScoreCategory"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      actorCount: metric(expression: {key: "actorCount"}) { sum { value } }
      securityEventsCount: attribute(expression: {key: "securityEventsCount"})
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
    }
  }
}
```

## 7. Service listing

```graphql
query ServiceInventory {
  entities(
    scope: "SERVICE"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    limit: 200
    offset: 0
    includeInactive: true
    orderBy: [{direction: DESC, keyExpression: {key: "numCalls"}}]
  ) {
    total
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      environment: attribute(expression: {key: "environment"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      actorCount: metric(expression: {key: "actorCount"}) { sum { value } }
      errorCount: metric(expression: {key: "errorCount"}) { sum { value } }
      duration: metric(expression: {key: "duration"}) { avg { value } }
      createdTime: attribute(expression: {key: "createdTime"})
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
      discoverySources: attribute(expression: {key: "discoverySources"})
    }
  }
}
```

## 8. Domain listing

```graphql
query DomainInventory {
  entities(
    scope: "DOMAIN"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    limit: 200
    offset: 0
    includeInactive: true
    orderBy: [{direction: DESC, keyExpression: {key: "numCalls"}}]
  ) {
    total
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      environment: attribute(expression: {key: "environment"})
      isExternal: attribute(expression: {key: "isExternal"})
      isIpAddress: attribute(expression: {key: "isIpAddress"})
      isLearnt: attribute(expression: {key: "isLearnt"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      createdTime: attribute(expression: {key: "createdTime"})
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
    }
  }
}
```

## 9. Highest risk APIs

```graphql
query HighestRiskApis {
  entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "riskScoreCategory"}, operator: IN, value: ["CRITICAL", "HIGH"], type: ATTRIBUTE}
    ]
    limit: 50
    offset: 0
    includeInactive: true
    orderBy: [{direction: DESC, keyExpression: {key: "riskScore"}}]
  ) {
    total
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      riskScore: attribute(expression: {key: "riskScore"})
      riskScoreCategory: attribute(expression: {key: "riskScoreCategory"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      isShadow: attribute(expression: {key: "isShadow"})
      hasPii: attribute(expression: {key: "hasPii"})
      threatScore: attribute(expression: {key: "threatScore"})
      securityEventsCount: attribute(expression: {key: "securityEventsCount"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      actorCount: metric(expression: {key: "actorCount"}) { sum { value } }
    }
  }
}
```

## 10. Newly discovered APIs (growth analysis)

```graphql
query NewlyDiscoveredApis {
  entities(
    scope: "API"
    between: {startTime: "{{startTime}}", endTime: "{{endTime}}"}
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "createdTime"}, operator: GREATER_THAN, value: "{{cutoffDate}}", type: ATTRIBUTE}
    ]
    limit: 100
    offset: 0
    includeInactive: true
    orderBy: [{direction: DESC, keyExpression: {key: "createdTime"}}]
  ) {
    total
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      isShadow: attribute(expression: {key: "isShadow"})
      hasPii: attribute(expression: {key: "hasPii"})
      riskScore: attribute(expression: {key: "riskScore"})
      riskScoreCategory: attribute(expression: {key: "riskScoreCategory"})
      createdTime: attribute(expression: {key: "createdTime"})
      discoverySources: attribute(expression: {key: "discoverySources"})
      apiDiscoveryState: attribute(expression: {key: "apiDiscoveryState"})
    }
  }
}
```

See also: [parent SKILL.md](../../SKILL.md)
