---
name: responding-to-incidents
description: >-
  Execute a structured incident response workflow for active API security
  incidents. Scopes blast radius, identifies affected APIs and services,
  pulls forensic evidence from spans, correlates threat actors across
  endpoints, and produces an incident report with timeline. Use when an
  incident is declared or suspected. Trigger phrases: "active incident",
  "blast radius", "forensic evidence", "incident timeline", "incident
  report", "who else has this attacker hit", "contain this", "what data
  was exposed", "we're being breached".
metadata:
  author: Harness
  version: 1.1.0
  mcp-server: traceable-ai
license: Apache-2.0
compatibility: Requires Traceable MCP server (traceable-ai)
---

# API Security Incident Response

## What this skill uses

**Traceable MCP tools:** `traceable-ai:get_api_insights_for_api_id`, `traceable-ai:get_display_urls`, `traceable-ai:get_graphql_query_template_details`, `traceable-ai:get_sample_spans_for_api_id`, `traceable-ai:get_threat_activity_timerange`, `traceable-ai:get_vuln_enum_filter_supported_values`

## Instructions

See `../references/query-guide.md` for the standard MCP tool calling sequence and syntax rules.

> **Detailed GraphQL queries for every phase:** see [`references/query-examples.md`](references/query-examples.md).
> **Incident report template:** see [`references/report-templates.md`](references/report-templates.md).

Do NOT use this skill for:
- Routine threat landscape analysis (use investigating-threats)
- Vulnerability triage without an active incident (use prioritizing-findings)
- General API inventory questions (use inventorying-apis)
- Post-incident hardening without an active threat (use engineering-deep-dive)

### Domain Context

#### Incident-Relevant Entities

An API security incident touches four entity types in Traceable:

```
THREAT ACTIVITY  (the detection: what happened)
    |
    +-- API          (the target: which endpoint was hit)
    |     +-- SERVICE    (the backend: which service owns the API)
    |     +-- DOMAIN     (the entry point: which hostname was used)
    |     +-- SPAN       (the evidence: individual HTTP request/response pairs)
    |
    +-- ACTOR        (the attacker: who did it)
          +-- IP addresses, geolocation, reputation, session data
```

**Threat Activity** records a behavioral detection (SQL injection attempt, credential stuffing, data exfiltration, etc.) with severity, confidence, event count, and timestamps. Each activity links to one or more APIs and one actor.

**Actor** represents an API consumer identified by IP, user ID, or session. Actors accumulate a threat score and are classified as NORMAL, SUSPICIOUS, or MALICIOUS. A single actor can generate threat activities across many APIs.

**Span** is an individual HTTP request/response pair captured by Traceable. Spans contain headers, bodies, cookies, status codes, and timing data. They are the primary source of forensic evidence.

#### Time is the Critical Dimension

Incident response is time-bounded. Every query in this workflow uses a narrow time window (1h, 4h, 24h) rather than the wide ranges used for inventory or posture analysis. Start narrow and expand only if needed.

#### Mandatory Threat Activity Filters

Every `threatActivity` query MUST include:
- The 4 mandatory time filters returned by `traceable-ai:get_threat_activity_timerange`
- Default status filter: `ACTIVITY_STATUS NOT_IN ["Internal", "Tagged", "Excluded"]`
- All selection fields must use aliases with `{ value type }` return shape
- Use plural field names (e.g., `API_IDS` not `API_ID`, `ACTOR_ENTITY_IDS` not `ACTOR_ENTITY_ID`)
- `groupBy` supports a single key only (not an array)

#### Mandatory Vulnerability Filters

Every `vulnerabilitiesV3` query requires calling `traceable-ai:get_vuln_enum_filter_supported_values` first to obtain valid enum values.

### Incident Response Phases

Execute phases in order. Each phase builds on results from the previous one. Skip phases only if the user already has the data. Detailed GraphQL queries for every phase are in [`references/query-examples.md`](references/query-examples.md).

#### Phase 1: IDENTIFY (What happened?)

Pull recent threat activities in a narrow window, filtered to high/critical severity (Query 1A). If the user reports a specific attack type, narrow with Query 1B. If a known actor or IP has been reported, use Query 1C. Focus triage on unblocked activities and convert epoch-millisecond timestamps before display.

#### Phase 2: SCOPE (What's affected?)

For each unique `apiId` from Phase 1, retrieve the API's security profile via Query 2A and fetch grouped service-level threat counts via Query 2B. Flag high-impact combinations: external + unauthenticated + PII (critical exposure), shadow APIs (unmonitored), and unencrypted (visible on the network). For PII-handling APIs, call `traceable-ai:get_api_insights_for_api_id` for full data details.

#### Phase 3: CONTAIN (What to isolate?)

Identify the most urgent containment targets. Run Query 3A for unblocked threats on external APIs, then Query 3B for shadow APIs in the blast radius. Apply containment priority order:

1. **Immediate**: External + unauthenticated + PII + unblocked + CRITICAL severity
2. **Urgent**: External + unblocked + HIGH severity (with or without PII)
3. **High**: Internal APIs with unblocked CRITICAL threats
4. **Monitor**: Blocked threats (detection is working, but verify blocking is consistent)

#### Phase 4: EVIDENCE (Forensic data)

Collect forensic artifacts: sample spans via `traceable-ai:get_sample_spans_for_api_id` (Step 4A), actor entity details via Query 4B, and vulnerability overlap via Query 4C.

**Escalation rule**: If a threat activity type matches a vulnerability category on the same API (e.g., SQL injection threat + SQL injection vulnerability), treat this as confirmed exploitation until proven otherwise.

#### Phase 5: CORRELATE (Actor analysis)

Determine whether the attacker has hit other APIs and identify coordinated activity. Run Query 5A for the actor's full timeline, Query 5B to resolve an IP to actor entities, and Query 5C to find other malicious/suspicious actors from the same country. Look for these chronological patterns:

- **Reconnaissance**: Low-severity probes across many APIs early in the timeline
- **Targeting**: Focus narrows to specific APIs with higher-severity techniques
- **Exploitation**: Sustained high-severity activity against one endpoint
- **Lateral movement**: Shifting from one API/service to another after initial access
- **Data exfiltration**: High-volume reads from data-bearing APIs late in the timeline

Coordination indicators: multiple actors from the same country hitting the same APIs in a short window, similar attack patterns across distinct actors, IPs from the same ASN.

#### Phase 6: REPORT (Incident summary)

Assemble a structured incident report using the template in [`references/report-templates.md`](references/report-templates.md). Use `traceable-ai:get_display_urls` for all relevant entity IDs.

### Triage Decision Tree

```
Incident trigger received
|
+-- Is the attack ACTIVE (lastSeen within last 1h)?
|   |
|   +-- YES: Active incident
|   |   |
|   |   +-- Is it UNBLOCKED (isBlocked: false)?
|   |   |   |
|   |   |   +-- YES: Priority 1 (active, unmitigated)
|   |   |   |   |
|   |   |   |   +-- External API + PII? => SEVERITY: CRITICAL
|   |   |   |   |   Action: Immediate containment. Execute all 6 phases.
|   |   |   |   |
|   |   |   |   +-- External API, no PII? => SEVERITY: HIGH
|   |   |   |   |   Action: Execute Phases 1-5, containment advisory.
|   |   |   |   |
|   |   |   |   +-- Internal API? => SEVERITY: HIGH
|   |   |   |       Action: Execute Phases 1-5, check for lateral movement.
|   |   |   |
|   |   |   +-- NO (blocked): Priority 2 (active, mitigated)
|   |   |       Action: Execute Phases 1-2, verify blocking is consistent.
|   |
|   +-- NO: Recent incident (lastSeen 1h-24h ago)
|       |
|       +-- Threat type matches an open vulnerability? => SEVERITY: HIGH
|       |   Action: Execute all 6 phases. Assume exploitation until disproven.
|       |
|       +-- No vulnerability overlap? => SEVERITY: MEDIUM
|           Action: Execute Phases 1-2 and 5-6. Standard post-incident review.
|
+-- Is this a RECURRING actor (multiple activities over days/weeks)?
    |
    +-- YES: Persistent threat
    |   Action: Full 6-phase response with extended timeline analysis.
    |
    +-- NO: One-off probe
        Action: Phases 1-2, log and monitor. No full incident required.
```

## Examples

The full incident report template is in [`references/report-templates.md`](references/report-templates.md). It covers the seven required sections - summary, timeline, blast radius, actor profile, evidence, containment recommendations, and Traceable UI links - and is the canonical output format for Phase 6.

When delivering output to the user during an active incident:
- Phase 1 + Phase 2 results should be shown as soon as they are gathered (do not wait for the full template).
- Use the report template to format the final wrap-up only after Phases 3-5 complete.
- Always include `traceable-ai:get_display_urls` deep links for affected APIs, actors, and threat activities.

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/investigating-threats`](../investigating-threats/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/engineering-deep-dive`](../engineering-deep-dive/SKILL.md)
- [`/remediating-vulnerabilities`](../remediating-vulnerabilities/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/going-incident-to-fix`](../going-incident-to-fix/SKILL.md)
- [`/briefing-ciso`](../briefing-ciso/SKILL.md)

## Performance Notes

- For active incidents, deliver Phase 1 and Phase 2 results immediately while continuing with later phases.
- Use `limit: 1` for threatActivity when you only need the `total` count.
- Always apply filters to threatActivity queries to avoid timeouts on large datasets.
- Use `traceable-ai:get_api_insights_for_api_id` MCP tool for PII-handling APIs rather than running full entity queries.

## Troubleshooting

1. **Forgetting mandatory threat activity time filters.** Every `threatActivity` query requires the 4 time filters from `traceable-ai:get_threat_activity_timerange`.

2. **Using singular field names in threat activity.** Use `API_IDS`, `ACTOR_ENTITY_IDS`, `DOMAIN_IDS` (plural). Check the template from `traceable-ai:get_graphql_query_template_details` for the correct form.

3. **Missing `between` on actor entity queries.** Actor queries via `entities(scope: "ACTOR")` require the `between` time range parameter.

4. **Timestamps are epoch milliseconds.** `START_TIME_MILLIS` and `LAST_SEEN_MILLIS` return epoch milliseconds. Convert before displaying.

5. **Mixing filter patterns between threat activity and vulnerabilities.** `threatActivity` uses flat `filterBy`. `vulnerabilitiesV3` uses nested `filter`. These are not interchangeable.

6. **Unfiltered threat activity queries timeout.** Always include at least one filter (STATUS, SEVERITY_LEVEL, API_ID, or ACTOR_ENTITY_ID).

7. **Actor entity ID vs actor ID.** `actorId` is the human-readable identifier (IP, username). `id` (entity ID) is the internal UUID. `ACTOR_ENTITY_ID` in threatActivity references the entity `id`, not the `actorId`.
