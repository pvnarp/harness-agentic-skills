# Compliance report templates

Output report templates for the [`/reporting-compliance`](../SKILL.md) skill. Five framework-specific templates: OWASP API Top 10, PCI-DSS 4.0, SOC 2, HIPAA Security Rule, GDPR Data Protection.

## Contents

- [OWASP API Security Top 10](#owasp-api-security-top-10-evidence-report)
- [PCI-DSS 4.0 Control Evidence](#pci-dss-40-control-evidence-report)
- [SOC 2 Control Evidence](#soc-2-control-evidence-report)
- [HIPAA Security Rule Evidence](#hipaa-security-rule-evidence-report)
- [GDPR Data Protection Evidence](#gdpr-data-protection-evidence-report)

---

## Output Templates

## OWASP API Top 10 Compliance Report

```
OWASP API TOP 10 (2023) COMPLIANCE STATUS
==========================================
Report Date: <date>
Assessment Period: <start> to <end>
Total APIs in Scope: <N>
Total Open Vulnerabilities: <N>

CATEGORY BREAKDOWN:
| OWASP ID | Category                                     | Findings | CRIT | HIGH | MED | LOW | Status      |
|----------|----------------------------------------------|----------|------|------|-----|-----|-------------|
| API1     | Broken Object Level Authorization            | N        | N    | N    | N   | N   | AT RISK     |
| API2     | Broken Authentication                        | N        | N    | N    | N   | N   | AT RISK     |
| API3     | Broken Object Property Level Authorization   | N        | N    | N    | N   | N   | COMPLIANT   |

STATUS KEY:
  COMPLIANT    = 0 critical/high findings
  AT RISK      = 1+ high findings, 0 critical
  NON-COMPLIANT = 1+ critical findings
```

## PCI-DSS 4.0 Control Evidence Report

```
PCI-DSS 4.0 API SECURITY EVIDENCE
==================================
Report Date: <date>
Cardholder Data Environment (CDE) APIs: <N APIs with PCI DSS DataSet>

REQUIREMENT STATUS:
| Req   | Control Area                      | APIs in Scope | Findings | Gap Count | Status |
|-------|-----------------------------------|---------------|----------|-----------|--------|
| 1.2   | Network segmentation              | N             | N        | N         | ...    |
| 3.4   | Protect stored cardholder data    | N             | N        | N         | ...    |
| 4.2   | Encrypt data in transit           | N             | N unencrypted | N    | ...    |
| 6.3   | Vulnerability management          | N             | N open vulns  | N    | ...    |
| 8.3   | Authentication controls           | N             | N unauth | N         | ...    |
| 12.5.1| Asset inventory                   | N             | N shadow | N         | ...    |

CRITICAL GAPS:
  - <N> APIs process card data without authentication (Req. 8.3 violation)
  - <N> APIs transmit card data without encryption (Req. 4.2 violation)
  - <N> shadow APIs handle card data outside inventory (Req. 12.5.1 violation)
```

## SOC 2 Control Evidence Report

```
SOC 2 TYPE II - API SECURITY CONTROLS EVIDENCE
===============================================
Report Date: <date>
Audit Period: <start> to <end>

CC6: LOGICAL AND PHYSICAL ACCESS CONTROLS
| Control | Description                 | Evidence                          | Status |
|---------|-----------------------------|-----------------------------------|--------|
| CC6.1   | Logical access controls      | N/N APIs authenticated (N%)       | ...    |
| CC6.6   | Boundary protection          | N external APIs, N with PII       | ...    |
| CC6.7   | Transmission protection      | N/N APIs encrypted (N%)           | ...    |

CC7: SYSTEM OPERATIONS
| Control | Description                 | Evidence                          | Status |
|---------|-----------------------------|-----------------------------------|--------|
| CC7.1   | Vulnerability management     | N open (C:N H:N M:N L:N)         | ...    |
| CC7.2   | Anomaly detection            | N threat detections in period     | ...    |
```

## HIPAA Security Rule Evidence Report

```
HIPAA SECURITY RULE - API CONTROLS EVIDENCE
============================================
Report Date: <date>
PHI-Handling APIs (HIPAA DataSet): <N>

TECHNICAL SAFEGUARDS:
| Safeguard              | Requirement         | APIs in Scope | Gaps  | Status |
|------------------------|---------------------|---------------|-------|--------|
| Access Control 312(a)  | Unique user ID      | N             | N unauth | ...  |
| Audit Controls 312(b)  | Activity logging    | N             | ...   | ...    |
| Integrity 312(c)       | PHI integrity       | N             | N vulns | ...   |
| Transmission 312(e)    | Encryption          | N             | N unencrypted | ...|
```

## GDPR Data Protection Evidence Report

```
GDPR DATA PROTECTION - API EVIDENCE
====================================
Report Date: <date>
GDPR-Scoped APIs (GDPR DataSet): <N>
Total Personal Data Types Observed: <N>

ARTICLE MAPPING:
| Article   | Requirement                   | Evidence                           | Status |
|-----------|-------------------------------|------------------------------------|--------|
| Art. 5(1)(c) | Data minimization          | N excessive exposure findings      | ...    |
| Art. 25   | Data protection by design     | N shadow APIs processing PII       | ...    |
| Art. 30   | Processing records            | N APIs with data flow classification | ...  |
| Art. 32   | Security of processing        | Vuln posture: C:N H:N M:N L:N     | ...    |
| Art. 33-34| Breach notification readiness | N active threats on GDPR APIs      | ...    |

DATA FLOW INVENTORY (Art. 30 evidence):
| Data Type       | APIs Collecting (Request) | APIs Exposing (Response) | Frameworks |
|-----------------|---------------------------|--------------------------|------------|
| Email Address   | N                         | N                        | GDPR, ...  |
| IP Address      | N                         | N                        | GDPR, ...  |
```



See also: [parent SKILL.md](../SKILL.md)
