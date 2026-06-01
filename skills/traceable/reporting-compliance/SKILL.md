---
name: reporting-compliance
description: >-
  Map Traceable API security findings to compliance control frameworks
  (SOC 2, PCI-DSS 4.0, OWASP API Top 10, HIPAA, GDPR) and generate
  audit-ready evidence. Use when asked about compliance reports, audit
  evidence, control mapping, framework gaps, or regulatory readiness.
  Trigger phrases: "map findings to SOC 2", "PCI-DSS compliance",
  "OWASP API Top 10 coverage", "HIPAA compliance status", "GDPR data
  flow analysis", "audit-ready report", "control gaps".
metadata:
  author: Harness
  version: 1.0.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# Compliance Reporting

## What this skill uses

**Traceable MCP tools:** `traceable-ai:get_display_urls`, `traceable-ai:get_query_time_range`, `traceable-ai:get_sample_spans_for_api_id`, `traceable-ai:get_threat_activity_timerange`, `traceable-ai:get_vuln_enum_filter_supported_values`

## Instructions

See `references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.
### Prerequisites

- **Before any `vulnerabilitiesV3` query** call `traceable-ai:get_vuln_enum_filter_supported_values` to fetch valid enum values for severity, status, category, etc. Filter values from prior conversations may be stale.


### Domain Context

#### Compliance-Relevant Entities in Traceable

Traceable's data model maps to compliance controls through several entity relationships:

| Traceable Concept | Compliance Relevance |
|-------------------|---------------------|
| **API with `hasPii: true`** | Data protection controls (GDPR Art. 5, HIPAA Privacy Rule, PCI-DSS Req. 3) |
| **API with `isAuthenticated: false`** | Access control gaps (SOC 2 CC6.1, PCI-DSS Req. 8, HIPAA Access Controls) |
| **API with `isEncrypted: false`** | Encryption requirements (PCI-DSS Req. 4, HIPAA Transmission Security, GDPR Art. 32) |
| **API with `isExternal: true`** | Boundary protection (SOC 2 CC6.6, PCI-DSS Req. 1) |
| **API with `isShadow: true`** | Asset inventory gaps (PCI-DSS Req. 12.5.1, SOC 2 CC6.1) |
| **Vulnerability (open)** | Vulnerability management (PCI-DSS Req. 6.3, SOC 2 CC7.1) |
| **Threat activity** | Incident detection and response (SOC 2 CC7.2-CC7.4, HIPAA Security Incident) |
| **DataSets (compliance frameworks)** | Direct compliance classification (PCI DSS, HIPAA, GDPR framework mappings) |
| **DataTypes (PII/PHI/PCI)** | Data classification controls (PCI-DSS Req. 3.4, HIPAA Minimum Necessary, GDPR Art. 30) |

#### Compliance Frameworks (DataSets) in Traceable

Traceable classifies data types into compliance framework groupings (DataSets):

| DataSet Name | Regulatory Scope |
|-------------|-----------------|
| PCI DSS | Payment card data |
| HIPAA | Protected health information |
| GDPR | EU personal data |
| PII India / PII UK / PII Canada / PII North America / PII International | Regional personal data laws |
| General Personal Info | Names, emails, phone numbers |
| Sensitive Personal Info | Biometrics, health, religion, sexual orientation |
| Banking Info | Account numbers, routing numbers |
| AWS Auth / Azure Auth / GCP Auth / Generic Auth | Credential exposure |

### Compliance Framework Mappings

#### OWASP API Top 10 (2023)

| OWASP ID | Category | Traceable Evidence Source |
|----------|----------|--------------------------|
| API1 | Broken Object Level Authorization | `vulnerabilitiesV3` with category `authorization`, sub-category patterns `BOLA*` |
| API2 | Broken Authentication | `vulnerabilitiesV3` with category `authentication`; `entities` with `isAuthenticated: false` |
| API3 | Broken Object Property Level Authorization | `vulnerabilitiesV3` with sub-category `EXCESSIVE_DATA_EXPOSURE*`; APIs with high `sensitivity` |
| API4 | Unrestricted Resource Consumption | `vulnerabilitiesV3` with category `api_governance`; rate limiting policy status via `policies` |
| API5 | Broken Function Level Authorization | `vulnerabilitiesV3` with category `access_control` |
| API6 | Unrestricted Access to Sensitive Business Flows | Threat activity with `SECURITY_FAMILY: business_logic`; behavioral baselines |
| API7 | Server Side Request Forgery | `vulnerabilitiesV3` with category `ssrf` |
| API8 | Security Misconfiguration | `vulnerabilitiesV3` with category `security_misconfiguration` or `security_headers` |
| API9 | Improper Inventory Management | `entities` with `isShadow: true`; APIs with `apiDiscoveryState` != `DISCOVERED` |
| API10 | Unsafe Consumption of APIs | `vulnerabilitiesV3` with category `insecure_design`; third-party API dependencies |

#### PCI-DSS 4.0

| Requirement | Control Area | Traceable Query |
|-------------|-------------|-----------------|
| 1.2, 1.3 | Network segmentation, firewall rules | `entities` filtered by `isExternal: true` with PCI DataSet IDs |
| 3.4, 3.5 | Protect stored cardholder data | `entities` with PCI DSS `dataSetIds`; `responsePiiTypes` containing card data |
| 4.2 | Protect data in transit | `entities` where `isEncrypted: false` AND PCI `dataSetIds` present |
| 6.2 | Secure development lifecycle | `vulnerabilitiesV3` totals by severity; scan coverage via `scans` |
| 6.3 | Vulnerability management | `vulnerabilitiesV3` with `STATUS: OPEN`, grouped by severity and age |
| 6.5 | Application security (injection, XSS, etc.) | `vulnerabilitiesV3` filtered by categories `sqli`, `xss`, `rce`, `ssrf` |
| 8.3, 8.6 | Authentication and access | `entities` with `isAuthenticated: false` AND PCI `dataSetIds` |
| 10.2 | Audit logging | Span data via `traceable-ai:get_sample_spans_for_api_id`; threat activity logging |
| 11.3 | Penetration testing | AST scan results via `searchAst`; scan history via `scans` |
| 12.5.1 | Asset inventory | Total API count; shadow API count; discovery state distribution |

#### SOC 2

| Control | Area | Traceable Query |
|---------|------|-----------------|
| CC6.1 | Logical access controls | `entities` with `isAuthenticated: false`; auth type distribution |
| CC6.2 | Access provisioning | User attribution rules via `userAttributionRulesV2`; actor counts per API |
| CC6.3 | Access removal | Session identification rules via `sessionIdentificationRulesV2` |
| CC6.6 | Boundary protection | `entities` with `isExternal: true`; external API count vs. total |
| CC6.7 | Data transmission protection | `entities` with `isEncrypted: false`; encryption coverage ratio |
| CC7.1 | Vulnerability management | `vulnerabilitiesV3` severity distribution; mean time to remediate |
| CC7.2 | Anomaly detection | Threat activity counts; detection rule coverage via `customSignatureRules` |
| CC7.3 | Incident evaluation | Threat activity severity breakdown; blocked vs. unblocked threats |
| CC7.4 | Incident response | Policy enforcement status via `policies`; blocking rule counts |
| CC8.1 | Change management | API discovery timeline (`createdTime`); new APIs over time |

#### HIPAA

| Safeguard | Requirement | Traceable Query |
|-----------|-------------|-----------------|
| Access Control (164.312(a)) | Unique user identification, access controls | `entities` with HIPAA `dataSetIds` AND `isAuthenticated: false` |
| Audit Controls (164.312(b)) | Activity logging and review | Span and threat activity data for HIPAA-scoped APIs |
| Integrity Controls (164.312(c)) | PHI integrity protection | Vulnerability count on HIPAA-scoped APIs |
| Transmission Security (164.312(e)) | PHI encryption in transit | `entities` with HIPAA `dataSetIds` AND `isEncrypted: false` |
| Minimum Necessary (164.502(b)) | Limit PHI disclosure | `vulnerabilitiesV3` with `EXCESSIVE_DATA_EXPOSURE*` on HIPAA-scoped APIs |
| Security Incident (164.308(a)(6)) | Incident detection and response | Threat activity targeting HIPAA-scoped APIs |

#### GDPR

| Article | Requirement | Traceable Query |
|---------|-------------|-----------------|
| Art. 5(1)(c) | Data minimization | `vulnerabilitiesV3` with `EXCESSIVE_DATA_EXPOSURE*`; response PII analysis |
| Art. 5(1)(f) | Integrity and confidentiality | Encryption coverage; auth coverage on PII APIs |
| Art. 25 | Data protection by design | Shadow APIs with PII (undocumented data processing) |
| Art. 30 | Records of processing activities | API inventory with `dataTypeIds` and `dataSetIds` (data flow map) |
| Art. 32 | Security of processing | Encryption, authentication, vulnerability posture on GDPR-scoped APIs |
| Art. 33-34 | Breach notification | Threat activity against GDPR-scoped APIs; active exploitation evidence |
| Art. 35 | Data protection impact assessment | Risk scores on GDPR-scoped APIs; `riskImpactFactors` breakdown |

### Evidence Collection Workflow

#### Phase 1: Inventory and Classification Baseline

1. Call `traceable-ai:get_query_time_range` for time boundaries.
2. Run Q15 (inventory totals) to establish the API estate size.
3. Run Q3 (DataSets query) to get compliance framework IDs.
4. Run Q3 (entities by DataSet) for each target framework to build the scope.
5. Produce: **Asset Inventory Table** with total APIs, external count, shadow count, PII count, and per-framework API counts.

#### Phase 2: Control Gap Identification

6. Run Q4 (unauthenticated APIs) for access control gap evidence.
7. Run Q5 (unencrypted APIs with PII) for encryption gap evidence.
8. Run Q10 (external APIs with PII) for boundary protection evidence.
9. Run Q11 (shadow APIs) for inventory gap evidence.
10. Cross-reference: identify APIs that appear in multiple gap categories (e.g., unauthenticated AND unencrypted AND handling HIPAA data). These are the highest-severity control failures.

#### Phase 3: Vulnerability Evidence

11. Run Q6 (severity distribution) and Q7 (category distribution) for overall posture.
12. Run Q1/Q2 (OWASP API Top 10 mapping) for framework-specific breakdowns.
13. Run Q8 (data compliance vulns) for direct compliance violations.
14. Run Q9 (excessive data exposure) for data minimization violations.
15. Run Q13 (auth vulns) and Q14 (injection vulns) for specific control areas.
16. Produce: **Vulnerability Matrix** cross-referencing severity, OWASP category, and affected compliance framework.

#### Phase 4: Threat and Incident Evidence

17. Call `traceable-ai:get_threat_activity_timerange` for mandatory time filters.
18. Run Q12 (threats against compliance-scoped APIs) for incident detection evidence.
19. Produce: **Threat Activity Summary** covering active threats against regulated-data APIs.

#### Phase 5: Deep Dive on Critical Findings

20. For the top 5-10 APIs with the worst compliance posture (most control gaps, highest risk), run Q16.
21. Use `traceable-ai:get_display_urls` to generate Traceable UI links for each finding.
22. Produce: **Per-API Compliance Evidence Sheets** for audit file.

## Examples

### Q1: OWASP API Top 10 Distribution

```graphql
query {
  vulnerabilitiesV3(limit: 15, filter: {
    relationalFilter: {key: STATUS, operator: IN, value: "[\"VULNERABILITY_STATUS_OPEN\",\"VULNERABILITY_STATUS_REOPENED\"]"}
  }, groupBy: [{key: OWASP_API_TOP10}]) {
    total
    count
    results {
      owaspCategory: selection(key: OWASP_API_TOP10) { value }
      count: aggregation(key: VULNERABILITY_ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

### Q2: OWASP Distribution by Severity

```graphql
query {
  vulnerabilitiesV3(limit: 50, filter: {
    relationalFilter: {key: STATUS, operator: IN, value: "[\"VULNERABILITY_STATUS_OPEN\",\"VULNERABILITY_STATUS_REOPENED\"]"}
  }, groupBy: [{key: OWASP_API_TOP10}, {key: SEVERITY}]) {
    total
    count
    results {
      owaspCategory: selection(key: OWASP_API_TOP10) { value }
      severity: selection(key: SEVERITY) { value }
      count: aggregation(key: VULNERABILITY_ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

### Q3: APIs Handling Compliance-Scoped Data (by DataSet)

First, retrieve all DataSets to identify framework IDs:

```graphql
query {
  dataSets {
    results {
      id
      name
      description
    }
  }
}
```

Then query APIs matching a specific framework. Replace `<DATASET_ID>` with the ID from the dataSets response:

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-12-31T23:59:59.000Z"}
    filterBy: [
      {keyExpression: {key: "hasPii"}, operator: EQUALS, value: "true", type: ATTRIBUTE},
      {keyExpression: {key: "dataSetIds"}, operator: IN, value: "<DATASET_ID>", type: ATTRIBUTE}
    ]
    limit: 100
    offset: 0
    includeInactive: true
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      isEncrypted: attribute(expression: {key: "isEncrypted"})
      isShadow: attribute(expression: {key: "isShadow"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      dataSetIds: attribute(expression: {key: "dataSetIds"})
      requestPiiTypes: attribute(expression: {key: "requestPiiTypes"})
      responsePiiTypes: attribute(expression: {key: "responsePiiTypes"})
      sensitivity: attribute(expression: {key: "sensitivity"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      authTypes: attribute(expression: {key: "authTypes"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
    }
  }
}
```

### Q4: Unauthenticated APIs (Access Control Gap Evidence)

Evidence for SOC 2 CC6.1, PCI-DSS Req. 8, HIPAA 164.312(a):

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-12-31T23:59:59.000Z"}
    filterBy: [
      {keyExpression: {key: "isAuthenticated"}, operator: EQUALS, value: "false", type: ATTRIBUTE}
    ]
    orderBy: [{direction: DESC, keyExpression: {key: "apiRiskScore"}}]
    limit: 100
    offset: 0
    includeInactive: true
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      isExternal: attribute(expression: {key: "isExternal"})
      hasPii: attribute(expression: {key: "hasPii"})
      isShadow: attribute(expression: {key: "isShadow"})
      isEncrypted: attribute(expression: {key: "isEncrypted"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      dataSetIds: attribute(expression: {key: "dataSetIds"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      apiRiskScoreCategory: attribute(expression: {key: "apiRiskScoreCategory"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
      actorCount: metric(expression: {key: "actorCount"}) { sum { value } }
      lastCalledTime: attribute(expression: {key: "lastCalledTime"})
    }
  }
}
```

### Q5: Unencrypted APIs Handling Sensitive Data

Evidence for PCI-DSS Req. 4.2, HIPAA 164.312(e), GDPR Art. 32:

```graphql
query {
  entities(
    scope: "API"
    between: {startTime: "2025-01-01T00:00:00.000Z", endTime: "2026-12-31T23:59:59.000Z"}
    filterBy: [
      {keyExpression: {key: "hasPii"}, operator: EQUALS, value: "true", type: ATTRIBUTE},
      {keyExpression: {key: "isEncrypted"}, operator: EQUALS, value: "false", type: ATTRIBUTE}
    ]
    limit: 100
    offset: 0
    includeInactive: true
  ) {
    total
    results {
      id
      name: attribute(expression: {key: "name"})
      serviceName: attribute(expression: {key: "serviceName"})
      environment: attribute(expression: {key: "environment"})
      isExternal: attribute(expression: {key: "isExternal"})
      isAuthenticated: attribute(expression: {key: "isAuthenticated"})
      piiTypes: attribute(expression: {key: "piiTypes"})
      dataSetIds: attribute(expression: {key: "dataSetIds"})
      sensitivity: attribute(expression: {key: "sensitivity"})
      apiRiskScore: attribute(expression: {key: "apiRiskScore"})
      numCalls: metric(expression: {key: "numCalls"}) { sum { value } }
    }
  }
}
```

### Q6-Q16: Additional Query Catalog

**Q6: Vulnerability Counts by Severity** -- Evidence for PCI-DSS Req. 6.3, SOC 2 CC7.1. Use `vulnerabilitiesV3` grouped by `SEVERITY` with open/reopened status filter.

**Q7: Vulnerability Category Breakdown** -- Use `vulnerabilitiesV3` grouped by `VULNERABILITY_CATEGORY`.

**Q8: Data Compliance Vulnerabilities** -- Filter by `VULNERABILITY_CATEGORY = "Data Compliance"` for direct compliance violation findings.

**Q9: Excessive Data Exposure** -- Filter by `VULNERABILITY_SUB_CATEGORY LIKE "%EXCESSIVE_DATA_EXPOSURE%"` for GDPR Art. 5(1)(c) and HIPAA Minimum Necessary evidence.

**Q10: External APIs Handling Sensitive Data** -- Filter entities by `hasPii: true` AND `isExternal: true` for SOC 2 CC6.6 and PCI-DSS Req. 1 evidence.

**Q11: Shadow APIs** -- Filter entities by `isShadow: true` for PCI-DSS Req. 12.5.1 and SOC 2 CC6.1 evidence.

**Q12: Threat Activity Against Compliance-Scoped APIs** -- Use `threatActivity` with `ANY_API_HAS_SENSITIVE_DATA: true` filter. Call `traceable-ai:get_threat_activity_timerange` first for mandatory time filters.

**Q13: Authentication Vulnerability Detail** -- Filter `vulnerabilitiesV3` by categories `authentication`, `authorization`, `access_control`.

**Q14: Injection and Code Execution Findings** -- Filter `vulnerabilitiesV3` by categories `sqli`, `xss`, `rce`, `ssrf`.

**Q15: API Inventory Totals** -- Count queries for total, external, shadow, and PII APIs.

**Q16: Per-API Compliance Deep Dive** -- Use `apiInsightByApiId` for risk scores, sensitive params with `dataSetNames`, and status codes. The `dataSetNames` field on each sensitive parameter directly maps to compliance frameworks.

### Output Templates

For framework-specific report templates (OWASP, PCI-DSS, SOC 2, HIPAA, GDPR), see [`references/report-templates.md`](references/report-templates.md).

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/inventorying-apis`](../inventorying-apis/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/analyzing-pii-exposure`](../analyzing-pii-exposure/SKILL.md)
- [`/analyzing-auth-coverage`](../analyzing-auth-coverage/SKILL.md)
- [`/assessing-risk`](../assessing-risk/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/briefing-ciso`](../briefing-ciso/SKILL.md)
- [`/reporting-audit-events`](../reporting-audit-events/SKILL.md)

## Performance Notes

- Query `dataSets` once at the start and cache the IDs for all subsequent entity queries.
- Use `limit: 1` with `includeInactive: true` for count-only queries on entities.
- Batch multiple DataSet-scoped entity queries using GraphQL aliases.
- Paginate with `offset` when `total` exceeds `limit` -- compliance reports missing findings due to pagination limits are worse than no report.

## Troubleshooting

1. **DataSet IDs are UUIDs, not framework names.** You cannot filter by `dataSetIds: "HIPAA"`. First query `dataSets` to get the UUID, then use that UUID in entity filters.

2. **`attribute()` returns strings for all types.** Booleans come back as `"true"` / `"false"`. Arrays come back as JSON-encoded strings. Parse before comparing.

3. **Pagination is required for complete evidence.** Always check `total` and paginate using `offset`.

4. **Framework scoping is approximate.** Traceable classifies data types into DataSets based on pattern matching. The compliance report should note: Traceable identifies data patterns consistent with the framework, not legal applicability.

5. **VulnerabilityV3 uses a different filter structure than entity queries.** Entity queries use `filterBy: [{keyExpression: {key: "..."}, ...}]`. Vulnerability queries use `filter: {relationalFilter: {...}}` or nested `logicalFilter`. Do not mix them.

6. **Threat activity requires mandatory time filters.** Always call `traceable-ai:get_threat_activity_timerange` first. The 4 time filters (START_TIME_MILLIS >=/<, LAST_SEEN_MILLIS >=/<) are required.

7. **Threat activity uses plural field names.** Use `API_IDS`, `SERVICE_IDS`, `ACTOR_ENTITY_IDS` (not singular forms).

8. **Compliance does not equal compliant.** Having data classified under a DataSet means the data patterns match. It does not confirm regulatory scope. Distinguish between "APIs handling data consistent with [framework]" and "APIs confirmed in regulatory scope."

9. **Environment matters for compliance scope.** Production APIs are typically in regulatory scope. Filter by environment when the compliance framework applies only to production systems.

10. **Vulnerability `OWASP_API_TOP10` field may be null.** Not all vulnerabilities have OWASP mappings. Account for unmapped findings as a separate "Unmapped" category.
