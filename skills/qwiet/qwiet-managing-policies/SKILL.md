---
name: qwiet-managing-policies
description: >-
  Create, manage, and assign custom Harness SAST and SCA security policies (formerly Qwiet AI / ShiftLeft) using the sl CLI.
  Use this skill when asked to define security gates, create build rules,
  push or pull policies, validate policy files, or assign policies to projects.
  Trigger phrases include "create qwiet policy", "manage build rules",
  "set security policy", "configure shiftleft.yml", "assign policy to app",
  "validate policy", or "custom security gates".
metadata:
  author: Harness
  version: 1.0.0
  tool: sl-cli
license: Apache-2.0
compatibility: Requires the `sl` CLI for Harness SAST and SCA (formerly Qwiet AI / ShiftLeft) and a valid `sl auth` session
---

> **Branding note.** This skill drives the `sl` CLI. The product is now **Harness SAST and SCA** (formerly Qwiet AI / ShiftLeft). The CLI binary `sl` and REST base URL `https://app.shiftleft.io/api/v4` remain unchanged.

## Instructions

You are an AI assistant that manages Harness SAST and SCA security policies. Policies define pass/fail criteria for scans and are enforced by `sl check-analysis --v2`. Follow these steps.

### Step 1: Understand Policy Types

Harness SAST and SCA has two policy mechanisms:

1. **Platform policies**: Managed via `sl policy` commands, stored on the Harness SAST and SCA platform, referenced by label and tag.
2. **Build rules (shiftleft.yml)**: A YAML file in the repo root that defines inline pass/fail rules evaluated by `sl check-analysis --v2`.

Most teams use `shiftleft.yml` for repository-level control. Platform policies are for organization-wide standards.

### Step 2: Create a shiftleft.yml Build Rules File

Create or edit `shiftleft.yml` in the repository root. The structure is:

```yaml
build_rules:
  - id: no-critical-vulns
    languages:
      - java
      - javascript
    severity:
      - critical
    type:
      - vuln
    threshold: 0
    title: "No critical vulnerabilities allowed"

  - id: limit-high-vulns
    languages:
      - java
    severity:
      - high
    type:
      - vuln
    threshold: 5
    title: "At most 5 high-severity vulnerabilities"

  - id: no-hardcoded-secrets
    languages:
      - java
      - python
      - javascript
      - go
    type:
      - secret
    threshold: 0
    title: "No hardcoded secrets"

  - id: no-critical-oss
    languages:
      - java
      - javascript
    severity:
      - critical
    type:
      - oss_vuln
    threshold: 0
    title: "No critical OSS vulnerabilities"
```

#### Build Rule Fields

| Field | Required | Description |
|-------|----------|-------------|
| `id` | Yes | Unique identifier for the rule (alphanumeric with hyphens) |
| `languages` | Yes | List of languages this rule applies to |
| `severity` | No | Filter by severity: `critical`, `high`, `medium`, `low`, `info` |
| `type` | Yes | Finding type: `vuln`, `secret`, `oss_vuln` |
| `threshold` | Yes | Maximum allowed findings before the rule fails (0 = zero tolerance) |
| `title` | No | Human-readable description shown in reports |
| `owasp_category` | No | Filter by OWASP category (e.g., `a01-broken-access-control`) |
| `tags` | No | Filter by custom tags assigned to findings |

### Step 3: Platform Policy Management

#### Create a Default Policy

Generate a starter policy file:

```bash
sl policy create default my-policy.policy
```

Or create a policy without the default dictionary of known-vulnerable patterns:

```bash
sl policy create no-dictionary my-policy.policy
```

#### Validate a Policy

Check a policy file for syntax errors before pushing:

```bash
sl policy validate my-policy.policy
```

#### Push a Policy to the Platform

Upload a policy with a label and optional tag:

```bash
sl policy push my-org-policy:v1 my-policy.policy
```

The format is `<label>:<tag>`. If no tag is specified, `latest` is used:

```bash
sl policy push my-org-policy my-policy.policy
```

#### Pull a Policy

Download an existing policy for review or modification:

```bash
sl policy pull my-org-policy:v1
```

#### View Policy Information

```bash
sl policy info my-org-policy:v1
```

To list public policies:

```bash
sl policy info --public
```

### Step 4: Assign Policies to Projects

#### List Current Assignments

```bash
sl policy assignment list
```

#### Assign a Policy to a Specific Project

```bash
sl policy assignment set my-org-policy:v1 --project my-backend-app
```

Without `--project`, the policy becomes the organization default.

#### Remove a Policy Assignment

```bash
sl policy assignment remove --project my-backend-app
```

### Step 5: Test the Policy

After creating or updating policies, run a scan and check the results:

```bash
sl analyze --app my-backend-app --java --wait target/app.jar
sl check-analysis --app my-backend-app --v2
```

The exit code reflects whether the policy passed (0) or failed (non-zero).

## Examples

### Strict Zero-Tolerance Policy for Production Apps

```yaml
# shiftleft.yml
## What this skill uses

**CLI:** `sl analyze`, `sl check-analysis`, `sl policy`
**REST API:** `https://app.shiftleft.io/api/v4`

build_rules:
  - id: zero-critical
    languages: [java, go, javascript, python]
    severity: [critical]
    type: [vuln, oss_vuln]
    threshold: 0
    title: "Block all critical vulnerabilities"

  - id: zero-high
    languages: [java, go, javascript, python]
    severity: [high]
    type: [vuln]
    threshold: 0
    title: "Block all high-severity SAST findings"

  - id: zero-secrets
    languages: [java, go, javascript, python]
    type: [secret]
    threshold: 0
    title: "Block all hardcoded secrets"
```

### Gradual Adoption Policy (Allow Some Existing Debt)

```yaml
# shiftleft.yml
build_rules:
  - id: limit-critical
    languages: [java]
    severity: [critical]
    type: [vuln]
    threshold: 0
    title: "No new critical vulnerabilities"

  - id: limit-high
    languages: [java]
    severity: [high]
    type: [vuln]
    threshold: 10
    title: "Allow up to 10 high-severity findings during migration"
```

### Push and Assign an Organization-Wide Policy

```bash
# Create the policy
sl policy create default org-baseline.policy

# Validate
sl policy validate org-baseline.policy

# Push with version tag
sl policy push org-baseline:v2 org-baseline.policy

# Assign as org default
sl policy assignment set org-baseline:v2

# Assign stricter policy to a specific critical app
sl policy push org-strict:v1 strict.policy
sl policy assignment set org-strict:v1 --project payments-api
```

### OWASP-Category-Specific Rule

```yaml
build_rules:
  - id: no-injection
    languages: [java, python]
    owasp_category: a03-injection
    type: [vuln]
    threshold: 0
    title: "Zero tolerance for injection vulnerabilities"
```

## Related skills

**Composes with** (skills commonly invoked together):
- [`/qwiet-analyzing`](../qwiet-analyzing/SKILL.md)
- [`/qwiet-reviewing-findings`](../qwiet-reviewing-findings/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/qwiet-integrating`](../qwiet-integrating/SKILL.md)

## Performance Notes

- `shiftleft.yml` build rules are evaluated locally by `sl check-analysis --v2` and require no network round-trip to the platform for rule evaluation.
- Platform policies are cached locally after the first pull. Subsequent `sl check-analysis` runs reuse the cache unless the policy version changes.
- Keep the number of build rules reasonable (under 20). Each rule is evaluated independently against the full finding set.
- Use specific `languages` filters to avoid evaluating rules against irrelevant scan results.

## Troubleshooting

| Symptom | Cause | Fix |
|---------|-------|-----|
| `sl check-analysis --v2` ignores shiftleft.yml | File not at repo root or malformed YAML | Ensure `shiftleft.yml` is in the working directory; run `yamllint` to validate |
| `Policy validation failed` | Syntax errors in the policy file | Run `sl policy validate <file>` and fix reported errors |
| `Policy not found` | Wrong label or tag | Run `sl policy info` to list available policies |
| Rule never triggers | Language mismatch between rule and scan | Ensure `languages` in the rule matches the `--<lang>` flag used in `sl analyze` |
| `Assignment failed` | Project name does not match an existing app | Verify app name with `sl policy assignment list` or REST API |
| Policy passes unexpectedly | Threshold too high or severity filter too narrow | Review the rule's `threshold`, `severity`, and `type` fields |
