---
name: briefing-ciso
description: >-
  Generate an executive-level API security risk briefing for CISO or security
  leadership. Transforms raw Traceable data into a structured narrative
  covering business risk, exposure quantification, compliance framework
  mapping, and prioritized recommendations. Use when asked for executive
  summaries, board-level reports, posture overviews, compliance readiness,
  or "what to present to the CISO".
metadata:
  author: Harness
  version: 1.0.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# CISO Executive Briefing

## What this skill uses

**Traceable MCP tools:** `traceable-ai:get_attribute_mappings`, `traceable-ai:get_graphql_query_template_details`, `traceable-ai:get_query_time_range`, `traceable-ai:get_vuln_enum_filter_supported_values`

## Instructions

Generate an executive-level API security risk briefing suitable for a Chief Information Security Officer (CISO) or security leadership audience. This skill transforms raw Traceable API security data into a structured narrative that communicates business risk, quantifies exposure, maps findings to compliance frameworks, and delivers actionable recommendations -- all without requiring the reader to understand API internals.

See `references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.
### Prerequisites

- **Before any `vulnerabilitiesV3` query** call `traceable-ai:get_vuln_enum_filter_supported_values` to fetch valid enum values for severity, status, category, etc. Filter values from prior conversations may be stale.


### Domain Context

#### What a CISO Cares About

CISOs operate in a world of constrained resources, regulatory pressure, and board accountability. They need to answer:

1. **"What is our exposure?"** Attack surface size, unmanaged assets, external reachability.
2. **"What could go wrong?"** Top vulnerabilities, active threats, exploitability.
3. **"Are we compliant?"** Mapping to PCI DSS, HIPAA, GDPR, and other mandates.
4. **"What are we doing about it?"** Remediation velocity, policy coverage, trend direction.
5. **"Where should we invest?"** Prioritized recommendations tied to risk reduction.

#### Key Risk Indicators for API Security

| Indicator | Formula | Why It Matters |
|-----------|---------|----------------|
| **Shadow API Ratio** | Shadow APIs / Total APIs | Undocumented APIs = unmanaged risk. Industry target: < 10% |
| **External Exposure Rate** | External APIs / Total APIs | External = internet-reachable attack surface |
| **Unauthenticated External APIs** | External AND NOT Authenticated / Total APIs | Direct breach vector |
| **PII Exposure Rate** | APIs handling PII / Total APIs | Regulatory and reputational risk surface |
| **Unprotected PII Rate** | PII APIs without auth / PII APIs | Worst case: sensitive data with no access control |
| **Critical+High Vuln Density** | (Critical + High vulns) / Total APIs | Exploitable weakness per API |
| **Threat Actor Density** | Tracked actors / Total APIs | Active adversary pressure on the estate |

#### Compliance Framework Mapping

| Framework | Relevance | Key Question |
|-----------|-----------|-------------|
| **PCI DSS** | Payment card data | "Are APIs handling card data properly segmented and authenticated?" |
| **HIPAA** | Healthcare data | "Are health records flowing through unauthenticated or shadow APIs?" |
| **GDPR** | EU personal data | "Is PII from EU data subjects exposed through external APIs?" |
| **SOC 2** | Trust services | "Do we have adequate monitoring and controls across the API estate?" |

### Step-by-Step Workflow

#### Phase 1: Data Gathering

All `entities` queries require a `between` time range. Use a wide window (past 12 months) for inventory metrics and a narrower window (past 30 days) for activity and threat metrics.

**Query 1: API Estate Totals (Batched Counts)**

```graphql
query CISOBriefing_EstateTotals {
  totalApis: entities(scope: "API", between: {startTime: "$INVENTORY_START", endTime: "$INVENTORY_END"}, limit: 1) {
    total
  }
  totalServices: entities(scope: "SERVICE", between: {startTime: "$INVENTORY_START", endTime: "$INVENTORY_END"}, limit: 1) {
    total
  }
  totalDomains: entities(scope: "DOMAIN", between: {startTime: "$INVENTORY_START", endTime: "$INVENTORY_END"}, limit: 1) {
    total
  }
  shadowApis: entities(scope: "API", between: {startTime: "$INVENTORY_START", endTime: "$INVENTORY_END"},
    filterBy: [{keyExpression: {key: "isShadow"}, operator: EQUALS, value: "true", type: ATTRIBUTE}],
    limit: 1) {
    total
  }
  externalApis: entities(scope: "API", between: {startTime: "$INVENTORY_START", endTime: "$INVENTORY_END"},
    filterBy: [{keyExpression: {key: "isExternal"}, operator: EQUALS, value: "true", type: ATTRIBUTE}],
    limit: 1) {
    total
  }
  piiApis: entities(scope: "API", between: {startTime: "$INVENTORY_START", endTime: "$INVENTORY_END"},
    filterBy: [{keyExpression: {key: "hasPii"}, operator: EQUALS, value: "true", type: ATTRIBUTE}],
    limit: 1) {
    total
  }
  unauthApis: entities(scope: "API", between: {startTime: "$INVENTORY_START", endTime: "$INVENTORY_END"},
    filterBy: [{keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: "false", type: ATTRIBUTE}],
    limit: 1) {
    total
  }
}
```

**Query 2: High-Risk Intersections**

```graphql
query CISOBriefing_RiskIntersections {
  unauthExternalApis: entities(scope: "API", between: {startTime: "$INVENTORY_START", endTime: "$INVENTORY_END"},
    filterBy: [
      {keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: "false", type: ATTRIBUTE},
      {keyExpression: {key: "isExternal"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
    ],
    limit: 1) {
    total
  }
  unauthExternalPiiApis: entities(scope: "API", between: {startTime: "$INVENTORY_START", endTime: "$INVENTORY_END"},
    filterBy: [
      {keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: "false", type: ATTRIBUTE},
      {keyExpression: {key: "isExternal"}, operator: EQUALS, value: "true", type: ATTRIBUTE},
      {keyExpression: {key: "hasPii"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
    ],
    limit: 10) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
    }
  }
  shadowExternalApis: entities(scope: "API", between: {startTime: "$INVENTORY_START", endTime: "$INVENTORY_END"},
    filterBy: [
      {keyExpression: {key: "isShadow"}, operator: EQUALS, value: "true", type: ATTRIBUTE},
      {keyExpression: {key: "isExternal"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
    ],
    limit: 1) {
    total
  }
  shadowPiiApis: entities(scope: "API", between: {startTime: "$INVENTORY_START", endTime: "$INVENTORY_END"},
    filterBy: [
      {keyExpression: {key: "isShadow"}, operator: EQUALS, value: "true", type: ATTRIBUTE},
      {keyExpression: {key: "hasPii"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
    ],
    limit: 1) {
    total
  }
}
```

**Queries 3-9**: Vulnerability posture by severity and category, critical/high vuln samples, threat landscape summary, actor intelligence, highest-risk APIs (top 10 by `apiRiskScore`), and compliance framework coverage via `dataSets` and `dataTypes` queries. See the workflow queries in each section below.

#### Phase 2: Analysis and Ratio Calculation

Compute derived metrics from gathered data:

**Attack Surface Metrics**:
```
Shadow API Ratio         = shadowApis.total / totalApis.total * 100
External Exposure Rate   = externalApis.total / totalApis.total * 100
PII Exposure Rate        = piiApis.total / totalApis.total * 100
Unauthenticated Rate     = unauthApis.total / totalApis.total * 100
```

**Compound Risk Metrics (Toxic Combinations)**:
```
Unauth External Rate     = unauthExternalApis.total / totalApis.total * 100
Unauth External PII      = unauthExternalPiiApis.total  (absolute count; each one is a potential breach)
Shadow + External         = shadowExternalApis.total
Shadow + PII              = shadowPiiApis.total
```

**Interpretation thresholds**:

| Metric | Green | Yellow | Red |
|--------|-------|--------|-----|
| Shadow API Ratio | < 10% | 10-25% | > 25% |
| Unauth External Rate | < 5% | 5-15% | > 15% |
| Unauth External PII (count) | 0 | 1-5 | > 5 |
| Shadow + External (count) | 0 | 1-10 | > 10 |
| Critical+High Vulns | < 50 | 50-200 | > 200 |

**Vulnerability Metrics**: Separate Sonar (runtime) findings from code/design issues. Focus narrative on non-Sonar categories. Exploitable categories (rce, sqli, ssrf, xss) demand attention regardless of count.

**Threat Metrics**: Compute Actor Pressure Ratio = (malicious + suspicious) / totalActors.total * 100.

#### Phase 3: Narrative Construction

Build the briefing following these principles:

1. **Lead with the headline risk.** First sentence states the single most important finding.
2. **Use business language.** Say "customer data exposed without access controls" not "unauthenticated PII endpoints."
3. **Quantify everything.** Replace "many APIs" with exact counts and percentages.
4. **Frame risk as probability x impact.**
5. **Connect to compliance.** Map PII exposure to GDPR Article 32, PCI DSS Requirement 6.5, etc.
6. **Provide trend context** when comparative data is available. Otherwise note "baseline established."
7. **Close with prioritized actions** tied to specific metrics.

**Overall Risk Rating**:
- CRITICAL: Any Unauth External PII > 0 or Critical vulns > 100
- HIGH: Shadow > 25% or Crit+High > 200
- MODERATE: Shadow > 10% or Crit+High > 50
- LOW: Otherwise

## Examples

### Executive Narrative Example

> **Executive Summary**
>
> The organization's API estate of 991 endpoints carries material security risk across three dimensions. First, 26% of APIs (259) are shadow endpoints, discovered in live traffic but absent from any documentation or governance process. Second, 22% of APIs (221) accept requests without any authentication, and 48 of these are directly reachable from the internet. Most critically, 12 internet-facing, unauthenticated APIs are actively processing personally identifiable information, representing an imminent data exposure risk with regulatory implications under GDPR and PCI DSS.
>
> **Recommended immediate actions**: (1) Enforce authentication on the 12 unauthenticated external PII endpoints within 14 days; (2) Triage and remediate the 42 RCE vulnerabilities within 30 days; (3) Initiate a shadow API governance program targeting the 259 undocumented endpoints.

### Output Template

```markdown
# API Security Executive Briefing
**Date**: [current date]
**Reporting Period**: [time range used]
**Overall Risk Rating**: [CRITICAL / HIGH / MODERATE / LOW]

## Executive Summary
[2-3 sentences. Lead with the single most material risk.]

## 1. API Estate Overview
| Metric | Count | % of Estate | Status |
|--------|-------|-------------|--------|
| Total APIs Discovered | N | - | - |
| Shadow (Undocumented) APIs | N | X% | [indicator] |
| Externally Reachable APIs | N | X% | [indicator] |
| APIs Handling Sensitive Data | N | X% | [indicator] |
| Unauthenticated APIs | N | X% | [indicator] |

## 2. Critical Risk Concentrations
| Risk Combination | Count | Business Impact |
|-----------------|-------|-----------------|
| External + Unauthenticated | N | Direct attack vector |
| External + Unauthenticated + PII | N | Breach risk |
| Shadow + External | N | Blind spot |
| Shadow + PII | N | Compliance gap |

## 3. Vulnerability Landscape
[Severity distribution table, top categories, notable findings]

## 4. Threat Activity
[Active campaigns, malicious actors, threat origins]

## 5. Compliance Posture
[Per-framework assessment: PCI DSS, HIPAA, GDPR]

## 6. Top 10 Highest-Risk APIs
[Table with risk scores and key flags]

## 7. Recommendations
### Immediate (0-30 days)
### Short-term (30-90 days)
### Strategic (90+ days)
```

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/inventorying-apis`](../inventorying-apis/SKILL.md)
- [`/assessing-risk`](../assessing-risk/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/mapping-attack-surface`](../mapping-attack-surface/SKILL.md)
- [`/discovering-shadow-apis`](../discovering-shadow-apis/SKILL.md)
- [`/analyzing-pii-exposure`](../analyzing-pii-exposure/SKILL.md)
- [`/analyzing-auth-coverage`](../analyzing-auth-coverage/SKILL.md)
- [`/investigating-threats`](../investigating-threats/SKILL.md)
- [`/prioritizing-findings`](../prioritizing-findings/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/reviewing-security-posture`](../reviewing-security-posture/SKILL.md)

## Performance Notes

- Batch entity count queries using GraphQL aliases (multiple `entities` calls in one request) to reduce round trips.
- Set `limit: 1` and only request `total` when you only need counts.
- Use 12-month inventory window and 30-day activity window.

## Troubleshooting

1. **Not calling MCP tools before constructing queries.** Always call `traceable-ai:get_query_time_range`, `traceable-ai:get_attribute_mappings`, and `traceable-ai:get_graphql_query_template_details` first.

2. **Using the wrong filter structure for vulnerabilities.** `vulnerabilitiesV3` uses nested `relationalFilter` / `logicalFilter`, NOT the flat `filterBy` array used by `entities`.

3. **Not quoting IN-clause values correctly.** Must be a JSON-encoded string: `value: "[\"CRITICAL\",\"HIGH\"]"`.

4. **Requesting too many fields on large result sets.** Use `limit: 1` with only `total` for counting.

5. **Leading with raw numbers instead of ratios.** "259 shadow APIs" means nothing without context. "26% of the API estate is undocumented" tells the story.

6. **Listing all vulnerability categories equally.** Sonar dominates by volume. Lead with exploitable categories (rce, sqli, ssrf, xss).

7. **Presenting recommendations without tying them to findings.** Every recommendation must reference a specific metric.

8. **Treating all APIs as equal.** Weight emphasis toward external, PII-handling, high-traffic APIs.

9. **No raw GraphQL output, endpoint paths, or query syntax in the final deliverable.** The briefing must be scannable in under 5 minutes by a non-technical executive.

### Checklist Before Presenting

- All percentages calculated against the correct base
- Compound risk intersections (toxic combinations) computed and highlighted
- Vulnerability narrative separates runtime findings from code/design findings
- Exploitable categories called out regardless of count
- Every recommendation references a specific finding
- Compliance frameworks mapped to actual API populations
- Overall risk rating justified by defined thresholds
- No raw technical output in the final deliverable
