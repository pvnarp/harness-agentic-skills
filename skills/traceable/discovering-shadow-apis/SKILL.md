---
name: discovering-shadow-apis
description: >-
  Discover, characterize, and prioritize shadow and zombie APIs in the
  Traceable environment. Shadow APIs are endpoints found in live traffic
  with no API specification. Zombie APIs are deprecated or abandoned
  endpoints still receiving traffic. This skill provides structured
  workflows to find these APIs, assess risk, correlate with vulnerabilities
  and threat activity, and produce prioritized remediation guidance.
  Trigger phrases: "find shadow APIs", "undocumented APIs", "zombie APIs",
  "unmanaged APIs", "shadow API risk", "API discovery gaps",
  "which APIs are not in our spec".
metadata:
  author: Harness
  version: 1.1.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# Shadow & Zombie API Discovery

## What this skill uses

**Traceable MCP tools:** `traceable-ai:get_query_time_range`, `traceable-ai:get_threat_activity_timerange`, `traceable-ai:get_vuln_enum_filter_supported_values`

## Instructions

See `../references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.

> **Detailed GraphQL queries for every step:** see [`references/query-examples.md`](references/query-examples.md).

### MCP Tools

Key tools for this skill:

- `traceable-ai:get_query_time_range` (always call first)
- `traceable-ai:get_attribute_mappings(scope: "API")`
- `traceable-ai:get_graphql_query_template_details(query_name, query_type)`
- `traceable-ai:execute_graphql_query(meta, query)`
- `traceable-ai:get_display_urls(scope, ids)` for UI links
- `traceable-ai:get_api_insights_for_api_id(meta, api_id)` for per-API deep dives
- `traceable-ai:get_sample_spans_for_api_id(meta, api_id)` for request/response detail
- `traceable-ai:get_datatypes_details_from_datatype_ids(meta, datatype_ids)` to resolve data type IDs
- `traceable-ai:get_vuln_enum_filter_supported_values` (before any `vulnerabilitiesV3` query)
- `traceable-ai:get_threat_activity_timerange` (before any `threatActivity` query)

### Domain Context

#### What Makes an API "Shadow"

In Traceable, a shadow API is an endpoint discovered through live traffic observation with no corresponding entry in any uploaded API specification:

- **`isShadow: true`**: The primary boolean indicator. This is the authoritative field.
- **`apiDiscoveryState`**: A string lifecycle state with finer granularity.
- **`isLearnt: true`**: Indicates Traceable has built a behavioral model from observed traffic.
- **`discoverySources`**: A string array showing how the API was discovered. Shadow APIs will not have spec-based sources.

#### What Makes an API "Zombie"

Zombie APIs are not a single boolean field. They are a behavioral pattern inferred from multiple signals:

1. **Low or declining traffic** (`numCalls` is low relative to peers)
2. **Old creation time** (`createdTime` is far in the past)
3. **Recent last-called time** (`lastCalledTime` is recent, proving still active)
4. **Shadow status** (often `isShadow: true`, since deprecated APIs lose their spec presence)
5. **No authentication** (`isAuthenticated: false`)
6. **High error rates** (`errorCount` relative to `numCalls`)

There is no single "isZombie" flag. You must compose filters and apply heuristics.

#### Why Shadow/Zombie APIs Matter

- They bypass API governance: no versioning, no deprecation policy, no documentation.
- They are invisible to traditional security tools that rely on API specs.
- They often lack authentication, rate limiting, and input validation.
- When they handle PII, they create compliance blind spots (GDPR, HIPAA, PCI DSS).
- Attackers actively probe for undocumented endpoints because they tend to have weaker controls.

### Step-by-Step Workflow

The detailed GraphQL queries for each step live in [`references/query-examples.md`](references/query-examples.md). Run the steps in this order:

1. **Step 1 - Inventory.** Pull all shadow APIs (`isShadow: true`) with environment, service, exposure flags, traffic, and risk scores. Paginate when `total` exceeds `limit`.
2. **Step 2 - High-risk combinations.** Filter for the dangerous combinations: 2a (External + PII), 2b (Unauthenticated), and 2c (External + Unauthenticated + PII - the highest-risk combination).
3. **Step 3 - Zombie candidates.** Order shadow APIs by ascending `numCalls` (3a) and ascending `createdTime` (3b). Apply the zombie heuristic to identify abandoned endpoints still receiving traffic.
4. **Step 4 - Risk scoring.** Order by descending `apiRiskScore` (4a) and deep-dive any specific high-risk shadow API via `apiInsightByApiId` (4b) for inferred OpenAPI spec, sensitive params, and risk factors.
5. **Step 5 - Service / environment grouping.** Aggregate shadow APIs by `serviceName` (and optionally `environment`) to identify governance hotspots.
6. **Step 6 - Vulnerabilities on shadow APIs.** Query `vulnerabilitiesV3` for open critical/high vulnerabilities and cross-reference with the shadow API IDs from Step 1. (You cannot directly filter `vulnerabilitiesV3` by `isShadow`; cross-reference via `ENTITY_ID`.)
7. **Step 7 - Active threats targeting shadow APIs.** Query `threatActivity` with `ANY_API_IS_SHADOW: true`. Any shadow API with active threat activity is a top-priority finding.

### Prioritization Framework

After collecting data from Steps 1-7, prioritize using this tiered framework:

**Tier 1: CRITICAL - Immediate Action Required**
- Shadow + External + PII + Unauthenticated
- Shadow + Active threat activity
- Shadow + CRITICAL/HIGH vulnerabilities
- Shadow + External + Unauthenticated + apiRiskScore > 70

**Tier 2: HIGH - Review Within 1 Week**
- Shadow + External + PII (even if authenticated)
- Shadow + External + Unauthenticated (even without PII)
- Shadow + PII + Unauthenticated (even if internal)
- Shadow + apiRiskScore > 50
- Zombie candidates with PII or external exposure

**Tier 3: MEDIUM - Review Within 1 Month**
- Shadow + External (authenticated, no PII)
- Shadow + PII (internal, authenticated)
- Shadow + moderate traffic (numCalls > 1000)
- Zombie candidates (low traffic, old creation, few consumers)

**Tier 4: LOW - Track and Monitor**
- Shadow + Internal + Authenticated + No PII
- Shadow + Very low traffic + No risk indicators
- Shadow APIs in non-production environments

**Scoring Formula:**
```
shadow_priority_score =
    (is_external * 25) +
    (has_pii * 25) +
    (NOT is_authenticated * 20) +
    (has_active_threats * 15) +
    (has_critical_high_vulns * 10) +
    (apiRiskScore / 100 * 5)
```

Score 60-100: Tier 1, Score 40-59: Tier 2, Score 20-39: Tier 3, Score 0-19: Tier 4.

## Examples

### Example Conversation Flows

**User**: "Find all our shadow APIs and tell me which ones are most dangerous."
1. Run Step 1 for full shadow API inventory.
2. Run Step 2c for highest-risk shadow APIs (external + unauth + PII).
3. Run Step 4a for highest-risk by score.
4. Run Step 6 for critical/high vulnerabilities.
5. Run Step 7 for active threats.
6. Apply prioritization framework, present executive summary and tier 1 findings.

**User**: "Which services have the most shadow APIs?"
1. Run Step 5 to get all shadow APIs with service names.
2. Group by `serviceName`, compute counts and risk indicators.
3. Present service-level summary table sorted by shadow API count.

**User**: "Are there any zombie APIs we should decommission?"
1. Run Step 3a for low-traffic shadow APIs.
2. Run Step 3b for oldest shadow APIs.
3. Apply zombie heuristic, check for PII and external exposure.
4. Present zombie candidates table with decommission recommendations.

### Output Format

```
Shadow API Discovery Report
============================
Total APIs in environment:      991
Shadow APIs discovered:         259 (26.1%)
Shadow APIs - External:         [count]
Shadow APIs - With PII:         [count]
Shadow APIs - Unauthenticated:  [count]
Shadow APIs - Triple Threat:    [count from Step 2c]
Shadow APIs - Under Attack:     [count from Step 7]
Shadow APIs - With Crit/High Vulns: [count from Step 6]
Zombie API Candidates:          [count from Step 3 heuristic]
```

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/inventorying-apis`](../inventorying-apis/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/assessing-risk`](../assessing-risk/SKILL.md)
- [`/tracking-api-changes`](../tracking-api-changes/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/assessing-risk`](../assessing-risk/SKILL.md)
- [`/engineering-deep-dive`](../engineering-deep-dive/SKILL.md)
- [`/briefing-ciso`](../briefing-ciso/SKILL.md)

## Performance Notes

- With 259 shadow APIs, you need at least 3 pages at `limit: 100`. Always check `total` and paginate.
- Use `limit: 100` with pagination rather than `limit: 300` in a single query to avoid timeouts.
- Shadow status can change: an API that is shadow today may be added to a spec tomorrow.

### Cross-References

- **assessing-risk**: Deep-dive risk analysis on individual high-priority shadow APIs.
- **analyzing-pii-exposure**: Map PII types flowing through shadow APIs to compliance frameworks.
- **prioritizing-findings**: Detailed remediation guidance for vulnerabilities on shadow APIs.
- **investigating-threats**: Deeper investigation into threat actors targeting shadow APIs.

## Troubleshooting

1. **`attribute()` returns dynamically typed values.** Boolean attributes like `isShadow` return strings `"true"` or `"false"`. In `filterBy`, use `value: "true"`.

2. **Null or zero risk scores are normal.** A shadow API with no risk score and no authentication is still a concern.

3. **Zombie detection is heuristic, not definitive.** Each candidate requires human review.

4. **VulnerabilityV3 filters use nested structure.** Use `filter: {relationalFilter: {...}}` or `filter: {logicalFilter: {...}}`, NOT flat `filterBy`.

5. **VulnerabilityV3 filter values are always strings.** Even for `IN`: `value: "[\"CRITICAL\",\"HIGH\"]"`.

6. **Cross-referencing entities with vulnerabilities requires two queries.** You cannot directly filter `vulnerabilitiesV3` by `isShadow`.

7. **Environment filtering matters.** Shadow APIs in staging are typically lower risk than production.

8. **The `threatActivity` filter `ANY_API_IS_SHADOW` may not be available in all environments.** Fall back to cross-referencing shadow API IDs with threat activity `API_ID` values.
