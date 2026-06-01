# `shiftleft.yml` build rules reference

`sl check-analysis` reads a build rules YAML (default `shiftleft.yml` in the repo root) and exits non-zero when a rule is violated. This is how you gate CI on Harness SAST and SCA findings.

## Contents

- [Schema](#schema)
  - [`type` / `finding_types` values](#type-findingtypes-values)
  - [Severity values](#severity-values)
  - [Language values](#language-values)
- [Common patterns](#common-patterns)
  - [Block any critical finding](#block-any-critical-finding)
  - [Zero hardcoded secrets](#zero-hardcoded-secrets)
  - [Block critical SCA CVEs (and warn on high)](#block-critical-sca-cves-and-warn-on-high)
  - [Cap total high findings](#cap-total-high-findings)
  - [Category-specific gate (OWASP)](#category-specific-gate-owasp)
  - [CVSS threshold](#cvss-threshold)
  - [Java-only stricter rule](#java-only-stricter-rule)
- [Delta builds (PR gates)](#delta-builds-pr-gates)
- [`on_failure: warn` vs `strict`](#onfailure-warn-vs-strict)
- [Testing locally](#testing-locally)
- [CI patterns](#ci-patterns)
  - [Harness CI](#harness-ci)
  - [GitHub Actions](#github-actions)
- [Validation](#validation)
- [Common mistakes](#common-mistakes)
- [See also](#see-also)

## Schema

```yaml
build_rules:
  - id: <unique-rule-id>
    languages: [<lang>, ...]            # filter by language; omit to match all
    type: [<finding-type>, ...]         # filter by finding type
    finding_types: [<type>, ...]        # alias for type
    severity: [<severity>, ...]         # filter by severity (case-insensitive)
    category: [<category>, ...]         # filter by OWASP category
    cvss: [{operator: ">=", value: 7.0}] # filter by CVSS score
    threshold: <int>                     # max allowed (rule fails when count > threshold)
    title: "<human-readable name>"
    description: "<longer description>"
    on_failure: <strict|warn>            # default strict (non-zero exit)
```

### `type` / `finding_types` values

| Value | Meaning |
|-------|---------|
| `vuln` | SAST vulnerabilities (taint flows) |
| `secret` | Hardcoded secrets |
| `oss_vuln` | SCA / dependency CVEs |
| `compliance` | Compliance / IaC misconfigs |
| `extscan` | External / runtime findings |

### Severity values

`critical`, `high`, `medium`, `low`, `info`. The `--v2` engine treats them as ordered; older engines treat as discrete.

### Language values

Used to scope a rule to specific languages. `java`, `csharp`, `python`, `javascript`, `typescript`, `go`, `ruby`, `php`, `kotlin`, `terraform`, `kubernetes`, `arm`, `serverless`.

## Common patterns

### Block any critical finding

```yaml
build_rules:
  - id: no-critical
    severity: [critical]
    threshold: 0
    title: "No critical findings allowed"
```

### Zero hardcoded secrets

```yaml
build_rules:
  - id: no-secrets
    languages: [java, python, javascript, typescript, go, ruby, php, kotlin, csharp]
    type: [secret]
    threshold: 0
    title: "No hardcoded secrets allowed"
```

### Block critical SCA CVEs (and warn on high)

```yaml
build_rules:
  - id: block-critical-cves
    type: [oss_vuln]
    severity: [critical]
    threshold: 0
    title: "Block critical CVEs"
  - id: warn-high-cves
    type: [oss_vuln]
    severity: [high]
    threshold: 5
    title: "Warn on high CVEs (max 5)"
    on_failure: warn
```

### Cap total high findings

```yaml
build_rules:
  - id: cap-high
    severity: [high]
    threshold: 10
    title: "Max 10 high findings"
```

### Category-specific gate (OWASP)

```yaml
build_rules:
  - id: no-injection
    category: [injection]
    severity: [critical, high]
    threshold: 0
    title: "No critical/high injection findings"
```

### CVSS threshold

```yaml
build_rules:
  - id: no-high-cvss
    type: [oss_vuln]
    cvss: [{operator: ">=", value: 8.0}]
    threshold: 0
    title: "No CVEs with CVSS >= 8.0"
```

### Java-only stricter rule

```yaml
build_rules:
  - id: java-strict-vuln
    languages: [java]
    type: [vuln]
    severity: [critical, high]
    threshold: 0
    title: "Zero critical/high SAST findings in Java code"
```

## Delta builds (PR gates)

Use `sl check-analysis --source <baseline-scan-id> --target <latest-scan-id>` and rules apply to the **delta** (newly introduced findings only). Useful for PR gates that allow legacy debt but block new issues:

```yaml
build_rules:
  - id: no-new-criticals
    severity: [critical, high]
    threshold: 0
    title: "No new critical/high findings in this PR"
```

The same `shiftleft.yml` works for delta builds  -  the engine just changes the input set.

## `on_failure: warn` vs `strict`

- `strict` (default): violation causes `sl check-analysis` to exit non-zero (fails CI).
- `warn`: violation prints a warning but exits 0.

Use `warn` for informational rules you're not yet ready to enforce.

## Testing locally

```bash
# Run the analysis
sl analyze --app my-app --java --wait .

# Check against rules without uploading to CI
sl check-analysis --app my-app --v2
echo "Exit code: $?"
```

## CI patterns

### Harness CI

```yaml
- step:
    name: SAST Gate
    type: Run
    spec:
      shell: Sh
      command: |
        sl analyze --app $APP_NAME --java --wait .
        sl check-analysis --app $APP_NAME --v2
```

### GitHub Actions

```yaml
- name: SAST Gate
  run: |
    sl analyze --app ${{ env.APP_NAME }} --java --wait .
    sl check-analysis --app ${{ env.APP_NAME }} --v2
  env:
    SHIFTLEFT_ACCESS_TOKEN: ${{ secrets.SHIFTLEFT_ACCESS_TOKEN }}
    SHIFTLEFT_ORG_ID: ${{ secrets.SHIFTLEFT_ORG_ID }}
```

## Validation

```bash
# Syntax check (without running an analysis)
sl ngsast validate shiftleft.yml
```

Or scaffold a default file:

```bash
sl ngsast default > shiftleft.yml
```

## Common mistakes

- **Missing `--v2`**  -  `sl check-analysis` without `--v2` uses the legacy engine which has different rule semantics. Always pass `--v2` for new pipelines.
- **`type` vs `finding_types`**  -  both work; pick one and be consistent within the file.
- **`severity: critical`** (string)  -  must be an array even for one value: `severity: [critical]`.
- **No threshold**  -  without `threshold`, the rule does nothing. Always include it.
- **Forgetting `on_failure` semantics**  -  default is `strict`. Override to `warn` for informational rules.

## See also

- `sl-cli-reference.md`  -  full CLI surface
- `rest-api-reference.md`  -  programmatic findings access
- `sarif-output-shape.md`  -  SARIF for GitHub Code Scanning integration
