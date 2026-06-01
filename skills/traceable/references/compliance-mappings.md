# Compliance mappings

How Traceable signals map to common compliance frameworks. Used by `/reporting-compliance`, `/briefing-ciso`, `/prioritizing-findings`, `/analyzing-pii-exposure`, `/analyzing-auth-coverage`. Single source of truth so each skill stops re-stating the same tables.

## Contents

- [Traceable's compliance datasets](#traceables-compliance-datasets)
- [OWASP API Security Top 10](#owasp-api-security-top-10)
- [SOC 2 control mapping](#soc-2-control-mapping)
- [PCI-DSS 4.0](#pci-dss-40)
- [HIPAA](#hipaa)
- [GDPR](#gdpr)
- [CCPA / CPRA](#ccpa-cpra)
- [NIST Cybersecurity Framework (CSF) 2.0](#nist-cybersecurity-framework-csf-20)
- [Authoring a compliance report](#authoring-a-compliance-report)
- [See also](#see-also)

## Traceable's compliance datasets

Traceable bundles datatypes into named **datasets** that align with common frameworks. List them via `traceable-ai:get_attribute_mappings(scope='API')` and filter on `dataSetIds`. Common dataset names:

| Dataset | Regulatory scope |
|---------|------------------|
| `PCI DSS` | Payment card data |
| `HIPAA` | Protected health information |
| `GDPR` | EU personal data |
| `CCPA` | California consumer data |
| `PII` | Generic personally identifiable information |
| `Financial` | Financial / banking data |

Resolve dataset IDs to names via `traceable-ai:get_datatypes_details_from_datatype_ids` (datasets and datatypes share the same lookup).

## OWASP API Security Top 10

The current OWASP API Top 10 (2023) and how to evidence each via Traceable:

| OWASP | Title | Traceable signals |
|-------|-------|-------------------|
| API1 | Broken Object Level Authorization (BOLA) | `vulnerabilitiesV3` filter `category=authorization`, sub-category patterns `BOLA*`. Plus `apiInsightByApiId` for object-level access patterns. |
| API2 | Broken Authentication | `vulnerabilitiesV3` filter `category=authentication`. `entities` filter `isAuthenticated=false` for unauth APIs. `actor.statusChangeSource=AUTO_BLOCK` for credential-stuffing detections. |
| API3 | Broken Object Property Level Authorization | `vulnerabilitiesV3` sub-category `EXCESSIVE_DATA_EXPOSURE*`. `entities` filter on high `sensitivity` + `responsePiiTypes` to surface candidates. |
| API4 | Unrestricted Resource Consumption | `vulnerabilitiesV3` filter `category=api_governance` (rate limiting, payload size). Also rate-limit policy status (custom). |
| API5 | Broken Function Level Authorization | `vulnerabilitiesV3` filter `category=authorization`, sub-category around function-level access. |
| API6 | Unrestricted Access to Sensitive Business Flows | `entities` filter on flows + `hasPii=true` + `isAuthenticated=false`. Custom risk scoring on business-critical APIs. |
| API7 | Server Side Request Forgery (SSRF) | `vulnerabilitiesV3` filter `category=injection`, sub-category `SSRF*`. |
| API8 | Security Misconfiguration | `vulnerabilitiesV3` filter `category=configuration`. Missing security headers via `securityHeaders` array length checks. `entities` filter `isEncrypted=false`. |
| API9 | Improper Inventory Management | `entities` filter `isShadow=true` (shadow APIs) and `apiDiscoveryState=UNDER_DISCOVERY` (undocumented). Also `lastCalledTime` for zombie APIs. |
| API10 | Unsafe Consumption of APIs | `entities` filter on third-party endpoint patterns + `isExternal=true` for outbound calls. |

## SOC 2 control mapping

SOC 2 trust service criteria and the Traceable signals that evidence them:

| SOC 2 Control | Description | Traceable evidence |
|---------------|-------------|---------------------|
| **CC6.1** | Logical and physical access controls | `entities` filter `isAuthenticated=true` percentage; `analyzing-auth-coverage` skill output; absence of public unauth APIs |
| **CC6.6** | Boundary protection | `entities` filter `isExternal=true` inventory; attack surface mapping; firewall / WAF integration evidence |
| **CC7.1** | Vulnerability detection | `vulnerabilitiesV3` open vulnerability counts by severity; SLA tracking |
| **CC7.2** | Anomaly / event monitoring | `threatActivities` query results; `actor.status=THREAT_ACTOR` count |
| **CC7.3** | Incident communication | `/responding-to-incidents` skill workflow; threat investigation deep links |
| **CC7.4** | Incident response | MTTR (mean time to remediate) on vulnerabilities; resolved actor counts |
| **CC8.1** | Change management | `entities` filter `changeLabel=CHANGED` over time window; API change tracking |

## PCI-DSS 4.0

| PCI-DSS Req. | Description | Traceable evidence |
|--------------|-------------|---------------------|
| **Req. 1** | Network security controls | `entities` `isExternal=true` inventory at boundary; attack surface |
| **Req. 3** | Protect stored cardholder data | `entities` filter `dataSetIds IN ["PCI DSS"]` and `responseDataSetIds IN ["PCI DSS"]`; SAR risk scoring |
| **Req. 3.4** | Render PAN unreadable | `responsePiiTypes` containing CC numbers  -  flag any unredacted instances |
| **Req. 4** | Encrypt cardholder data in transit | `entities` filter `isEncrypted=false` AND `dataSetIds IN ["PCI DSS"]` |
| **Req. 6.3** | Identify and address vulnerabilities | `vulnerabilitiesV3` open count for PCI-tagged APIs |
| **Req. 8** | Identify users / authenticate access | `analyzing-auth-coverage` output for PCI-tagged APIs |
| **Req. 12.5.1** | Asset inventory | Complete API inventory; shadow API count; service inventory |

## HIPAA

| HIPAA Rule | Description | Traceable evidence |
|------------|-------------|---------------------|
| **Privacy Rule** | Limit PHI use/disclosure | `entities` filter `dataSetIds IN ["HIPAA"]` for PHI-handling APIs; access controls on each |
| **Security Rule - Access Controls** | Authorization for PHI | `analyzing-auth-coverage` for HIPAA-tagged APIs |
| **Security Rule - Audit Controls** | Logging access to PHI | `threatActivities` history filtered to HIPAA APIs |
| **Security Rule - Transmission Security** | Encrypt PHI in transit | `entities` `isEncrypted=false AND dataSetIds IN ["HIPAA"]` should be 0 |
| **Security Rule - Integrity** | Prevent improper PHI alteration | API authentication coverage; integrity check vulnerabilities |
| **Minimum Necessary Standard** | Restrict to required PHI | `responsePiiTypes` minimization analysis (excessive PHI in responses) |

## GDPR

| GDPR Article | Description | Traceable evidence |
|--------------|-------------|---------------------|
| **Art. 5(1)(c) - Data minimization** | Collect/return only what's needed | `responsePiiTypes` per API; flag APIs returning PII not strictly required |
| **Art. 5(1)(f) - Integrity & confidentiality** | Appropriate security | Encryption coverage on PII APIs; auth coverage on PII APIs |
| **Art. 25 - Privacy by design** | Build in privacy controls | API inventory tracking; auth defaults; encryption defaults |
| **Art. 30 - Records of processing** | Maintain a register of processing | Complete API inventory + datatype mappings export |
| **Art. 32 - Security of processing** | Appropriate technical measures | `entities` filter `dataSetIds IN ["GDPR"]` AND (`isEncrypted=false` OR `isAuthenticated=false`)  -  should be 0 |
| **Art. 33 - Breach notification (72h)** | Detect and report breaches | `threatActivities` + `/responding-to-incidents` skill output; data exposure detections |
| **Art. 35 - DPIA** | Data protection impact assessments | Risk scoring on GDPR-tagged APIs; CISO briefing |

## CCPA / CPRA

| CCPA Right | Traceable evidence |
|------------|---------------------|
| Right to know | API inventory of all CCPA-tagged APIs (`dataSetIds IN ["CCPA"]`); datatype mappings |
| Right to delete | Authenticated DELETE endpoints supporting consumer requests |
| Right to opt-out (sale/sharing) | API instrumentation evidence; outbound data flows |
| Right to data portability | Authenticated GET endpoints returning consumer data in standard formats |

## NIST Cybersecurity Framework (CSF) 2.0

| CSF Function | Sub-function | Traceable evidence |
|--------------|--------------|---------------------|
| **GOVERN (GV)** | Policy & strategy | API governance posture; ChaosGuard / policy outcomes |
| **IDENTIFY (ID)** | Asset management | Full API + service + domain inventory |
| **PROTECT (PR)** | Authentication / Encryption | Auth coverage % ; encryption coverage % |
| **DETECT (DE)** | Anomaly / event detection | `threatActivities` query; actor status changes |
| **RESPOND (RS)** | Incident response | `/responding-to-incidents` workflow MTTR |
| **RECOVER (RC)** | Recovery planning | Pipeline rollback integration; vulnerability remediation rate |

## Authoring a compliance report

The general flow for `/reporting-compliance`:

1. Decide framework + control set.
2. For each control, determine the Traceable evidence (table above).
3. Run the corresponding query (`entities`, `vulnerabilitiesV3`, `threatActivities`, `apiInsightByApiId`).
4. Tag each result with the control(s) it evidences.
5. Roll up per-control coverage % + open issues.
6. Use `traceable-ai:get_display_urls` to attach Traceable UI deep links to each evidence row.
7. Format as a control-by-control matrix with PASS / PARTIAL / FAIL judgement and supporting evidence.

## See also

- `attribute-cheatsheet.md`  -  full attribute key catalog per scope
- `query-guide.md`  -  GraphQL calling sequence
- `query-template-catalog.md`  -  named templates available
- `domain-model.md`  -  entity relationships
