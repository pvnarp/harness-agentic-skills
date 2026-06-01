---
name: prioritizing-findings
description: >-
  Rank and prioritize security findings from Traceable's vulnerability data
  for remediation. Combines severity, API exposure, asset sensitivity,
  exploitability, environment context, and recency into a composite priority
  score. Produces a phased remediation roadmap with OWASP API Top 10 mapping.
  Use when asked to prioritize vulns, triage findings, build remediation
  roadmaps, or answer "what should we fix first?"
metadata:
  author: Harness
  version: 1.0.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# Findings Prioritization & Vulnerability Ranking

## What this skill uses

**Traceable MCP tools:** `traceable-ai:get_query_time_range`, `traceable-ai:get_vuln_enum_filter_supported_values`

## Instructions

Rank and prioritize security findings from Traceable's vulnerability data so remediation targets the highest-risk issues first. This skill transforms a flat vulnerability list into a risk-ordered remediation backlog by combining severity, API exposure, asset sensitivity, exploitability, environment, and recency.

See `references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.

### Domain Context

#### Data Landscape

Traceable aggregates vulnerabilities from multiple sources:

| Source Category | Typical Count | Description |
|----------------|---------------|-------------|
| Sonar | ~10,000+ | Runtime detection engine: high volume, many medium/low |
| security_misconfiguration | ~270 | Missing headers, CORS, TLS issues |
| api_governance | ~166 | Design/governance violations |
| insecure_design | ~137 | Structural security weaknesses |
| authentication | ~49 | Auth bypass, weak auth |
| rce | ~42 | Remote code execution |
| xss | ~26 | Cross-site scripting |
| sqli | ~6 | SQL injection |
| ssrf | ~6 | Server-side request forgery |

#### Key Principle

Raw severity alone is insufficient for prioritization. A MEDIUM-severity SQLi on an unauthenticated external API handling credit card data is far more urgent than a CRITICAL from a governance scanner on an internal dev endpoint. This skill layers contextual signals on top of severity to produce a composite priority score.

### Step-by-Step Workflow

#### Phase 1: Landscape Assessment

**Step 1.1: Severity Distribution**

```graphql
query {
  vulnerabilitiesV3(limit: 10, filter: {
    relationalFilter: {key: STATUS, operator: IN, value: "[\"VULNERABILITY_STATUS_OPEN\",\"VULNERABILITY_STATUS_REOPENED\"]"}
  }, groupBy: [{key: SEVERITY}]) {
    total
    count
    results {
      severity: selection(key: SEVERITY) { value }
      count: aggregation(key: VULNERABILITY_ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

**Step 1.2: Category Distribution**

```graphql
query {
  vulnerabilitiesV3(limit: 20, filter: {
    relationalFilter: {key: STATUS, operator: IN, value: "[\"VULNERABILITY_STATUS_OPEN\",\"VULNERABILITY_STATUS_REOPENED\"]"}
  }, groupBy: [{key: VULNERABILITY_CATEGORY}]) {
    total
    count
    results {
      category: selection(key: VULNERABILITY_CATEGORY) { value }
      count: aggregation(key: VULNERABILITY_ID, aggregation: DISTINCTCOUNT) { value }
    }
  }
}
```

**Step 1.3: OWASP API Top 10 Distribution**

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

**Step 1.4: Environment Distribution** -- groupBy `ENVIRONMENT_ID`.

Present the landscape summary as a table before proceeding.

#### Phase 2: Quick Triage Queries (High-Signal Combinations)

**Triage Query 1: Critical/High on External APIs**

```graphql
query {
  vulnerabilitiesV3(limit: 50, filter: {
    logicalFilter: {
      operator: AND
      filters: [
        {relationalFilter: {key: STATUS, operator: IN, value: "[\"VULNERABILITY_STATUS_OPEN\",\"VULNERABILITY_STATUS_REOPENED\"]"}},
        {relationalFilter: {key: SEVERITY, operator: IN, value: "[\"CRITICAL\",\"HIGH\"]"}},
        {relationalFilter: {key: API_IS_EXTERNAL, operator: EQUALS, value: "true"}}
      ]
    }
  }, orderBy: [{key: SEVERITY, direction: DESC}, {key: CVSS_SCORE, direction: DESC}]) {
    total
    count
    results {
      vulnId: selection(key: VULNERABILITY_ID) { value }
      title: selection(key: VULNERABILITY_TITLE) { value }
      severity: selection(key: SEVERITY) { value }
      cvss: selection(key: CVSS_SCORE) { value }
      category: selection(key: VULNERABILITY_CATEGORY) { value }
      owasp: selection(key: OWASP_API_TOP10) { value }
      cwe: selection(key: CWE) { value }
      apiName: selection(key: ENTITY_NAME) { value }
      apiId: selection(key: ENTITY_ID) { value }
      isAuthenticated: selection(key: API_IS_AUTHENTICATED) { value }
      hasSensitiveData: selection(key: API_HAS_SENSITIVE_DATA) { value }
      created: selection(key: CREATED_TIMESTAMP_MILLIS) { value }
      lastSeen: selection(key: LAST_SEEN_TIMESTAMP_MILLIS) { value }
    }
  }
}
```

**Triage Query 2: High+ on Unauthenticated APIs with Sensitive Data** -- filter by `API_IS_AUTHENTICATED=false` AND `API_HAS_SENSITIVE_DATA=true`.

**Triage Query 3: Injection-Class Vulnerabilities** -- filter `VULNERABILITY_CATEGORY IN ["sqli","rce","ssrf","xss"]`. Always high priority regardless of other context.

**Triage Query 4: Authentication Vulnerabilities on External APIs** -- filter `VULNERABILITY_CATEGORY=authentication` AND `API_IS_EXTERNAL=true`.

#### Phase 3: Multi-Factor Prioritization Scoring

Each vulnerability receives a **Composite Priority Score (CPS)** from 0 to 100:

```
CPS = (Severity_Score x 0.30) + (Exposure_Score x 0.25) + (Asset_Value_Score x 0.25) + (Exploitability_Score x 0.20)
```

**Factor 1: Severity Score (30%)**

| SEVERITY | Base Score |
|----------|-----------|
| CRITICAL | 100 |
| HIGH | 80 |
| MEDIUM | 50 |
| LOW | 25 |
| INFORMATION | 10 |

Adjust with CVSS when available.

**Factor 2: Exposure Score (25%)**

| Condition | Points (additive, cap at 100) |
|-----------|-------------------------------|
| `API_IS_EXTERNAL` = true | +40 |
| `API_IS_AUTHENTICATED` = false | +35 |
| Shadow/undocumented API | +15 |
| `API_IS_LEARNT` = false | +10 |

**Factor 3: Asset Value Score (25%)**

| Condition | Points (additive, cap at 100) |
|-----------|-------------------------------|
| `API_HAS_SENSITIVE_DATA` = true | +40 |
| `API_RISK_CATEGORY` = CRITICAL | +30 |
| `API_RISK_CATEGORY` = HIGH | +20 |
| Environment is production | +20 |
| API handles auth/payment data | +10 |

**Factor 4: Exploitability Score (20%)**

| Condition | Points (additive, cap at 100) |
|-----------|-------------------------------|
| Category is `sqli`, `rce`, `ssrf` | +50 |
| Category is `xss`, `authentication` | +35 |
| Category is `authorization`, `insecure_design` | +25 |
| Has CVE identifier | +20 |
| Has CWE in OWASP Top 25 | +15 |
| OWASP API1 (BOLA) or API2 (Broken Auth) | +15 |

#### Priority Tiers

| Tier | CPS Range | Action Timeline |
|------|-----------|-----------------|
| P0 - Emergency | 85-100 | Immediate (24-48 hours) |
| P1 - Critical | 70-84 | This sprint (1-2 weeks) |
| P2 - High | 50-69 | Next sprint (2-4 weeks) |
| P3 - Medium | 30-49 | This quarter |
| P4 - Low | 0-29 | Backlog |

#### Phase 4: OWASP API Top 10 Mapping

Map findings to OWASP API Security Top 10 (2023):

| ID | Name | Risk Level | Common Traceable Categories |
|----|------|-----------|---------------------------|
| API1 | Broken Object Level Authorization | Critical | authorization |
| API2 | Broken Authentication | Critical | authentication |
| API3 | Broken Object Property Level Authorization | High | authorization, insecure_design |
| API4 | Unrestricted Resource Consumption | Medium | api_governance |
| API5 | Broken Function Level Authorization | High | authorization |
| API6 | Unrestricted Access to Sensitive Business Flows | High | insecure_design, api_governance |
| API7 | Server-Side Request Forgery | High | ssrf |
| API8 | Security Misconfiguration | Medium | security_misconfiguration, security_headers |
| API9 | Improper Inventory Management | Medium | api_governance (shadow APIs) |
| API10 | Unsafe Consumption of APIs | Medium | insecure_design |

#### Phase 5: Environment-Aware Prioritization

Apply multipliers after CPS calculation:

| Environment | Multiplier |
|-------------|-----------|
| Production (external-facing) | 1.0x |
| Production (internal) | 0.85x |
| Staging | 0.5x |
| Development | 0.3x |
| Test / QA | 0.2x |

#### Phase 6: False Positive Handling

Query `IS_FALSE_POSITIVE=true` findings to exclude. Separately surface `ACCEPTED_RISK` and `NOT_A_VULNERABILITY` status findings for periodic review. Note categories with historically high false positive rates.

#### Phase 7: Trend Analysis

- **Recently Discovered (Last 7 Days)**: Filter by `CREATED_TIMESTAMP_MILLIS > <epoch_7_days_ago>`
- **Long-Standing (Older Than 90 Days)**: Filter CRITICAL/HIGH by `CREATED_TIMESTAMP_MILLIS < <epoch_90_days_ago>`
- **Reopened Findings**: Filter `STATUS = VULNERABILITY_STATUS_REOPENED`

| Pattern | Signal | Action |
|---------|--------|--------|
| High volume of new CRITICAL/HIGH | Active regression | Emergency triage |
| Many findings older than 90 days at HIGH+ | Remediation backlog stalled | Escalate |
| Reopened findings increasing | Fix quality issues | Root-cause review |
| New findings concentrated in one service | Recent deployment | Target that service |

#### Phase 8: Grouping Related Findings

- **By API (Hotspot Analysis)**: groupBy `ENTITY_ID` to find APIs with highest finding concentration
- **By Category (Systemic Issues)**: groupBy `VULNERABILITY_CATEGORY` to identify single-root-fix opportunities
- **Grouping rules**: Same category + same API = one remediation item. Same category + same service = one initiative. Same CWE/CVE across APIs = one systemic fix.

#### Phase 9: Building a Remediation Roadmap

**Phase 0 (0-48h)**: P0 findings. Critical injection vulns on external unauth APIs with sensitive data.

**Phase 1 (1-2 weeks)**: P1 findings. High-severity on external APIs, critical auth issues, known CVEs.

**Phase 2 (2-4 weeks)**: P2 findings. Systemic issues like security headers, misconfigurations.

**Phase 3 (1-3 months)**: P3 findings. Medium findings on internal APIs, governance violations.

**Phase 4 (Backlog)**: P4 findings. Low/informational, dev/test environment issues.

**Enrichment**: For P0/P1 findings, check for active threat activity targeting the same APIs. If active threats exist, bump affected findings up one tier.

## Examples

### Output Format

```
## Vulnerability Prioritization Report
### Generated: <date>
### Scope: <environment(s)>, <total findings assessed>

### Executive Summary
| Metric | Value |
|--------|-------|
| Total open findings | N |
| After false positive exclusion | N |
| After grouping (remediation items) | N |
| P0 (Emergency) | N |
| P1 (Critical) | N |
| P2 (High) | N |
| P3 (Medium) | N |
| P4 (Low) | N |

### P0 - Emergency (Fix within 24-48 hours)
| # | CPS | Title | Severity | API | External | Auth | PII | Category | OWASP | Age | Active Threats |
|---|-----|-------|----------|-----|----------|------|-----|----------|-------|-----|----------------|

### P3/P4 - Summary Only
| Priority | Category | Count | Top Affected Service | Suggested Approach |
|----------|----------|-------|---------------------|-------------------|

### Risk Acceptance Review
[CRITICAL/HIGH findings in accepted_risk status]

### Trend Indicators
| Indicator | Value | Trend |
|-----------|-------|-------|
| New findings (last 7 days) | N | [up/down/stable] |
| Reopened findings | N | [up/down/stable] |
| Findings older than 90 days | N | [up/down/stable] |
```

### Worked Example Sequence

1. Run Phase 1 queries (severity, category, OWASP, environment) for baseline counts
2. Run Triage Queries 1-4 in parallel
3. Compute CPS for each finding
4. Run false positive query to exclude
5. Run groupBy ENTITY_ID for hotspots; collapse related findings
6. For P0/P1, run threat activity correlation per API
7. If active threats exist, bump one tier
8. Run trend queries (new 7-day, old 90-day, reopened)
9. Assemble output. Total expected queries: 12-20.

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/assessing-risk`](../assessing-risk/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/analyzing-pii-exposure`](../analyzing-pii-exposure/SKILL.md)
- [`/analyzing-auth-coverage`](../analyzing-auth-coverage/SKILL.md)
- [`/investigating-threats`](../investigating-threats/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/remediating-vulnerabilities`](../remediating-vulnerabilities/SKILL.md)
- [`/engineering-deep-dive`](../engineering-deep-dive/SKILL.md)
- [`/briefing-ciso`](../briefing-ciso/SKILL.md)

## Performance Notes

- Use groupBy queries for landscape assessment to avoid pagination overhead.
- Triage queries can run in parallel (independent filters).
- For hotspot APIs, use `apiInsightByApiId` for full single-API context.
- Timestamp values are epoch milliseconds. For "last 7 days": `current_time_ms - (7 * 24 * 60 * 60 * 1000)`.

## Troubleshooting

1. **Not calling MCP tools before constructing queries.** Always call `traceable-ai:get_query_time_range` and `traceable-ai:get_vuln_enum_filter_supported_values` first.

2. **Omitting the status filter.** Without filtering by `VULNERABILITY_STATUS_OPEN`, results include fixed, accepted-risk, and false-positive findings.

3. **Severity enum vs status enum formats.** Severity uses short form: `"[\"CRITICAL\",\"HIGH\"]"`. Status uses full enum: `"[\"VULNERABILITY_STATUS_OPEN\",\"VULNERABILITY_STATUS_REOPENED\"]"`.

4. **Filter values are always strings.** Even for IN operator: `value: "[\"CRITICAL\",\"HIGH\"]"`. Wrong format produces empty results, not errors.

5. **GroupBy changes result shape.** Each row is a group, not an individual vulnerability. Use `aggregation()` for counts, `selection()` for group keys.

6. **Do not prioritize by severity alone.** A CRITICAL governance finding on a dev endpoint is less urgent than a HIGH SQLi on an external production API.

7. **Do not ignore Sonar findings entirely.** They include runtime-detected injection attempts. Filter by severity and category instead of blanket-excluding.

8. **Do not treat all environments equally.** Always apply the environment multiplier.

9. **Do not double-count grouped findings.** 50 "missing CSP" findings on the same service = one remediation item.

10. **Watch for accepted-risk drift.** CRITICAL/HIGH findings in ACCEPTED_RISK should be reviewed periodically.

11. **Reopened findings deserve extra attention.** They indicate incomplete fixes or regressions.
