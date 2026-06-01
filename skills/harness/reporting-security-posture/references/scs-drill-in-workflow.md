# SCS drill-in workflow

A canonical "where am I most exposed?" drill from project-wide overview down to a specific component upgrade and remediation PR. Used by `/reporting-security-posture`, `/deploying-securely`, `/reviewing-security-posture`, `/going-incident-to-fix`.

## Contents

- [The drill](#the-drill)
- [Step-by-step](#step-by-step)
  - [Step 1: scs_project_security_overview (start here)](#step-1-scsprojectsecurityoverview-start-here)
  - [Step 2: pick the dimension and drill](#step-2-pick-the-dimension-and-drill)
  - [Step 3: artifact_security (per-artifact)](#step-3-artifactsecurity-per-artifact)
  - [Step 4: scs_artifact_component (drill into one artifact)](#step-4-scsartifactcomponent-drill-into-one-artifact)
  - [Step 5: drill to specific vulnerabilities or OSS risk](#step-5-drill-to-specific-vulnerabilities-or-oss-risk)
  - [Step 6: scs_component_remediation (get the safe upgrade)](#step-6-scscomponentremediation-get-the-safe-upgrade)
  - [Step 7: scs_remediation_pr (open the fix as a PR)](#step-7-scsremediationpr-open-the-fix-as-a-pr)
  - [Step 8: re-check posture after merge](#step-8-re-check-posture-after-merge)
- [Cross-artifact: "who else uses log4j 2.14.1?"](#cross-artifact-who-else-uses-log4j-2141)
- [Auto-PR config](#auto-pr-config)
- [Workflow shortcuts](#workflow-shortcuts)
- [See also](#see-also)

## The drill

```
                        ┌──────────────────────────────────────┐
              ┌────────▶│  scs_project_security_overview (get) │  one-call top-line: vulns, compliance,
              │         │                                      │  enforcement, SBOM coverage,
              │         └──────────────────┬───────────────────┘  deployment summary
              │                            │
              │  worst dimension?          │
              │                            ▼
              │         ┌──────────────────────────────────────┐
              │         │  scs_oss_risk_summary (get)          │  EOL, unmaintained, outdated,
              │         │                                      │  malicious, typosquatted counts
              │         └──────────────────┬───────────────────┘
              │                            │
              │  which artifacts?          │
              │                            ▼
              │         ┌──────────────────────────────────────┐
              │         │  artifact_security (list)            │  per-artifact posture; pick worst
              │         └──────────────────┬───────────────────┘
              │                            │
              │  which components?         │
              │                            ▼
              │         ┌──────────────────────────────────────┐
              │         │  scs_artifact_component (list)       │  components inside the artifact;
              │         │  filters.artifact_id=<id>            │  filter to direct deps if huge
              │         └──────────────────┬───────────────────┘
              │                            │
              │  which CVEs / risk?        │
              │           ┌────────────────┴────────────────────┐
              │           ▼                                     ▼
              │   ┌────────────────────────┐         ┌─────────────────────────┐
              │   │ scs_component_         │         │ scs_component_          │
              │   │   vulnerability (list) │         │   enrichment (get)      │
              │   │ CVE / CVSS detail      │         │ EOL, maintenance, risk  │
              │   └───────────┬────────────┘         └────────────┬────────────┘
              │               │                                   │
              │               └───────────────┬───────────────────┘
              │  what's the safe upgrade?     │
              │                               ▼
              │         ┌──────────────────────────────────────┐
              │         │  scs_component_remediation (get)     │  safe target version
              │         │                                      │  for the vulnerable component
              │         └──────────────────┬───────────────────┘
              │                            │
              │  open the fix as a PR      │
              │                            ▼
              │         ┌──────────────────────────────────────┐
              │         │  scs_remediation_pr (create)         │  body: { purl, target_version }
              │         │                                      │  params: { artifact_id }
              │         └──────────────────┬───────────────────┘
              │                            │
              └────────────────────────────┘
              re-check posture after merge
```

## Step-by-step

### Step 1: scs_project_security_overview (start here)

```
harness:harness_get resource_type=scs_project_security_overview
  org_id=<org> project_id=<project>
```

Returns a single roll-up:
- `vulnerability_summary`: critical / high / medium / low counts
- `compliance_summary`: passed / failed checks per severity
- `enforcement_summary`: deny-list / allow-list violations
- `sbom_coverage`: artifacts with vs without SBOM
- `deployment_summary`: artifacts in prod vs non-prod
- `artifact_count`: total scanned

This is the cheapest entry point. Pick the worst dimension to drill into.

### Step 2: pick the dimension and drill

| Dimension shows risk? | Drill via |
|----------------------|-----------|
| OSS package health (EOL, outdated, unmaintained) | `scs_oss_risk_summary` (project) -> `scs_artifact_component` (per artifact) |
| Critical CVEs | `artifact_security` (list, sort by severity) |
| Compliance failures | `scs_compliance_result` (per artifact) |
| Enforcement (deny-list) | `scs_bom_violation` (per enforcement) |
| Missing SBOM coverage | `scs_artifact_source` -> `artifact_security` filtered to artifacts without SBOM |
| Drift between releases | `scs_sbom_drift` calculate, then `scs_component_drift` for detail |

### Step 3: artifact_security (per-artifact)

```
harness:harness_list resource_type=artifact_security
  org_id=<org> project_id=<project>
  filters.source_id=<artifact-source-id>     # required
```

Returns per-artifact posture: vulns by severity, SBOM presence, attestation status, compliance check results.

Pick the worst-scoring artifacts (top 5-10 by critical count, or by recently deployed).

### Step 4: scs_artifact_component (drill into one artifact)

```
harness:harness_list resource_type=scs_artifact_component
  params.artifact_id=<artifact-id>
  filters.dependency_type=DIRECT             # optional - reduce noise
```

Returns the component list (direct + transitive deps). Each row has `purl`, version, license, vulnerability count, OSS risk indicators.

### Step 5: drill to specific vulnerabilities or OSS risk

Two parallel paths from a chosen component:

**For CVEs:**
```
harness:harness_list resource_type=scs_component_vulnerability
  params.artifact_id=<artifact>
  params.component_id=<component>
```

Returns per-component CVE list with CVSS, EPSS, exploit status, severity-overridden flags.

**For OSS health (EOL, unmaintained, outdated):**
```
harness:harness_get resource_type=scs_component_enrichment
  params.artifact_id=<artifact>
  params.component_id=<component>
```

Returns risk indicators: definite_eol, derived_eol, close_to_eol, unmaintained, outdated, typosquatted, malicious, latest_version.

### Step 6: scs_component_remediation (get the safe upgrade)

```
harness:harness_get resource_type=scs_component_remediation
  params.artifact_id=<artifact>
  params.component_id=<component>
```

Returns: target_version (safe version), patch level, breaking-change indicators, downstream impact analysis.

> **Legacy note:** `scs_artifact_remediation` still works but is marked Legacy. Prefer `scs_component_remediation` for new flows.

### Step 7: scs_remediation_pr (open the fix as a PR)

```
harness:harness_create resource_type=scs_remediation_pr
  params.artifact_id=<artifact>
  body:
    purl: "pkg:maven/org.apache.logging.log4j/log4j-core@2.14.1"
    target_version: "2.24.1"
```

Loop one call per `purl` if upgrading multiple components. The PR is opened in the repo backing the artifact (the auto-PR config decides which repo / branch).

### Step 8: re-check posture after merge

After the PR merges and a new artifact is scanned, re-run Step 1 (`scs_project_security_overview`) to confirm the dimension improved. Or use `scs_sbom_drift` to compare the pre- and post-fix SBOMs:

```
harness:harness_execute resource_type=scs_sbom_drift action=calculate
  body:
    base: <pre-fix-artifact-id>
    head: <post-fix-artifact-id>
```

Returns: added components, removed components, version changes. Confirms the upgrade landed and didn't introduce new exposure.

## Cross-artifact: "who else uses log4j 2.14.1?"

If you found a vulnerable component in one artifact, sweep the rest of the project:

```
harness:harness_list resource_type=scs_component_search
  filters.name="log4j-core"
  filters.version="2.14.1"
```

Returns every artifact in the project that contains that component at that version. Each becomes a candidate for `scs_remediation_pr`.

## Auto-PR config

For continuous remediation (rather than manual drill-in), set up auto-PR:

```
harness:harness_get resource_type=scs_auto_pr_config
  org_id=<org> project_id=<project>

harness:harness_update resource_type=scs_auto_pr_config
  body:
    enabled: true
    severity_threshold: critical
    target_repos: [<repo-id>, <repo-id>]
```

Then the platform opens remediation PRs automatically when new vulnerabilities are detected.

## Workflow shortcuts

| Goal | One-liner |
|------|-----------|
| "Project posture" | `scs_project_security_overview` |
| "OSS health" | `scs_oss_risk_summary` |
| "Worst artifacts" | `artifact_security` sorted by severity |
| "Most-impacted component" | `scs_component_search` cross-artifact |
| "Drift since last release" | `scs_sbom_drift calculate` + `scs_component_drift list` |
| "Chain of custody" | `scs_chain_of_custody get` (provenance, attestations, SLSA) |
| "Pipeline-level findings" | `pipeline_security_issue list` (STO side) |
| "Exemption workflow" | `security_exemption list/create/execute approve` |

## See also

- `/reporting-security-posture` skill  -  broader STO + SCS report flow
- Harness MCP `mcp-tools-cheatsheet.md`  -  generic tool reference
- Harness MCP `resource-conventions.md`  -  scope and identifier rules
- `/deploying-securely`, `/going-incident-to-fix` skills  -  cross-product orchestration that uses this drill
