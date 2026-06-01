---
name: engineering-deep-dive
description: >-
  Produce a comprehensive technical security report for one or more API
  endpoints. Covers risk posture, vulnerability evidence, traffic behavior,
  authentication mechanisms, data flows, security configuration, AST scan
  results, and remediation guidance. Use when asked for deep dives, security
  assessments, full risk profiles, pen-test-style reports, or technical
  audits of specific APIs or services.
metadata:
  author: Harness
  version: 1.0.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# Security Engineer Deep-Dive Report

## What this skill uses

**Traceable MCP tools:** `traceable-ai:get_threat_activity_timerange`, `traceable-ai:get_vuln_enum_filter_supported_values`

## Instructions

Produce a technical deep-dive security report for one or more API endpoints using Traceable's GraphQL API. The report targets security engineers, AppSec leads, and incident responders who need full visibility into an API's risk posture, vulnerability exposure, traffic behavior, authentication mechanisms, data flows, and security configuration -- backed by evidence from live platform data.

This skill synthesizes data from across Traceable's six domain clusters (API Inventory, Risk & Posture, Vulnerability Management, Threat Detection, Security Testing, Policy & Configuration) into a single structured report.

See `references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.
### Prerequisites

- **Before any `threatActivity` query** call `traceable-ai:get_threat_activity_timerange` to retrieve the four mandatory time filters (`START_TIME_MILLIS GTE`, `START_TIME_MILLIS LT`, `LAST_SEEN_MILLIS GTE`, `LAST_SEEN_MILLIS LT`). Skipping this returns `Bad Request`.
- **Before any `vulnerabilitiesV3` query** call `traceable-ai:get_vuln_enum_filter_supported_values` to fetch valid enum values for severity, status, category, etc. Filter values from prior conversations may be stale.


### Domain Context

#### Three Query Patterns in Play

| Pattern | Used For | Field Access |
|---------|----------|-------------|
| Entity/Attribute | API lookup, actor lookup | `attribute(expression: {key: "fieldName"})` (must be aliased) |
| Selection/Aggregation | Vulnerabilities, threat activity, AST results | `selection(key: ENUM_KEY) { value }` |
| Standard GraphQL | API insight, policies, data types, configs | Direct field access |

#### Entity Hierarchy

```
DOMAIN
  +-- SERVICE
       +-- API
            |-- VULNERABILITY(ies)
            |-- THREAT ACTIVITY
            |-- ACTOR(s)
            |-- SPAN(s)
            +-- TRACE(s)
```

### Step-by-Step Workflow

#### Phase 0: Identify the Target API

Resolve the user's input (API name, service name, domain name, or entity ID) to a concrete API entity ID.

```graphql
query {
  entities(
    scope: "API",
    between: {startTime: "{{start}}", endTime: "{{end}}"},
    filterBy: [{keyExpression: {key: "name"}, operator: LIKE, value: "%{{search_term}}%", type: ATTRIBUTE}],
    limit: 20
    includeInactive: true
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      httpMethod: attribute(expression: {key: "httpMethod"})
      httpUrl: attribute(expression: {key: "httpUrl"})
      serviceName: attribute(expression: {key: "serviceName"})
      domainName: attribute(expression: {key: "domainName"})
      environment: attribute(expression: {key: "environment"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
    }
  }
}
```

If multiple matches, present them to the user. If zero, broaden the search.

#### Phase 1: API Identity and Risk Profile

**Query 1A: Full entity attributes** -- Retrieve all security-relevant attributes including `isExternal`, `isAuthenticated`, `isShadow`, `hasPii`, `isEncrypted`, `authTypes`, `securityHeaders`, `apiRiskScore`, risk factor breakdowns, traffic metrics (`numCalls`, `actorCount`, `errorCount`, `duration`, `bytesReceived`, `bytesSent`), and timestamps.

**Query 1B: API Insight deep context** -- `apiInsightByApiId` for risk score, execution counts, unique IPs/users, sensitive params (request and response), status code distribution, risk factor breakdown, OpenAPI spec, and request/response schemas.

**Interpretation**:
- Cross-reference `isAuthenticated=false` + `isExternal=true` + `hasPii=true` as a critical risk combination
- `isShadow=true` = undocumented. Flag prominently.
- `statusCodes` distribution: high 4xx = input validation issues or abuse; high 5xx = instability
- `numSensitiveLearntParams > 0` = Traceable observed sensitive data at the parameter level

#### Phase 2: Vulnerability Technical Analysis

**Query 2A: All vulnerabilities with evidence and classification** for the target API, including `VULNERABILITY_ID`, `VULNERABILITY_TITLE`, `SEVERITY`, `STATUS`, categories, `DESCRIPTION`, `MITIGATION`, `IMPACT`, `REFERENCES`, `CVE`, `CWE`, `CVSS_SCORE`, `CVSS_VECTOR_STRING`, OWASP mappings, `AFFECTED_SPAN_PATH`, `SOURCES`, `SCAN_ID`, `IS_FALSE_POSITIVE`, timestamps, and API context fields.

**Query 2B: Type-specific evidence** for CRITICAL/HIGH vulnerabilities by individual ID.

**Query 2C: Severity distribution** using groupBy.

**Interpretation**:
- Group by category and severity. Lead with CRITICAL and HIGH.
- Cross-reference CWE/CVE to known exploit databases.
- Parse CVSS vector strings for attack vector, complexity, impact details.
- `AFFECTED_SPAN_PATH` is essential for remediation.
- If `sources` includes "Sonar" = runtime detection. If it includes "Traceable" with `SCAN_ID` = active testing.

#### Phase 3: Request/Response Schema Analysis

From Phase 1B data (`openApiSpec`, `requestSchema`, `responseSchema`, sensitive params):

1. **Schema completeness**: Does the API have a spec? If null, flag as undocumented.
2. **Request parameters**: Identify injection vectors, overly permissive types, missing validation.
3. **Response data exposure**: Excessive fields, internal identifiers, debug info.
4. **Sensitive parameter mapping**: Resolve `dataTypeId` values via `dataTypes` query.

#### Phase 4: Authentication Mechanism Analysis

From Phase 1A data (`isAuthenticated`, `authTypes`, `isExternal`):

1. `isAuthenticated=false` + `isExternal=true` = immediate finding
2. Assess auth type strength (BASIC_AUTH risks, API_KEY rotation, JWT validation)
3. Cross-reference session identification and user attribution rules
4. Look for auth-category vulnerabilities from Phase 2

#### Phase 5: Traffic Pattern Analysis

**Query 5A: Threat activities** targeting this API -- types, behaviors, severity, confidence, events count, blocking status, actor info, IP intelligence, anomalous attributes.

**Query 5B: Suspicious/malicious actors** interacting with this API.

**Query 5C: Raw spans** for forensic analysis (use sparingly, limit: 10).

**Query 5D: Distributed traces** for multi-service call chains.

**Interpretation**:
- `eventsCount` in thousands = active campaign, not a drive-by scan
- `isBlocked=false` = detected but not mitigated. Flag for immediate attention.
- IP reputation and abuse velocity provide threat intel context
- Status code distribution: 401/403 spike = credential stuffing; 500s = exploitation attempts

#### Phase 6: Security Configuration Audit

Query: `policies`, `rateLimitingRules`, `ipRangeRules`, `regionRules`, `maliciousSourcesRules`, `customSignatureRules`, `detectionExclusionRules`, `notificationRules`, `notificationChannels`.

**Analysis checklist**:
1. Rate limiting coverage for the API
2. IP allow/deny lists
3. Geographic restrictions
4. Malicious source blocking (Tor, botnets, threat intel feeds)
5. Custom detection rules tuned for this API
6. Detection exclusions (legitimate tuning or hidden noise?)
7. Alerting coverage for critical/high severity
8. Security headers presence (HSTS, CSP, X-Content-Type-Options, X-Frame-Options, etc.)

#### Phase 7: AST Scan Results

Query `searchAst`, `scans`, `scanSummaryReport`, and `astPolicies`.

- AST findings are confirmed vulnerabilities (active exploitation by scanner)
- Cross-reference with runtime vuln data for double-confirmation
- Flag APIs never scanned as a gap
- Check which test categories are enabled/disabled

#### Phase 8: Remediation Guidance Assembly

Synthesize Phases 1-7 into prioritized remediation:

| Priority | Criteria |
|----------|----------|
| P0 - Immediate | CRITICAL severity + external + unauthenticated + active exploitation |
| P1 - Urgent | CRITICAL/HIGH + external OR active exploitation |
| P2 - High | HIGH severity + sensitive data exposure |
| P3 - Medium | MEDIUM severity OR configuration gaps |
| P4 - Low | LOW/INFO, hardening recommendations |

For each finding provide: What, Where (`AFFECTED_SPAN_PATH`), Why it matters, How to fix (`MITIGATION`), Verification steps, References (CWE, CVE, OWASP).

### Parallelization Strategy

```
Phase 0 (resolve API)
  |
  v
Phase 1A + 1B (parallel)
  |
  v
Phase 2A + 2C + 5A + 5B + 6A-6I + 7B (parallel)
  |
  v
Phase 2B (per-vuln for CRITICAL/HIGH only)
Phase 5C + 5D (optional, forensic detail)
Phase 7C (depends on scan IDs)
  |
  v
Phase 3 + 4 (analysis of Phase 1 data)
  |
  v
Phase 8 (synthesis -- no queries)
```

### Time Range Strategy

| Query Type | Recommended Time Range |
|------------|----------------------|
| API inventory (`entities`) | Past 12 months |
| API Insight | N/A (pre-computed) |
| Vulnerabilities | N/A (filter by status) |
| Threat activity | Past 30 days |
| Actors | Past 30 days |
| Spans / Traces | Past 24-48 hours |

## Examples

### Report Template

```
================================================================
SECURITY DEEP-DIVE REPORT: [API Name]
================================================================
Generated: [timestamp]
Target: [API name] ([HTTP method] [URL])
Service: [service] | Domain: [domain] | Environment: [env]

----------------------------------------------------------------
EXECUTIVE SUMMARY
----------------------------------------------------------------
Risk Score: [score]/100 ([category])
Key Findings:
  - [count] open vulnerabilities ([critical] critical, [high] high)
  - [count] active threat activities
  - [Unauthenticated/Authenticated] | [External/Internal] | [PII: Yes/No]
  - Shadow API: [Yes/No]

Top Risk: [One-sentence description]

----------------------------------------------------------------
1. API IDENTITY & CLASSIFICATION
2. RISK ANALYSIS
3. VULNERABILITY ASSESSMENT
4. REQUEST/RESPONSE SCHEMA ANALYSIS
5. AUTHENTICATION & ACCESS CONTROL
6. TRAFFIC & THREAT ANALYSIS
7. AST SCAN RESULTS
8. SECURITY CONFIGURATION AUDIT
9. REMEDIATION ROADMAP
10. CROSS-REFERENCES & RELATED ASSETS
================================================================
```

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/inventorying-apis`](../inventorying-apis/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/assessing-risk`](../assessing-risk/SKILL.md)
- [`/investigating-threats`](../investigating-threats/SKILL.md)
- [`/remediating-vulnerabilities`](../remediating-vulnerabilities/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/going-incident-to-fix`](../going-incident-to-fix/SKILL.md)
- [`/remediating-vulnerabilities`](../remediating-vulnerabilities/SKILL.md)

## Performance Notes

- A deep-dive for an API with 10+ vulns and active threats produces a substantial report. For "quick assessment" requests, run Phases 0-2 only.
- Run independent phases in parallel to minimize total query time.
- Use `limit: 1` for count-only queries.

## Troubleshooting

1. **Forgetting `between` on `entities` queries**: Mandatory. Use 12 months for inventory, 24-48 hours for traffic.

2. **Missing aliases on `attribute()` calls**: Always alias: `name: attribute(expression: {key: "name"})`.

3. **Wrong filter structure for `vulnerabilitiesV3`**: Uses nested `relationalFilter`/`logicalFilter`, not flat `filterBy`.

4. **String-encoded values in vuln filters**: `value: "[\"CRITICAL\",\"HIGH\"]"` not `value: ["CRITICAL", "HIGH"]`.

5. **Querying `threatActivity` without filters**: Will timeout on large datasets. Always filter by API_ID, STATUS, or severity.

6. **`attribute()` returns `Unknown` type**: Booleans are `"true"`/`"false"` strings. Arrays are JSON-encoded strings.

7. **Null/zero risk scores**: Means insufficient data, not "no risk."

8. **Detection source confusion**: "Sonar" = runtime passive detection. "Traceable" with `SCAN_ID` = active AST testing. Different confidence levels.

9. **`IS_BLOCKED=false`**: Attack was detected but not enforced. May have succeeded. Critical distinction.

10. **Actor queries return global results**: Filter threat activities by API_ID to find actors targeting the specific API.

11. **Pagination neglect**: If `total > limit`, you see a partial view. Always paginate for critical findings.

12. **Stale data**: Check `lastCalledTime`. An API with no traffic in months may have outdated risk data.
