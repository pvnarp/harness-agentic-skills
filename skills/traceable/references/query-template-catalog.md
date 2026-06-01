# GraphQL query template catalog

Named templates that `traceable-ai:get_graphql_query_template_details(query_name, query_type)` knows. This is the canonical list of "what queries can I ask Traceable for?".

## Contents

- [Currently supported query names](#currently-supported-query-names)
- [Calling sequence (recap)](#calling-sequence-recap)
- [Patterns by query](#patterns-by-query)
  - [`entities` (most common)](#entities-most-common)
  - [`vulnerabilitiesV3`](#vulnerabilitiesv3)
  - [`threatActivities`](#threatactivities)
  - [`explore` (time-series / grouped)](#explore-time-series-grouped)
  - [`submitAnalyticsQueryBatch` (mutation)](#submitanalyticsquerybatch-mutation)
  - [`searchAst`](#searchast)
  - [`getAstHookTests`](#getasthooktests)
- [When `traceable-ai:get_graphql_query_template_details` returns](#when-getgraphqlquerytemplatedetails-returns)
- [Higher-level helper tools](#higher-level-helper-tools)
- [See also](#see-also)

## Currently supported query names

| Query name | Query type | Returns | Use it for |
|------------|------------|---------|------------|
| `entities` | `query` | Entity records by scope | Inventory, posture, attribute filtering. Most common. |
| `vulnerabilitiesV3` | `query` | Vulnerabilities and issues | SAST/DAST/runtime/gateway findings. **Always call `traceable-ai:get_vuln_enum_filter_supported_values` first.** |
| `explore` | `query` | Time-series + grouped results | Threat events (`DOMAIN_EVENT`), protection spans (`PROTECTION_SPAN`), API-under-threat aggregations |
| `threatActivities` | `query` | Threat activity records | Active actor / attack sessions. **Always call `traceable-ai:get_threat_activity_timerange` first.** |
| `searchAst` | `query` | AST scan results | Application Security Testing scan history and findings |
| `submitAnalyticsQueryBatch` | **`mutation`** | Custom analytics result rows | Multi-step analytics like API discovery / deletion counts, time-bucketed metrics |
| `getAstHookTests` | `query` | AST hook test definitions | Pre-deployment security test hooks |

> **Important:** `submitAnalyticsQueryBatch` is the **only** query in this list that uses `query_type: "mutation"`. Everything else is `query_type: "query"`. Do not use `mutation` for any other template  -  it will fail.

## Calling sequence (recap)

For every query template:

1. `traceable-ai:get_query_time_range`  -  get ISO 8601 + millis time bounds.
2. `traceable-ai:get_attribute_mappings(scope)`  -  discover valid attribute keys for the entity / explore scope.
3. `traceable-ai:get_graphql_query_template_details(query_name, query_type)`  -  fetch the template and field metadata.
4. `traceable-ai:execute_graphql_query(meta, query)`  -  run.
5. `traceable-ai:get_display_urls(scope, ids, ...)`  -  generate UI deep links.

Special prerequisites:

- **`threatActivities`**: call `traceable-ai:get_threat_activity_timerange` first. It returns the four mandatory time filters (`START_TIME_MILLIS GTE/LT`, `LAST_SEEN_MILLIS GTE/LT`).
- **`vulnerabilitiesV3`**: call `traceable-ai:get_vuln_enum_filter_supported_values` first. It returns valid enum values for severity, status, category, etc.

## Patterns by query

### `entities` (most common)

```graphql
entities(
  scope: "API",
  between: {startTime: "<from traceable-ai:get_query_time_range>", endTime: "<from traceable-ai:get_query_time_range>"},
  limit: 100,
  offset: 0,
  includeInactive: true,
  filterBy: [
    {keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
    {keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE}
  ],
  orderBy: [
    {aggregation: SUM, direction: DESC, keyExpression: {key: "numCalls"}}
  ]
) {
  total
  results {
    entityId: id
    name: attribute(expression: {key: "name"})
    riskScore: attribute(expression: {key: "riskScore"})
    isShadow: attribute(expression: {key: "isShadow"})
    numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
  }
}
```

Apply scope-appropriate attributes from `attribute-cheatsheet.md`.

### `vulnerabilitiesV3`

```graphql
vulnerabilitiesV3(
  limit: 50,
  offset: 0,
  filter: {
    relationalFilter: {
      key: STATUS,
      operator: EQUALS,
      value: "VULNERABILITY_STATUS_OPEN"
    }
  }
) {
  total
  results {
    severity: selection(key: SEVERITY) { value }
    category: selection(key: CATEGORY) { value }
    title: selection(key: TITLE) { value }
    apiId: selection(key: API_ID) { value }
    count: aggregation(key: VULNERABILITY_ID, aggregation: DISTINCTCOUNT) { value }
  }
}
```

Filter syntax differs from `entities`: nested `relationalFilter` / `logicalFilter`, NOT the flat `filterBy` array.

### `threatActivities`

```graphql
threatActivities(
  limit: 50,
  filterBy: [
    # Four mandatory filters from traceable-ai:get_threat_activity_timerange:
    {key: START_TIME_MILLIS, operator: GREATER_THAN_OR_EQUAL_TO, value: "<startTimeMillis>", type: ATTRIBUTE},
    {key: START_TIME_MILLIS, operator: LESS_THAN, value: "<endTimeMillis>", type: ATTRIBUTE},
    {key: LAST_SEEN_MILLIS, operator: GREATER_THAN_OR_EQUAL_TO, value: "<startTimeMillis>", type: ATTRIBUTE},
    {key: LAST_SEEN_MILLIS, operator: LESS_THAN, value: "<endTimeMillis>", type: ATTRIBUTE},
    # Plus your filters:
    {key: ACTIVITY_STATUS, operator: NOT_IN, value: ["Internal", "Tagged", "Excluded"], type: ATTRIBUTE},
    {key: API_IDS, operator: IN, value: ["<api-id>"], type: ATTRIBUTE}
  ]
) {
  total
  results {
    id: selection(key: ID) { value type }
    severity: selection(key: SEVERITY_LEVEL) { value type }
    actorIds: selection(key: ACTOR_IDS) { value type }
  }
}
```

Note plural keys (`API_IDS`, `ACTOR_IDS`). Selection returns `{ value type }`.

### `explore` (time-series / grouped)

```graphql
explore(
  context: "DOMAIN_EVENT",
  between: {startTime: "<start>", endTime: "<end>"},
  filterBy: [...],
  groupBy: {expressions: [{key: "type"}, {key: "securityScoreCategory"}]},
  selection: [
    {alias: "count", aggregation: COUNT, keyExpression: {key: "id"}}
  ],
  limit: 100
) {
  total
  results {
    type: selection(key: "type") { value }
    severity: selection(key: "securityScoreCategory") { value }
    count: selection(key: "count") { value }
  }
}
```

`explore` works on `DOMAIN_EVENT` and `PROTECTION_SPAN` scopes; `entities` does NOT.

### `submitAnalyticsQueryBatch` (mutation)

Used for batched analytics queries (e.g. counting API discoveries vs deletions in a window). Returns a job ID that can be polled. Used by `traceable-ai:calculate_api_count_n_days_ago` indirectly. Author the batch carefully  -  full template at `traceable-ai:get_graphql_query_template_details(query_name='submitAnalyticsQueryBatch', query_type='mutation')`.

### `searchAst`

For AST (Application Security Testing) scan results. Less commonly used directly; most callers go through `apiInsightByApiId` or the AST UI. Filter by `scanId`, `apiId`, scan type, finding category.

### `getAstHookTests`

Returns AST hook test definitions for pre-deployment integration. Niche; only used by AST integration skills.

## When `traceable-ai:get_graphql_query_template_details` returns

The tool returns:

1. `query_details`  -  metadata, link to canonical docs.
2. `graphql_query_template`  -  string with placeholder values per field type:
    - `""` for strings
    - `0` for ints
    - the first enum value for enum fields
3. Field metadata for each field:
    - `fieldName`
    - `description`
    - `required`
    - `valueType` (`string`, `int`, `enum`, `bool`, `array`, `object`, ...)
    - `values` (allowed enum values when `valueType=enum`)

**Rules:**
- Use only the required fields from the template.
- For enums, use one of the listed values (not the value as a string  -  use it as an enum).
- Never modify the structure of the template; use the exact format returned.

## Higher-level helper tools

These tools wrap common queries and skip steps 2-4 of the calling sequence:

| Tool | What it does |
|------|--------------|
| `traceable-ai:find_apis_by_regex(regex_pattern, limit)` | Quick API endpoint search by URL pattern. No template fetch needed. |
| `traceable-ai:get_api_insights_for_api_id(meta, api_id)` | Per-API deep dive: OpenAPI spec, risk decomposition, sensitive params. Replaces multiple `entities` + `vulnerabilitiesV3` calls. |
| `traceable-ai:get_sample_spans_for_api_id(meta, api_id)` | Sample request/response spans with headers, body, cookies. |
| `traceable-ai:get_datatypes_details_from_datatype_ids(meta, datatype_ids)` | Resolve data type IDs to names. |
| `traceable-ai:get_datatypes_details_from_datatype_names(meta, datatype_names)` | Resolve data type names to IDs. |
| `traceable-ai:lookup_entity_details(entity_type, names \| ids)` | Resolve `APPLICATION_GROUP` and `DATATYPE` names <-> IDs. |
| `traceable-ai:calculate_api_count_n_days_ago(current, discovered, deleted)` | Helper math for historical API count. |

Reach for these helpers before authoring raw queries  -  they're cheaper and the response shape is more predictable.

## See also

- `query-guide.md`  -  full calling sequence + syntax rules
- `attribute-cheatsheet.md`  -  attribute keys per scope
- `traceable-ui-deep-link-patterns.md`  -  `traceable-ai:get_display_urls` shapes
- `compliance-mappings.md`  -  framework -> query mapping
