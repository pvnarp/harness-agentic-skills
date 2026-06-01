---
name: assessing-risk
description: >-
  Assess and score the overall API risk posture of an organization using
  Traceable's GraphQL API. Produces top-level risk summaries, identifies
  highest-risk APIs with root cause analysis, decomposes risk into impact
  and likelihood components, correlates with vulnerabilities and threat
  activity, and generates prioritized remediation recommendations suitable
  for executive reporting or security team triage. Trigger phrases: "API
  risk posture", "highest-risk APIs", "risk summary", "why is this API
  high risk", "remediation priorities", "risk report for leadership".
metadata:
  author: Harness
  version: 1.1.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# API Risk Assessment

## What this skill uses

**Traceable MCP tools:** `traceable-ai:execute_graphql_query`, `traceable-ai:get_attribute_mappings`, `traceable-ai:get_display_urls`, `traceable-ai:get_graphql_query_template_details`, `traceable-ai:get_query_time_range`, `traceable-ai:get_threat_activity_timerange`, `traceable-ai:get_vuln_enum_filter_supported_values`

## Instructions

See `references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.

### MCP Tools

Key tools for this skill:

- `traceable-ai:get_query_time_range` (always call first)
- `traceable-ai:get_attribute_mappings(scope: "API")` (also "SERVICE" or "DOMAIN" as needed)
- `traceable-ai:get_graphql_query_template_details(query_name, query_type)`
- `traceable-ai:execute_graphql_query(meta, query)`
- `traceable-ai:get_display_urls(scope, ids)` for UI links
- `traceable-ai:get_vuln_enum_filter_supported_values` (before vulnerabilitiesV3 queries)
- `traceable-ai:get_threat_activity_timerange` (before threatActivity queries)
- `traceable-ai:find_apis_by_regex(regex_pattern, limit)` for pattern-based API search
- `traceable-ai:get_api_insights_for_api_id(meta, api_id)` for per-API deep dives
- `traceable-ai:get_sample_spans_for_api_id(meta, api_id)` for request/response inspection
- `traceable-ai:get_datatypes_details_from_datatype_ids(meta, datatype_ids)` for resolving data type IDs

### Domain Context: How Traceable Computes Risk

Traceable uses a two-axis risk model:

```
                        RISK SCORE (0-100)
                     /                    \
            IMPACT SCORE              LIKELIHOOD SCORE
           /     |      \            /       |        \
    Sensitive  External  Auth    Vulns    Threats    Attack
      Data    Exposure   Gaps   (count)  (active)   Surface
```

**Impact** answers: "If this API is exploited, how bad is it?"
- Driven by: sensitive data exposure (PII types, compliance frameworks), external reachability, authentication gaps, encryption status
- An unauthenticated external API handling credit card numbers has maximum impact regardless of whether it has ever been attacked

**Likelihood** answers: "How likely is exploitation?"
- Driven by: known vulnerability count and severity, active threat activity, historical attack patterns, actor behavior targeting this API
- An API with 5 critical vulnerabilities and active SQL injection attempts has maximum likelihood

**Composite Risk Score** = f(Impact, Likelihood), scaled 0-100, categorized into:

| Category | Score Range | Meaning |
|----------|-------------|---------|
| CRITICAL | 75-100 | Immediate action required. Active exploitation likely or impact catastrophic. |
| HIGH | 50-74 | Prioritize for near-term remediation. Significant exposure exists. |
| MEDIUM | 25-49 | Monitor and plan. Risk factors present but partially mitigated. |
| LOW | 0-24 | Acceptable risk. Minimal exposure or well-protected. |

### Key Risk-Influencing Booleans

| Attribute | Risk Signal |
|-----------|------------|
| `isExternal` | External-facing APIs have higher impact because they are reachable by attackers |
| `isAuthenticated` | Unauthenticated APIs (`false`) dramatically increase both impact and likelihood |
| `isShadow` | Shadow APIs are undocumented and unmanaged, placing them in the highest risk category |
| `hasPii` | APIs handling PII have higher impact due to data breach consequences |
| `isEncrypted` | Unencrypted APIs (`false`) expose data in transit |

The most dangerous combination: `isExternal=true AND isAuthenticated=false AND hasPii=true AND isShadow=true`.

### Step-by-Step Workflow

For the full step-by-step GraphQL queries and detailed workflow, see [`references/workflow-detail.md`](references/workflow-detail.md). Summary:

1. Initialize time range (`traceable-ai:get_query_time_range`)
2. Discover attributes (`traceable-ai:get_attribute_mappings` for each scope)
3. Get query template (`traceable-ai:get_graphql_query_template_details`)
4. Execute the query (`traceable-ai:execute_graphql_query`)
5. Generate UI deep links (`traceable-ai:get_display_urls`)

### Risk Scoring Methodology

#### apiRiskScore (0-100)

- **0-24 (LOW)**: Minimal exposure. Typically internal, authenticated, no known vulnerabilities, no sensitive data, no active threats.
- **25-49 (MEDIUM)**: Some risk factors present. Perhaps external but authenticated, or handles PII but well-protected.
- **50-74 (HIGH)**: Significant risk. Multiple risk factors converge.
- **75-100 (CRITICAL)**: Requires immediate action. Combines external exposure, authentication gaps, sensitive data, known vulnerabilities, and active threat activity.

#### riskImpactScore vs riskLikelihoodScore

| Scenario | Impact | Likelihood | Composite | Action |
|----------|--------|------------|-----------|--------|
| External API with PII, no vulns | HIGH | LOW | MEDIUM | Harden proactively |
| Internal API with 10 critical vulns | LOW | HIGH | MEDIUM | Patch vulnerabilities |
| External API + PII + critical vulns + active attacks | HIGH | HIGH | CRITICAL | Immediate response |
| Internal authenticated API, no vulns, no PII | LOW | LOW | LOW | Acceptable risk |

#### Null or Zero Scores

Many APIs will have `apiRiskScore: null` or `apiRiskScore: 0`. This is normal for newly discovered APIs, internal APIs with minimal traffic, or APIs in non-production environments. Do NOT interpret null scores as "zero risk." Report them as "insufficient data for risk scoring" and recommend monitoring.

#### The Risk Matrix

```
               LIKELIHOOD
               LOW        MEDIUM      HIGH
          +----------+----------+----------+
  HIGH    |  MEDIUM  |   HIGH   | CRITICAL |
IMPACT    +----------+----------+----------+
  MEDIUM  |   LOW    |  MEDIUM  |   HIGH   |
          +----------+----------+----------+
  LOW     |   LOW    |   LOW    |  MEDIUM  |
          +----------+----------+----------+
```

### Building a Risk Narrative

A risk assessment is not a data dump. Follow this narrative structure:

**Executive Summary (2-3 sentences)**: State the headline finding.

> "Of 991 APIs in the environment, 47 are rated CRITICAL risk and 112 are HIGH risk. The primary risk drivers are unauthenticated external APIs handling PII (32 endpoints) and a concentration of 173 critical vulnerabilities across 28 services."

**Risk Distribution**: Present the category breakdown as a table with counts, percentages, and key characteristics.

**Top Risk Concentrations**: Identify where risk clusters by service, by pattern, by vulnerability type, and by threat activity.

**Root Cause Analysis**: For the top 5-10 highest-risk APIs, explain the risk decomposition with impact/likelihood factor breakdowns.

**Prioritized Recommendations**: Rank by risk reduction impact:
1. Immediate (CRITICAL risk reduction)
2. Short-term (HIGH risk reduction)
3. Medium-term (systematic improvement)
4. Ongoing (governance and monitoring)

**Comparative Context**: Provide framing such as "4.7% of APIs are CRITICAL risk. In a healthy environment this should be under 2%."

## Examples

### Complete Risk Assessment Workflow

**Phase 1**: Run the overview query to get all APIs with risk scores. Count by category, identify top 10 by score, note external/unauth/shadow/PII distribution.

**Phase 2**: Run vulnerability severity breakdown. Expected shape: CRITICAL: ~173, HIGH: ~265, MEDIUM: ~8130, LOW: ~3847.

**Phase 3**: For the top 5 APIs from Phase 1, run `apiInsightByApiId`. Extract impact/likelihood factor breakdowns, sensitive parameter counts, traffic volumes.

**Phase 4**: Run active threats query. Cross-reference with top-risk APIs to find which are under active attack.

**Phase 5**: Synthesize into the narrative structure: executive summary, risk distribution table, top concentrations, root cause analysis, prioritized recommendations, comparative context.

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/inventorying-apis`](../inventorying-apis/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/analyzing-pii-exposure`](../analyzing-pii-exposure/SKILL.md)
- [`/analyzing-auth-coverage`](../analyzing-auth-coverage/SKILL.md)
- [`/discovering-shadow-apis`](../discovering-shadow-apis/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/briefing-ciso`](../briefing-ciso/SKILL.md)
- [`/prioritizing-findings`](../prioritizing-findings/SKILL.md)
- [`/engineering-deep-dive`](../engineering-deep-dive/SKILL.md)

## Performance Notes

### Output Format Guidance

**For Executive Audiences**: Lead with headline risk number and trend direction. Use the risk distribution table. Limit technical detail. Include 3-5 prioritized recommendations with estimated effort.

**For Security Teams**: Include full risk distribution with drill-down. Provide per-API risk decomposition for top 20 riskiest APIs. Map vulnerabilities to OWASP API Top 10 categories. Include threat activity correlation.

**For Compliance Audiences**: Frame risk in terms of compliance frameworks (PCI DSS, HIPAA, GDPR). Highlight APIs handling regulated data types at HIGH/CRITICAL risk. Map vulnerabilities to CWE/CVE identifiers.

**Formatting Rules**:
- Always show API counts with both absolute numbers and percentages
- Always include the time range covered by the assessment
- Present risk scores as "XX/100 (CATEGORY)", e.g., "78/100 (CRITICAL)"
- When listing APIs, include: name, service, risk score, risk category, and top 2-3 risk factors

### Cross-References

| Related Skill | When to Cross-Reference | What It Provides |
|---------------|------------------------|-----------------|
| **prioritizing-findings** | When risk is driven by open vulnerabilities | Detailed vulnerability triage, remediation guidance |
| **investigating-threats** | When risk is driven by active threat activity | Threat forensics, actor intelligence |
| **inventorying-apis** | When shadow or unmanaged APIs appear in risk results | API inventory, shadow API management |
| **analyzing-pii-exposure** | When risk involves PII or compliance-regulated data | Data type inventory, compliance framework mapping |

## Troubleshooting

### Query Pitfalls

1. **Not calling MCP tools before constructing queries**: Always call `traceable-ai:get_query_time_range`, `traceable-ai:get_attribute_mappings`, and `traceable-ai:get_graphql_query_template_details` first. For vulnerability queries, also call `traceable-ai:get_vuln_enum_filter_supported_values`. For threat queries, also call `traceable-ai:get_threat_activity_timerange`.

2. **Wrong filter structure for `vulnerabilitiesV3`**: Vulnerabilities use nested `relationalFilter`/`logicalFilter`, NOT the flat `filterBy` array used by `entities`.

3. **Expecting native types from `attribute()`**: All entity attributes return as strings via the `Unknown` type. `"true"` not `true`, `"42.5"` not `42.5`.

4. **Not aliasing `attribute()` calls**: You must write `name: attribute(expression: {key: "name"})`, not just `attribute(expression: {key: "name"})`.

5. **Using `apiRiskScore` filter expecting numbers**: Filter values are always strings: `value: "75"`.

6. **Not paginating**: If `total` exceeds `limit`, you are missing data.

### Analytical Pitfalls

7. **Treating null risk scores as low risk**: Null means "not enough data to score," not "safe."

8. **Ignoring internal APIs**: Internal APIs with critical vulnerabilities can be exploited via lateral movement.

9. **Over-indexing on risk score alone**: A score of 50 on a payment API is more urgent than 70 on a health check endpoint. Context matters.

10. **Not correlating risk with traffic volume**: A high-risk API with 1M daily calls is far more urgent than the same score on an API with 10 calls per day.

11. **Presenting raw numbers without percentages**: Always provide the denominator.

12. **Forgetting environment context**: Risk in production is different from risk in staging. Always clarify which environment(s) the assessment covers.
