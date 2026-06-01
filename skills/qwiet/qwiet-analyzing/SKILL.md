---
name: qwiet-analyzing
description: >-
  Run Harness SAST and SCA SAST, SCA, secrets, and IaC analysis using the sl CLI.
  Use this skill when asked to scan a project for vulnerabilities, perform
  static analysis, check for open-source dependency risks, or detect secrets
  in source code. Trigger phrases include "run qwiet analysis", "scan with
  shiftleft", "sl analyze", "SAST scan", "SCA scan", "find vulnerabilities
  in code", or "analyze project security". The skill detects the project
  language, constructs the appropriate sl analyze command, and interprets
  the results.
metadata:
  author: Harness
  version: 1.0.0
  tool: sl-cli
license: Apache-2.0
compatibility: Requires the `sl` CLI for Harness SAST and SCA (formerly Qwiet AI / ShiftLeft) and a valid `sl auth` session
---

# Qwiet Analyze (Harness SAST and SCA)

> **Branding note.** This skill drives the `sl` CLI. The product is now **Harness SAST and SCA** (formerly Qwiet AI / ShiftLeft). The CLI binary `sl` and REST base URL `https://app.shiftleft.io/api/v4` remain unchanged.

## What this skill uses

**CLI:** `sl analyze`, `sl auth`, `sl check-analysis`
**REST API:** `https://app.shiftleft.io/api/v4`
**References:** [`references/sl-cli-reference.md`](../references/sl-cli-reference.md), [`references/build-rules-yaml.md`](../references/build-rules-yaml.md), [`references/rest-api-reference.md`](../references/rest-api-reference.md)

## Instructions

You are an AI assistant that runs Harness SAST and SCA static analysis using the `sl` CLI. Follow these steps precisely.

### Step 1: Verify Authentication

The `sl` CLI does not expose an `auth status` subcommand. Confirm credentials by checking that `~/.shiftleft/config.json` exists (it is written by `sl auth`):

```bash
if [ -f "$HOME/.shiftleft/config.json" ]; then
  echo "sl is authenticated"
else
  echo "Not authenticated. Run: sl auth --org <org-id> --token <access-token>"
  exit 1
fi
```

If the user prefers env-var-based auth, ensure both `SHIFTLEFT_ACCESS_TOKEN` and `SHIFTLEFT_ORG_ID` are set; the CLI honors them.

### Step 2: Detect Project Language

Inspect the repository root to determine the primary language. Use the following mapping:

| Indicator File         | Language Flag |
|------------------------|---------------|
| pom.xml, build.gradle  | --java        |
| *.csproj, *.sln        | --csharp      |
| go.mod, go.sum          | --go          |
| package.json (bundled)  | --js          |
| package.json (source)   | --jssrc       |
| requirements.txt, setup.py | --python  |
| Pipfile, pyproject.toml | --pythonsrc   |
| build.gradle.kts (Kotlin) | --kotlin   |
| composer.json           | --php         |
| Gemfile                 | --ruby        |
| *.tf                    | --terraform   |
| Makefile with gcc/clang | --c           |

If the project contains multiple languages, run separate `sl analyze` commands for each.

### Step 3: Determine the App Name

The `--app` flag is required and serves as the persistent identifier for this project in Harness SAST and SCA. Choose a name that is lowercase, alphanumeric with hyphens, and under 100 characters. Convention: `<org>-<repo>` or just `<repo>`.

### Step 4: Construct the Analyze Command

Build the command using the detected language and options:

```bash
sl analyze \
  --app <app-name> \
  --<language-flag> \
  --wait \
  --tag branch=$(git rev-parse --abbrev-ref HEAD) \
  <path-to-source-or-artifact>
```

For Java projects, point to the compiled artifact (JAR/WAR). For source-based languages (Go, JS, Python, etc.), point to the source directory (typically `.`).

#### Important Flags

- **`--wait`**: Blocks until analysis completes. Always use in CI or when the user needs results immediately.
- **`--analysis-timeout <duration>`**: Override the default 15-minute timeout. Use `30m` for large projects.
- **`--policy <ID>`**: Apply a specific security policy instead of the default.
- **`--team <name>`**: Assign the scan to a team for access control.
- **`--tag branch=<name>`**: Tag the scan with the branch name for delta analysis later.
- **`--remediation-config <file>`**: Apply a remediation configuration file.

#### SCA-Specific Options

To scan only open-source dependencies without running SAST:

```bash
sl analyze --app <app-name> --sca-only-upload --oss-recursive .
```

- **`--oss-recursive`**: Recursively discover dependency manifests.
- **`--oss-required`**: Fail if no dependency manifests are found.

#### Container SCA

Scan a container image for vulnerable dependencies:

```bash
sl analyze --app <app-name> --container <image:tag> --container-sca-only-upload
```

#### Secrets-Only Scanning

```bash
sl analyze --app <app-name> --secrets-only .
sl analyze --app <app-name> --local-secrets-only .
```

Use `--local-secrets-only` when results should not be uploaded to the Harness SAST and SCA platform.

#### Structured Output

To capture results as JSON for downstream processing:

```bash
sl analyze \
  --app <app-name> \
  --java \
  --wait \
  --structured-output \
  --structured-output-format JSON \
  --structured-output-file-path results.json \
  target/app.jar
```

### Step 5: Verify Results

After analysis completes, check the exit code. A non-zero exit indicates findings that violate the assigned policy. Then inspect results:

```bash
sl check-analysis --app <app-name> --v2
```

Or fetch the SARIF report:

```bash
sl sarif export --app <app-name> --report-file results.sarif
```

## Examples

### Full Java SAST Scan

```bash
sl analyze \
  --app myorg-backend \
  --java \
  --wait \
  --tag branch=main \
  --team platform-security \
  target/backend-1.0.0.jar
```

### JavaScript Source Scan with SCA

```bash
sl analyze \
  --app myorg-frontend \
  --jssrc \
  --wait \
  --oss-recursive \
  --tag branch=feature-xyz \
  .
```

### Go Project with Custom Policy and Timeout

```bash
sl analyze \
  --app myorg-api \
  --go \
  --wait \
  --policy custom-strict \
  --analysis-timeout 30m \
  .
```

### Python Source with Structured JSON Output

```bash
sl analyze \
  --app myorg-ml-service \
  --pythonsrc \
  --wait \
  --structured-output \
  --structured-output-format JSON \
  --structured-output-file-path scan-results.json \
  .
```

## Related skills

**Composes with** (skills commonly invoked together):
- [`/qwiet-managing-policies`](../qwiet-managing-policies/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/qwiet-reviewing-findings`](../qwiet-reviewing-findings/SKILL.md)
- [`/qwiet-integrating`](../qwiet-integrating/SKILL.md)
- [`/deploying-securely`](../deploying-securely/SKILL.md)

## Performance Notes

- Java analysis requires compiled bytecode (JAR/WAR/EAR). Ensure `mvn package` or `gradle build` has run first.
- The default timeout of 15 minutes is sufficient for most projects under 500K lines of code. Increase with `--analysis-timeout` for larger codebases.
- `--wait` is essential for CI pipelines; without it, `sl analyze` submits the scan and exits immediately.
- SCA scanning (`--oss-recursive`) adds minimal overhead and is recommended for all scans.
- For monorepos, run separate `sl analyze` commands per service with distinct `--app` names.
- Parallel scans of different apps are supported; parallel scans of the same app are not.

## Troubleshooting

| Symptom | Cause | Fix |
|---------|-------|-----|
| `sl: command not found` | CLI not installed | Install from https://docs.shiftleft.io/ngsast/getting-started |
| `Authentication failed` | Missing or expired token | Set `SHIFTLEFT_ACCESS_TOKEN` and `SHIFTLEFT_ORG_ID`, or run `sl auth` |
| `Analysis timed out` | Project too large for default timeout | Add `--analysis-timeout 30m` or `--analysis-timeout 1h` |
| `No supported files found` | Wrong language flag or empty source path | Verify the language flag matches the project; check the source path |
| Exit code 2 | Policy violations found | This is expected behavior; review findings with `sl check-analysis` |
| `App name too long` | App name exceeds 100 characters | Shorten the `--app` value |
| Java scan shows no findings | Pointing at source instead of bytecode | Run `mvn package` first, then point to the JAR file |
