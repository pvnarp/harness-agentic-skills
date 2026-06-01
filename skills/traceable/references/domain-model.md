# Traceable API Domain Model

## Contents

- [1. What Traceable Is](#1-what-traceable-is)
- [2. MCP Tools Workflow](#2-mcp-tools-workflow)
  - [Tool Calling Sequence](#tool-calling-sequence)
  - [Supplementary Tools](#supplementary-tools)
  - [Schema Scale](#schema-scale)
- [3. The Three Query Patterns](#3-the-three-query-patterns)
  - [Pattern 1: Entity/Attribute (Dynamic Field Access)](#pattern-1-entityattribute-dynamic-field-access)
  - [Pattern 2: Selection/Aggregation (Typed Enum Access)](#pattern-2-selectionaggregation-typed-enum-access)
  - [Pattern 3: Standard GraphQL (Direct Field Access)](#pattern-3-standard-graphql-direct-field-access)
  - [Pattern Summary](#pattern-summary)
- [4. Domain Clusters](#4-domain-clusters)
  - [Cluster 1: API Inventory & Discovery](#cluster-1-api-inventory-discovery)
  - [Cluster 2: Risk & Posture](#cluster-2-risk-posture)
  - [Cluster 3: Vulnerability Management](#cluster-3-vulnerability-management)
  - [Cluster 4: Threat Detection & Actor Intelligence](#cluster-4-threat-detection-actor-intelligence)
  - [Cluster 5: Security Testing (AST)](#cluster-5-security-testing-ast)
  - [Cluster 6: Policy & Configuration](#cluster-6-policy-configuration)
- [5. Core Entity Spine & Relationships](#5-core-entity-spine-relationships)
  - [Relationship Details](#relationship-details)
  - [Cross-Cutting Dimensions](#cross-cutting-dimensions)
- [6. Data Model Details](#6-data-model-details)
  - [6.1 API Entity (109 attributes)](#61-api-entity-109-attributes)
  - [6.2 SERVICE Entity (34 attributes)](#62-service-entity-34-attributes)
  - [6.3 DOMAIN Entity (23 attributes)](#63-domain-entity-23-attributes)
  - [6.4 ACTOR Entity (35 attributes)](#64-actor-entity-35-attributes)
  - [6.5 VulnerabilityV3 (150 fields)](#65-vulnerabilityv3-150-fields)
  - [6.6 ThreatActivity (76 fields)](#66-threatactivity-76-fields)
  - [6.7 ApiInsight (Per-API Deep Dive)](#67-apiinsight-per-api-deep-dive)
  - [6.8 Data Classification](#68-data-classification)
- [7. Key Queries by Use Case](#7-key-queries-by-use-case)
  - [7.1 API Inventory & Discovery](#71-api-inventory-discovery)
  - [7.2 Vulnerability Management](#72-vulnerability-management)
  - [7.3 Threat Detection](#73-threat-detection)
  - [7.4 Actor Intelligence](#74-actor-intelligence)
  - [7.5 Risk Analysis](#75-risk-analysis)
  - [7.6 Security Testing (AST)](#76-security-testing-ast)
  - [7.7 Configuration & Policy](#77-configuration-policy)
  - [7.8 Traffic & Observability](#78-traffic-observability)
- [8. Gotchas, Pagination, and Best Practices](#8-gotchas-pagination-and-best-practices)
  - [Critical Gotchas](#critical-gotchas)
  - [Pagination](#pagination)
  - [Best Practices](#best-practices)
- [Generating UI Links](#generating-ui-links)
- [9. High-Signal vs Low-Signal Queries](#9-high-signal-vs-low-signal-queries)
  - [Highest Signal (Use These First)](#highest-signal-use-these-first)
  - [Medium Signal (Use for Specific Needs)](#medium-signal-use-for-specific-needs)
  - [Lower Signal (Specialized Use Cases Only)](#lower-signal-specialized-use-cases-only)
- [10. Filter Operators Reference](#10-filter-operators-reference)
- [11. Quick Reference: Common Attribute Keys by Entity Type](#11-quick-reference-common-attribute-keys-by-entity-type)
  - [API Entity - Most Used Attributes](#api-entity---most-used-attributes)
  - [SERVICE Entity - Most Used Attributes](#service-entity---most-used-attributes)
  - [DOMAIN Entity - Most Used Attributes](#domain-entity---most-used-attributes)
  - [ACTOR Entity - Most Used Attributes](#actor-entity---most-used-attributes)
  - [VulnerabilityV3 - Most Used Selection Keys](#vulnerabilityv3---most-used-selection-keys)
  - [ThreatActivity - Most Used Selection Keys](#threatactivity---most-used-selection-keys)

## 1. What Traceable Is

Traceable is an API security platform. It sits in the data path of an organization's API traffic (either inline or via mirroring) and builds a living model of every API endpoint, who calls it, what data flows through it, and what threats target it. The platform then layers security testing (AST: API Security Testing), vulnerability management, threat detection, and policy enforcement on top of that model.

The mental model: Traceable is an API-aware security observability platform that also acts.

Its core capabilities:

- **API Discovery**: Automatically discovers and catalogs every API endpoint, including shadow APIs (undocumented), external APIs, and those handling sensitive data.
- **Risk Scoring**: Assigns risk scores to APIs based on impact and likelihood factors: authentication gaps, sensitive data exposure, external reachability, vulnerability counts.
- **Vulnerability Management**: Aggregates vulnerabilities from its own AST scanner, third-party DAST/SAST tools, and runtime detection into a unified view.
- **Threat Detection**: Behavioral analysis of API traffic to detect attacks: SQL injection, SSRF, XSS, credential stuffing, data exfiltration, bot activity, and more.
- **Actor Intelligence**: Tracks API consumers (actors) by IP, user identity, or session, scoring them as normal, suspicious, or malicious.
- **Policy Enforcement**: Rate limiting, IP blocking, geo-restrictions, custom detection rules. This is the "act" part of observe-and-act.
- **Data Classification**: Identifies PII, financial data, auth credentials, and maps them to compliance frameworks (PCI DSS, HIPAA, GDPR, etc.).

---

## 2. MCP Tools Workflow

Claude accesses Traceable through an MCP (Model Context Protocol) server. **Do not craft raw HTTP requests.** Instead, use these MCP tools in the following order:

### Tool Calling Sequence

| Step | MCP Tool | Purpose |
|------|----------|---------|
| 1 | `traceable-ai:get_query_time_range` | Get correct time boundaries (ISO and millis). No hardcoded dates. |
| 2 | `traceable-ai:get_attribute_mappings(scope)` | Discover valid attribute keys for a given scope (e.g., `"API"`, `"SERVICE"`, `"DOMAIN"`, `"DOMAIN_EVENT"`). |
| 3 | `traceable-ai:get_graphql_query_template_details(query_name, query_type)` | Get the query template, field metadata, sample queries, and guidelines for a specific query. |
| 4 | `traceable-ai:execute_graphql_query(meta, query)` | Execute the constructed GraphQL query. Always call steps 2-3 first. |
| 5 | `traceable-ai:get_display_urls(scope, ids, ...)` | Generate clickable Traceable UI deep links for entities found. |

### Supplementary Tools

| MCP Tool | Purpose |
|----------|---------|
| `traceable-ai:find_apis_by_regex(regex_pattern, limit)` | Quick API endpoint search by URL pattern. Returns entityId, name, serviceName, environment, riskScore. |
| `traceable-ai:get_api_insights_for_api_id(meta, api_id)` | Per-API deep dive: OpenAPI spec, risk breakdown, sensitive params, schemas. |
| `traceable-ai:get_sample_spans_for_api_id(meta, api_id)` | Sample request/response spans with headers, body, cookies. |
| `traceable-ai:get_datatypes_details_from_datatype_ids(meta, datatype_ids)` | Resolve data type IDs to human-readable names, sensitivity, descriptions. |
| `traceable-ai:get_datatypes_details_from_datatype_names(meta, datatype_names)` | Look up data types by name instead of ID. |
| `traceable-ai:get_threat_activity_timerange` | **Mandatory before any `threatActivity` query.** Returns the 4 required time filters. |
| `traceable-ai:get_vuln_enum_filter_supported_values` | **Mandatory before any `vulnerabilitiesV3` query.** Returns valid enum values for filter keys. |

### Schema Scale

| Dimension | Count |
|-----------|-------|
| Root queries | 129 |
| Mutations | 168 |
| Enums | 526 |
| Attribute scopes (entity types with dynamic fields) | 74 |
| Total attributes across all scopes | 1,634 |

The schema is large. Most of it you will never touch. This document identifies the high-signal paths.

---

## 3. The Three Query Patterns

Traceable's GraphQL API uses three distinct data access patterns. Understanding which pattern a query uses is the single most important thing for building skills against this API.

### Pattern 1: Entity/Attribute (Dynamic Field Access)

**Used by**: `entities`, `explore`

Fields are not statically typed in the schema. Instead, you access them via an `attribute(expression: {key: "fieldName"})` function call, aliased to a readable name. Numeric/metric fields use `metric(expression: {key: "fieldName"}) { sum { value } }` instead.

```graphql
query {
  entities(
    scope: "API",
    between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2025-01-02T00:00:00.000Z"},
    limit: 5,
    includeInactive: true,
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE}
    ]
  ) {
    total
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      riskScore: attribute(expression: {key: "apiRiskScore"})
      isExternal: attribute(expression: {key: "isExternal"})
      serviceName: attribute(expression: {key: "serviceName"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
    }
  }
}
```

**Key details**:
- Use `scope: "API"`, **not** `type: API`. The scope is a quoted string.
- Use `attribute(expression: {key: "..."})`, **not** `attribute(key: "...")`.
- Use `metric(expression: {key: "..."}) { sum { value } }` for numeric fields: `numCalls`, `actorCount`, `errorCount`, `exceptionCount`, `duration`, `bytesReceived`, `bytesSent`, `securityEventsCount`, `threatScore`.
- Datetime strings must use `.000Z` suffix (e.g., `"2025-01-01T00:00:00.000Z"`).
- Always include `includeInactive: true`.
- Always include the default filters for `isLearnt` and `apiDiscoveryState` (unless explicitly searching for unlearnt APIs).
- Use `keyExpression: {key: "..."}` in `filterBy` and `orderBy`, **not** `{key: "..."}` directly.
- The `attribute()` call returns an `Unknown` type (dynamically typed). Values can be strings, booleans, numbers, arrays, or maps.
- You MUST alias the attribute call (e.g., `name: attribute(expression: {key: "name"})`) or you will get collisions in the response.
- The `between` time range is **required** for `entities`. Omitting it is a schema error.
- Available attributes vary by entity scope (API has 109, SERVICE has 34, etc.).

### Pattern 2: Selection/Aggregation (Typed Enum Access)

**Used by**: `vulnerabilitiesV3`, `threatActivity`, `searchAst`

Fields are accessed via `selection(key: ENUM_VALUE)` and `aggregation(key: ENUM_VALUE, aggregation: TYPE)` calls:

**vulnerabilitiesV3 example:**
```graphql
query {
  vulnerabilitiesV3(limit: 10, filter: {
    relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}
  }) {
    total
    count
    results {
      id: selection(key: VULNERABILITY_ID) { value }
      severity: selection(key: SEVERITY) { value }
      category: selection(key: VULNERABILITY_CATEGORY) { value }
      title: selection(key: VULNERABILITY_TITLE) { value }
      apiName: selection(key: ENTITY_NAME) { value }
      status: selection(key: STATUS) { value }
    }
  }
}
```

**threatActivity example (mandatory time filters):**
```graphql
query {
  threatActivity(
    limit: 20,
    filterBy: [
      {key: START_TIME_MILLIS, operator: GREATER_THAN_OR_EQUAL_TO, value: "<startTimeMillis>", type: ATTRIBUTE},
      {key: START_TIME_MILLIS, operator: LESS_THAN, value: "<endTimeMillis>", type: ATTRIBUTE},
      {key: LAST_SEEN_MILLIS, operator: GREATER_THAN_OR_EQUAL_TO, value: "<startTimeMillis>", type: ATTRIBUTE},
      {key: LAST_SEEN_MILLIS, operator: LESS_THAN, value: "<endTimeMillis>", type: ATTRIBUTE},
      {key: ACTIVITY_STATUS, operator: NOT_IN, value: ["Internal", "Tagged", "Excluded"], type: ATTRIBUTE}
    ]
  ) {
    total
    results {
      id: selection(key: ID) { value type }
      threatType: selection(key: TYPE) { value type }
      behaviour: selection(key: BEHAVIOUR) { value type }
      severityLevel: selection(key: SEVERITY_LEVEL) { value type }
      apiIds: selection(key: API_IDS) { value type }
      eventsCount: selection(key: EVENTS_COUNT) { value type }
    }
  }
}
```

**Key details**:
- The enum keys (like `SEVERITY`, `STATUS`) are defined in schema enums (`VulnerabilityV3Field`, `ThreatActivityField`).
- `selection` returns a `{ value }` wrapper for vulnerabilities, and `{ value type }` for threatActivity.
- Filters use a nested structure for vulnerabilities: `relationalFilter` for simple conditions, `logicalFilter` for AND/OR composition.
- `aggregation` is used for computed values (counts, sums) and takes an aggregation type (e.g., `DISTINCTCOUNT`).
- **threatActivity mandatory time filters**: Always call `traceable-ai:get_threat_activity_timerange` first. The 4 time filters (START_TIME_MILLIS >=, START_TIME_MILLIS <, LAST_SEEN_MILLIS >=, LAST_SEEN_MILLIS <) are **required**.
- **threatActivity default filter**: Always include `ACTIVITY_STATUS NOT_IN ["Internal", "Tagged", "Excluded"]`.
- **threatActivity field names are plural**: Use `API_IDS` not `API_ID`, `SERVICE_IDS` not `SERVICE_ID`, etc.
- **vulnerabilitiesV3**: Always call `traceable-ai:get_vuln_enum_filter_supported_values` first to get valid enum values for filter keys.

### Pattern 3: Standard GraphQL (Direct Field Access)

**Used by**: Most other queries: `policies`, `labels`, `dataTypes`, `dataSets`, `notificationRules`, `certificates`, `apiInsightByApiId`, etc.

Standard, statically-typed GraphQL. Fields are accessed directly:

```graphql
query {
  dataTypes {
    id
    name
    category
    sensitivity
  }
}
```

No special access pattern. Just normal GraphQL.

### Pattern Summary

| Pattern | Queries | Field Access | Filter Style |
|---------|---------|-------------|-------------|
| Entity/Attribute | `entities`, `explore` | `attribute(expression: {key: "string"})` for strings/booleans; `metric(expression: {key: "string"}) { sum { value } }` for numerics | `filterBy: [{keyExpression: {key: "..."}, operator, value, type: ATTRIBUTE}]` |
| Selection/Aggregation | `vulnerabilitiesV3`, `threatActivity`, `searchAst` | `selection(key: ENUM) { value }` (vulns) or `{ value type }` (threats) | `logicalFilter`/`relationalFilter` (vulns); `filterBy` with mandatory time filters (threats) |
| Standard | Everything else | Direct field names | Varies per query |

---

## 4. Domain Clusters

The Traceable domain decomposes into six functional clusters. Each cluster has a distinct purpose and a distinct set of queries.

### Cluster 1: API Inventory & Discovery

**Purpose**: "What APIs do we have, and what do we know about them?"

This is the foundation. Every other cluster references back to API entities.

**Primary queries**: `entities(scope: "API")`, `entities(scope: "SERVICE")`, `entities(scope: "DOMAIN")`, `apiInsightByApiId`, `traceable-ai:find_apis_by_regex`

**Key concepts**:
- **Shadow APIs**: Discovered in traffic but not in any spec (`isShadow: true`). These are often the highest-risk endpoints because nobody knows they exist.
- **External APIs**: Reachable from outside the organization's network (`isExternal: true`).
- **Learnt APIs**: Traceable has built a behavioral model from observed traffic (`isLearnt: true`).
- **API Discovery State**: Lifecycle state of the API (`apiDiscoveryState`).
- **Discovery Sources**: How the API was found (traffic observation, spec import, etc.) (`discoverySources`).

**Live counts from the environment**:

| Metric | Count |
|--------|-------|
| Total APIs | 991 |
| Services | 107 |
| Domains | 105 |
| Shadow APIs | 259 |
| External APIs | 220 |
| APIs handling PII/sensitive data | 508 |
| Unauthenticated APIs | 221 |

### Cluster 2: Risk & Posture

**Purpose**: "How risky is each API, and why?"

Risk scoring is a composite model based on two axes:
- **Impact**: What damage could exploitation cause? (Driven by: sensitive data exposure, external reachability, authentication gaps)
- **Likelihood**: How likely is exploitation? (Driven by: known vulnerabilities, attack surface, threat activity)

**Primary queries**: `entities(scope: "API")` with risk attributes, `traceable-ai:get_api_insights_for_api_id`

**Key attributes**:
- `apiRiskScore` / `apiRiskScoreCategory`: the main risk score (0-100) and category (LOW/MEDIUM/HIGH/CRITICAL)
- `riskImpactScore` / `riskImpactFactors`: impact axis breakdown
- `riskLikelihoodScore` / `riskLikelihoodFactors`: likelihood axis breakdown
- `threatScore` / `threatIndex`: threat-specific scoring

**Note**: Many APIs will have null or 0 risk scores. This is normal for APIs with low traffic or insufficient observation data.

### Cluster 3: Vulnerability Management

**Purpose**: "What security weaknesses exist, and what's their status?"

Vulnerabilities come from multiple sources: Traceable's own AST scanner, runtime detection, and third-party integrations. They are unified into a single model.

**Primary queries**: `vulnerabilitiesV3`, `searchAst`, `scans`, `scanSummaryReport`

**Severity distribution (open vulnerabilities)**:

| Severity | Count |
|----------|-------|
| CRITICAL | 173 |
| HIGH | 265 |
| MEDIUM | 8,130 |
| LOW | 3,847 |
| INFORMATION | 198 |
| **Total** | **12,613** |

**Top vulnerability categories**:

| Category | Count | Notes |
|----------|-------|-------|
| Sonar | 10,371 | Traceable's runtime detection engine |
| Foobar | 401 | Third-party integration |
| Traceable | 311 | AST scanner findings |
| security_misconfiguration | 270 | Missing security headers, CORS issues |
| api_governance | 166 | API design/governance violations |
| insecure_design | 137 | Structural security issues |
| security_headers | 135 | Missing/weak headers |
| Data Compliance | 100 | Compliance violations |
| authentication | 49 | Auth weaknesses |
| rce | 42 | Remote code execution |
| authorization | 33 | Authz failures |
| xss | 26 | Cross-site scripting |
| sqli | 6 | SQL injection |
| ssrf | 6 | Server-side request forgery |

**Vulnerability statuses**: `VULNERABILITY_STATUS_OPEN`, `VULNERABILITY_STATUS_ACCEPTED_RISK`, `VULNERABILITY_STATUS_NOT_A_VULNERABILITY`, `VULNERABILITY_STATUS_UNDER_REVIEW`, `VULNERABILITY_STATUS_FIXED`, `VULNERABILITY_STATUS_REOPENED`

### Cluster 4: Threat Detection & Actor Intelligence

**Purpose**: "Who is attacking us, what are they doing, and how bad is it?"

Traceable tracks threat activity at two levels: the activity itself (what happened) and the actor behind it (who did it).

**Primary queries**: `threatActivity`, `entities(scope: "ACTOR")`, `events`

**Actor model**:
- Actors are identified by IP, user ID, session, or other identity types (`actorIdType`).
- Each actor gets a score and category (LOW/MEDIUM/HIGH/CRITICAL).
- Actors have a status: NORMAL, SUSPICIOUS, or MALICIOUS.
- IP intelligence enrichment: reputation, geolocation, ISP, abuse velocity.

**Threat activity model**:
- Activities are behavioral detections: "this actor performed SQL injection against this API."
- Each activity has: type, behavior, security family, severity, confidence, impact.
- Activities link to actors, APIs, services, and environments.

**Live count**: 3,155 tracked actors.

### Cluster 5: Security Testing (AST)

**Purpose**: "What did our active security scans find?"

AST (API Security Testing) is Traceable's DAST-like scanner. It runs test suites against APIs, attempting known attack patterns and checking responses.

**Primary queries**: `scans`, `scanInfos`, `scanOverview`, `scanSummaryReport`, `searchAst`, `astPolicies`

**Key flow**: Scans -> Vulnerabilities. AST scan results feed into the vulnerability management cluster. The `searchAst` query provides a specialized view into AST-specific results.

### Cluster 6: Policy & Configuration

**Purpose**: "What rules are in place, and how is the platform configured?"

This cluster covers the "act" side of the platform: what happens when threats are detected.

**Primary queries**: `policies`, `rateLimitingRules`, `ipRangeRules`, `regionRules`, `maliciousSourcesRules`, `customSignatureRules`, `detectionExclusionRules`, `sessionIdentificationRulesV2`, `userAttributionRulesV2`, `notificationRules`, `notificationChannels`, `certificates`

**Policy types include**:
- **Rate limiting**: Throttle APIs based on request volume
- **IP rules**: Allow/block specific IPs or ranges
- **Region rules**: Geographic restrictions
- **Malicious sources**: Block known-bad sources (Tor exit nodes, known botnets, etc.)
- **Custom signatures**: User-defined detection rules
- **Detection exclusions**: Suppress false positives
- **Session/User attribution**: How to identify sessions and users in traffic
- **Notification rules**: Alert routing to channels (Slack, email, SIEM, etc.)

---

## 5. Core Entity Spine & Relationships

The entity model has a clear hierarchy. Understanding it prevents confusion:

```
DOMAIN (105)
  └── SERVICE (107)
       └── API (991)
            ├── has ACTOR(s) (3,155 total)
            ├── has VULNERABILITY(ies) (12,613 open)
            ├── has THREAT ACTIVITY
            ├── has SPANS (individual API calls)
            └── has TRACES (distributed transaction chains)
```

### Relationship Details

| Parent | Child | Link Field(s) |
|--------|-------|---------------|
| DOMAIN | SERVICE | `domainId`, `domainName` on API/SERVICE |
| SERVICE | API | `serviceId`, `serviceName` on API |
| API | Vulnerability | `ENTITY_ID`, `API_ID` on vulnerability |
| API | Threat Activity | `API_ID`, `API_NAME` on threat activity |
| API | Actor | Actor queries filter by API; actors span multiple APIs |
| API | Span | Spans reference API by ID |

### Cross-Cutting Dimensions

These dimensions slice across the entity hierarchy:

- **Environment**: The deployment environment (prod, staging, dev). Almost every query benefits from environment filtering.
- **Labels**: User-defined tags applied to entities for organization.
- **Data Types**: Classification of data flowing through APIs (SSN, credit card, email, etc.).
- **Data Sets**: Compliance frameworks grouping data types (PCI DSS, HIPAA, GDPR, etc.).

---

## 6. Data Model Details

### 6.1 API Entity (109 attributes)

The API entity is the center of gravity. Everything references back to it.

#### Identity & Location

| Attribute | Type | Description |
|-----------|------|-------------|
| `name` | STRING | Endpoint name (e.g., "POST /api/v1/users") |
| `httpUrl` | STRING | Full URL pattern |
| `httpMethod` | STRING | HTTP method (GET, POST, PUT, DELETE, etc.) |
| `serviceId` | STRING | Parent service ID |
| `serviceName` | STRING | Parent service name |
| `domainId` | STRING | Parent domain ID |
| `domainName` | STRING | Parent domain name |
| `environment` | STRING | Deployment environment |

#### Classification & Discovery

| Attribute | Type | Description |
|-----------|------|-------------|
| `isExternal` | BOOLEAN | Reachable from outside the org |
| `isAuthenticated` | BOOLEAN | Requires authentication |
| `isShadow` | BOOLEAN | Discovered but undocumented |
| `hasPii` | BOOLEAN | Handles sensitive/PII data |
| `isLearnt` | BOOLEAN | Behavioral model built from traffic |
| `isEncrypted` | BOOLEAN | Uses TLS/encryption |
| `isGenAi` | BOOLEAN | AI/GenAI endpoint |
| `isAiAsset` | BOOLEAN | AI asset |
| `apiDiscoveryState` | STRING | Discovery lifecycle state |
| `discoverySources` | STRING_ARRAY | How the API was discovered |
| `authTypes` | STRING_ARRAY | Authentication types used |
| `labels` | STRING_ARRAY | User-defined labels |

#### Data Classification

| Attribute | Type | Description |
|-----------|------|-------------|
| `piiTypes` | STRING_ARRAY | Types of sensitive data |
| `dataTypeIds` | STRING_ARRAY | Data type IDs |
| `dataSetIds` | STRING_ARRAY | Compliance framework IDs |
| `requestDataTypeIds` | STRING_ARRAY | Data types in requests |
| `responseDataTypeIds` | STRING_ARRAY | Data types in responses |
| `securityHeaders` | STRING_ARRAY | Security headers present |

#### Risk & Threat

| Attribute | Type | Description |
|-----------|------|-------------|
| `apiRiskScore` | DOUBLE | Composite risk score (0-100) |
| `apiRiskScoreCategory` | STRING | LOW / MEDIUM / HIGH / CRITICAL |
| `riskScore` | DOUBLE | Alternative risk score field |
| `riskScoreCategory` | STRING | Alternative risk category field |
| `riskImpactScore` | DOUBLE | Impact sub-score |
| `riskLikelihoodScore` | DOUBLE | Likelihood sub-score |
| `riskImpactFactors` | STRING_MAP | Breakdown of impact contributors |
| `riskLikelihoodFactors` | STRING_MAP | Breakdown of likelihood contributors |
| `threatScore` | LONG | Threat-specific score |
| `threatIndex` | STRING | Threat index classification |
| `securityEventsCount` | LONG | Number of security events |
| `sensitivity` | LONG | Data sensitivity level |

#### Traffic Metrics

| Attribute | Type | Description |
|-----------|------|-------------|
| `numCalls` | LONG | Total API calls in time range |
| `actorCount` | LONG | Unique actors/consumers |
| `errorCount` | LONG | Error responses |
| `exceptionCount` | LONG | Backend exceptions |
| `duration` | LONG | Average response time |
| `bytesReceived` | LONG | Total bytes received |
| `bytesSent` | LONG | Total bytes sent |

#### Timestamps

| Attribute | Type | Description |
|-----------|------|-------------|
| `createdTime` | TIMESTAMP | When the API was first discovered |
| `lastCalledTime` | TIMESTAMP | Last time traffic was observed |

### 6.2 SERVICE Entity (34 attributes)

Services group APIs. A service typically maps to a microservice or application.

| Key Attribute | Type | Description |
|--------------|------|-------------|
| `name` | STRING | Service name |
| `environment` | STRING | Deployment environment |
| `id` | STRING | Service ID |
| `hostHeader` | STRING | HTTP Host header |
| `applicationType` | STRING | Application type classification |
| `cluster` | STRING | Kubernetes cluster |
| `namespace` | STRING | Kubernetes namespace |
| `labels` | STRING_ARRAY | User-defined labels |
| `numCalls` | LONG | Total calls to all APIs in service |
| `actorCount` | LONG | Unique actors across all APIs |
| `errorCount` | LONG | Total errors across all APIs |
| `duration` | LONG | Average response time |
| `threatScore` | LONG | Aggregate threat score |
| `securityEventsCount` | LONG | Total security events |
| `createdTime` | TIMESTAMP | First discovery time |
| `lastCalledTime` | TIMESTAMP | Last traffic time |
| `lastUpdateTime` | TIMESTAMP | Last metadata update |
| `discoverySources` | STRING_ARRAY | Discovery sources |

### 6.3 DOMAIN Entity (23 attributes)

Domains represent network domains (e.g., `api.example.com`). They are the top of the entity hierarchy.

| Key Attribute | Type | Description |
|--------------|------|-------------|
| `name` | STRING | Domain name |
| `environment` | STRING | Deployment environment |
| `id` | STRING | Domain ID |
| `isExternal` | BOOLEAN | External-facing domain |
| `isIpAddress` | BOOLEAN | Domain is an IP address (not a hostname) |
| `isLearnt` | BOOLEAN | Behavioral model built |
| `numCalls` | LONG | Total calls across domain |
| `createdTime` | TIMESTAMP | First discovery time |
| `lastCalledTime` | TIMESTAMP | Last traffic time |

### 6.4 ACTOR Entity (35 attributes)

Actors are API consumers: humans, services, bots, or attackers.

| Key Attribute | Type | Description |
|--------------|------|-------------|
| `actorId` | STRING | Actor identifier (IP, user ID, etc.) |
| `actorIdType` | STRING | Identity type. Values: `ACTOR_ID_TYPE_IP_ADDRESS`, etc. |
| `score` | DOUBLE | Threat score for this actor |
| `scoreCategory` | STRING | LOW / MEDIUM / HIGH / CRITICAL |
| `status` | STRING | NORMAL / SUSPICIOUS / MALICIOUS |
| `state` | STRING | Actor state |
| `country` | STRING | Geolocation: country |
| `city` | STRING | Geolocation: city |
| `device` | STRING | Device fingerprint |
| `ipAddress` | STRING | Primary IP address |
| `ipAddresses` | STRING_ARRAY | All known IP addresses |
| `hasIpExternal` | BOOLEAN | Any IP is external |
| `mostSuspiciousIp` | STRING | Highest-risk IP |
| `mostSuspiciousIpReputation` | STRING | IP reputation score |
| `mostSuspiciousIpReputationLevel` | STRING | IP reputation category |
| `mostSuspiciousIpCategories` | STRING_ARRAY | IP threat categories |
| `mostSuspiciousIpConnectionType` | STRING | Connection type (residential, datacenter, etc.) |
| `mostSuspiciousIpAbuseVelocity` | STRING | IP abuse velocity |
| `environment` | STRING | Environment |
| `labels` | STRING_ARRAY | User-defined labels |

### 6.5 VulnerabilityV3 (150 fields)

Vulnerabilities are the richest entity in the model. They unify findings from AST scans, runtime detection, and third-party integrations.

#### Core Fields

| Field (Enum Key) | Description |
|-------------------|-------------|
| `VULNERABILITY_ID` | Unique vulnerability ID |
| `SCAN_ID` | Source scan ID (for AST findings) |
| `SUITE_ID` | Test suite ID |
| `VULNERABILITY_CATEGORY` | Source/category (Traceable, Sonar, etc.) |
| `VULNERABILITY_SUB_CATEGORY` | Sub-category |
| `VULNERABILITY_TITLE` | Human-readable title |
| `DISPLAY_NAME` | Display name |
| `SEVERITY` | CRITICAL / HIGH / MEDIUM / LOW / INFORMATION |
| `STATUS` | Open, fixed, accepted risk, etc. |
| `DESCRIPTION` | Full description |
| `MITIGATION` | Remediation guidance |
| `IMPACT` | Impact description |
| `REFERENCES` | External reference URLs |
| `SOURCES` | Detection source(s) |

#### Classification Fields

| Field | Description |
|-------|-------------|
| `OWASP` | OWASP Top 10 mapping |
| `OWASP_API_TOP10` | OWASP API Security Top 10 mapping |
| `CVSS_SCORE` | CVSS score |
| `CVSS_VECTOR_STRING` | CVSS vector string |
| `CVE` | CVE identifier(s) |
| `CWE` | CWE identifier(s) |

#### Linked Entity Fields

| Field | Description |
|-------|-------------|
| `ENTITY_ID` | Affected entity ID |
| `ENTITY_NAME` | Affected entity name |
| `AFFECTED_ENTITY_TYPE` | Entity type (API, SERVICE, etc.) |
| `API_ID` | Affected API ID |
| `SERVICE_ID` | Service ID |
| `ENVIRONMENT_ID` | Environment ID |

#### API Context Fields

| Field | Description |
|-------|-------------|
| `API_IS_LEARNT` | Is the affected API learnt? |
| `API_DISCOVERY_STATE` | API discovery state |
| `API_IS_EXTERNAL` | Is the API external? |
| `API_LABELS` | API labels |
| `API_DATATYPES` | Data types on the API |
| `API_IS_AUTHENTICATED` | Is the API authenticated? |
| `API_HAS_SENSITIVE_DATA` | Does the API handle sensitive data? |
| `API_RISK_CATEGORY` | API risk category |

#### Timestamps

| Field | Description |
|-------|-------------|
| `CREATED_TIMESTAMP_MILLIS` | When the vulnerability was first found |
| `CLOSED_TIMESTAMP_MILLIS` | When it was closed/fixed |
| `LAST_SEEN_TIMESTAMP_MILLIS` | Last observation time |

#### Ownership & Triage

| Field | Description |
|-------|-------------|
| `OWNER` | Assigned owner |
| `IS_FALSE_POSITIVE` | False positive flag |

#### Vulnerability Filter Structure

Filters for `vulnerabilitiesV3` use a nested structure unlike other queries:

```graphql
# Simple filter
filter: {
  relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}
}

# Compound filter (AND)
filter: {
  logicalFilter: {
    operator: AND
    filters: [
      {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}},
      {relationalFilter: {key: SEVERITY, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}}
    ]
  }
}
```

### 6.6 ThreatActivity (76 fields)

Threat activities represent detected security events: behavioral anomalies, attack attempts, policy violations.

#### Core Fields

| Field (Enum Key) | Description |
|-------------------|-------------|
| `ID` | Activity ID |
| `TYPE` | Threat type |
| `BEHAVIOUR` | Specific behavior detected |
| `BEHAVIOUR_ID` | Behavior ID |
| `SECURITY_FAMILY` | Security family (injection, authentication, etc.) |
| `SECURITY_RELEVANCE` | Relevance classification |
| `CATEGORIES` | Threat categories |
| `STATUS` | Status (ACTIVE, etc.) |
| `IS_ACTIVE` | Is currently active |
| `ACTIVITY_STATUS` | Detailed activity status |
| `IS_BLOCKED` | Was the activity blocked |

#### Scoring

| Field | Description |
|-------|-------------|
| `CONFIDENCE_SCORE` | Detection confidence (0-100) |
| `CONFIDENCE_LEVEL` | Confidence category |
| `IMPACT_SCORE` | Impact score |
| `SEVERITY_SCORE` | Severity score |
| `SEVERITY_LEVEL` | Severity category |
| `EVENTS_COUNT` | Number of events in this activity |

#### Linked Entities

| Field | Description |
|-------|-------------|
| `ACTOR_ENTITY_ID` | Actor behind the activity |
| `ACTOR_SCORE` | Actor's threat score |
| `API_ID` | Targeted API |
| `API_NAME` | Targeted API name |
| `API_URI` | Targeted API URI |
| `API_IS_EXTERNAL` | Is the targeted API external |
| `API_LEARNING_STATE` | API learning state |
| `API_HAS_PII` | Does the API handle PII |
| `API_IS_AUTHENTICATED` | Is the API authenticated |
| `API_RISK_CATEGORY` | API risk category |
| `SERVICE_ID` | Service ID |
| `SERVICE_NAME` | Service name |
| `DOMAIN_IDS` | Domain IDs |
| `ENVIRONMENT` | Environment |

#### Actor Context

| Field | Description |
|-------|-------------|
| `USER_IP_ADDRESSES` | Actor IP addresses |
| `USER_DEVICES` | Actor devices |
| `USER_COUNTRIES` | Actor countries |
| `SESSION_IDS` | Session IDs |
| `IP_REPUTATION_LEVELS` | IP reputation levels |
| `IP_TYPES` | IP types |
| `HAS_EXTERNAL_IP` | Has external IP |
| `IP_ASNS` | IP ASNs |
| `IP_ORGANISATIONS` | IP organizations |
| `IP_ABUSE_VELOCITIES` | IP abuse velocities |

#### API Context

| Field | Description |
|-------|-------------|
| `ANY_API_IS_AUTHENTICATED` | Any targeted API is authenticated |
| `ANY_API_HAS_SENSITIVE_DATA` | Any targeted API has sensitive data |
| `ANY_API_IS_SHADOW` | Any targeted API is shadow |
| `SENSITIVE_DATA_TYPES` | Sensitive data types involved |
| `HTTP_REQUEST_METHODS` | HTTP methods used |

#### Timestamps

| Field | Description |
|-------|-------------|
| `START_TIME_MILLIS` | Activity start time |
| `LAST_SEEN_MILLIS` | Last observed time |

### 6.7 ApiInsight (Per-API Deep Dive)

The `apiInsightByApiId` query returns a rich, pre-computed analysis of a single API. This is the best query for getting deep context on a specific endpoint.

```graphql
query {
  apiInsightByApiId(id: "api-uuid-here") {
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
      riskImpactFactors
      riskLikelihoodFactors
    }
    openApiSpec
    openApiSpecYaml
    requestSchema
    responseSchema
  }
}
```

**Why this matters**: This is the single richest query for API context. It includes the inferred OpenAPI spec, request/response schemas, sensitive parameter details, status code distributions, and the full risk breakdown. Use this when you need to answer "tell me everything about this API."

### 6.8 Data Classification

#### DataTypes

Data types are the classification labels Traceable applies to data flowing through APIs. Examples: Social Security Number, Credit Card Number, Email Address, Bearer Token.

Query: `dataTypes` (standard pattern)

#### DataSets (Compliance Frameworks)

Data sets group data types into compliance frameworks:

| Framework | Scope |
|-----------|-------|
| PCI DSS | Payment card industry |
| HIPAA | Healthcare |
| GDPR | EU data protection |
| PII India | Indian personal data |
| PII UK | UK personal data |
| PII Canada | Canadian personal data |
| PII North America | North American personal data |
| PII International | International personal data |
| General Personal Info | General PII |
| Sensitive Personal Info | Sensitive PII |
| Banking Info | Financial data |
| AWS Auth | AWS credentials |
| Azure Auth | Azure credentials |
| GCP Auth | GCP credentials |
| Generic Auth | Generic authentication data |

Query: `dataSets` (standard pattern)

---

## 7. Key Queries by Use Case

### 7.1 API Inventory & Discovery

**"List all APIs"** (call `traceable-ai:get_query_time_range` first for time values)
```graphql
query {
  entities(
    scope: "API",
    between: {startTime: "<from traceable-ai:get_query_time_range>", endTime: "<from traceable-ai:get_query_time_range>"},
    limit: 50,
    includeInactive: true,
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
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      isShadow: attribute(expression: {key: "isShadow"})
      hasPii: attribute(expression: {key: "hasPii"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
    }
  }
}
```

**"Find shadow APIs"**
```graphql
query {
  entities(
    scope: "API",
    between: {startTime: "<from traceable-ai:get_query_time_range>", endTime: "<from traceable-ai:get_query_time_range>"},
    limit: 50,
    includeInactive: true,
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "isShadow"}, operator: EQUALS, value: true, type: ATTRIBUTE}
    ]
  ) {
    total
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      isExternal: attribute(expression: {key: "isExternal"})
      hasPii: attribute(expression: {key: "hasPii"})
      createdTime: attribute(expression: {key: "createdTime"})
    }
  }
}
```

**Alternative: Use `traceable-ai:find_apis_by_regex`** for quick pattern-based API search without constructing a full GraphQL query.

**"Find unauthenticated external APIs with PII"** (high-risk combination)
```graphql
query {
  entities(
    scope: "API",
    between: {startTime: "<from traceable-ai:get_query_time_range>", endTime: "<from traceable-ai:get_query_time_range>"},
    limit: 50,
    includeInactive: true,
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE},
      {keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: false, type: ATTRIBUTE},
      {keyExpression: {key: "isExternal"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "hasPii"}, operator: EQUALS, value: true, type: ATTRIBUTE}
    ]
  ) {
    total
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
    }
  }
}
```

**"List all services"**
```graphql
query {
  entities(
    scope: "SERVICE",
    between: {startTime: "<from traceable-ai:get_query_time_range>", endTime: "<from traceable-ai:get_query_time_range>"},
    limit: 50,
    includeInactive: true
  ) {
    total
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      environment: attribute(expression: {key: "environment"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      errorCount: metric(expression: {key: "errorCount"}) { sum { value } }
      threatScore: metric(expression: {key: "threatScore"}) { sum { value } }
    }
  }
}
```

### 7.2 Vulnerability Management

**"Get open critical/high vulnerabilities"**
```graphql
query {
  vulnerabilitiesV3(limit: 20, filter: {
    logicalFilter: {
      operator: AND
      filters: [
        {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}},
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
      apiName: selection(key: ENTITY_NAME) { value }
      apiId: selection(key: ENTITY_ID) { value }
      status: selection(key: STATUS) { value }
      created: selection(key: CREATED_TIMESTAMP_MILLIS) { value }
    }
  }
}
```

**"Vulnerability summary by severity"**
```graphql
query {
  vulnerabilitiesV3(limit: 10, filter: {
    relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}
  }, groupBy: [{key: SEVERITY}]) {
    total
    count
    results {
      severity: selection(key: SEVERITY) { value }
      count: aggregation(key: VULNERABILITY_ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

**"Vulnerabilities for a specific API"**
```graphql
query {
  vulnerabilitiesV3(limit: 20, filter: {
    logicalFilter: {
      operator: AND
      filters: [
        {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}},
        {relationalFilter: {key: ENTITY_ID, operator: EQUALS, value: "api-uuid-here"}}
      ]
    }
  }) {
    total
    results {
      title: selection(key: VULNERABILITY_TITLE) { value }
      severity: selection(key: SEVERITY) { value }
      description: selection(key: DESCRIPTION) { value }
      mitigation: selection(key: MITIGATION) { value }
    }
  }
}
```

### 7.3 Threat Detection

**Important**: Always call `traceable-ai:get_threat_activity_timerange` first to get the 4 mandatory time filters.

**"Active threat activities"**
```graphql
query {
  threatActivity(
    limit: 20,
    filterBy: [
      {key: START_TIME_MILLIS, operator: GREATER_THAN_OR_EQUAL_TO, value: "<startTimeMillis from traceable-ai:get_threat_activity_timerange>", type: ATTRIBUTE},
      {key: START_TIME_MILLIS, operator: LESS_THAN, value: "<endTimeMillis from traceable-ai:get_threat_activity_timerange>", type: ATTRIBUTE},
      {key: LAST_SEEN_MILLIS, operator: GREATER_THAN_OR_EQUAL_TO, value: "<startTimeMillis from traceable-ai:get_threat_activity_timerange>", type: ATTRIBUTE},
      {key: LAST_SEEN_MILLIS, operator: LESS_THAN, value: "<endTimeMillis from traceable-ai:get_threat_activity_timerange>", type: ATTRIBUTE},
      {key: ACTIVITY_STATUS, operator: NOT_IN, value: ["Internal", "Tagged", "Excluded"], type: ATTRIBUTE}
    ]
  ) {
    total
    results {
      id: selection(key: ID) { value type }
      threatType: selection(key: TYPE) { value type }
      behaviour: selection(key: BEHAVIOUR) { value type }
      severityLevel: selection(key: SEVERITY_LEVEL) { value type }
      confidenceLevel: selection(key: CONFIDENCE_LEVEL) { value type }
      apiIds: selection(key: API_IDS) { value type }
      serviceIds: selection(key: SERVICE_IDS) { value type }
      environment: selection(key: ENVIRONMENT) { value type }
      eventsCount: selection(key: EVENTS_COUNT) { value type }
      isBlocked: selection(key: IS_BLOCKED) { value type }
      startTime: selection(key: START_TIME_MILLIS) { value type }
      lastSeen: selection(key: LAST_SEEN_MILLIS) { value type }
    }
  }
}
```

**"Threat activity by severity"** (groupBy supports a single key only)
```graphql
query {
  threatActivity(
    limit: 10,
    filterBy: [
      {key: START_TIME_MILLIS, operator: GREATER_THAN_OR_EQUAL_TO, value: "<startTimeMillis>", type: ATTRIBUTE},
      {key: START_TIME_MILLIS, operator: LESS_THAN, value: "<endTimeMillis>", type: ATTRIBUTE},
      {key: LAST_SEEN_MILLIS, operator: GREATER_THAN_OR_EQUAL_TO, value: "<startTimeMillis>", type: ATTRIBUTE},
      {key: LAST_SEEN_MILLIS, operator: LESS_THAN, value: "<endTimeMillis>", type: ATTRIBUTE},
      {key: ACTIVITY_STATUS, operator: NOT_IN, value: ["Internal", "Tagged", "Excluded"], type: ATTRIBUTE}
    ],
    groupBy: [{key: SEVERITY_LEVEL}]
  ) {
    total
    results {
      severity: selection(key: SEVERITY_LEVEL) { value type }
      count: aggregation(key: ID, aggregation: DISTINCTCOUNT) { value type }
    }
  }
}
```

### 7.4 Actor Intelligence

**"Malicious actors"**
```graphql
query {
  entities(
    scope: "ACTOR",
    between: {startTime: "<from traceable-ai:get_query_time_range>", endTime: "<from traceable-ai:get_query_time_range>"},
    limit: 20,
    includeInactive: true,
    filterBy: [
      {keyExpression: {key: "status"}, operator: EQUALS, value: "MALICIOUS", type: ATTRIBUTE}
    ]
  ) {
    total
    results {
      entityId: id
      actorId: attribute(expression: {key: "actorId"})
      score: attribute(expression: {key: "score"})
      scoreCategory: attribute(expression: {key: "scoreCategory"})
      status: attribute(expression: {key: "status"})
      country: attribute(expression: {key: "country"})
      ipAddress: attribute(expression: {key: "ipAddress"})
      mostSuspiciousIp: attribute(expression: {key: "mostSuspiciousIp"})
      mostSuspiciousIpReputation: attribute(expression: {key: "mostSuspiciousIpReputation"})
    }
  }
}
```

### 7.5 Risk Analysis

**"Highest risk APIs"**
```graphql
query {
  entities(
    scope: "API",
    between: {startTime: "<from traceable-ai:get_query_time_range>", endTime: "<from traceable-ai:get_query_time_range>"},
    limit: 20,
    includeInactive: true,
    orderBy: [{direction: DESC, keyExpression: {key: "apiRiskScore"}}],
    filterBy: [
      {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
      {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE}
    ]
  ) {
    total
    results {
      entityId: id
      name: attribute(expression: {key: "name"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      hasPii: attribute(expression: {key: "hasPii"})
      isShadow: attribute(expression: {key: "isShadow"})
      riskImpactFactors: attribute(expression: {key: "riskImpactFactors"})
      riskLikelihoodFactors: attribute(expression: {key: "riskLikelihoodFactors"})
    }
  }
}
```

**"Deep dive on a specific API"**
```graphql
query {
  apiInsightByApiId(id: "api-uuid-here") {
    riskScore
    scoreCategory
    isLearnt
    summary
    numExecutions
    numUniqueIps
    numUniqueUsers
    apiRiskData {
      apiRiskScore
      apiRiskScoreCategory
      riskImpactFactors
      riskLikelihoodFactors
    }
    requestSensitiveParams { results { type dataTypeId count dataSetNames } }
    responseSensitiveParams { results { type dataTypeId count dataSetNames } }
    openApiSpecYaml
  }
}
```

### 7.6 Security Testing (AST)

**"Recent scan results"**
```graphql
query {
  scans(limit: 10) {
    total
    results {
      id
      status
      startTime
      endTime
    }
  }
}
```

**"Scan summary report"**
```graphql
query {
  scanSummaryReport(scanId: "scan-uuid-here") {
    ... # returns detailed scan report
  }
}
```

### 7.7 Configuration & Policy

**"List all policies"**
```graphql
query {
  policies {
    id
    name
    type
    enabled
  }
}
```

**"List notification rules"**
```graphql
query {
  notificationRules {
    id
    name
    enabled
  }
}
```

**"Get data types and compliance frameworks"**
```graphql
query {
  dataTypes { id name category sensitivity }
  dataSets { id name description }
}
```

### 7.8 Traffic & Observability

**"Get API spans (individual calls)"**
```graphql
query {
  spans(between: {startTime: "2025-01-01T00:00:00Z", endTime: "2025-01-01T01:00:00Z"}, limit: 20) {
    total
    results {
      ... # span fields
    }
  }
}
```

**"Explore analytics"** (DOMAIN_EVENT scope)
```graphql
query {
  explore(
    scope: "DOMAIN_EVENT",
    between: {startTime: "<from traceable-ai:get_query_time_range>", endTime: "<from traceable-ai:get_query_time_range>"},
    limit: 10,
    includeInactive: true,
    groupBy: {keyExpression: {key: "apiName"}},
    filterBy: [
      {keyExpression: {key: "eventStatus"}, operator: NOT_IN, value: ["TAGGED", "INTERNAL", "EXCLUDED"], type: ATTRIBUTE}
    ]
  ) {
    total
    results {
      apiName: selection(expression: {key: "apiName"}) { value }
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
    }
  }
}
```

**Note**: The `explore` query uses `scope: "DOMAIN_EVENT"` and has its own default filter (`eventStatus NOT_IN ["TAGGED", "INTERNAL", "EXCLUDED"]`). Use `selection(expression: {key: "..."})` for grouped fields and `metric(expression: {key: "..."}) { sum { value } }` for numeric aggregations.

---

## 8. Gotchas, Pagination, and Best Practices

### Critical Gotchas

1. **Always call MCP tools before `traceable-ai:execute_graphql_query`**. Call `traceable-ai:get_query_time_range` for timestamps, `traceable-ai:get_attribute_mappings` for valid attribute keys, and `traceable-ai:get_graphql_query_template_details` for query structure. Never hardcode dates or guess attribute names.

2. **`entities` always requires `between`**. The time range parameter is mandatory. Get values from `traceable-ai:get_query_time_range`. Use a wide range for inventory-style queries.

3. **Use `scope: "API"` not `type: API`**. The scope parameter is a quoted string, not a bare enum.

4. **Use `attribute(expression: {key: "..."})` not `attribute(key: "...")`**. The expression wrapper is required. Same for `filterBy` and `orderBy`: use `keyExpression: {key: "..."}` not `{key: "..."}`.

5. **Numeric fields must use `metric()` not `attribute()`**. Fields like `numCalls`, `actorCount`, `errorCount`, `exceptionCount`, `duration`, `bytesReceived`, `bytesSent`, `securityEventsCount`, `threatScore` require: `metric(expression: {key: "..."}) { sum { value } }`.

6. **Always include default filters for API entity queries**: `isLearnt = true` AND `apiDiscoveryState IN ["DISCOVERED", "UNDER_DISCOVERY"]`. Always set `includeInactive: true`.

7. **Datetime strings need `.000Z` suffix**: `"2025-01-01T00:00:00.000Z"` not `"2025-01-01T00:00:00Z"`.

8. **`attribute()` returns `Unknown` type**. The return type is dynamically typed. A BOOLEAN attribute returns the string `"true"` or `"false"`, not a native boolean. A STRING_ARRAY returns a JSON array string. Parse accordingly.

9. **VulnerabilityV3 filters are nested, not flat**. Unlike `entities` which uses `filterBy: [{keyExpression: {key: "..."}, operator, value}]`, vulnerabilities use `filter: {relationalFilter: {...}}` or `filter: {logicalFilter: {operator: AND, filters: [...]}}`. Always call `traceable-ai:get_vuln_enum_filter_supported_values` first.

10. **ThreatActivity requires 4 mandatory time filters**. Always call `traceable-ai:get_threat_activity_timerange` first. The filters on `START_TIME_MILLIS` and `LAST_SEEN_MILLIS` (both >= and <) are required or the query will fail/timeout. Always include the default filter: `ACTIVITY_STATUS NOT_IN ["Internal", "Tagged", "Excluded"]`.

11. **ThreatActivity uses plural field names**: `API_IDS` not `API_ID`, `SERVICE_IDS` not `SERVICE_ID`. Selection returns `{ value type }` not just `{ value }`.

12. **Risk scores may be null or 0**. This is expected for low-traffic or newly discovered APIs.

13. **Environment matters**. Most organizations have multiple environments. If results seem wrong, check environment filtering.

14. **VulnerabilityV3 `value` in filters is always a string**. Even for IN operators: `value: "[\"CRITICAL\",\"HIGH\"]"`. Not an actual array.

### Pagination

All list queries use `limit`/`offset` pagination:

```graphql
entities(scope: "API", between: {...}, limit: 50, offset: 0, includeInactive: true) {
  total    # Total matching results (use for page calculation)
  count    # Results in this page (some queries)
  results { ... }
}
```

- Default limits are typically small. Always set `limit` explicitly.
- Use `total` from the first response to determine how many pages exist.
- For large result sets, iterate with increasing `offset`: 0, 50, 100, ...

### Best Practices

1. **Always start with MCP tool calls**. Call `traceable-ai:get_query_time_range`, `traceable-ai:get_attribute_mappings`, and `traceable-ai:get_graphql_query_template_details` before constructing any GraphQL query. This produces correct syntax and valid attribute names.

2. **Start with `entities(scope: "API")` for any API-related question**. It's the most reliable query and the foundation for everything else.

3. **Use `traceable-ai:get_api_insights_for_api_id` for single-API deep dives**. It returns pre-computed analytics (OpenAPI spec, risk breakdown, sensitive params) that would otherwise require multiple queries.

4. **Use `traceable-ai:find_apis_by_regex` for quick API searches**. When you need to find APIs matching a URL pattern, this is faster than constructing a full GraphQL query.

5. **Always include the `total` field** in your response. It tells you whether you're seeing everything or need to paginate.

6. **Filter early, filter often**. The API performs better with server-side filters than client-side post-processing.

7. **Use `traceable-ai:get_display_urls` to generate UI links**. After retrieving entity IDs, call this to produce clickable deep links into the Traceable UI. Always include these in output.

8. **When building compound queries, test each filter individually first**. The nested filter structure for vulnerabilities is easy to get wrong.

9. **The `explore` query is powerful but complex**. Use it for analytics and aggregation. Use `entities` for inventory. Use specific queries (`vulnerabilitiesV3`, `threatActivity`) for their respective domains.

---

## Generating UI Links

After retrieving entity IDs from any query, call `traceable-ai:get_display_urls` to generate clickable Traceable UI deep links:

- **API entities**: `traceable-ai:get_display_urls(scope="API", ids=["api-id-1", "api-id-2"])`
- **Service entities**: `traceable-ai:get_display_urls(scope="SERVICE", ids=["svc-id-1"])`
- **Vulnerability findings**: `traceable-ai:get_display_urls(scope="VULNERABILITY", ids=["vuln-id-1"])`
- **Threat activities**: `traceable-ai:get_display_urls(scope="THREAT_ACTIVITY", ids=["threat-id-1"])`

Always include these links in your output so users can click through to the Traceable UI for further investigation.

---

## 9. High-Signal vs Low-Signal Queries

### Highest Signal (Use These First)

| Query | Why |
|-------|-----|
| `entities(scope: "API")` | Foundation. Every API question starts here. |
| `vulnerabilitiesV3` | Actionable security findings. Critical/high vulns drive remediation. |
| `apiInsightByApiId` | Richest single-API context. Risk breakdown, schemas, sensitive data. |
| `entities(scope: "ACTOR")` with status filter | Identify active attackers. |
| `threatActivity` with STATUS=ACTIVE | Active threats requiring response. |
| `dataTypes` / `dataSets` | Understand data classification and compliance mapping. |

### Medium Signal (Use for Specific Needs)

| Query | Why |
|-------|-----|
| `entities(scope: "SERVICE")` | Service-level rollup. Useful for team-level reporting. |
| `entities(scope: "DOMAIN")` | Domain inventory. Less frequently needed. |
| `scans` / `scanSummaryReport` | AST scan results. Useful for security testing workflows. |
| `explore` | Flexible analytics. Steep learning curve but powerful. |
| `policies` | Current policy configuration. Useful for compliance audits. |
| `labels` | Organizational context. |

### Lower Signal (Specialized Use Cases Only)

| Query | Why |
|-------|-----|
| `spans` | Raw API call data. Extremely granular. Use for forensic investigation only. |
| `traces` | Distributed trace data. Use for debugging specific transactions. |
| `events` | Raw security events. Usually consumed via `threatActivity` aggregation instead. |
| `activityLogs` | Platform audit trail. Useful for "who changed what" questions. |
| `rateLimitingRules` / `ipRangeRules` / `regionRules` | Policy configuration details. Read-heavy, rarely queried programmatically. |
| `certificates` | SSL/TLS certificate inventory. Niche. |
| `sessionIdentificationRulesV2` / `userAttributionRulesV2` | Session/user tracking config. Setup-time queries. |
| `customSignatureRules` / `detectionExclusionRules` / `maliciousSourcesRules` | Detection tuning. Operational queries. |
| `notificationRules` / `notificationChannels` | Alert routing config. |
| `searchAst` / `astPolicies` | AST-specific queries. Overlap with `vulnerabilitiesV3`. |

---

## 10. Filter Operators Reference

All operators available for filtering across query types:

| Operator | Description | Example Use |
|----------|-------------|-------------|
| `EQUALS` | Exact match | `status = "MALICIOUS"` |
| `NOT_EQUALS` | Not equal | `environment != "dev"` |
| `LESS_THAN` | Less than | `riskScore < 50` |
| `LESS_THAN_OR_EQUAL_TO` | Less than or equal | `riskScore <= 50` |
| `GREATER_THAN` | Greater than | `riskScore > 80` |
| `GREATER_THAN_OR_EQUAL_TO` | Greater than or equal | `riskScore >= 80` |
| `LIKE` | Pattern match (wildcard) | `name LIKE "%/users%"` |
| `NOT_LIKE` | Negative pattern match | `name NOT LIKE "%health%"` |
| `IN` | Value in set | `severity IN ["CRITICAL","HIGH"]` |
| `NOT_IN` | Value not in set | `status NOT IN ["FIXED"]` |
| `CONTAINS_KEY` | Map/array contains key | For STRING_MAP fields |
| `CONTAINS_KEY_VALUE` | Map contains key-value pair | For STRING_MAP fields |
| `CONTAINS_KEY_LIKE` | Map contains key matching pattern | For STRING_MAP fields |
| `NOT_CONTAINS_KEY` | Map/array does not contain key | For STRING_MAP fields |

---

## 11. Quick Reference: Common Attribute Keys by Entity Type

### API Entity - Most Used Attributes
```
name, httpUrl, httpMethod, serviceName, serviceId, domainName, domainId,
environment, isExternal, isAuthenticated, isShadow, hasPii, isLearnt,
isEncrypted, isGenAi, apiRiskScore, apiRiskScoreCategory, authTypes,
labels, piiTypes, numCalls, actorCount, errorCount, createdTime,
lastCalledTime, threatScore, securityEventsCount
```

### SERVICE Entity - Most Used Attributes
```
name, environment, id, hostHeader, applicationType, cluster, namespace,
labels, numCalls, actorCount, errorCount, duration, threatScore,
securityEventsCount, createdTime, lastCalledTime
```

### DOMAIN Entity - Most Used Attributes
```
name, environment, id, isExternal, isIpAddress, isLearnt, numCalls,
createdTime, lastCalledTime
```

### ACTOR Entity - Most Used Attributes
```
actorId, actorIdType, score, scoreCategory, status, country, city,
ipAddress, ipAddresses, mostSuspiciousIp, mostSuspiciousIpReputation,
mostSuspiciousIpReputationLevel, environment, labels, hasIpExternal
```

### VulnerabilityV3 - Most Used Selection Keys
```
VULNERABILITY_ID, VULNERABILITY_TITLE, VULNERABILITY_CATEGORY, SEVERITY,
STATUS, ENTITY_NAME, ENTITY_ID, API_ID, SERVICE_ID, ENVIRONMENT_ID,
DESCRIPTION, MITIGATION, IMPACT, OWASP, OWASP_API_TOP10, CWE, CVE,
CVSS_SCORE, CREATED_TIMESTAMP_MILLIS, LAST_SEEN_TIMESTAMP_MILLIS,
IS_FALSE_POSITIVE, OWNER
```

### ThreatActivity - Most Used Selection Keys
```
ID, TYPE, BEHAVIOUR, SEVERITY_LEVEL, CONFIDENCE_LEVEL, STATUS,
IS_BLOCKED, ACTOR_ENTITY_ID, API_ID, API_NAME, SERVICE_NAME,
ENVIRONMENT, EVENTS_COUNT, START_TIME_MILLIS, LAST_SEEN_MILLIS,
USER_IP_ADDRESSES, USER_COUNTRIES
```
