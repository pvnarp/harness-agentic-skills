---
name: mapping-attack-surface
description: >-
  Map the organization's external attack surface by enumerating externally
  exposed APIs, domains, and services; identifying security control gaps
  (missing auth, encryption, headers); overlaying vulnerability and threat
  data; and producing a prioritized risk assessment. Use when asked about
  external exposure, internet-facing APIs, attack surface reduction, or
  "what can an attacker see from outside?"
metadata:
  author: Harness
  version: 1.0.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# External Attack Surface Mapping

## What this skill uses

**Traceable MCP tools:** `traceable-ai:get_vuln_enum_filter_supported_values`

## Instructions

Construct a full view of the organization's external attack surface by enumerating all externally exposed APIs, domains, and services; identifying security control gaps (missing authentication, encryption, headers); overlaying vulnerability and threat data; and producing a prioritized risk assessment. This skill answers: "What does our organization look like to an attacker from the outside, and where are we most vulnerable?"

See `references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.
### Prerequisites

- **Before any `vulnerabilitiesV3` query** call `traceable-ai:get_vuln_enum_filter_supported_values` to fetch valid enum values for severity, status, category, etc. Filter values from prior conversations may be stale.


### Domain Context

#### What "Attack Surface" Means in Traceable

The attack surface is the totality of externally reachable entry points into the organization. In Traceable's model, this is constructed from three entity layers:

```
DOMAIN (hostname/IP, network entry point)
  +-- SERVICE (application grouping)
       +-- API (individual endpoint, the actual attack target)
```

An attacker first reaches a **domain**, which routes to a **service**, which exposes individual **APIs**. The attack surface analysis must cover all three layers.

#### Key Attack Surface Indicators (API Entity Attributes)

| Attribute | Type | Attack Surface Relevance |
|-----------|------|--------------------------|
| `isExternal` | BOOLEAN | Core indicator: externally reachable from outside the org |
| `isAuthenticated` | BOOLEAN | `false` = no auth gate, wider exposure |
| `isShadow` | BOOLEAN | Undocumented/unknown API, likely unmonitored |
| `hasPii` | BOOLEAN | Sensitive data exposure if compromised |
| `isEncrypted` | BOOLEAN | `false` = data in transit is exposed |
| `securityHeaders` | STRING_ARRAY | Missing headers = browser-side protections absent |
| `apiDiscoveryState` | STRING | How the API entered the inventory (lifecycle stage) |
| `discoverySources` | STRING_ARRAY | How the API was discovered (traffic, spec, etc.) |
| `authTypes` | STRING_ARRAY | Authentication mechanisms in use |
| `apiRiskScore` | DOUBLE | Composite risk score (0-100) |
| `apiRiskScoreCategory` | STRING | LOW / MEDIUM / HIGH / CRITICAL |

#### Key Attack Surface Indicators (DOMAIN Entity Attributes)

| Attribute | Type | Relevance |
|-----------|------|-----------|
| `isExternal` | BOOLEAN | External-facing domain |
| `isIpAddress` | BOOLEAN | Domain is a raw IP (no DNS; often indicates staging or misconfiguration) |
| `isLearnt` | BOOLEAN | Behavioral model has been built |

### Step-by-Step Workflow

#### Phase 1: Enumerate the External API Surface

**Goal**: Get the complete list of externally exposed APIs with their security posture attributes.

**Query 1a: External API inventory with full attack surface attributes**:

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "{{start_time}}", endTime: "{{end_time}}"}
    filterBy: [
      {keyExpression: {key: "isExternal"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
    ]
    limit: 100
    includeInactive: true
    offset: 0
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      httpMethod: attribute(expression: {key: "httpMethod"})
      httpUrl: attribute(expression: {key: "httpUrl"})
      serviceName: attribute(expression: {key: "serviceName"})
      serviceId: attribute(expression: {key: "serviceId"})
      domainName: attribute(expression: {key: "domainName"})
      domainId: attribute(expression: {key: "domainId"})
      environment: attribute(expression: {key: "environment"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      isShadow: attribute(expression: {key: "isShadow"})
      hasPii: attribute(expression: {key: "hasPii"})
      isEncrypted: attribute(expression: {key: "isEncrypted"})
      isLearnt: attribute(expression: {key: "isLearnt"})
      authTypes: attribute(expression: {key: "authTypes"})
      securityHeaders: attribute(expression: {key: "securityHeaders"})
      apiDiscoveryState: attribute(expression: {key: "apiDiscoveryState"})
      discoverySources: attribute(expression: {key: "discoverySources"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      actorCount: metric(expression: {key: "actorCount"}) { sum { value } }
      errorCount: metric(expression: {key: "errorCount"}) { sum { value } }
      threatScore: metric(expression: {key: "threatScore"}) { sum { value } }
      securityEventsCount: metric(expression: {key: "securityEventsCount"}) { sum { value } }
      createdTime: attribute(expression: {key: "createdTime"})
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
      labels: attribute(expression: {key: "labels"})
    }
  }
}
```

**Pagination**: If `total` exceeds the `limit`, paginate by incrementing `offset` (0, 100, 200, ...) until all external APIs are collected.

**Time range**: Use a wide range (past 12 months) for inventory. The `between` parameter is mandatory.

#### Phase 2: Map External Domains

**Goal**: Enumerate all external-facing domains/hostnames to understand network entry points.

```graphql
query {
  entities(
    scope: "DOMAIN"
    between: {startTime: "{{start_time}}", endTime: "{{end_time}}"}
    filterBy: [
      {keyExpression: {key: "isExternal"}, operator: EQUALS, value: "true", type: ATTRIBUTE}
    ]
    limit: 100
    includeInactive: true
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      environment: attribute(expression: {key: "environment"})
      isExternal: attribute(expression: {key: "isExternal"})
      isIpAddress: attribute(expression: {key: "isIpAddress"})
      isLearnt: attribute(expression: {key: "isLearnt"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      createdTime: attribute(expression: {key: "createdTime"})
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
    }
  }
}
```

**What to look for**:
- Domains where `isIpAddress` is `true` -- raw IPs as hostnames, often misconfigured or development endpoints
- Domains with very old `createdTime` but no recent `lastCalledTime` -- potentially stale but still reachable
- Unexpectedly high number of domains -- infrastructure sprawl

#### Phase 3: Identify High-Risk External API Subsets

Run these queries in parallel to segment the external surface into risk tiers.

**Query 3a: Unauthenticated external APIs** -- filter `isExternal=true` AND `isAuthenticated=false`

**Query 3b: External APIs with PII** -- filter `isExternal=true` AND `hasPii=true`

**Query 3c: Shadow external APIs** -- filter `isExternal=true` AND `isShadow=true`

**Query 3d: Unencrypted external APIs** -- filter `isExternal=true` AND `isEncrypted=false`

**Query 3e: Highest-risk combination** -- filter `isExternal=true` AND `isAuthenticated=false` AND `hasPii=true`

Each uses the same `entities(scope: "API")` structure from Phase 1, with the appropriate combined `filterBy` clauses.

#### Phase 4: Service Exposure Mapping

**Goal**: Understand which services expose external APIs and their aggregate posture.

Query all services via `entities(scope: "SERVICE")`, then group the external APIs by `serviceName`/`serviceId`. For each service, compute:
- Count of external APIs it exposes
- Count of unauthenticated external APIs
- Count of external APIs with PII
- Count of shadow external APIs
- Maximum risk score across its external APIs
- Total security events

#### Phase 5: Vulnerability Overlay on External Surface

**Goal**: Find open vulnerabilities that specifically affect externally exposed APIs.

**Query 5a: Vulnerabilities on external APIs**:

```graphql
query {
  vulnerabilitiesV3(
    limit: 50
    filter: {
      logicalFilter: {
        operator: AND
        filters: [
          {relationalFilter: {key: STATUS, operator: EQUALS, value: "VULNERABILITY_STATUS_OPEN"}},
          {relationalFilter: {key: API_IS_EXTERNAL, operator: EQUALS, value: "true"}},
          {relationalFilter: {key: SEVERITY, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}}
        ]
      }
    }
  ) {
    total
    count
    results {
      vulnId: selection(key: VULNERABILITY_ID) { value }
      title: selection(key: VULNERABILITY_TITLE) { value }
      severity: selection(key: SEVERITY) { value }
      category: selection(key: VULNERABILITY_CATEGORY) { value }
      subCategory: selection(key: VULNERABILITY_SUB_CATEGORY) { value }
      apiName: selection(key: ENTITY_NAME) { value }
      apiId: selection(key: ENTITY_ID) { value }
      serviceId: selection(key: SERVICE_ID) { value }
      status: selection(key: STATUS) { value }
      isAuthenticated: selection(key: API_IS_AUTHENTICATED) { value }
      hasSensitiveData: selection(key: API_HAS_SENSITIVE_DATA) { value }
      riskCategory: selection(key: API_RISK_CATEGORY) { value }
      owasp: selection(key: OWASP) { value }
      owaspApi: selection(key: OWASP_API_TOP10) { value }
      cwe: selection(key: CWE) { value }
      cvssScore: selection(key: CVSS_SCORE) { value }
      created: selection(key: CREATED_TIMESTAMP_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_TIMESTAMP_MILLIS) { value }
      mitigation: selection(key: MITIGATION) { value }
    }
  }
}
```

Also run groupBy queries for vulnerability breakdown by category and severity on external APIs.

#### Phase 6: Missing Security Controls Analysis

From Phase 1 results, examine the `securityHeaders` attribute for each external API. Expected headers:

| Header | Purpose | Risk if Missing |
|--------|---------|-----------------|
| `Strict-Transport-Security` | Force HTTPS | Downgrade attacks |
| `Content-Security-Policy` | Prevent XSS/injection | Client-side attacks |
| `X-Content-Type-Options` | Prevent MIME sniffing | Content injection |
| `X-Frame-Options` | Prevent clickjacking | UI redress attacks |
| `X-XSS-Protection` | XSS filter | Reflected XSS |
| `Referrer-Policy` | Control referrer leakage | Information disclosure |
| `Permissions-Policy` | Restrict browser features | Feature abuse |

#### Phase 7: TLS/Certificate Analysis

```graphql
query {
  certificates(filter: {}) {
    results {
      id
      alias
      domain
      issuer
      validFrom
      validTo
      serialNumber
      signatureAlgorithm
      keyAlgorithm
      keySize
      subjectAlternativeNames
      isExpired
      isSelfSigned
    }
  }
}
```

**What to look for**: Expired certificates, self-signed certificates, weak key sizes (< 2048-bit RSA), certificates expiring within 30 days, mismatched domains.

#### Phase 8: Deep Dive on Critical External APIs

For the highest-risk external APIs, use `apiInsightByApiId` for full risk factor breakdown, sensitive data details, API schema, and traffic profile.

### Attack Surface Scoring Methodology

#### Per-API Attack Surface Score (0-100)

| Factor | Weight | Scoring Rule |
|--------|--------|-------------|
| **Authentication** | 25 | Unauthenticated = +25; Authenticated = +0 |
| **Sensitive data** | 20 | Has PII = +20; No PII = +0 |
| **Shadow status** | 15 | Shadow API = +15; Documented = +0 |
| **Encryption** | 10 | Unencrypted = +10; Encrypted = +0 |
| **Security headers** | 10 | Missing 3+ critical headers = +10; Missing 1-2 = +5; All present = +0 |
| **Vulnerability count** | 10 | CRITICAL/HIGH vulns: 3+ = +10; 1-2 = +5; 0 = +0 |
| **Threat activity** | 5 | securityEventsCount > 0 = +5; 0 = +0 |
| **Traffic volume** | 5 | High traffic (top quartile) = +5; Lower = +0 |

#### Risk Tiers

| Score Range | Tier | Action |
|-------------|------|--------|
| 80-100 | CRITICAL | Immediate remediation required. Escalate to security leadership. |
| 60-79 | HIGH | Remediate within sprint. Create tickets for engineering teams. |
| 40-59 | MEDIUM | Schedule remediation. Monitor for changes. |
| 0-39 | LOW | Acceptable risk with current controls. Periodic review. |

#### Service-Level and Domain-Level Scoring

- **Service score** = average of its external API scores, weighted by traffic volume. Flag any service where exposure breadth > 50%.
- **Domain score** = count of external APIs served, services behind the domain, certificate health, raw IP indicator.

### Risk Prioritization

**Tier 1 -- Immediate Action**: External + Unauthenticated + PII + Shadow; External APIs with CRITICAL/HIGH vulns; Unencrypted external APIs.

**Tier 2 -- Urgent**: External + Unauthenticated + PII (documented); Shadow external APIs; External APIs with security_misconfiguration or authentication vulns.

**Tier 3 -- Important**: Missing security headers; RCE/SSRF/SQLi vulns on external APIs; High exposure breadth services.

**Tier 4 -- Monitor**: Remaining external APIs with current controls in place.

## Examples

### Output Format

```
## External Attack Surface Summary

### Surface Area Metrics
| Metric | Count | % of Total APIs |
|--------|-------|-----------------|
| Total APIs in inventory | X | 100% |
| External APIs | X | X% |
| Unauthenticated external APIs | X | X% of external |
| External APIs with PII | X | X% of external |
| Shadow external APIs | X | X% of external |
| Unencrypted external APIs | X | X% of external |
| External + Unauth + PII (highest risk) | X | X% of external |

### Top 10 Highest-Risk External APIs
| # | API Name | Service | Domain | Unauth | PII | Shadow | Encrypted | Risk Score | Attack Surface Score |
|---|----------|---------|--------|--------|-----|--------|-----------|------------|---------------------|

### Recommended Actions (Prioritized)
1. [Tier 1 actions]
2. [Tier 2 actions]
3. [Tier 3 actions]
```

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/mapping-environments`](../mapping-environments/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/inventorying-apis`](../inventorying-apis/SKILL.md)
- [`/discovering-shadow-apis`](../discovering-shadow-apis/SKILL.md)
- [`/analyzing-auth-coverage`](../analyzing-auth-coverage/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/briefing-ciso`](../briefing-ciso/SKILL.md)
- [`/assessing-risk`](../assessing-risk/SKILL.md)

## Performance Notes

- With many external APIs, plan for pagination at `limit: 100`. Always check `total` and paginate with `offset`.
- Run Phase 3 risk-subset queries in parallel for efficiency.
- Use `limit: 1` with only `total` when you only need counts.

## Troubleshooting

1. **Forgetting the `between` parameter** on `entities` queries. It is mandatory and the query fails without it.

2. **Not paginating**. A single query with `limit: 100` only returns the first 100. Always check `total`.

3. **Mixing filter syntaxes**. `entities` uses `filterBy: [{key, operator, value, type}]`. `vulnerabilitiesV3` uses `filter: {relationalFilter: {...}}`. Do not interchange them.

4. **`isAuthenticated: false` caveats**. It means Traceable did not observe auth tokens. Network-level auth (VPN, IP whitelisting) is invisible. Note this caveat but still flag the API.

5. **Ignoring the `environment` dimension**. The same API in prod vs dev has vastly different risk. Always include `environment` and prioritize prod.

6. **Over-counting vulnerabilities**. Clarify whether you mean distinct vulnerability IDs or distinct affected APIs.

7. **`VULNERABILITY_CATEGORY` vs `VULNERABILITY_SUB_CATEGORY`**. The sub-category contains the security classification. For attack surface analysis, sub-category is usually more useful.

8. **Treating the certificates query as authoritative**. It returns certificates Traceable knows about, which may not be the complete set.

9. **`isExternal: "true"` is a string**, not a native boolean. Traceable's `attribute()` returns all values as the `Unknown` type.

10. **`securityHeaders` and `piiTypes`** return as JSON-encoded string arrays. Parse the JSON to get the actual list.

11. **Risk scores of 0 or null** mean insufficient data for scoring, not "safe." Evaluate by attribute profile instead.
