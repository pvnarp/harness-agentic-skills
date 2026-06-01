# Traceable MCP Query Guide

Standard reference for all Traceable skills. Covers the MCP tool calling sequence, GraphQL query patterns, and syntax rules.

## Contents

- [MCP Tools](#mcp-tools)
- [Standard Tool Calling Sequence](#standard-tool-calling-sequence)
  - [Special Prerequisites](#special-prerequisites)
- [Query Patterns](#query-patterns)
  - [1. Entity/Attribute Pattern (APIs, Services, Domains, Actors)](#1-entityattribute-pattern-apis-services-domains-actors)
  - [2. Selection/Aggregation Pattern (Vulnerabilities, Threats)](#2-selectionaggregation-pattern-vulnerabilities-threats)
  - [3. Standard Pattern (Insights, Config, Labels)](#3-standard-pattern-insights-config-labels)
- [Syntax Rules](#syntax-rules)
- [Domain Model Reference](#domain-model-reference)
- [Skill Interconnections](#skill-interconnections)

## MCP Tools

| Tool | Purpose |
|------|---------|
| `traceable-ai:get_query_time_range` | Get correct time boundaries (ISO and millis). Call first. |
| `traceable-ai:get_attribute_mappings(scope)` | Discover valid attribute keys for a scope (`"API"`, `"SERVICE"`, `"DOMAIN"`, `"DOMAIN_EVENT"`). |
| `traceable-ai:get_graphql_query_template_details(query_name, query_type)` | Get query template, field metadata, sample queries, and guidelines. |
| `traceable-ai:execute_graphql_query(meta, query)` | Execute a constructed GraphQL query. Always call the above tools first. |
| `traceable-ai:find_apis_by_regex(regex_pattern, limit)` | Quick API endpoint search by URL pattern. |
| `traceable-ai:get_api_insights_for_api_id(meta, api_id)` | Per-API deep dive: OpenAPI spec, risk breakdown, sensitive params. |
| `traceable-ai:get_sample_spans_for_api_id(meta, api_id)` | Sample request/response spans with headers, body, cookies. |
| `traceable-ai:get_display_urls(scope, ids, ...)` | Generate clickable Traceable UI deep links. |
| `traceable-ai:get_datatypes_details_from_datatype_ids(meta, datatype_ids)` | Resolve data type IDs to names. |
| `traceable-ai:get_datatypes_details_from_datatype_names(meta, datatype_names)` | Look up data types by name. |
| `traceable-ai:get_threat_activity_timerange` | **Mandatory** before any `threatActivity` query. Returns 4 required time filters. |
| `traceable-ai:get_vuln_enum_filter_supported_values` | **Mandatory** before any `vulnerabilitiesV3` query. Returns valid enum values. |
| `traceable-ai:calculate_api_count_n_days_ago(current_api_count, discovered_count, deleted_count)` | Helper for historical inventory math. Formula: `current - discovered + deleted`. Pair it with `entities` (current count) plus `submitAnalyticsQueryBatch` (discovered + deleted in window). |
| `traceable-ai:lookup_entity_details(entity_type, names \| ids)` | Resolve names to IDs (or vice versa). Supports `APPLICATION_GROUP` and `DATATYPE`. Useful for filtering activity-change events by app group or for resolving datatype IDs that come back from queries. |

## Standard Tool Calling Sequence

Always follow this sequence before executing any Traceable GraphQL query:

1. **`traceable-ai:get_query_time_range`** -- Returns ISO 8601 start/end times and millisecond equivalents
2. **`traceable-ai:get_attribute_mappings(scope)`** -- Returns valid attribute keys for the entity scope (API, SERVICE, DOMAIN, etc.)
3. **`traceable-ai:get_graphql_query_template_details(query_name, query_type)`** -- Returns the query template, field metadata, and guidelines
4. **`traceable-ai:execute_graphql_query(meta, query)`** -- Runs the constructed GraphQL query
5. **`traceable-ai:get_display_urls(scope, ids)`** -- Generates Traceable UI deep links for results

### Special Prerequisites

- **Before `threatActivity` queries**: MUST call `traceable-ai:get_threat_activity_timerange` first. It returns 4 mandatory time filters (START_TIME_MILLIS GTE, START_TIME_MILLIS LT, LAST_SEEN_MILLIS GTE, LAST_SEEN_MILLIS LT).
- **Before `vulnerabilitiesV3` queries**: MUST call `traceable-ai:get_vuln_enum_filter_supported_values` first. It returns valid enum values for severity, status, category, etc.

## Query Patterns

### 1. Entity/Attribute Pattern (APIs, Services, Domains, Actors)

```graphql
entities(
  scope: "API",
  between: {startTime: "<from traceable-ai:get_query_time_range>", endTime: "<from traceable-ai:get_query_time_range>"},
  limit: 10,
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
    numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
  }
}
```

### 2. Selection/Aggregation Pattern (Vulnerabilities, Threats)

```graphql
# Vulnerabilities (call traceable-ai:get_vuln_enum_filter_supported_values first)
vulnerabilitiesV3(limit: 10, filter: {
  relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}
}) {
  total results {
    severity: selection(key: SEVERITY) { value }
    count: aggregation(key: VULNERABILITY_ID, aggregation: DISTINCTCOUNT) { value }
  }
}

# Threats (call traceable-ai:get_threat_activity_timerange first for mandatory time filters)
threatActivity(limit: 10, filterBy: [
  {key: START_TIME_MILLIS, operator: GREATER_THAN_OR_EQUAL_TO, value: "<startTimeMillis>", type: ATTRIBUTE},
  {key: START_TIME_MILLIS, operator: LESS_THAN, value: "<endTimeMillis>", type: ATTRIBUTE},
  {key: LAST_SEEN_MILLIS, operator: GREATER_THAN_OR_EQUAL_TO, value: "<startTimeMillis>", type: ATTRIBUTE},
  {key: LAST_SEEN_MILLIS, operator: LESS_THAN, value: "<endTimeMillis>", type: ATTRIBUTE},
  {key: ACTIVITY_STATUS, operator: NOT_IN, value: ["Internal", "Tagged", "Excluded"], type: ATTRIBUTE}
]) {
  total results {
    id: selection(key: ID) { value type }
    severity: selection(key: SEVERITY_LEVEL) { value type }
  }
}
```

### 3. Standard Pattern (Insights, Config, Labels)

```graphql
# Use traceable-ai:get_api_insights_for_api_id MCP tool instead of raw query
apiInsightByApiId(id: "...") {
  riskScore scoreCategory numExecutions
  responseSensitiveParams { results { type dataTypeId count dataSetNames } }
}
```

## Syntax Rules

1. **Use `scope: "API"` not `type: API`.** Scope is a quoted string.
2. **Use `attribute(expression: {key: "..."})` not `attribute(key: "...")`.** The expression wrapper is required.
3. **Use `metric(expression: {key: "..."}) { sum { value } }` for numeric fields.** Applies to `numCalls`, `actorCount`, `errorCount`, `duration`, `threatScore`, etc.
4. **Use `keyExpression: {key: "..."}` in filterBy/orderBy.** Do not use bare `{key: "..."}`.
5. **Always include default API filters.** Set `isLearnt: true` AND `apiDiscoveryState IN ["DISCOVERED", "UNDER_DISCOVERY"]`. Always set `includeInactive: true`.
6. **DateTime strings need `.000Z` suffix.** Example: `"2025-01-01T00:00:00.000Z"`.
7. **threatActivity requires 4 mandatory time filters.** Call `traceable-ai:get_threat_activity_timerange` first. Use plural field names (`API_IDS` not `API_ID`). Selection returns `{ value type }`.
8. **Pagination.** Use `limit`/`offset` with `total` to paginate. Default limits apply. If `total` exceeds `limit`, you must paginate with `offset` to get complete results.
9. **Wide time ranges for inventory.** Use 6-12 month windows to capture all APIs. Use narrow windows for activity/threat analysis.

## Domain Model Reference

For the full data model, entity relationships, and all available attributes, see: `references/domain-model.md`

## Skill Interconnections

```
API Inventory ──────> Risk Assessment ──────> CISO Briefing
     |                     |                       |
     ├──> Shadow API ──────┤                       |
     ├──> PII Exposure ────┤                       |
     ├──> Auth Coverage ───┤                       |
     |                     |                       |
     |              Findings Prioritization ───────┤
     |                     |                       |
     ├──> Attack Surface ──┘              Engineer Deep Dive
     |                                         |
     ├──> Environment Map ──> Posture Benchmark |
     |                                         |
     ├──> Behavior Baseline ──> Threat Investigation ──> Incident Response
     |                                         |
     ├──> API Change Tracking                  |
     |                                         |
     └──> Vuln Remediation <───────────────────┘
                |
                └──> Compliance Reporting

Orchestration ──> chains any combination of the above
```
