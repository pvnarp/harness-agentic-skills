---
name: orchestrating-traceable-skills
description: >-
  Chain multiple skills into multi-step workflows where each skill's output
  feeds the next. This is a meta-skill with no GraphQL queries of its own.
  It defines five standard pipelines and supports custom pipeline construction.
  Use when asked for a full security review, incident response chain,
  compliance audit, weekly security review, or shadow API remediation plan.
  Trigger phrases: "full security review", "complete posture assessment",
  "incident response workflow", "compliance audit", "weekly security
  review", "shadow API remediation", "chain skills together", "multi-step
  analysis", "run pipeline".
metadata:
  author: Harness
  version: 1.0.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# Pipeline Orchestration

## What this skill uses

**Traceable MCP tools:** `traceable-ai:get_attribute_mappings`, `traceable-ai:get_query_time_range`, `traceable-ai:get_threat_activity_timerange`, `traceable-ai:get_vuln_enum_filter_supported_values`

## Instructions

This is a meta-skill: it contains no GraphQL queries of its own. It defines standard pipelines, documents the data that flows between steps, and identifies which steps can run in parallel.

If the request maps to a single skill (e.g., "list shadow APIs" or "show me the risk scores"), skip this orchestration file and go directly to that skill.

See `references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.

### Pipeline Definitions

#### Pipeline 1: Full Security Posture Review

**Goal**: Produce a complete picture of the organization's API security posture, from raw inventory through executive briefing.

**When to use**: Quarterly reviews, new-tenant onboarding, pre-board-meeting preparation, or any request for an end-to-end assessment.

**Skill sequence**:

```
Step 1: api_inventory           Baseline: total APIs, services, domains
    |
Step 2: environment_mapping     Where APIs are deployed, env-level breakdown
    |
    +---> Step 3a: risk_assessment          Risk scores, score distribution
    +---> Step 3b: auth_coverage_analysis   Auth gaps, unauthenticated APIs
    +---> Step 3c: pii_exposure_analysis    PII-handling APIs, data types
    +---> Step 3d: shadow_api_discovery     Undocumented/zombie endpoints
    |
Step 4: attack_surface_mapping  External exposure, combining 3a-3d signals
    |
Step 5: findings_prioritization Rank all findings by composite risk score
    |
Step 6: ciso_briefing           Executive narrative from all preceding data
```

**Parallel execution**: Steps 3a, 3b, 3c, and 3d are independent of each other. Run them in parallel after Step 2 completes. Steps 1 and 2 are sequential. Steps 4, 5, and 6 are sequential.

**Data flow between steps**:

| From | To | Data Passed |
|------|----|-------------|
| api_inventory | environment_mapping | Total API/service/domain counts, API entity IDs |
| api_inventory | risk_assessment | API entity IDs, service groupings |
| api_inventory | auth_coverage_analysis | API entity IDs, total count (for ratio denominators) |
| api_inventory | pii_exposure_analysis | API entity IDs, total count |
| api_inventory | shadow_api_discovery | API entity IDs, total count |
| environment_mapping | attack_surface_mapping | Environment names, external vs. internal classification |
| risk_assessment | attack_surface_mapping | Risk scores per API, risk category distribution |
| auth_coverage_analysis | attack_surface_mapping | Unauthenticated API IDs, auth type breakdown |
| pii_exposure_analysis | attack_surface_mapping | PII-handling API IDs, data type mappings |
| shadow_api_discovery | attack_surface_mapping | Shadow API IDs, shadow-external overlap |
| attack_surface_mapping | findings_prioritization | External API IDs, compound-risk populations |
| findings_prioritization | ciso_briefing | Ranked findings, severity distribution, top remediation targets |

**Approximate query count**: 35-50 queries across all steps.

**Expected output**: A CISO-ready briefing document backed by detailed findings from each preceding step.

#### Pipeline 2: Incident Response Chain

**Goal**: Respond to an active or suspected security incident by scoping, investigating, analyzing root cause, and producing a remediation plan.

**When to use**: Active breach, suspected compromise, anomalous threat activity spike, or post-incident analysis.

**Skill sequence**:

```
Step 1: threat_investigation            Identify active threats, actors, targeted APIs
    |
Step 2: incident_response               Scope blast radius, build timeline, collect evidence
    |
Step 3: security_engineer_deep_dive     Technical analysis of affected APIs/vulns
    |
Step 4: vulnerability_remediation       Verify fixes, track status changes, confirm resolution
```

**Parallel execution**: None. This pipeline is strictly sequential.

**Data flow between steps**:

| From | To | Data Passed |
|------|----|-------------|
| threat_investigation | incident_response | Threat activity IDs, actor entity IDs, targeted API IDs, severity levels |
| incident_response | security_engineer_deep_dive | Affected API IDs (blast radius), incident timeline, forensic span data |
| security_engineer_deep_dive | vulnerability_remediation | Vulnerability IDs on affected APIs, root cause analysis, recommended fixes |

**Approximate query count**: 20-30 queries across all steps.

**Urgency note**: For active incidents, do not wait for the full pipeline to complete. Deliver Step 1 results (threat scope) and Step 2 results (blast radius) as soon as they are available.

#### Pipeline 3: Compliance Audit

**Goal**: Produce audit-ready evidence mapped to compliance frameworks (SOC 2, PCI-DSS, HIPAA, GDPR, OWASP API Top 10).

**When to use**: Pre-audit preparation, regulatory review, GRC team requests, or compliance gap analysis.

**Skill sequence**:

```
Step 1: api_inventory                   Full API catalog with classification attributes
    |
    +---> Step 2a: auth_coverage_analysis    Auth gaps (maps to access control requirements)
    +---> Step 2b: pii_exposure_analysis     Data handling (maps to data protection requirements)
    |
Step 3: vulnerability_remediation       Open vuln status, fix verification, remediation evidence
    |
Step 4: compliance_reporting            Map all findings to framework controls, generate evidence
```

**Parallel execution**: Steps 2a and 2b are independent. Run them in parallel after Step 1.

**Data flow between steps**:

| From | To | Data Passed |
|------|----|-------------|
| api_inventory | auth_coverage_analysis | API entity IDs, total count, service groupings |
| api_inventory | pii_exposure_analysis | API entity IDs, total count, dataSet/dataType associations |
| api_inventory | compliance_reporting | Full API inventory with classification flags |
| auth_coverage_analysis | compliance_reporting | Unauthenticated API IDs, auth type breakdown per API, gap counts |
| pii_exposure_analysis | compliance_reporting | PII-handling API IDs, data type-to-API mappings, dataSet associations |
| vulnerability_remediation | compliance_reporting | Open/fixed/reopened vuln counts, remediation evidence |

**Approximate query count**: 25-35 queries across all steps.

#### Pipeline 4: Weekly Security Review

**Goal**: Produce a change-aware security digest comparing the current week's posture against the prior week.

**When to use**: Recurring weekly review meetings, change advisory boards, or any "what changed recently" request.

**Skill sequence**:

```
Step 1: api_change_tracking             Detect new/removed/changed APIs over the past 7 days
    |
Step 2: risk_assessment                 Current risk posture with attention to changed APIs
    |
Step 3: findings_prioritization         Rank new and existing findings, highlight new arrivals
    |
Step 4: posture_benchmarking            Compare this week's posture metrics to prior baselines
```

**Parallel execution**: None. Each step builds on the prior step's scope. If the user only needs a subset, stop early.

**Data flow between steps**:

| From | To | Data Passed |
|------|----|-------------|
| api_change_tracking | risk_assessment | New API IDs, changed API IDs, removed API IDs, attribute deltas |
| risk_assessment | findings_prioritization | Risk scores for new/changed APIs, score category shifts |
| findings_prioritization | posture_benchmarking | Ranked finding list, severity distribution, top-priority items |

**Approximate query count**: 15-25 queries across all steps.

#### Pipeline 5: Shadow API Remediation

**Goal**: Identify undocumented APIs, assess their risk and exposure, and produce a prioritized remediation plan.

**When to use**: Shadow API cleanup initiatives, API governance programs, or responses to audit findings.

**Skill sequence**:

```
Step 1: shadow_api_discovery            Find all shadow/zombie APIs, classify by type
    |
    +---> Step 2: attack_surface_mapping    (uses shadow API IDs)
    +---> Step 3: risk_assessment           (uses shadow API IDs)
    |
Step 4: findings_prioritization             (merges Steps 2 + 3)
    |
Step 5: vulnerability_remediation           Track remediation progress
```

**Parallel execution**: Steps 2 and 3 can run in parallel after Step 1.

**Approximate query count**: 20-30 queries across all steps.

**Expected output**: A shadow API remediation plan with three tiers: (1) immediate action (external, high-risk, PII-handling shadow APIs), (2) short-term action (internal high-risk shadow APIs), (3) backlog (low-risk internal shadow APIs to document or retire).

### Data Flow Patterns

Across all pipelines, four categories of data pass between skills:

#### Entity IDs
API, service, domain, and actor entity IDs are the primary join keys. Pass IDs from upstream to downstream skills as filter inputs to avoid re-querying.

#### Counts and Ratios
Aggregate metrics (total APIs, shadow count, PII count) flow downstream for ratio calculations and narrative construction.

#### Classification Flags
Boolean attributes (`isExternal`, `isAuthenticated`, `hasPii`, `isShadow`, `isEncrypted`) and categorical attributes are used by downstream skills to segment populations.

#### Severity Distributions
Vulnerability severity counts and threat severity breakdowns pass from investigation/prioritization skills to reporting skills.

### Parallel Execution Guide

#### Can Run in Parallel

Two skills can run in parallel when both conditions are true:
1. They operate on the same input set (e.g., both filter from the same API ID list)
2. Neither consumes the other's output

**Parallel groups by pipeline**:

| Pipeline | Parallel Group | Skills |
|----------|---------------|--------|
| Full Security Posture Review | Group A | risk_assessment, auth_coverage_analysis, pii_exposure_analysis, shadow_api_discovery |
| Compliance Audit | Group A | auth_coverage_analysis, pii_exposure_analysis |
| Shadow API Remediation | Group A | attack_surface_mapping, risk_assessment |

#### Must Be Sequential

A skill must wait for its predecessor when:
1. It needs entity IDs produced by the prior skill
2. It synthesizes or ranks results from multiple prior skills
3. It produces a narrative summary from all preceding data

### Execution Optimization

When running a pipeline, batch the MCP setup calls at the start:

1. Call `traceable-ai:get_query_time_range` once at pipeline start. Reuse the timestamps across all steps.
2. Call `traceable-ai:get_attribute_mappings` for each scope needed across the pipeline (typically `"API"`, `"SERVICE"`, `"DOMAIN"`). Cache the results.
3. Call `traceable-ai:get_vuln_enum_filter_supported_values` once if any step involves vulnerability queries.
4. Call `traceable-ai:get_threat_activity_timerange` once if any step involves threat queries.

These setup calls do not need to be repeated per skill. Pass the cached results forward.

### Output Format Options

| Pipeline | Final Skill | Output Format |
|----------|------------|---------------|
| Full Security Posture Review | ciso_briefing | Executive briefing |
| Incident Response Chain | vulnerability_remediation | Incident report with timeline, blast radius, and fix verification |
| Compliance Audit | compliance_reporting | Framework-mapped control evidence |
| Weekly Security Review | posture_benchmarking | Week-over-week digest with delta tables |
| Shadow API Remediation | vulnerability_remediation | Tiered remediation plan with progress tracking |

If the user requests a different output format, adapt the final step. For example, "run the compliance audit but give me a CISO-style summary" means: run Pipeline 3 through Step 4, then feed the results into ciso_briefing for narrative formatting.

### Custom Pipeline Construction

When no standard pipeline matches the user's request, build an ad-hoc pipeline:

#### Step 1: Identify the starting skill

| Starting Point | Skill |
|----------------|-------|
| "Start with our API inventory" | api_inventory |
| "Start with what changed recently" | api_change_tracking |
| "Start with active threats" | threat_investigation |
| "Start with shadow APIs" | shadow_api_discovery |
| "Start with our vulnerabilities" | findings_prioritization |

#### Step 2: Add analysis skills

Use the dependency graph:

```
api_inventory --------+---> risk_assessment
                      +---> auth_coverage_analysis
                      +---> pii_exposure_analysis
                      +---> shadow_api_discovery
                      +---> environment_mapping

shadow_api_discovery --+--> attack_surface_mapping
                       +--> risk_assessment

threat_investigation --+--> incident_response
                       +--> security_engineer_deep_dive

api_change_tracking ---+--> risk_assessment
                       +--> findings_prioritization
```

#### Step 3: Add a reporting skill

| Report Type | Skill |
|-------------|-------|
| Executive narrative | ciso_briefing |
| Technical deep dive | security_engineer_deep_dive |
| Ranked remediation list | findings_prioritization |
| Compliance evidence | compliance_reporting |
| Posture comparison | posture_benchmarking |
| Fix verification | vulnerability_remediation |

#### Step 4: Validate the pipeline

Before executing, check:
1. Each skill has the data it needs from a preceding skill (no orphan dependencies)
2. Parallel groups are correctly identified
3. The pipeline ends with a reporting skill that matches the user's requested output format

## Examples

### Example: Custom Pipeline

User asks: "Check our PII-handling APIs for auth gaps and give me a compliance report."

Pipeline:
```
api_inventory -> pii_exposure_analysis -> auth_coverage_analysis -> compliance_reporting
```

Data flow: api_inventory provides total API list. pii_exposure_analysis identifies PII-handling APIs. auth_coverage_analysis checks auth status on those PII APIs specifically. compliance_reporting maps the PII+auth findings to GDPR/HIPAA/PCI controls.

## Related skills

**Composes with** (skills commonly invoked together):
- [`/inventorying-apis`](../inventorying-apis/SKILL.md)
- [`/assessing-risk`](../assessing-risk/SKILL.md)
- [`/investigating-threats`](../investigating-threats/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/briefing-ciso`](../briefing-ciso/SKILL.md)
- [`/reviewing-security-posture`](../reviewing-security-posture/SKILL.md)

## Performance Notes

- Batch MCP setup calls (`traceable-ai:get_query_time_range`, `traceable-ai:get_attribute_mappings`, `traceable-ai:get_vuln_enum_filter_supported_values`, `traceable-ai:get_threat_activity_timerange`) at pipeline start rather than repeating per skill.
- Run parallel groups concurrently to reduce total execution time.
- For active incidents (Pipeline 2), deliver early phase results immediately without waiting for the full pipeline.
- Approximate total query counts range from 15-50 depending on the pipeline.

## Troubleshooting

- If the request maps to a single skill, skip orchestration and go directly to that skill.
- If a pipeline step fails, downstream steps that depend on it cannot proceed. Report partial results from completed steps and indicate which steps could not be executed.
- For custom pipelines, ensure no skill in a parallel group depends on another member of the same group.
- When the user requests a non-standard output format, append or substitute the final reporting skill accordingly.
