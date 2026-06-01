---
name: investigating-threats
description: >-
  Investigate threats and anomalies detected in API traffic using Traceable's
  threat detection and actor intelligence. Covers threat landscape overviews,
  actor profiling, IP reputation analysis, geographic threat mapping, timeline
  reconstruction, and correlation of threats with vulnerabilities. Use when
  asked about active attacks, malicious actors, IP investigation, threat
  severity triage, blocked vs unblocked threats, or attack timelines.
metadata:
  author: Harness
  version: 1.1.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# Threat Investigation

## What this skill uses

**Traceable MCP tools:** `traceable-ai:get_threat_activity_timerange`, `traceable-ai:get_vuln_enum_filter_supported_values`

## Instructions

Investigate threats and anomalies detected in API traffic using Traceable's threat detection and actor intelligence capabilities. This skill enables security analysts to determine who is attacking, what they are targeting, how severe the situation is, and what to do about it. It covers the full investigative lifecycle, from broad threat landscape overviews to deep forensic drill-downs on specific actors, IPs, and API endpoints.

See `../references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.

> **Detailed GraphQL examples for every workflow:** see [`references/query-examples.md`](references/query-examples.md).
> **Output report templates:** see [`references/report-templates.md`](references/report-templates.md).

### Prerequisites

- **Before any `vulnerabilitiesV3` query** call `traceable-ai:get_vuln_enum_filter_supported_values` to fetch valid enum values for severity, status, category, etc. Filter values from prior conversations may be stale.
- **Before any `threatActivity` query** call `traceable-ai:get_threat_activity_timerange` to fetch the 4 mandatory time filters.

### Domain Context

#### How Traceable Models Threats

Traceable's threat model operates at two levels:

1. **Threat Activity** (the *what*): a behavioral detection such as "SQL injection was attempted against POST /api/v1/users." Each activity has a type, behavior, severity, confidence, and links to the targeted API and the actor behind it.

2. **Actor** (the *who*): an API consumer identified by IP, user ID, session, or other identity. Each actor accumulates a threat score based on observed behaviors and is classified as NORMAL, SUSPICIOUS, or MALICIOUS.

The relationship: one actor can generate many threat activities across many APIs. One API can be targeted by many actors. Investigation means traversing both dimensions.

#### Key Enumerations

**Threat types** (TYPE field): Attack categories like SQL injection, XSS, SSRF, credential stuffing, data exfiltration, bot activity, etc.

**Behaviors** (BEHAVIOUR field): Specific detection signatures within a type. More granular than type.

**Severity levels** (SEVERITY_LEVEL): CRITICAL, HIGH, MEDIUM, LOW, based on the combination of confidence, impact, and behavior risk.

**Activity status** (STATUS): ACTIVE, INACTIVE. Indicates whether the threat is currently ongoing.

**Actor status**: NORMAL, SUSPICIOUS, MALICIOUS. Escalating classification based on observed behavior.

**Actor score category** (scoreCategory): LOW, MEDIUM, HIGH, CRITICAL. Numeric score mapped to a bucket.

### Mandatory Threat Activity Filters

Every `threatActivity` query MUST include:
- The 4 mandatory time filters returned by `traceable-ai:get_threat_activity_timerange`
- Default status filter: `ACTIVITY_STATUS NOT_IN ["Internal", "Tagged", "Excluded"]`
- All selection fields must use aliases with `{ value type }` return shape
- Use plural field names (e.g., `API_IDS` not `API_ID`)
- `groupBy` supports a single key only (not an array)

### Investigation Workflows

The detailed step-by-step GraphQL queries for each workflow are in [`references/query-examples.md`](references/query-examples.md). Use the summaries below to pick a workflow, then jump to the reference for the queries.

- **Workflow 1: Threat Landscape Overview** - High-level threat counts grouped by severity, type, category, environment, and blocked status. Run this first when the user asks "what's happening" or wants a summary.
- **Workflow 2: Active Threat Investigation** - Drill into critical/high active threats with API context (external? has PII? authenticated? shadow?). Use when the user wants to focus on the highest-risk active threats.
- **Workflow 3: Actor Investigation** - List MALICIOUS or SUSPICIOUS actors, then pivot to all activities per actor. Use when asking "who is attacking" or investigating a specific actor.
- **Workflow 4: API-Specific Threat Analysis** - Threats targeting one API plus the API's risk insight. Use when asking "is this API under attack" or finding the most-targeted APIs/services.
- **Workflow 5: Geographic Threat Analysis** - Group threats and actors by country. Use when asking "where are attacks coming from" or evaluating region-based blocking.
- **Workflow 6: IP Reputation Analysis** - Filter and group by reputation level, IP type, ASN, and abuse velocity; deep-dive a specific IP via actor lookup.
- **Workflow 7: Correlation with Vulnerabilities** - Match attacked APIs to open vulnerabilities. Threat type matching vulnerability category on the same API = active exploitation likely; escalate immediately.
- **Workflow 8: Timeline Reconstruction** - Recent vs oldest active threats and per-actor timelines. Use to understand attack duration, persistence, and methodology phases.

### Investigation Decision Tree

Use this decision tree to select the starting workflow:

```
User question about threats
+-- "What's happening?" / "Overview" / "Landscape"
|   -> Workflow 1: Threat Landscape Overview
+-- "Tell me about [specific threat type]" / "Critical threats"
|   -> Workflow 2: Active Threat Investigation
+-- "Who is attacking?" / "Malicious actors" / "Investigate [actor/IP]"
|   -> Workflow 3: Actor Investigation
+-- "What threats target [API/service]?" / "Is [API] under attack?"
|   -> Workflow 4: API-Specific Threat Analysis
+-- "Where do attacks come from?" / "Threats from [country]"
|   -> Workflow 5: Geographic Threat Analysis
+-- "IP reputation" / "Bad IPs" / "Investigate [IP address]"
|   -> Workflow 6: IP Reputation Analysis
+-- "Are attacked APIs vulnerable?" / "Threat-vuln correlation"
|   -> Workflow 7: Correlation with Vulnerabilities
+-- "When did this start?" / "Attack timeline" / "History"
|   -> Workflow 8: Timeline Reconstruction
+-- Complex / multi-faceted question
    -> Start with Workflow 1, then drill into relevant workflows
```

## Examples

### ThreatActivityField Reference

All 76 fields available for selection, filtering, groupBy, and orderBy in `threatActivity` queries:

**Identity & Classification**: `ID`, `TYPE`, `BEHAVIOUR`, `BEHAVIOUR_ID`, `SECURITY_FAMILY`, `SECURITY_RELEVANCE`, `CATEGORIES`, `EVENT_CATEGORY`

**Status & Blocking**: `STATUS`, `IS_ACTIVE`, `ACTIVITY_STATUS`, `IS_BLOCKED`, `THREAT_STATUS`

**Scoring**: `CONFIDENCE_SCORE`, `CONFIDENCE_LEVEL`, `IMPACT_SCORE`, `SEVERITY_SCORE`, `SEVERITY_LEVEL`, `EVENTS_COUNT`

**Actor Context**: `ACTOR_ENTITY_ID`, `ACTOR_SCORE`, `USER_IP_ADDRESSES`, `USER_DEVICES`, `USER_COUNTRIES`, `SESSION_IDS`

**IP Intelligence**: `IP_REPUTATION_LEVELS`, `IP_TYPES`, `HAS_EXTERNAL_IP`, `IP_ASNS`, `IP_ORGANISATIONS`, `IP_ABUSE_VELOCITIES`

**API Context**: `API_ID`, `API_NAME`, `API_URI`, `API_IS_EXTERNAL`, `API_HAS_PII`, `API_IS_AUTHENTICATED`, `API_RISK_CATEGORY`, `API_LEARNING_STATE`, `ANY_API_IS_AUTHENTICATED`, `ANY_API_HAS_SENSITIVE_DATA`, `ANY_API_IS_SHADOW`, `SENSITIVE_DATA_TYPES`, `HTTP_REQUEST_METHODS`

**Service & Environment**: `SERVICE_ID`, `SERVICE_NAME`, `DOMAIN_IDS`, `ENVIRONMENT`

**Anomaly**: `ANOMALOUS_ATTRIBUTES`

**Timestamps**: `START_TIME_MILLIS`, `LAST_SEEN_MILLIS`

**GroupBy-Capable Fields**: `TYPE`, `BEHAVIOUR`, `SEVERITY_LEVEL`, `CATEGORIES`, `ENVIRONMENT`, `SERVICE_ID`, `API_ID`, `ACTOR_ENTITY_ID`, `IS_BLOCKED`, `IP_REPUTATION_LEVELS`, `IP_TYPES`, `USER_COUNTRIES`, `HAS_EXTERNAL_IP`

### Filter Operators

| Operator | Use | Example |
|----------|-----|---------|
| `EQUALS` | Exact match | `{key: STATUS, operator: EQUALS, value: "ACTIVE"}` |
| `NOT_EQUALS` | Exclusion | `{key: TYPE, operator: NOT_EQUALS, value: "BOT"}` |
| `IN` | Match any in set | `{key: SEVERITY_LEVEL, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}` |
| `NOT_IN` | Exclude set | `{key: ENVIRONMENT, operator: NOT_IN, value: "[\"dev\",\"staging\"]"}` |
| `GREATER_THAN` | Numeric comparison | `{key: EVENTS_COUNT, operator: GREATER_THAN, value: "100"}` |
| `GREATER_THAN_OR_EQUAL_TO` | Numeric | `{key: SEVERITY_SCORE, operator: GREATER_THAN_OR_EQUAL_TO, value: "80"}` |
| `LESS_THAN` | Numeric comparison | `{key: CONFIDENCE_SCORE, operator: LESS_THAN, value: "50"}` |
| `LESS_THAN_OR_EQUAL_TO` | Numeric | `{key: ACTOR_SCORE, operator: LESS_THAN_OR_EQUAL_TO, value: "30"}` |
| `LIKE` | Pattern match | `{key: API_NAME, operator: LIKE, value: "%/admin%"}` |
| `NOT_LIKE` | Negative pattern | `{key: API_NAME, operator: NOT_LIKE, value: "%/health%"}` |

Note: The `value` field is always a string, even for numeric comparisons. For `IN`/`NOT_IN`, the value is a JSON-encoded string array: `"[\"val1\",\"val2\"]"`.

### Aggregation Types

| Type | Use |
|------|-----|
| `DISTINCTCOUNT` | Count unique values. Most common use: counting threats, actors, APIs |
| `SUM` | Sum numeric values. Useful for total event counts |
| `AVG` | Average. Useful for average severity scores |
| `MIN` | Minimum value. Useful for earliest timestamp |
| `MAX` | Maximum value. Useful for latest timestamp |

Most common pattern: `aggregation(key: ID, aggregation: DISTINCTCOUNT)` to count distinct threat activities per group.

For full output report templates (landscape summaries, actor profiles), see [`references/report-templates.md`](references/report-templates.md).

## Related skills

**Composes with** (skills commonly invoked together):
- [`/responding-to-incidents`](../responding-to-incidents/SKILL.md)
- [`/engineering-deep-dive`](../engineering-deep-dive/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/responding-to-incidents`](../responding-to-incidents/SKILL.md)
- [`/going-incident-to-fix`](../going-incident-to-fix/SKILL.md)
- [`/briefing-ciso`](../briefing-ciso/SKILL.md)

## Performance Notes

- **Unfiltered threatActivity queries will timeout.** Always include at least one filter, typically `STATUS`. The threatActivity table can contain millions of records.
- When `total` exceeds the `limit`, paginate by incrementing `offset`. Start with `limit: 20` sorted by severity or recency.
- For investigation, only paginate if the user explicitly asks for more, you need to aggregate across all results, or you are building a complete timeline.

## Troubleshooting

1. **Confusing the two filter patterns**: `threatActivity` uses flat `filterBy: [{key, operator, value}]`. `vulnerabilitiesV3` uses nested `filter: {relationalFilter: {...}}`. These are NOT interchangeable.

2. **Forgetting `between` on entity queries**: Actor queries via `entities(scope: "ACTOR")` require the `between` time range parameter. Use a wide range for general lookups.

3. **Timestamps are in epoch milliseconds**: `START_TIME_MILLIS` and `LAST_SEEN_MILLIS` return epoch milliseconds. Convert before displaying to users.

4. **Array-valued fields in filters**: Fields like `USER_COUNTRIES`, `IP_REPUTATION_LEVELS` hold arrays. When filtering with `EQUALS`, it matches if the array contains the value (implicit "contains" behavior).

5. **Actor entity ID vs actor ID**: `actorId` is the human-readable identifier (IP, username). The entity `id` field is the internal UUID. `ACTOR_ENTITY_ID` in threatActivity references the entity ID, not the actorId.

6. **Selection vs aggregation in grouped queries**: When using `groupBy`, use `selection` for the grouped field and `aggregation` for the computed metric. Requesting `selection` on a non-grouped field returns null.

7. **Environment filtering**: Threat data spans all environments. Production threats are urgent; staging/dev threats may be from internal security testing. Clarify with the user or default to production.
