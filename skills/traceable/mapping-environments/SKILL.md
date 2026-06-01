---
name: mapping-environments
description: >-
  Map the Traceable-monitored landscape by enumerating environments, services,
  domains, and APIs, and how they relate to one another. Answers questions about
  environment lists, service inventories per environment, service dependencies,
  domain-to-service mappings, cross-environment comparisons, and infrastructure
  topology. Trigger phrases: "What environments exist?", "services in production",
  "service dependencies", "environment map", "architecture overview",
  "topology", "what do we monitor", "cross-environment comparison".
metadata:
  author: Harness
  version: 1.0.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# Environment Mapping

## What this skill uses

**Traceable MCP tools:** `traceable-ai:get_query_time_range`

## Instructions

See `references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.

### MCP Tools

Key tools for this skill:

- `traceable-ai:get_query_time_range` (always call first)
- `traceable-ai:get_attribute_mappings(scope: "API")` (also "SERVICE" or "DOMAIN" as needed)
- `traceable-ai:get_graphql_query_template_details(query_name, query_type)`
- `traceable-ai:execute_graphql_query(meta, query)`
- `traceable-ai:get_display_urls(scope, ids)` for UI links

### Core Entity Types

| Type | What it represents |
|------|-------------------|
| `SERVICE` | A backend service (microservice, monolith, gateway, etc.) |
| `API` | An individual API endpoint (path + method) belonging to a service |
| `DOMAIN` | A hostname or IP address through which traffic enters |

### Key Attributes by Entity Type

**SERVICE attributes:**
`name`, `environment`, `id`, `hostHeader`, `applicationType`, `cluster`, `namespace`, `labels`, `numCalls`, `actorCount`, `errorCount`, `duration`, `threatScore`, `securityEventsCount`, `createdTime`, `lastCalledTime`, `lastUpdateTime`, `discoverySources`, `FQN`

**DOMAIN attributes:**
`name`, `environment`, `isExternal`, `isIpAddress`, `isLearnt`, `numCalls`

**API attributes:**
`serviceName`, `serviceId`, `environment`, `domainName`, `domainId`, `cluster`, `namespace`

### Relationship Model

Entities are connected through edges:
- A SERVICE has **outgoing edges** to the APIs it exposes (`outgoingEdges(neighborType: API)`).
- A SERVICE has **incoming edges** from other services that call it (`incomingEdges(neighborType: SERVICE)`).
- A DOMAIN resolves to one or more services (queryable by filtering APIs or services by domain).

### Step-by-Step Workflow

Follow these steps in order. Skip steps not relevant to the user's question, but always start with Step 1.

#### Step 1: Establish the Time Window

Every `entities` query requires a `between` argument with `startTime` and `endTime` as ISO-8601 strings. Unless the user specifies a range, default to the **last 24 hours**.

#### Step 2: Enumerate All Environments

There is no dedicated "list environments" query. Instead, retrieve all services and extract unique environment values.

```graphql
query ListEnvironments($startTime: DateTime!, $endTime: DateTime!) {
  entities(
    scope: "SERVICE"
    between: { startTime: $startTime, endTime: $endTime }
    limit: 500
    includeInactive: true
  ) {
    total
    results {
      id
      attribute(expression: { key: "environment" })
    }
  }
}
```

Deduplicate the `environment` attribute values from all returned results.

**Alternative approach (aggregated view):**

```graphql
query EnvironmentAggregation($startTime: DateTime!, $endTime: DateTime!) {
  explore(
    context: API
    between: { startTime: $startTime, endTime: $endTime }
    limit: 100
    groupBy: { keys: ["environment"] }
  ) {
    results {
      key
      value
    }
  }
}
```

#### Step 3: Per-Environment Service Inventory

```graphql
query ServicesInEnvironment(
  $startTime: DateTime!
  $endTime: DateTime!
  $envName: String!
) {
  entities(
    scope: "SERVICE"
    between: { startTime: $startTime, endTime: $endTime }
    limit: 500
    includeInactive: true
    filterBy: [
      {
        key: "environment"
        operator: EQUALS
        type: ATTRIBUTE
        value: $envName
      }
    ]
  ) {
    total
    results {
      id
      attribute(expression: { key: "name" })
      numCallsAttribute: metric(expression: { key: "numCalls" }) { sum { value } }
      errorCountAttribute: metric(expression: { key: "errorCount" }) { sum { value } }
      threatScoreAttribute: metric(expression: { key: "threatScore" }) { sum { value } }
      lastCalledAttribute: attribute(expression: { key: "lastCalledTime" })
      clusterAttribute: attribute(expression: { key: "cluster" })
      namespaceAttribute: attribute(expression: { key: "namespace" })
      applicationTypeAttribute: attribute(expression: { key: "applicationType" })
      discoverySourcesAttribute: attribute(expression: { key: "discoverySources" })
    }
  }
}
```

#### Step 4: Per-Environment API Counts and Characteristics

```graphql
query APIsInEnvironment(
  $startTime: DateTime!
  $endTime: DateTime!
  $envName: String!
) {
  entities(
    scope: "API"
    between: { startTime: $startTime, endTime: $endTime }
    limit: 1000
    includeInactive: true
    filterBy: [
      {
        key: "environment"
        operator: EQUALS
        type: ATTRIBUTE
        value: $envName
      }
    ]
  ) {
    total
    results {
      id
      attribute(expression: { key: "name" })
      serviceNameAttribute: attribute(expression: { key: "serviceName" })
      serviceIdAttribute: attribute(expression: { key: "serviceId" })
      domainNameAttribute: attribute(expression: { key: "domainName" })
      clusterAttribute: attribute(expression: { key: "cluster" })
      namespaceAttribute: attribute(expression: { key: "namespace" })
    }
  }
}
```

Group results by `serviceName` client-side to see how many APIs each service exposes. Group by `domainName` to understand ingress patterns.

#### Step 5: Service-to-API Relationships

```graphql
query ServiceAPIs(
  $startTime: DateTime!
  $endTime: DateTime!
  $serviceId: String!
) {
  entity(
    id: $serviceId
    scope: "SERVICE"
    between: { startTime: $startTime, endTime: $endTime }
  ) {
    id
    attribute(expression: { key: "name" })
    outgoingEdges(neighborType: API) {
      results {
        neighbor {
          id
          attribute(expression: { key: "name" })
        }
      }
    }
  }
}
```

#### Step 6: Domain-to-Service Mapping

```graphql
query DomainsInEnvironment(
  $startTime: DateTime!
  $endTime: DateTime!
  $envName: String!
) {
  entities(
    scope: "DOMAIN"
    between: { startTime: $startTime, endTime: $endTime }
    limit: 500
    includeInactive: true
    filterBy: [
      {
        key: "environment"
        operator: EQUALS
        type: ATTRIBUTE
        value: $envName
      }
    ]
  ) {
    total
    results {
      id
      attribute(expression: { key: "name" })
      isExternalAttribute: attribute(expression: { key: "isExternal" })
      isIpAddressAttribute: attribute(expression: { key: "isIpAddress" })
      isLearntAttribute: attribute(expression: { key: "isLearnt" })
      numCallsAttribute: metric(expression: { key: "numCalls" }) { sum { value } }
    }
  }
}
```

To find which services are behind a domain, query APIs filtered by both environment and domain, then extract unique `serviceName` values:

```graphql
query ServicesForDomain(
  $startTime: DateTime!
  $endTime: DateTime!
  $envName: String!
  $domainName: String!
) {
  entities(
    scope: "API"
    between: { startTime: $startTime, endTime: $endTime }
    limit: 1000
    includeInactive: true
    filterBy: [
      {
        key: "environment"
        operator: EQUALS
        type: ATTRIBUTE
        value: $envName
      }
      {
        key: "domainName"
        operator: EQUALS
        type: ATTRIBUTE
        value: $domainName
      }
    ]
  ) {
    total
    results {
      serviceNameAttribute: attribute(expression: { key: "serviceName" })
      serviceIdAttribute: attribute(expression: { key: "serviceId" })
    }
  }
}
```

#### Step 7: Service Dependency Mapping

```graphql
query ServiceDependencies(
  $startTime: DateTime!
  $endTime: DateTime!
  $serviceId: String!
) {
  entity(
    id: $serviceId
    scope: "SERVICE"
    between: { startTime: $startTime, endTime: $endTime }
  ) {
    id
    attribute(expression: { key: "name" })
    incomingEdges(neighborType: SERVICE) {
      results {
        neighbor {
          id
          attribute(expression: { key: "name" })
          attribute(expression: { key: "environment" })
        }
      }
    }
    outgoingEdges(neighborType: SERVICE) {
      results {
        neighbor {
          id
          attribute(expression: { key: "name" })
          attribute(expression: { key: "environment" })
        }
      }
    }
  }
}
```

- `incomingEdges(neighborType: SERVICE)`: services that **call this service** (upstream callers).
- `outgoingEdges(neighborType: SERVICE)`: services that **this service calls** (downstream dependencies).

To build a full dependency graph, iterate over all services in the environment and query edges for each.

#### Step 8: Cross-Environment Comparison

Run Steps 3 and 4 for every environment discovered in Step 2, then build a comparison table:

```
| Environment             | Services | APIs  | Total Calls | Errors | Threat Score (max) | Domains |
|-------------------------|----------|-------|-------------|--------|--------------------|---------|
| crapi-demo              |       12 |   85  |     50,230  |    320 |                 78 |       8 |
| fintech-app             |       25 |  210  |    120,400  |    890 |                 92 |      18 |
```

#### Step 9: Environment Health Metrics

```graphql
query EnvironmentHealth(
  $startTime: DateTime!
  $endTime: DateTime!
  $envName: String!
) {
  entities(
    scope: "SERVICE"
    between: { startTime: $startTime, endTime: $endTime }
    limit: 500
    includeInactive: true
    filterBy: [
      {
        key: "environment"
        operator: EQUALS
        type: ATTRIBUTE
        value: $envName
      }
    ]
    orderBy: [{direction: DESC, keyExpression: {key: "threatScore"}}]
  ) {
    total
    results {
      id
      attribute(expression: { key: "name" })
      threatScoreAttribute: metric(expression: { key: "threatScore" }) { sum { value } }
      errorCountAttribute: metric(expression: { key: "errorCount" }) { sum { value } }
      securityEventsCountAttribute: metric(expression: { key: "securityEventsCount" }) { sum { value } }
      numCallsAttribute: metric(expression: { key: "numCalls" }) { sum { value } }
      durationAttribute: metric(expression: { key: "duration" }) { sum { value } }
      actorCountAttribute: metric(expression: { key: "actorCount" }) { sum { value } }
    }
  }
}
```

Interpretation:
- **threatScore**: Composite risk score. Higher is worse.
- **errorCount / numCalls**: Compute an error rate. A high ratio signals reliability problems.
- **securityEventsCount**: Raw count of security-relevant events.
- **actorCount**: Distinct actors. A sudden spike may indicate scanning or brute-force.
- **duration**: Average latency. Abnormally high values may indicate degradation or abuse.

## Examples

### Quick-Reference Queries

**List all environments:**
```graphql
{ entities(scope: "SERVICE", between: {startTime: "$START", endTime: "$END"}, limit: 500) { results { attribute(expression: {key: "environment"}) } } }
```

**Count services in an environment:**
```graphql
{ entities(scope: "SERVICE", between: {startTime: "$START", endTime: "$END"}, limit: 1, filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "$ENV"}]) { total } }
```

**Count APIs in an environment:**
```graphql
{ entities(scope: "API", between: {startTime: "$START", endTime: "$END"}, limit: 1, filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "$ENV"}]) { total } }
```

**Count domains in an environment:**
```graphql
{ entities(scope: "DOMAIN", between: {startTime: "$START", endTime: "$END"}, limit: 1, filterBy: [{keyExpression: {key: "environment"}, operator: EQUALS, type: ATTRIBUTE, value: "$ENV"}]) { total } }
```

**Aggregated environment overview via explore:**
```graphql
{ explore(context: API, between: {startTime: "$START", endTime: "$END"}, limit: 100, groupBy: {keys: ["environment"]}) { results { key value } } }
```

### Output Format Templates

**For single-environment queries:**
```
## Environment: <name>

### Service Inventory (<N> services)
| Service Name | App Type | Cluster | Namespace | Calls | Errors | Threat Score | Last Called |

### API Surface (<N> APIs)
| Service | API Count |

### Domains (<N> domains)
| Domain | External | Calls |

### Health Summary
- Highest threat score: <service> (<score>)
- Total errors: <count> across <N> services
- Total security events: <count>
```

**For multi-environment comparison:**
```
## Environment Overview
| Environment | Services | APIs | Domains | Total Calls | Error Rate | Max Threat Score |
```

**For dependency mapping:**
```
## Service Dependencies: <service name> (<environment>)

### Upstream (services that call this service)
### Downstream (services this service calls)
### APIs Exposed (<N>)
```

**For topology / full map:**
```
gateway-service
  --> user-service
      --> database-service
  --> order-service
      --> payment-service
```

Highlight: entry points (no incoming edges), leaf services (no outgoing edges), cross-environment dependencies, and services with high threat scores.

## Related skills

**Composes with** (skills commonly invoked together):
- [`/inventorying-apis`](../inventorying-apis/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/mapping-attack-surface`](../mapping-attack-surface/SKILL.md)
- [`/discovering-shadow-apis`](../discovering-shadow-apis/SKILL.md)

## Performance Notes

- Use `explore` resolver for aggregated/grouped views and `entities` resolver for detailed inventories.
- Edge queries require entity ID: use the singular `entity(id: ...)` resolver, not the plural `entities` resolver.
- Dependency mapping requires N+1 queries (one to list services, one per service for edges).

## Troubleshooting

1. **No dedicated environments endpoint.** Derive the environment list from entity attributes. Always query SERVICE entities with a high limit (500+).

2. **Time window sensitivity.** The `between` argument is mandatory. For historical analysis, widen the window but be aware that very large windows may return stale data.

3. **Limit and pagination.** Always compare `total` to the length of `results` and warn the user if they differ.

4. **Environment name is case-sensitive.** The `filterBy` value must match exactly. Enumerate environments first and use the exact strings returned.

5. **Edge queries require entity ID.** You cannot query edges on a list from `entities`. Use `entity(id: ...)`.

6. **Attribute aliases are required for multiple attributes.** Use GraphQL aliases (e.g., `nameAttr: attribute(...)`) to avoid field name collisions.

7. **Environment may be empty or null.** Filter these out or group under a "no environment" label.

8. **Cross-environment edges.** Service dependency edges can cross environment boundaries. Always include the environment attribute of neighbors.
