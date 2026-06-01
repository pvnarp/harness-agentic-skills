---
name: analyzing-pii-exposure
description: >-
  Analyze PII (Personally Identifiable Information) exposure across all APIs
  using Traceable's GraphQL API. Maps which APIs handle sensitive data,
  classifies data by type and compliance framework (HIPAA, GDPR, PCI DSS),
  identifies high-risk exposure patterns (external, unauthenticated, shadow
  APIs with PII), analyzes request vs response data flow direction, and
  produces actionable reports for security and compliance teams. Trigger
  phrases: "Which APIs handle PII?", "sensitive data exposure", "HIPAA
  compliance", "GDPR data", "PCI DSS APIs", "data classification",
  "compliance gap analysis", "PII in responses".
metadata:
  author: Harness
  version: 1.1.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# PII Exposure Analysis

## What this skill uses

**Traceable MCP tools:** `traceable-ai:execute_graphql_query`, `traceable-ai:get_attribute_mappings`, `traceable-ai:get_display_urls`, `traceable-ai:get_graphql_query_template_details`, `traceable-ai:get_query_time_range`, `traceable-ai:get_vuln_enum_filter_supported_values`

## Instructions

See `references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.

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

### Domain Context

#### What PII Means in Traceable

Traceable automatically classifies data flowing through APIs by inspecting request and response payloads. When it detects sensitive data patterns, it:

1. **Tags the API** with `hasPii: true` and populates `piiTypes` (human-readable names like "Email", "Credit Card Number").
2. **Assigns Data Type IDs** (`dataTypeIds`), machine identifiers for each classified data element.
3. **Maps to Data Sets** (`dataSetIds`), compliance frameworks like HIPAA, GDPR, PCI DSS.
4. **Separates request vs response**: `requestDataTypeIds`/`responseDataTypeIds` and `requestPiiTypes`/`responsePiiTypes` distinguish where sensitive data appears.
5. **Computes sensitivity**, a numeric score reflecting the overall data sensitivity level.

#### Compliance Frameworks (DataSets)

| Framework | Scope |
|-----------|-------|
| PCI DSS | Payment card industry data |
| HIPAA | Healthcare data (PHI) |
| GDPR | EU data protection (personal data of EU residents) |
| PII India | Indian personal data (DPDP Act) |
| PII UK | UK personal data (UK GDPR / DPA 2018) |
| PII Canada | Canadian personal data (PIPEDA) |
| PII North America | North American personal data |
| PII International | International personal data |
| General Personal Info | General PII (names, emails, phone numbers) |
| Sensitive Personal Info | Sensitive PII (biometrics, health, religion) |
| Banking Info | Financial data (account numbers, routing numbers) |
| AWS Auth | AWS credentials (access keys, secret keys) |
| Azure Auth | Azure credentials (client secrets, SAS tokens) |
| GCP Auth | GCP credentials (service account keys) |
| Generic Auth | Generic authentication data (passwords, API keys, tokens) |

#### Data Flow Direction Matters

PII in **responses** is a data exposure risk: the API is leaking sensitive data to consumers.
PII in **requests** is a data collection risk: the API is accepting sensitive data, creating storage and processing obligations.
Both directions matter but have different compliance and security implications.

### Step-by-Step Workflow

For the full step-by-step GraphQL queries and detailed workflow, see [`references/workflow-detail.md`](references/workflow-detail.md). Summary:

1. Initialize time range (`traceable-ai:get_query_time_range`)
2. Discover attributes (`traceable-ai:get_attribute_mappings` for each scope)
3. Get query template (`traceable-ai:get_graphql_query_template_details`)
4. Execute the query (`traceable-ai:execute_graphql_query`)
5. Generate UI deep links (`traceable-ai:get_display_urls`)

## Examples

### Output Format

**Executive Summary:**
```
PII EXPOSURE SUMMARY
====================
Total APIs:                          991
APIs handling PII/sensitive data:    508 (51.3%)

HIGH-RISK EXPOSURE:
  External + Unauthenticated + PII:  N APIs  [CRITICAL]
  External + PII:                    N APIs  [HIGH]
  Shadow + PII:                      N APIs  [HIGH]
  Unauthenticated + PII:            N APIs  [MEDIUM]

COMPLIANCE COVERAGE:
  HIPAA-relevant APIs:               N
  GDPR-relevant APIs:                N
  PCI DSS-relevant APIs:             N

DATA COMPLIANCE VULNERABILITIES:     N open
  Excessive Data Exposure:           N
  Sensitive Data in Query Params:    N
  Sensitive Data in Cookies:         N
```

**Per-API Deep Dive Format:**
```
API: POST /api/v1/patients
Service: healthcare-api
Domain: api.example.com
Environment: prod

ACCESS PROFILE:
  External: Yes | Authenticated: Yes (Bearer Token) | Encrypted: Yes (TLS) | Shadow: No

PII IN REQUESTS:
  - Medical Record Number (1 param) -> [HIPAA, Sensitive Personal Info]
  - Date of Birth (1 param) -> [HIPAA, General Personal Info]

PII IN RESPONSES:
  - Email (2 params) -> [GDPR, General Personal Info]
  - Social Security Number (1 param) -> [HIPAA, PII North America]

COMPLIANCE FRAMEWORKS: HIPAA, GDPR, PII North America

RISK: Score: 82 (HIGH)
OPEN VULNERABILITIES:
  - [HIGH] Excessive Data Exposure - SSN returned in list endpoint
  - [MEDIUM] Sensitive data in query parameter - MRN in URL

TRAFFIC: 15,234 calls | 89 unique IPs | 12 unique users
```

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/inventorying-apis`](../inventorying-apis/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/analyzing-auth-coverage`](../analyzing-auth-coverage/SKILL.md)
- [`/assessing-risk`](../assessing-risk/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/reporting-compliance`](../reporting-compliance/SKILL.md)
- [`/remediating-vulnerabilities`](../remediating-vulnerabilities/SKILL.md)
- [`/briefing-ciso`](../briefing-ciso/SKILL.md)

## Performance Notes

- With 508 PII APIs, `limit: 100` returns only ~20%. Always paginate.
- The same API may appear in multiple environments. Filter by production for compliance reporting to avoid double-counting.
- Use `sensitivity` attribute for ranking. Higher values = more sensitive data.

### Attribute Quick Reference

| Attribute Key | Type | Description |
|--------------|------|-------------|
| `hasPii` | BOOLEAN | API handles sensitive data |
| `piiTypes` | STRING_ARRAY | Human-readable data type names |
| `dataTypeIds` | STRING_ARRAY | Machine UUIDs for data types |
| `dataSetIds` | STRING_ARRAY | Compliance framework UUIDs |
| `requestDataTypeIds` | STRING_ARRAY | Data type UUIDs in requests only |
| `responseDataTypeIds` | STRING_ARRAY | Data type UUIDs in responses only |
| `requestPiiTypes` | STRING_ARRAY | Data type names in requests only |
| `responsePiiTypes` | STRING_ARRAY | Data type names in responses only |
| `sensitivity` | LONG | Numeric sensitivity score |

### VulnerabilityV3 Sub-Categories Related to PII

| Sub-Category Pattern | What It Detects |
|---------------------|-----------------|
| `EXCESSIVE_DATA_EXPOSURE_*` | API returns more data than necessary |
| `QUERY_PARAM_CONTAINS_SENSITIVE_DATA_*` | Sensitive data in URL query parameters |
| `PERSISTENT_COOKIE_CONTAINS_SENSITIVE_DATA_*` | Sensitive data in persistent cookies |

### Cross-References

| Related Skill | Connection |
|-------------|------------|
| **inventorying-apis** | PII analysis is a subset of API inventory. Start with inventory to establish the full surface. |
| **assessing-risk** | PII exposure is a major input to risk scores. Sort PII APIs by `apiRiskScore`. |
| **prioritizing-findings** | Data compliance vulnerabilities relate directly to PII exposure. |
| **discovering-shadow-apis** | Shadow APIs with PII are a critical governance blind spot. |
| **analyzing-auth-coverage** | Unauthenticated APIs with PII are immediate compliance violations. |
| **investigating-threats** | Threat activities targeting PII APIs represent active data exfiltration risk. |

## Troubleshooting

1. **Confusing `piiTypes` with `dataTypeIds`**: `piiTypes` = human-readable names, `dataTypeIds` = machine UUIDs. Use `piiTypes` for display, `dataTypeIds` for programmatic operations.

2. **Not distinguishing request vs response PII**: `piiTypes`/`dataTypeIds`/`dataSetIds` are the union across both directions. Use `requestPiiTypes`/`responsePiiTypes` for direction-specific analysis.

3. **Assuming `attribute()` returns native types**: All values return as strings. Arrays come back as JSON-encoded strings.

4. **Using wrong filter structure for `vulnerabilitiesV3`**: Use `filter: {relationalFilter: {...}}` or nested `logicalFilter`, NOT flat `filterBy`.

5. **Treating `hasPii: false` as "no sensitive data"**: Newly deployed APIs or APIs with low traffic may not yet have been fully classified.

6. **Confusing DataSets with DataTypes**: DataTypes = individual labels (e.g., "SSN"). DataSets = compliance framework groupings (e.g., "HIPAA") containing multiple DataTypes.

7. **Not accounting for environments**: The same API in multiple environments should not be double-counted for compliance reporting.
