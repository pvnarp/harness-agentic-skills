---
name: qwiet-scanning-secrets
description: >-
 Scan repositories for hardcoded secrets, API keys, and credentials using the Harness SAST and SCA
 CLI (sl, formerly Qwiet AI / ShiftLeft). Use this skill when asked to detect secrets in source
 code, run a fast local secrets check, gate CI on secret findings, or wire secret scanning into a
 pre-commit hook. Trigger phrases include "scan for secrets", "find hardcoded keys", "detect leaked
 credentials", "set up secret scanning hooks", "qwiet secrets scan", "sl secrets-only", or
 "prevent secret commits".
metadata:
 author: Harness
 version: 2.0.0
 tool: sl-cli
license: Apache-2.0
compatibility: Requires the `sl` CLI for Harness SAST and SCA (formerly Qwiet AI / ShiftLeft) and a valid `sl auth` session
---

> **Branding note.** This skill drives the `sl` CLI. The product is now **Harness SAST and SCA** (formerly Qwiet AI / ShiftLeft). The CLI binary `sl` and REST base URL `https://app.shiftleft.io/api/v4` remain unchanged.

## Instructions

You are an AI assistant that performs secrets scanning using the `sl` CLI. There are two real modes the CLI supports:

| Mode | Command | Use case |
|------|---------|----------|
| Standalone (uploaded) | `sl analyze --secrets-only <path>` | Scan a directory and upload results to the platform |
| Standalone (local) | `sl analyze --local-secrets-only <path>` | Scan locally without uploading - output to stdout only |
| Full SAST + secrets | `sl analyze --app <name> --<lang> <path>` | Secrets are included by default in any full SAST scan |

There is no `sl scm-secrets` subcommand and no first-party pre-commit hook installer. For SCM-wide discovery and per-repo pre-commit hooks, use the integration patterns in Step 4.

### Step 1: Verify authentication

```bash
[ -f "$HOME/.shiftleft/config.json" ] || { echo "Run: sl auth --org <org-id> --token <access-token>"; exit 1; }
```

### Step 2: Run a standalone secrets scan

#### Upload findings to the platform

```bash
sl analyze \
 --app <app-name> \
 --secrets-only \
 --wait \
 .
```

`--wait` blocks until scanning completes. Findings appear in the Harness SAST and SCA dashboard and are retrievable via the REST API.

#### Local-only scan (no upload)

```bash
sl analyze \
 --app <app-name> \
 --local-secrets-only \
 .
```

This prints findings to stdout and exits. No data leaves the local machine.

### Step 3: Secrets in a full SAST analysis

When you run a full `sl analyze` with a language flag, secrets scanning is included automatically:

```bash
sl analyze --app myapp --java --wait target/app.jar
```

The findings list will contain both SAST vulnerabilities and detected secrets. Filter by `type=secret` in the REST API or the SARIF output.

### Step 4: Pre-commit hook (DIY)

There is no `sl` subcommand that installs a hook. Wire one yourself:

`.git/hooks/pre-commit`:

```bash
#!/usr/bin/env bash
set -e
# Stage-only secrets scan: write staged files to a temp dir and scan it locally.
## What this skill uses

**CLI:** `sl analyze`, `sl auth`, `sl check-analysis`, `sl sarif`
**REST API:** `https://app.shiftleft.io/api/v4`

STAGED=$(git diff --cached --name-only --diff-filter=ACM)
[[ -z "$STAGED" ]] && exit 0
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
for f in $STAGED; do
 mkdir -p "$TMP/$(dirname "$f")"
 git show ":$f" > "$TMP/$f"
done
sl analyze --app pre-commit-check --local-secrets-only "$TMP"
```

Make it executable: `chmod +x .git/hooks/pre-commit`. Distribute via your team's dotfiles or a `pre-commit` framework hook config.

For higher-volume team rollouts, consider integrating a dedicated secret scanner (e.g., gitleaks, trufflehog) at the pre-commit layer and using `sl analyze --secrets-only` as the authoritative repo-level scan in CI.

### Step 5: SCM-wide discovery (CI orchestration)

There is no first-party multi-repo discovery command. Use one of these patterns:

1. **Harness CI pipeline** - fan out a stage that loops over repo URLs, clones each, and runs `sl analyze --secrets-only` per repo. Use `/qwiet-integrating` to wire this into a pipeline.
2. **GitHub/Bitbucket workflows** - schedule a workflow that runs `sl analyze --secrets-only` against each repo in your org.
3. **Local sweep** - bash loop:

```bash
for repo in $(cat repos.txt); do
 name=$(basename "$repo" .git)
 git clone --depth 1 "$repo" "/tmp/$name"
 sl analyze --app "$name" --secrets-only --wait "/tmp/$name"
done
```

### Step 6: Review secret findings

REST API:

```bash
curl -s -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
 "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/apps/<appID>/findings?type=secret" \
 | jq '.response.findings[] | {title, severity, file: .dataflow.source.file, line: .dataflow.source.line}'
```

Or via SARIF:

```bash
sl sarif export --app <app-name> --report-file secrets.sarif
cat secrets.sarif | jq '.runs[0].results[] | select(.ruleId | startswith("secret"))'
```

### Step 7: Enforce zero-secrets policy

Add a build rule in `shiftleft.yml` to fail CI on any secret finding:

```yaml
build_rules:
 - id: no-secrets
 languages: [java, python, javascript, go, ruby, php, kotlin, csharp]
 type:
 - secret
 threshold: 0
 title: "No hardcoded secrets allowed"
```

Then in CI:

```bash
sl analyze --app myapp --<lang> --wait .
sl check-analysis --app myapp --v2
```

`sl check-analysis` exits non-zero when a build rule is violated.

## Examples

### Quick local scan of current directory

```bash
sl analyze --app my-project --local-secrets-only .
```

Example output:

```
Secret detected: AWS Access Key (AKIA...) in src/config/aws.js:14
Secret detected: Private RSA Key in deploy/keys/server.pem:1
2 secrets found.
```

### CI pipeline secrets gate

```bash
sl analyze --app ci-target --secrets-only --wait .
sl check-analysis --app ci-target --v2 || { echo "FAILED: secrets detected"; exit 1; }
```

### Combine secrets scan with SAST

```bash
sl analyze --app backend-api --java --wait target/api.jar
curl -s -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
 "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/apps/backend-api/findings?type=secret" \
 | jq '.response.findings | length'
```

### DIY pre-commit hook

See Step 4 above. Verify it triggers:

```bash
echo 'API_KEY="AKIAIOSFODNN7EXAMPLE"' > test-secret.txt
git add test-secret.txt
git commit -m "test"
# Expected: commit blocked by the local hook with secret detection output
```

## Related skills

**Composes with** (skills commonly invoked together):
- [`/qwiet-analyzing`](../qwiet-analyzing/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/qwiet-reviewing-findings`](../qwiet-reviewing-findings/SKILL.md)
- [`/qwiet-integrating`](../qwiet-integrating/SKILL.md)

## Performance Notes

- `--local-secrets-only` is the fastest mode - no upload, output direct to stdout. Use for developer workstation checks.
- `--secrets-only` with `--wait` typically completes in under 30 seconds for repositories under 100MB.
- DIY pre-commit hooks scan only staged files, so they add minimal latency.
- For large monorepos, scope the scan path to specific subdirectories rather than the repo root.

## Troubleshooting

| Symptom | Cause | Fix |
|---------|-------|-----|
| `sl: 'scm-secrets' is not a valid command` | The `sl scm-secrets` family does not exist | Use `sl analyze --secrets-only` or the DIY hook in Step 4 |
| Hook not triggering on commit | Hook not installed in `.git/hooks/` | Add the script from Step 4 and `chmod +x` it |
| False positives on test fixtures | Test data containing key-like patterns | Add patterns to `.shiftleft-secrets-ignore` or mark as ignored in the dashboard |
| `--local-secrets-only` shows no output | No secrets detected or wrong path | Verify the path contains source files; try a broader directory |
| Secrets found but `check-analysis` passes | No build rule for type `secret` | Add a `type: [secret]` rule to `shiftleft.yml` with `threshold: 0` |
| Pre-commit hook too slow | Scanning too many staged files | Ensure only relevant source files are staged; avoid staging large binaries |
