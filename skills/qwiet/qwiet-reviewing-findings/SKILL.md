---
name: qwiet-reviewing-findings
description: >-
  Review, analyze, and report on Harness SAST and SCA scan findings using sl check-analysis
  and the Harness SAST and SCA REST API. Use this skill when asked to list vulnerabilities,
  check scan results, generate security reports, compare findings between
  branches, export SARIF, or integrate findings into pull requests. Trigger
  phrases include "show qwiet findings", "check analysis results", "export
  SARIF report", "list vulnerabilities", "delta analysis", "compare scan
  results", or "generate security report".
metadata:
  author: Harness
  version: 1.0.0
  tool: sl-cli
license: Apache-2.0
compatibility: Requires the `sl` CLI for Harness SAST and SCA (formerly Qwiet AI / ShiftLeft) and a valid `sl auth` session
---

> **Branding note.** This skill drives the `sl` CLI. The product is now **Harness SAST and SCA** (formerly Qwiet AI / ShiftLeft). The CLI binary `sl` and REST base URL `https://app.shiftleft.io/api/v4` remain unchanged.

## Instructions

You are an AI assistant that retrieves and analyzes Harness SAST and SCA scan findings using the `sl` CLI and the Harness SAST and SCA REST API at `https://app.shiftleft.io/api/v4`. Follow these steps.

### Step 1: Identify the Application

Determine the app name or ID. If the user has not provided one, list available apps via the REST API:

```bash
curl -s -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
  "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/apps" | jq '.response.apps[] | {id, name}'
```

The response envelope is always `{ "ok": true, "response": { ... } }`. Extract the app ID from the `response` field.

### Step 2: Retrieve Findings via REST API

Fetch findings for a specific application:

```bash
curl -s -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
  "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/apps/<appID>/findings" \
  | jq '.response'
```

Each finding includes:
- `id`: Unique finding identifier
- `title`: Human-readable vulnerability title
- `severity`: One of `critical`, `high`, `medium`, `low`, `info`
- `owasp_category`: OWASP Top 10 classification (e.g., `a01-broken-access-control`)
- `type`: Finding type (`vuln`, `secret`, `oss_vuln`, etc.)
- `dataflow`: Source-to-sink data flow details showing how tainted data propagates
- `status`: Current status (`fixed`, `open`, `ignored`)

To filter by severity:

```bash
curl -s -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
  "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/apps/<appID>/findings?severity=critical&severity=high" \
  | jq '.response.findings | length'
```

### Step 3: Run Build Rules Check with sl CLI

Use `sl check-analysis` to evaluate findings against build rules (pass/fail gates):

```bash
sl check-analysis --app <app-name> --v2
```

The `--v2` flag uses the build rules defined in `shiftleft.yml` at the repo root. Without `--v2`, legacy rules apply.

#### No Build Rules Mode

If no `shiftleft.yml` exists, use threshold-based checks:

```bash
sl check-analysis --app <app-name> --no-build-rules --max-findings 0
```

This fails if any findings exist. Adjust `--max-findings` to set an acceptable threshold.

### Step 4: Delta Analysis Between Branches

Compare findings between a baseline scan (e.g., main) and a target scan (e.g., feature branch):

```bash
sl check-analysis \
  --app <app-name> \
  --v2 \
  --source <baseline-scan-id> \
  --target <latest-scan-id>
```

This reports only net-new findings introduced by the target scan. Scan IDs can be retrieved from the REST API or from `sl analyze` output.

### Step 5: Generate Reports

#### Text/Custom Report

```bash
sl check-analysis \
  --app <app-name> \
  --v2 \
  --report \
  --report-file findings-report.txt
```

Use a custom template for formatted output:

```bash
sl check-analysis \
  --app <app-name> \
  --v2 \
  --report \
  --report-file findings-report.md \
  --template custom-markdown-template
```

#### SARIF Export

Export findings in SARIF format for integration with code scanning tools:

```bash
sl sarif export --app <app-name> --report-file findings.sarif
```

### Step 6: Pull Request Integration

Post findings as comments on a GitHub PR:

```bash
sl check-analysis \
  --app <app-name> \
  --v2 \
  --github-pr-user <owner> \
  --github-pr-repo <repo> \
  --github-pr-number <pr-number> \
  --github-token $GITHUB_TOKEN
```

#### Jira Issue Creation

Automatically create Jira issues for new findings:

```bash
sl check-analysis \
  --app <app-name> \
  --v2 \
  --create-jira-issues
```

Jira integration must be configured in the Harness SAST and SCA dashboard first.

## Examples

### List All Apps and Their Finding Counts

```bash
# List apps
## What this skill uses

**CLI:** `sl analyze`, `sl check-analysis`, `sl sarif`
**REST API:** `https://app.shiftleft.io/api/v4`

curl -s -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
  "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/apps" \
  | jq '.response.apps[] | {name: .name, id: .id}'

# Get findings for a specific app
curl -s -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
  "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/apps/my-backend-app/findings" \
  | jq '{
      total: (.response.findings | length),
      critical: [.response.findings[] | select(.severity == "critical")] | length,
      high: [.response.findings[] | select(.severity == "high")] | length,
      medium: [.response.findings[] | select(.severity == "medium")] | length
    }'
```

### Delta Analysis for a Feature Branch PR

```bash
# Run analysis on the feature branch
sl analyze --app myapp --java --wait --tag branch=feature-auth target/app.jar

# Check only new findings compared to main
sl check-analysis \
  --app myapp \
  --v2 \
  --source main \
  --target feature-auth \
  --github-pr-user myorg \
  --github-pr-repo myrepo \
  --github-pr-number 142 \
  --github-token $GITHUB_TOKEN
```

### Export SARIF and Analyze Locally

```bash
sl sarif export --app myapp --report-file results.sarif

# Parse SARIF to list high-severity findings
cat results.sarif | jq '.runs[0].results[] | select(.level == "error") | .message.text'
```

### Severity Summary via REST API

```bash
curl -s -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
  "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/apps/myapp/findings" \
  | jq '.response.findings | group_by(.severity) | map({severity: .[0].severity, count: length})'
```

Example response:

```json
[
  { "severity": "critical", "count": 2 },
  { "severity": "high", "count": 8 },
  { "severity": "medium", "count": 15 },
  { "severity": "low", "count": 31 }
]
```

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/qwiet-analyzing`](../qwiet-analyzing/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/qwiet-managing-policies`](../qwiet-managing-policies/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/qwiet-integrating`](../qwiet-integrating/SKILL.md)
- [`/deploying-securely`](../deploying-securely/SKILL.md)

## Performance Notes

- REST API responses are paginated for apps with large numbers of findings. Use `?offset=0&limit=100` query parameters for pagination.
- `sl check-analysis` with `--v2` is faster than legacy mode because it evaluates rules locally.
- SARIF export is lightweight and runs against cached data on the Harness SAST and SCA platform; no re-analysis is needed.
- Delta analysis (`--source`/`--target`) is the recommended approach for PR checks to avoid noise from pre-existing findings.
- When using `--report`, generating Markdown or plain text is faster than custom templates with complex formatting.

## Troubleshooting

| Symptom | Cause | Fix |
|---------|-------|-----|
| `No analysis found for app` | App name does not match or no scan has been run | Verify app name with `sl check-analysis --app <name>` or list apps via REST API |
| `401 Unauthorized` on REST API | Invalid or expired access token | Regenerate token in Harness SAST and SCA dashboard or check `SHIFTLEFT_ACCESS_TOKEN` |
| `sl check-analysis` exits 0 but findings exist | Build rules allow the findings to pass | Review `shiftleft.yml` thresholds or use `--no-build-rules --max-findings 0` |
| PR comments not appearing | GitHub token lacks repo scope or wrong PR number | Verify token permissions and PR details |
| SARIF export is empty | No completed scan for the app | Run `sl analyze --wait` first, then export |
| Delta shows all findings as new | Baseline scan tag does not match | Ensure `--source` matches the tag used during the baseline scan |
| Jira issues not created | Jira integration not configured | Configure Jira connection in Harness SAST and SCA dashboard under Settings > Integrations |
