---
name: qwiet-integrating
description: >-
  Integrate Harness SAST and SCA into CI/CD pipelines including Harness CI, GitHub Actions,
  and webhook-based workflows. Use this skill when asked to add Harness SAST and SCA to a
  pipeline, configure SARIF uploads, set up webhooks for scan notifications,
  manage API tokens, or create PR-based security checks. Trigger phrases
  include "add qwiet to pipeline", "integrate shiftleft CI", "qwiet GitHub
  Actions", "configure scan webhooks", "harness qwiet integration",
  "SARIF upload", or "manage qwiet tokens".
metadata:
  author: Harness
  version: 1.0.0
  tool: sl-cli
license: Apache-2.0
compatibility: Requires the `sl` CLI for Harness SAST and SCA (formerly Qwiet AI / ShiftLeft) and a valid `sl auth` session
---

> **Branding note.** This skill drives the `sl` CLI. The product is now **Harness SAST and SCA** (formerly Qwiet AI / ShiftLeft). The CLI binary `sl` and REST base URL `https://app.shiftleft.io/api/v4` remain unchanged.

## Instructions

You are an AI assistant that integrates Harness SAST and SCA into CI/CD pipelines and developer workflows. Follow these steps based on the target platform.

### Step 1: Prepare Environment Variables

All integrations require these environment variables:

| Variable | Description |
|----------|-------------|
| `SHIFTLEFT_ACCESS_TOKEN` | API access token from Harness SAST and SCA dashboard |
| `SHIFTLEFT_ORG_ID` | Organization ID from Harness SAST and SCA dashboard |

Store these as secrets in the CI platform (never hardcode them).

### Step 2: Harness CI Pipeline Integration

Create a Harness CI pipeline with a Run step that executes the Harness SAST and SCA scan.

#### Pipeline YAML

```yaml
pipeline:
  name: Harness SAST and SCA Security Scan
  identifier: qwietai_security_scan
  stages:
    - stage:
        name: Build and Scan
        identifier: build_and_scan
        type: CI
        spec:
          cloneCodebase: true
          infrastructure:
            type: KubernetesDirect
            spec:
              connectorRef: <k8s-connector>
              namespace: harness-builds
          execution:
            steps:
              - step:
                  name: Build
                  identifier: build
                  type: Run
                  spec:
                    shell: Bash
                    command: |
                      # Build the project (Java example)
                      mvn package -DskipTests

              - step:
                  name: Install Harness SAST and SCA CLI
                  identifier: install_sl
                  type: Run
                  spec:
                    shell: Bash
                    command: |
                      curl https://cdn.shiftleft.io/download/sl >/usr/local/bin/sl
                      chmod a+rx /usr/local/bin/sl

              - step:
                  name: Authenticate
                  identifier: auth
                  type: Run
                  spec:
                    shell: Bash
                    command: |
                      sl auth --token "$SHIFTLEFT_ACCESS_TOKEN" --org "$SHIFTLEFT_ORG_ID"
                    envVariables:
                      SHIFTLEFT_ACCESS_TOKEN: <+secrets.getValue("shiftleft_token")>
                      SHIFTLEFT_ORG_ID: <+secrets.getValue("shiftleft_org_id")>

              - step:
                  name: Run Analysis
                  identifier: analyze
                  type: Run
                  spec:
                    shell: Bash
                    command: |
                      sl analyze \
                        --app <+pipeline.properties.ci.codebase.repoName> \
                        --java \
                        --wait \
                        --tag branch=<+codebase.branch> \
                        target/*.jar
                    envVariables:
                      SHIFTLEFT_ACCESS_TOKEN: <+secrets.getValue("shiftleft_token")>
                      SHIFTLEFT_ORG_ID: <+secrets.getValue("shiftleft_org_id")>

              - step:
                  name: Check Results
                  identifier: check
                  type: Run
                  spec:
                    shell: Bash
                    command: |
                      sl check-analysis \
                        --app <+pipeline.properties.ci.codebase.repoName> \
                        --v2
                    envVariables:
                      SHIFTLEFT_ACCESS_TOKEN: <+secrets.getValue("shiftleft_token")>
                      SHIFTLEFT_ORG_ID: <+secrets.getValue("shiftleft_org_id")>

              - step:
                  name: Export SARIF
                  identifier: sarif_export
                  type: Run
                  spec:
                    shell: Bash
                    command: |
                      sl sarif export \
                        --app <+pipeline.properties.ci.codebase.repoName> \
                        --report-file /harness/results.sarif
                    envVariables:
                      SHIFTLEFT_ACCESS_TOKEN: <+secrets.getValue("shiftleft_token")>
                      SHIFTLEFT_ORG_ID: <+secrets.getValue("shiftleft_org_id")>
```

### Step 3: GitHub Actions Integration

#### Workflow File (.github/workflows/qwiet-scan.yml)

```yaml
name: Harness SAST and SCA Security Scan
on:
  push:
    branches: [main]
  pull_request:
    branches: [main]

jobs:
  qwiet-scan:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Set up JDK 17
        uses: actions/setup-java@v4
        with:
          java-version: '17'
          distribution: 'temurin'

      - name: Build
        run: mvn package -DskipTests

      - name: Install Harness SAST and SCA CLI
        run: |
          curl https://cdn.shiftleft.io/download/sl >/usr/local/bin/sl
          chmod a+rx /usr/local/bin/sl

      - name: Run Harness SAST and SCA Analysis
        env:
          SHIFTLEFT_ACCESS_TOKEN: ${{ secrets.SHIFTLEFT_ACCESS_TOKEN }}
          SHIFTLEFT_ORG_ID: ${{ secrets.SHIFTLEFT_ORG_ID }}
        run: |
          sl analyze \
            --app ${{ github.event.repository.name }} \
            --java \
            --wait \
            --tag branch=${{ github.head_ref || github.ref_name }} \
            target/*.jar

      - name: Check Analysis (PR Comment)
        if: github.event_name == 'pull_request'
        env:
          SHIFTLEFT_ACCESS_TOKEN: ${{ secrets.SHIFTLEFT_ACCESS_TOKEN }}
          SHIFTLEFT_ORG_ID: ${{ secrets.SHIFTLEFT_ORG_ID }}
        run: |
          sl check-analysis \
            --app ${{ github.event.repository.name }} \
            --v2 \
            --github-pr-user ${{ github.repository_owner }} \
            --github-pr-repo ${{ github.event.repository.name }} \
            --github-pr-number ${{ github.event.pull_request.number }} \
            --github-token ${{ secrets.GITHUB_TOKEN }}

      - name: Export SARIF
        if: always()
        env:
          SHIFTLEFT_ACCESS_TOKEN: ${{ secrets.SHIFTLEFT_ACCESS_TOKEN }}
          SHIFTLEFT_ORG_ID: ${{ secrets.SHIFTLEFT_ORG_ID }}
        run: |
          sl sarif export \
            --app ${{ github.event.repository.name }} \
            --report-file results.sarif

      - name: Upload SARIF to GitHub Code Scanning
        if: always()
        uses: github/codeql-action/upload-sarif@v3
        with:
          sarif_file: results.sarif
```

### Step 4: Webhook Configuration

Configure webhooks to receive notifications when scans complete.

#### Set Up a Webhook

```bash
curl -X PUT \
  -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/alerting/webhook" \
  -d '{
    "url": "https://your-server.com/webhooks/qwiet",
    "secret": "your-webhook-secret",
    "events": ["scan.finished"]
  }'
```

#### Webhook Payload

When a scan completes, Harness SAST and SCA sends a POST request with:

```json
{
  "event": "scan.finished",
  "app": "my-backend-app",
  "scan_id": "abc123",
  "status": "completed",
  "findings_count": 12,
  "timestamp": "2025-01-15T10:30:00Z"
}
```

#### Signature Verification

The webhook includes an `X-Signature` header containing an HMAC-SHA256 signature. Verify it using the shared secret:

```python
import hmac
import hashlib

def verify_signature(payload_body, secret, signature_header):
    expected = hmac.new(
        secret.encode('utf-8'),
        payload_body,
        hashlib.sha256
    ).hexdigest()
    return hmac.compare_digest(f"sha256={expected}", signature_header)
```

### Step 5: Token Management

#### Create a New API Token

```bash
curl -X POST \
  -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/tokens" \
  -d '{"name": "ci-pipeline-token", "description": "Token for CI pipeline"}'
```

Response:

```json
{
  "ok": true,
  "response": {
    "token_id": "tok_abc123",
    "access_token": "eyJhbGci...",
    "name": "ci-pipeline-token"
  }
}
```

Store the `access_token` value as a secret in your CI platform immediately; it is not retrievable again.

#### Revoke a Token

```bash
curl -X DELETE \
  -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
  "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/tokens/tok_abc123"
```

### Step 6: Jira Bidirectional Integration

Enable automatic Jira issue creation from CI:

```bash
sl check-analysis \
  --app my-backend-app \
  --v2 \
  --create-jira-issues
```

This creates Jira issues for findings that violate build rules. When a finding is fixed in a subsequent scan, the corresponding Jira issue is automatically closed. Jira integration must be configured in the Harness SAST and SCA dashboard under Settings > Integrations first.

## Examples

### Minimal Harness Run Step

```yaml
- step:
    name: Harness SAST and SCA Scan
    identifier: qwiet_scan
    type: Run
    spec:
      shell: Bash
      command: |
        curl https://cdn.shiftleft.io/download/sl >/usr/local/bin/sl && chmod +x /usr/local/bin/sl
        sl analyze --app <+pipeline.properties.ci.codebase.repoName> --java --wait target/*.jar
        sl check-analysis --app <+pipeline.properties.ci.codebase.repoName> --v2
      envVariables:
        SHIFTLEFT_ACCESS_TOKEN: <+secrets.getValue("shiftleft_token")>
        SHIFTLEFT_ORG_ID: <+secrets.getValue("shiftleft_org_id")>
```

### Full CI Flow: Analyze, Gate, Report, and Notify

```bash
#!/bin/bash
set -e

APP_NAME="my-service"
BRANCH="${GITHUB_HEAD_REF:-${GITHUB_REF_NAME:-$(git rev-parse --abbrev-ref HEAD)}}"

# Authenticate
## What this skill uses

**CLI:** `sl analyze`, `sl auth`, `sl check-analysis`, `sl sarif`
**REST API:** `https://app.shiftleft.io/api/v4`

sl auth --token "$SHIFTLEFT_ACCESS_TOKEN" --org "$SHIFTLEFT_ORG_ID"

# Run analysis
sl analyze --app "$APP_NAME" --java --wait --tag branch="$BRANCH" target/*.jar

# Export SARIF for archiving
sl sarif export --app "$APP_NAME" --report-file results.sarif

# Check build rules (will fail the pipeline if violations exist)
sl check-analysis --app "$APP_NAME" --v2

echo "Harness SAST and SCA scan passed successfully"
```

### Rotate API Tokens

```bash
# Create new token
NEW_TOKEN=$(curl -s -X POST \
  -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/tokens" \
  -d '{"name": "ci-token-2025-q2"}' \
  | jq -r '.response.access_token')

echo "New token created. Update CI secrets, then revoke the old token."

# After updating secrets, revoke old token
curl -X DELETE \
  -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
  "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/tokens/tok_old_id"
```

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/qwiet-analyzing`](../qwiet-analyzing/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/creating-pipelines`](../creating-pipelines/SKILL.md)
- [`/qwiet-managing-policies`](../qwiet-managing-policies/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/deploying-securely`](../deploying-securely/SKILL.md)
- [`/running-pipelines`](../running-pipelines/SKILL.md)

## Performance Notes

- Install the `sl` CLI once in a Docker image or cache layer rather than downloading it on every pipeline run.
- `sl analyze --wait` blocks the pipeline step. Set a step timeout (e.g., 20 minutes) in your CI platform to avoid hanging builds.
- SARIF export runs against cached data on the Harness SAST and SCA platform and adds minimal time (typically under 10 seconds).
- For monorepos, run parallel pipeline steps with different `--app` names for each service to maximize throughput.
- Webhook delivery includes automatic retries with exponential backoff for failed deliveries.

## Troubleshooting

| Symptom | Cause | Fix |
|---------|-------|-----|
| `sl: command not found` in CI | CLI not installed or not in PATH | Add install step: `curl https://cdn.shiftleft.io/download/sl >/usr/local/bin/sl && chmod +x /usr/local/bin/sl` |
| `Authentication failed` in pipeline | Secrets not injected into env | Verify secret names match in CI config; check token is not expired |
| SARIF upload to GitHub fails | SARIF file not generated | Ensure `sl sarif export` step runs (use `if: always()` in GitHub Actions) |
| Webhook not received | URL unreachable from Harness SAST and SCA | Verify the webhook URL is publicly accessible; check firewall rules |
| PR comments not appearing | GitHub token missing `repo` scope | Use a token with `repo` scope or the built-in `GITHUB_TOKEN` with `pull-requests: write` |
| Token creation returns 403 | Current token lacks admin scope | Use an admin-level token to create new tokens |
| Pipeline hangs indefinitely | `--wait` without timeout | Add `--analysis-timeout 20m` to `sl analyze` and a step timeout in CI |
| Jira issues not created | Integration not configured | Set up Jira connection in Harness SAST and SCA dashboard before using `--create-jira-issues` |
