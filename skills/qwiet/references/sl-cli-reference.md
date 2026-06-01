# `sl` CLI reference

Authoritative command tree for the `sl` CLI (Harness SAST and SCA, formerly Qwiet AI / ShiftLeft). Pulled from `sl --help` on a real install. Online docs lag behind the binary post-rebrand, so this is the canonical reference.

> **CLI binary:** `sl` (unchanged across the rebrand)
> **Product name:** Harness SAST and SCA
> **Default config:** `$HOME/.shiftleft/config.json` (written by `sl auth`)
> **REST base URL:** `https://app.shiftleft.io/api/v4`

## Contents

- [Top-level commands](#top-level-commands)
- [Global options](#global-options)
- [`sl auth`](#sl-auth)
- [`sl analyze`](#sl-analyze)
  - [Language flags](#language-flags)
  - [Notable analyze flags](#notable-analyze-flags)
  - [`sl analyze` env vars](#sl-analyze-env-vars)
- [`sl check-analysis`](#sl-check-analysis)
- [`sl policy`](#sl-policy)
- [`sl finding`](#sl-finding)
- [`sl modify-findings`](#sl-modify-findings)
- [`sl ngsast`](#sl-ngsast)
- [`sl sarif`](#sl-sarif)
- [`sl check-environment`](#sl-check-environment)
- [`sl validate`](#sl-validate)
- [`sl subscription`](#sl-subscription)
- [`sl count-lines`](#sl-count-lines)
- [`sl ocular`](#sl-ocular)
- [`sl update`](#sl-update)
- [`sl licenses`](#sl-licenses)
- [What's NOT in the CLI](#whats-not-in-the-cli)
- [See also](#see-also)

## Top-level commands

| Command | Purpose |
|---------|---------|
| `analyze` | Run SAST / SCA / secrets / IaC analysis |
| `policy` | Manage custom security policies |
| `update` | Update CLI components |
| `auth` | Authenticate the CLI |
| `ocular` | Download Ocular (interactive code-property-graph explorer) and run it |
| `check-environment` | Verify the local environment supports analysis |
| `check-analysis` | Check a completed analysis against build rules (gate CI) |
| `ngsast` | Manage NG SAST config files |
| `modify-findings` | Update tags on findings matching a filter |
| `finding` | View / update individual finding status |
| `validate` | Troubleshoot the analysis pipeline |
| `subscription` | Manage subscriptions for the org |
| `count-lines` | Count lines of code in a project |
| `sarif` | Generate SARIF for GitHub Code Scanning |
| `licenses` | Print third-party licenses |
| `help`, `h` | Help |

## Global options

| Flag | Env var | Description |
|------|---------|-------------|
| `--verbose` | `SHIFTLEFT_VERBOSE` | More logging, retains temp files |
| `--sl-home <path>` | `SHIFTLEFT_HOME` | Config / artifact home (default `$HOME/.shiftleft`) |
| `--strict` | `SHIFTLEFT_STRICT` | Treat failures as errors and exit non-zero |
| `--no-auto-update` | `SHIFTLEFT_NO_AUTO_UPDATE` | Disable on-demand update checks |
| `--diagnostic` / `--no-diagnostic` | `SHIFTLEFT_DIAGNOSTIC` | Send / don't send diagnostic data |
| `--updates-download-timeout` | `SHIFTLEFT_UPDATES_DOWNLOAD_TIMEOUT` | Total update download timeout |
| `--updates-read-timeout` | `SHIFTLEFT_UPDATES_READ_TIMEOUT` | Update idle timeout |

## `sl auth`

```bash
sl auth --org <org-id> --token <access-token>
```

Writes `$HOME/.shiftleft/config.json`. **There is no `sl auth status` subcommand**  -  verify auth by checking that the config file exists:

```bash
[ -f "$HOME/.shiftleft/config.json" ] && echo "ok" || echo "run sl auth"
```

Or set env vars and skip the file:

```bash
export SHIFTLEFT_ACCESS_TOKEN="<token>"
export SHIFTLEFT_ORG_ID="<org-id>"
```

## `sl analyze`

The workhorse. Common invocations:

```bash
# Full SAST + SCA scan, language auto-detected, upload + wait
sl analyze --app <name> --wait .

# Single-language scans (mutually exclusive)
sl analyze --app <name> --java --wait target/app.jar
sl analyze --app <name> --csharp --wait .
sl analyze --app <name> --js --wait .
sl analyze --app <name> --go --wait .

# IaC scans
sl analyze --app <name> --terraform --wait .
sl analyze --app <name> --kubernetes --wait .
sl analyze --app <name> --arm --wait .              # Azure Resource Manager
sl analyze --app <name> --serverless --wait .       # Serverless Framework

# Secrets-only (faster, narrower)
sl analyze --app <name> --secrets-only --wait .
sl analyze --app <name> --local-secrets-only .      # No upload, output to stdout

# SCA-only (skip SAST)
sl analyze --app <name> --sca-only-upload --wait .

# Container SCA (image scan)
sl analyze --app <name> --container docker.io/myorg/myimage:tag

# With a custom policy
sl analyze --app <name> --policy <policy-id> --wait .

# Tag the run (for CI delta tracking)
sl analyze --app <name> --tag branch=main --tag commit=$GIT_SHA --wait .
```

### Language flags
`--java`, `--csharp`, `--js`, `--go`, `--terraform`, `--kubernetes`, `--arm`, `--serverless`. Plus deprecated `--dotnet` / `--dotnet-framework` (no-op).

### Notable analyze flags

| Flag | Purpose |
|------|---------|
| `--app <name>` | App identifier (required for upload) |
| `--team <name>` | Team context |
| `--policy <id>` | Custom policy to enforce |
| `--wait`, `-w` | Block until analysis completes |
| `--analysis-timeout <duration>` | Client-side wait timeout (default 15m) |
| `--cpg-generation-timeout <duration>` | CPG phase timeout (default 15m) |
| `--no-vcs-metadata` | Don't send git metadata (disables UI source linking) |
| `--git-remote-name <name>` | Git remote to use (default `origin`) |
| `--vcs-prefix-correction <orig=prefix>` | Rewrite source paths in UI links |
| `--cpg` | CPG mode |
| `--checkov` / `--dcheckov` | Use checkov instead of sast-scan / use checkov-in-docker |
| `--include-vendor-directories` | Don't exclude `node_modules`, `vendor/`, etc. |
| `--exclude-languages <lang>` | Skip a language during multilanguage detection |
| `--disable-multilanguage-analysis` | Pick the most prevalent language only |
| `--system-gitignore-root <path>` | Where to look for system-wide gitignore |
| `--oss-project-dir <path>` | OSS scan project root |
| `--oss-required` | Fail if SBOM generation fails |
| `--oss-recursive` | Recurse into subprojects |
| `--oss-subproject <name>` | Single subproject in a monorepo |
| `--bom-path <file>` | Use a pre-built SBOM file |
| `--pyproject-toml <file>` | Python dep resolution |
| `--force-bom-rebuild` | Re-build SBOM even if cached |
| `--container-bom-path <file>` | Pre-built container SBOM |
| `--container-sca-only-upload` | Skip SAST for container scans |
| `--secrets-only` | Only scan for secrets |
| `--local-secrets-only` | Local secrets scan, no upload |
| `--remediation-config <file>` | Vulnerability remediation config |
| `--keep-reports` | Keep temp dir with scan results |
| `--use-docker` | Force docker even if AppImage works |

### `sl analyze` env vars

| Env var | Equivalent flag |
|---------|-----------------|
| `SHIFTLEFT_APP` | `--app` |
| `SHIFTLEFT_LANG_JAVA` etc. | `--java`, etc. |
| `SHIFTLEFT_SECRETS_ONLY` | `--secrets-only` |
| `SHIFTLEFT_LOCAL_SECRETS_ONLY` | `--local-secrets-only` |
| `SHIFTLEFT_WAIT` | `--wait` |
| `SHIFTLEFT_CPG` | `--cpg` |
| `SHIFTLEFT_ANALYSIS_TIMEOUT` | `--analysis-timeout` |
| `SHIFTLEFT_OSS_PROJECT_DIR` | `--oss-project-dir` |
| `SHIFTLEFT_OSS_ABORT_ON_FAILURE` | `--oss-required` |
| `SHIFTLEFT_OSS_RECURSIVE` | `--oss-recursive` |
| `SHIFTLEFT_OSS_SUBPROJECT` | `--oss-subproject` |
| `SHIFTLEFT_CONTAINER_SCA` | `--container` |
| `SHIFTLEFT_SCAN_LANG_TERRAFORM` | `--terraform` |
| `SHIFTLEFT_SCAN_LANG_KUBERNETES` | `--kubernetes` |
| `SHIFTLEFT_SCAN_LANG_ARM` | `--arm` |
| `SHIFTLEFT_SCAN_LANG_SERVERLESS` | `--serverless` |
| `SHIFTLEFT_REMEDIATION_CONFIG` | `--remediation-config` |
| `QWIET_DISABLE_MULTI_LANGUAGE_ANALYSIS` | `--disable-multilanguage-analysis` |
| `QWIET_GITIGNORE_ROOT` | `--system-gitignore-root` |

(Note: most env vars use `SHIFTLEFT_` prefix; multilanguage and gitignore-root use `QWIET_` prefix  -  historical artifacts of the rebrand.)

## `sl check-analysis`

Gate CI on a completed analysis vs `shiftleft.yml` build rules.

```bash
sl check-analysis --app <name> --v2
sl check-analysis --app <name> --config shiftleft.yml --v2
sl check-analysis --app <name> --branch main --v2
sl check-analysis --app <name> --source <baseline-scan-id> --target <latest-scan-id> --v2
```

| Flag | Purpose |
|------|---------|
| `--app <name>` | App to check |
| `--branch <name>` | Branch context |
| `--config <file>` | Build rules YAML (default `shiftleft.yml`) |
| `--source <scan-id>` | Baseline scan for delta |
| `--target <scan-id>` | Latest scan for delta |
| `--template <file>` | Custom report template |
| `--no-build-rules` | Skip rules, just report |
| `--max-findings <n>` | Cap findings shown when `--no-build-rules` |
| `--v2` | Use v2 check engine (recommended) |

Exit code: 0 = pass, non-zero = build rule violation.

## `sl policy`

Manage custom security policies.

```bash
sl policy create --name <name>            # scaffold a new policy from default template
sl policy push -f <policy-file>           # upload a policy
sl policy pull --label <label> --tag <tag>   # download a policy
sl policy validate <policy-file>          # syntax + semantic validation
sl policy info <label>:<tag>              # metadata for a policy
sl policy assignment ...                  # default-policy assignments per org/project
```

## `sl finding`

```bash
sl finding status <FINDING_ID>                # read current status
sl finding status <FINDING_ID>=<STATUS>       # set status
```

Allowed status values:

| Status | Meaning |
|--------|---------|
| `fixed` | Finding has been fixed |
| `ignore` | Finding should be ignored |
| `3rdparty` | Finding is in third-party code |
| `unset` | Clear the status |

> **There is no `sl findings` (plural) top-level command.** To list / search findings, use the REST API at `https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/apps/<app>/findings` (see `rest-api-reference.md`).

## `sl modify-findings`

Bulk-update tags on findings matching a filter:

```bash
sl modify-findings --app <name> --filter <expr> --add-tag key=value
sl modify-findings --app <name> --filter <expr> --remove-tag key=value
```

## `sl ngsast`

NG SAST configuration:

```bash
sl ngsast default              # write a default config file
sl ngsast validate <file>      # validate a custom config
```

## `sl sarif`

```bash
sl sarif export --app <name> --report-file results.sarif
sl sarif export --app <name> --report-file results.sarif --branch main
```

For GitHub Code Scanning integration. Output is SARIF v2.1.

## `sl check-environment`

Verify the local environment can run analysis:

```bash
sl check-environment
```

Reports on disk space, JVM, network connectivity, etc.

## `sl validate`

Troubleshooting the analysis pipeline. Subcommands vary; run `sl validate --help` on the local install for the latest.

## `sl subscription`

Org-level subscription management. Mostly read-only inspection of plan / seats / usage.

## `sl count-lines`

```bash
sl count-lines <project-dir>
```

Useful for reporting LOC scanned without running a full analysis.

## `sl ocular`

Downloads Ocular (interactive CPG explorer) and runs it. Not in the typical CI flow; used for deep investigation of a generated CPG.

## `sl update`

```bash
sl update                         # update all components
sl update --component <name>      # specific component
```

## `sl licenses`

Prints third-party license info. Compliance / SCA reporting only.

## What's NOT in the CLI

If you've seen these in older docs, they don't exist:

- `sl auth status`  -  no status subcommand on `auth`
- `sl findings` (plural)  -  no top-level `findings` command; use `sl finding status` (singular) or the REST API
- `sl scm-secrets ...`  -  no SCM secrets family of commands

## See also

- `build-rules-yaml.md`  -  `shiftleft.yml` schema for `sl check-analysis`
- `rest-api-reference.md`  -  REST endpoints for findings, apps, scans
- `sarif-output-shape.md`  -  what `sl sarif export` produces
- `harness-sast-sca-rebrand-faq.md`  -  branding FAQ
