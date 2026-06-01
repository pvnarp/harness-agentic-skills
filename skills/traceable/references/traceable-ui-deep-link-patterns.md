# Traceable UI deep-link patterns

`traceable-ai:get_display_urls` is **mandatory** at the end of every Traceable skill output. It generates clickable Traceable UI deep links so users can jump from the AI-rendered report straight into the platform. This reference shows what each scope produces and how to call it correctly.

## Contents

- [Calling shape](#calling-shape)
- [Supported scopes](#supported-scopes)
- [When to call](#when-to-call)
- [Example calls](#example-calls)
  - [After `entities` (API scope)](#after-entities-api-scope)
  - [After `threatActivities`](#after-threatactivities)
  - [After `vulnerabilitiesV3`](#after-vulnerabilitiesv3)
  - [Grouped query](#grouped-query)
  - [`BACKEND_API` special case](#backendapi-special-case)
- [URL shape](#url-shape)
- [Skill output convention](#skill-output-convention)
  - [Per-row URL](#per-row-url)
  - [Filter / list URL](#filter-list-url)
  - [Grouped URL](#grouped-url)
- [Pitfalls](#pitfalls)
- [See also](#see-also)

## Calling shape

```python
traceable-ai:get_display_urls(
  scope="<scope>",       # required  -  see below
  ids=["<id1>", "<id2>"], # required  -  entity IDs (or [] for non-entity scopes)
  filters=[...],          # required  -  same filterBy used in the GraphQL query
  time="<duration_ms>",   # the duration of the query in milliseconds
  group_by=[...],         # optional  -  groupBy keys from the query
  group_by_values=[...]   # optional  -  corresponding values
)
```

For each ID in `ids`, you get back one display URL. For the `filters` argument, you get a single URL (the filtered list view).

## Supported scopes

`scope` accepts these values, depending on which query you ran:

| Used after | Scope value | Returns URL for |
|------------|-------------|-----------------|
| `entities` (scope=API) | `API` | API detail page (or filtered API list) |
| `entities` (scope=SERVICE) | `SERVICE` | Service detail page |
| `entities` (scope=BACKEND) | `BACKEND` | Backend service page |
| `entities` (scope=DOMAIN) | `DOMAIN` | Domain detail page |
| `entities` (scope=ACTOR) | `ACTOR` | Actor detail page |
| `entities` (scope=BACKEND_API) | `BACKEND_API` | Backend API page (pass `ids=[]` and `filters=[]`) |
| `explore` for protection spans | `PROTECTION_SPAN` | Protection span explore view |
| `explore` for threat events | `DOMAIN_EVENT` | Threat events explore view |
| `explore` for APIs under threat | `API_UNDER_THREAT` | APIs-under-threat aggregate view |
| `threatActivities` | `THREAT_ACTIVITIES` | Threat activities list / detail |
| `vulnerabilitiesV3` | `VULNERABILITY` | Vulnerabilities list / detail |
| `searchAst` | `AST_SCAN` | AST scan list / detail |
| API coverage queries | `API_COVERAGE` | API coverage view |
| Application asset queries | `APPLICATION_ASSET` | Pass `ids=[<assetIds>]` (asset-type-aware) |

## When to call

**Always at the end** of a skill that returned entities, threats, vulnerabilities, or AST data. Example flow:

1. `traceable-ai:get_query_time_range` -> get window
2. `traceable-ai:get_attribute_mappings` -> get keys
3. `traceable-ai:get_graphql_query_template_details` -> get template
4. `traceable-ai:execute_graphql_query` -> run query, collect IDs
5. `traceable-ai:get_display_urls(scope, ids=[<from-results>], filters=[<same-as-query>], time=<window-ms>)` -> URLs for each result + filtered list

The skill output should include both the data and the URLs side by side, so the user can drill in.

## Example calls

### After `entities` (API scope)

```python
traceable-ai:get_display_urls(
  scope="API",
  ids=["api-123", "api-456"],
  filters=[
    {"keyExpression": {"key": "isLearnt"}, "operator": "EQUALS", "value": True, "type": "ATTRIBUTE"},
    {"keyExpression": {"key": "isShadow"}, "operator": "EQUALS", "value": True, "type": "ATTRIBUTE"}
  ],
  time="2592000000"   # 30 days in ms
)
```

Returns: per-ID URLs + a single filter URL for the shadow-API list view.

### After `threatActivities`

```python
traceable-ai:get_display_urls(
  scope="THREAT_ACTIVITIES",
  ids=["activity-789"],
  filters=[
    {"key": "ACTIVITY_STATUS", "operator": "NOT_IN", "value": ["Internal", "Tagged", "Excluded"], "type": "ATTRIBUTE"}
  ],
  time="86400000"   # 24 hours
)
```

### After `vulnerabilitiesV3`

```python
traceable-ai:get_display_urls(
  scope="VULNERABILITY",
  ids=["vuln-001", "vuln-002"],
  filters=[
    # Same filter you used in the vulnerabilitiesV3 query.
    # vulnerabilitiesV3 uses relationalFilter; flatten to the simpler form here.
  ],
  time="2592000000"
)
```

### Grouped query

```python
traceable-ai:get_display_urls(
  scope="DOMAIN_EVENT",
  ids=[],
  filters=[...],
  time="86400000",
  group_by=["type", "securityScoreCategory"],
  group_by_values=[
    {"type": "BOLA", "securityScoreCategory": "HIGH"},
    {"type": "Credential Stuffing", "securityScoreCategory": "CRITICAL"}
  ]
)
```

Returns one URL per (group-by-value combination) + the filter URL.

### `BACKEND_API` special case

Pass empty `ids` and `filters`:

```python
traceable-ai:get_display_urls(scope="BACKEND_API", ids=[], filters=[], time="86400000")
```

## URL shape

The returned URLs follow these patterns (your tenant's region replaces `<region>`):

```
https://app.<region>.traceable.ai/api/<api_id>?from=<start>&to=<end>
https://app.<region>.traceable.ai/services/<service_id>?from=<start>&to=<end>
https://app.<region>.traceable.ai/threats/activities?from=<start>&to=<end>&filter=<encoded>
https://app.<region>.traceable.ai/threats/explore?from=<start>&to=<end>&groupBy=type
https://app.<region>.traceable.ai/vulns/list?from=<start>&to=<end>&filter=<encoded>
https://app.<region>.traceable.ai/ast/scans/<scan_id>
```

Treat these as opaque  -  don't construct them by hand. Always go through `traceable-ai:get_display_urls`.

## Skill output convention

When emitting a skill report, format URLs consistently. Suggested patterns:

### Per-row URL

```markdown
| API | Risk score | Last called | Link |
|-----|------------|-------------|------|
| /api/v1/checkout | 92 | 2 min ago | [Open in Traceable](https://...) |
```

### Filter / list URL

After a table, add a one-liner:

```markdown
[Open the full filtered list in Traceable](https://...)
```

### Grouped URL

For grouped explore queries, include each group's URL inline with its row.

## Pitfalls

- **Forgetting to call it.** Every Traceable skill MUST call `traceable-ai:get_display_urls` at the end. Skipping it means no clickable evidence. The query guide mandates this as step 5.
- **Wrong scope.** Use the scope that matches the query, not the scope of the source filter. After `vulnerabilitiesV3`, the scope is `VULNERABILITY`, not the entity scope you filtered on.
- **Filters out of sync.** Pass the exact filters used in `traceable-ai:execute_graphql_query`. Mismatches produce URLs that show different data than your report.
- **Time format mismatch.** Pass `time` as a millisecond duration (e.g. `"86400000"` for 24h), not as ISO timestamps. Get it from the user's question or compute from `traceable-ai:get_query_time_range`.

## See also

- `query-guide.md`  -  calling sequence (deep linking is step 5)
- `query-template-catalog.md`  -  query templates
- `attribute-cheatsheet.md`  -  attribute keys per scope
