---
name: inventorying-apis
description: >-
  Build a complete picture of an organization's API surface using Traceable's
  MCP tools and GraphQL API. Answers questions about total API counts, service
  and domain distribution, shadow/external/unauthenticated/PII-handling APIs,
  risk posture breakdowns, API growth over time, and deep dives into specific
  endpoints. Trigger phrases: "What APIs do we have?", "API inventory",
  "API catalog", "API surface area", "shadow APIs", "external-facing APIs",
  "APIs handling PII", "unauthenticated APIs", "API risk posture",
  "newly discovered APIs", "API landscape overview".
metadata:
  author: Harness
  version: 1.1.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# API Inventory

## What this skill uses

**Traceable MCP tools:** `traceable-ai:find_apis_by_regex`, `traceable-ai:get_api_insights_for_api_id`, `traceable-ai:get_datatypes_details_from_datatype_ids`, `traceable-ai:get_display_urls`, `traceable-ai:get_query_time_range`, `traceable-ai:get_sample_spans_for_api_id`

## Instructions

See `../references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.

> **Detailed GraphQL examples for every query in this skill:** see [`references/query-examples.md`](references/query-examples.md).

### MCP Tools

Key tools for this skill:

- `traceable-ai:get_query_time_range` (always call first)
- `traceable-ai:get_attribute_mappings(scope: "API")` (also "SERVICE" or "DOMAIN" as needed)
- `traceable-ai:get_graphql_query_template_details(query_name, query_type)`
- `traceable-ai:execute_graphql_query(meta, query)`
- `traceable-ai:get_display_urls(scope, ids)` for UI links
- `traceable-ai:find_apis_by_regex(regex_pattern, limit)` for pattern-based API search
- `traceable-ai:get_api_insights_for_api_id(meta, api_id)` for per-API deep dives
- `traceable-ai:get_sample_spans_for_api_id(meta, api_id)` for request/response inspection
- `traceable-ai:get_datatypes_details_from_datatype_ids(meta, datatype_ids)` for resolving data type IDs

### Entity Hierarchy

```
DOMAIN
  +-- SERVICE
       +-- API
```

Domains are the top level (network domains like `api.example.com`). Services group APIs (typically one per microservice). APIs are individual endpoints.

### Key API Attributes

| Attribute | Type | Description |
|-----------|------|-------------|
| `name` | STRING | Endpoint name (e.g., "POST /api/v1/users") |
| `httpUrl` | STRING | Full URL pattern |
| `httpMethod` | STRING | HTTP method |
| `isExternal` | BOOLEAN | Reachable from outside the org |
| `isAuthenticated` | BOOLEAN | Requires authentication |
| `isShadow` | BOOLEAN | Discovered but undocumented |
| `hasPii` | BOOLEAN | Handles sensitive/PII data |
| `isLearnt` | BOOLEAN | Behavioral model built from traffic |
| `isEncrypted` | BOOLEAN | Uses TLS/encryption |
| `isGenAi` | BOOLEAN | AI/GenAI endpoint |
| `serviceName` | STRING | Parent service name |
| `serviceId` | STRING | Parent service ID |
| `environment` | STRING | Deployment environment |
| `domainName` | STRING | Parent domain name |
| `riskScore` | DOUBLE | Composite risk score (0-100) |
| `riskScoreCategory` | STRING | LOW / MEDIUM / HIGH / CRITICAL |
| `authTypes` | STRING_ARRAY | Authentication types used |
| `labels` | STRING_ARRAY | User-defined labels |
| `piiTypes` | STRING_ARRAY | Types of sensitive data |
| `dataTypeIds` | STRING_ARRAY | Data type IDs |
| `dataSetIds` | STRING_ARRAY | Compliance framework IDs |
| `numCalls` | LONG | Total API calls in time range (use metric()) |
| `actorCount` | LONG | Unique actors/consumers (use metric()) |
| `errorCount` | LONG | Error responses (use metric()) |
| `duration` | LONG | Average response time (use metric()) |
| `createdTime` | TIMESTAMP | When the API was first discovered |
| `lastCalledTime` | TIMESTAMP | Last time traffic was observed |
| `apiDiscoveryState` | STRING | Discovery lifecycle state |
| `discoverySources` | STRING_ARRAY | How the API was found |
| `securityHeaders` | STRING_ARRAY | Security headers present |
| `securityEventsCount` | LONG | Number of security events |
| `threatScore` | LONG | Threat-specific score |

### Step-by-Step Workflow

#### Phase 0: Initialize via MCP tools

1. **Call `traceable-ai:get_query_time_range`** to get time boundaries. Use the returned `startTime` and `endTime` for all subsequent queries.
2. **Call `traceable-ai:get_attribute_mappings(scope: "API")`** to get valid attribute keys. This confirms you only use fields that exist.
3. **Call `traceable-ai:get_graphql_query_template_details(query_name: "entities", query_type: "ENTITIES")`** to get the correct query template and guidelines.

#### Phase 1: Establish the big picture (counts and distributions)

4. **Get total counts** across all entity types using a single batched query with aliases (Example 1 in the query reference). This establishes the scale of the inventory.
5. **Get category breakdowns**: how many shadow, external, PII, unauthenticated, GenAI APIs exist. Use Example 2 (single batched query with multiple alias blocks).
6. **Get risk distribution**: how many APIs fall into each risk category (CRITICAL, HIGH, MEDIUM, LOW). Use Example 3.
7. **Get environment distribution**: which environments have APIs and how many.
8. **Get service distribution**: the top services by API count (Example 7).
9. **Use `traceable-ai:find_apis_by_regex`** to search for specific API patterns if the user is interested in a particular set of endpoints.

#### Phase 2: Drill into high-priority segments

10. **Pull the actual records** for the highest-risk segments:
    - Shadow + External APIs (Example 5)
    - Unauthenticated + External APIs (no auth, internet-facing)
    - PII APIs that are unauthenticated (Example 6)
    - CRITICAL/HIGH risk APIs (Example 9)

11. **Cross-reference** to find overlapping risk: APIs that are shadow AND external AND handle PII AND are unauthenticated.

#### Phase 3: Deep dives (as needed)

12. **Per-API deep dive** using `traceable-ai:get_api_insights_for_api_id` for any specific API the user wants to understand in detail. This returns risk breakdown, sensitive parameters, schemas, traffic stats, and status codes.
13. **Get sample spans** using `traceable-ai:get_sample_spans_for_api_id` to see actual request/response data for a specific API.
14. **Resolve data types** using `traceable-ai:get_datatypes_details_from_datatype_ids` to convert data type IDs into human-readable names and compliance framework mappings.

#### Phase 4: Generate UI links and present

15. After retrieving results, use `traceable-ai:get_display_urls` to generate Traceable UI links for the entities found.
16. **Format results** into structured tables with clear headings, counts, and percentages.
17. **Highlight** the most actionable findings: highest-risk APIs, largest gaps (unauthenticated external APIs), and shadow API hotspots.

## Examples

The full set of GraphQL queries (10 examples covering counts, breakdowns, risk distribution, full inventory, shadow APIs, compound filters, services, domains, highest-risk APIs, and growth analysis) is in [`references/query-examples.md`](references/query-examples.md). Pick the example that matches the user's question:

| User intent | Example |
|---|---|
| "How many APIs/services/domains?" | 1. Full inventory counts |
| "Break down by category (shadow/external/PII/unauth/GenAI)" | 2. API category breakdown |
| "Risk distribution" / "How many critical/high/medium/low?" | 3. Risk distribution |
| "List all APIs" / "Show me everything" | 4. Full API inventory |
| "Show shadow APIs" | 5. Shadow APIs |
| "Most dangerous combinations" / "Unauth + external + PII" | 6. High-risk compound filter |
| "List services" | 7. Service listing |
| "List domains" | 8. Domain listing |
| "Most at-risk APIs" / "Top critical/high APIs" | 9. Highest risk APIs |
| "New APIs this week/month" / "Growth" | 10. Newly discovered APIs |

## Related skills

**Composes with** (skills commonly invoked together):
- [`/mapping-environments`](../mapping-environments/SKILL.md)
- [`/discovering-shadow-apis`](../discovering-shadow-apis/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/assessing-risk`](../assessing-risk/SKILL.md)
- [`/analyzing-pii-exposure`](../analyzing-pii-exposure/SKILL.md)
- [`/analyzing-auth-coverage`](../analyzing-auth-coverage/SKILL.md)
- [`/tracking-api-changes`](../tracking-api-changes/SKILL.md)

## Performance Notes

### Interpreting Results

- `total` in the response is the count of matching entities across the full dataset, regardless of `limit`. Use this for counts; you do not need to page through all results just to get a count.
- If `total` is 0 for a filter, that category is empty.
- `riskScore` ranges from 0 to 100. Higher is worse.
- `riskScoreCategory`: CRITICAL (>=75), HIGH (>=50), MEDIUM (>=25), LOW (<25). These thresholds are approximate; use the category string itself rather than computing from the score.
- Many APIs will have null or 0 risk scores. This is normal for APIs with low traffic or insufficient observation data. It does NOT mean they are safe; it means Traceable does not have enough data to score them.

### Metric Fields vs Attribute Fields

- Numeric aggregations like `numCalls`, `actorCount`, `errorCount`, `duration` use `metric(expression: {key: "..."}) { sum { value } }` (or `avg`, `min`, `max` as appropriate).
- String, boolean, timestamp, and array fields use `attribute(expression: {key: "..."})`.
- Do not mix these up. Using `attribute()` for a metric field or `metric()` for an attribute field will produce errors or null results.

### Pagination

- If `total` > `limit`, you are seeing a partial result set. Increment `offset` by `limit` and re-query.
- For inventory reports, page through all results. For quick overviews, limit: 20-50 with orderBy risk score is usually sufficient.
- Avoid `limit: 10000`. The API may time out or return incomplete results. Use `limit: 100` with pagination for large datasets.

### Output Format Guidance

Present overview as structured tables (counts table, then risk distribution table). Include Traceable UI links generated via `traceable-ai:get_display_urls` for each entity listed. For detailed listings, use tables with the most important columns; always include name, service, environment, and the flags relevant to the query.

General principles:

1. Lead with counts and percentages. Security teams need to understand scale before details.
2. Highlight the riskiest combinations: shadow + external, unauthenticated + PII, etc.
3. Always provide actionable context. Do not just list data; explain what it means and what to do about it.
4. Use pagination to be thorough. Do not report "top 10" when the user asked for "all".
5. Cross-reference entity types. APIs belong to services, services belong to domains.
6. Include UI links via `traceable-ai:get_display_urls` so users can click through to Traceable.

## Troubleshooting

1. **Using old `type: API` syntax instead of `scope: "API"`**: Always use `scope: "API"` (quoted string).
2. **Using old `attribute(key: "...")` syntax**: Always use `attribute(expression: {key: "..."})`.
3. **Using old `key: "..."` in filterBy/orderBy**: Always use `keyExpression: {key: "..."}`.
4. **Missing `.000Z` suffix on datetime values**: DateTime values MUST end with `.000Z`.
5. **Missing default filters for API queries**: Always include `isLearnt: true` and `apiDiscoveryState IN ["DISCOVERED", "UNDER_DISCOVERY"]` unless you specifically want unlearnt or non-discovered APIs.
6. **Missing `includeInactive: true`**: Always set this on entity queries for complete results.
7. **Using attribute() for numeric metrics**: Use `metric(expression: {key: "numCalls"}) { sum { value } }` not `attribute()` for numeric aggregations.
8. **Requesting too many results at once**: Use `limit: 100` with pagination instead of `limit: 10000`.
9. **Narrow time ranges missing entities**: Use `traceable-ai:get_query_time_range` to get an appropriate range, or use a wide range covering at least 6-12 months for inventory queries.
