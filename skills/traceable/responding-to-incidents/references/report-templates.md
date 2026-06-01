# Incident Response - Report Templates

The full incident report template referenced by the parent [`SKILL.md`](../../SKILL.md). Phase 6 (REPORT) of the workflow assembles results into this structure.

## Contents

- [Output Template: Incident Report](#output-template-incident-report)

## Output Template: Incident Report

```
================================================================
API SECURITY INCIDENT REPORT
================================================================
Incident ID:    [auto-generated or user-provided]
Generated:      [timestamp]
Analyst:        [user or "automated analysis"]
Status:         [ACTIVE / CONTAINED / RESOLVED / MONITORING]

----------------------------------------------------------------
INCIDENT SUMMARY
----------------------------------------------------------------
Type:           [threat type: SQL injection, credential stuffing, etc.]
Severity:       [CRITICAL / HIGH / MEDIUM / LOW]
First Detected: [earliest START_TIME_MILLIS, converted]
Last Activity:  [latest LAST_SEEN_MILLIS, converted]
Duration:       [calculated from first to last]
Blocked:        [Yes/No/Partial]

One-line summary:
  [e.g., "Active SQL injection campaign targeting 3 external APIs
   in the payments service, originating from 2 IPs in datacenter
   infrastructure. Attack traffic is not blocked."]

----------------------------------------------------------------
TIMELINE
----------------------------------------------------------------
[timestamp]  First detection: [threat type] on [API name]
[timestamp]  Actor [ID] begins probing [service name]
[timestamp]  Attack escalates: [N] events on [API name]
[timestamp]  Additional API targeted: [API name]
[timestamp]  [Current status: ongoing / last activity]

----------------------------------------------------------------
BLAST RADIUS
----------------------------------------------------------------
Affected APIs ([count]):
  | API Name | Method | Service | External | Auth | PII | Risk Score | Threat Count |
  |----------|--------|---------|----------|------|-----|------------|--------------|
  | [name]   | [GET]  | [svc]   | [Yes]    | [No] | [Y] | [85]       | [12]         |

Affected Services ([count]):
  | Service Name | Threat Activities | APIs Targeted |
  |--------------|-------------------|---------------|
  | [name]       | [count]           | [count]       |

Sensitive Data at Risk:
  | API | Data Types | Compliance Frameworks |
  |-----|------------|----------------------|
  | [n] | [SSN, CC]  | [PCI DSS, HIPAA]     |

----------------------------------------------------------------
THREAT ACTOR PROFILE
----------------------------------------------------------------
Actor ID:       [actorId]
ID Type:        [IP / User ID / Session]
Status:         [MALICIOUS / SUSPICIOUS]
Threat Score:   [score]/100 ([category])
Country:        [country]
City:           [city]
IP Address(es): [list]
IP Reputation:  [reputation level]
IP Type:        [datacenter / residential / tor / vpn]
Abuse Velocity: [HIGH / MEDIUM / LOW]

Actor Behavior Pattern:
  - [N] distinct threat types across [N] APIs
  - Attack progression: [reconnaissance -> targeting -> exploitation]
  - Active for [duration]

----------------------------------------------------------------
EVIDENCE
----------------------------------------------------------------
Forensic Spans:
  - [API name]: [N] spans collected
    - [Notable finding from span]
  - [API name]: [N] spans collected
    - [Notable finding]

Vulnerability Overlap:
  | Vuln Title | Severity | Category | CWE | On API | Match to Threat? |
  |------------|----------|----------|-----|--------|------------------|
  | [title]    | CRITICAL | [cat]    | [X] | [name] | [Yes/No]         |

[If threat type matches vulnerability category on same API]:
  WARNING: Threat type matches open vulnerability on [API name].
  Treat as confirmed exploitation until proven otherwise.

----------------------------------------------------------------
CONTAINMENT RECOMMENDATIONS
----------------------------------------------------------------
Priority 1 (Immediate):
  [ ] Block actor IP(s): [list]
  [ ] Enable rate limiting on [API name]
  [ ] Activate malicious source blocking for [IP type/reputation]

Priority 2 (Within 4 hours):
  [ ] Patch [vulnerability title] on [API name]
  [ ] Add authentication to [unauthenticated API name]
  [ ] Enable region blocking for [country] if not expected traffic source

Priority 3 (Within 24 hours):
  [ ] Review and harden all APIs in [service name]
  [ ] Rotate credentials/tokens observed in forensic spans
  [ ] Update detection rules for [threat type] evasion variants

----------------------------------------------------------------
TRACEABLE UI LINKS
----------------------------------------------------------------
  - [API name]: [URL]
  - [Actor profile]: [URL]
  - [Threat activity]: [URL]

================================================================
END OF INCIDENT REPORT
================================================================
```

See also: [parent SKILL.md](../../SKILL.md)
