# SARIF output shape

`sl sarif export` produces SARIF v2.1 files for ingestion by GitHub Code Scanning, Azure DevOps, GitLab, and other tools that consume the OASIS SARIF standard.

## Contents

- [Generating SARIF](#generating-sarif)
- [Top-level structure](#top-level-structure)
- [Result shape](#result-shape)
- [Code flows](#code-flows)
- [Filtering SARIF post-export](#filtering-sarif-post-export)
  - [Critical/high only](#criticalhigh-only)
  - [Secrets only](#secrets-only)
  - [Group by rule](#group-by-rule)
- [GitHub Code Scanning integration](#github-code-scanning-integration)
- [Azure DevOps integration](#azure-devops-integration)
- [Common pitfalls](#common-pitfalls)
- [See also](#see-also)

## Generating SARIF

```bash
sl sarif export --app <name> --report-file results.sarif
sl sarif export --app <name> --report-file results.sarif --branch main
```

The resulting `results.sarif` is a single JSON file you can post-process or upload to a code-scanning ingestion endpoint.

## Top-level structure

```json
{
  "version": "2.1.0",
  "$schema": "https://json.schemastore.org/sarif-2.1.0.json",
  "runs": [
    {
      "tool": {
        "driver": {
          "name": "Harness SAST and SCA",
          "informationUri": "https://app.shiftleft.io",
          "rules": [
            {
              "id": "sql-injection",
              "name": "SQL Injection",
              "shortDescription": { "text": "..." },
              "fullDescription": { "text": "..." },
              "helpUri": "https://docs.shiftleft.io/...",
              "properties": {
                "tags": ["security", "owasp-top-10", "cwe-89"],
                "precision": "high"
              }
            }
          ]
        }
      },
      "results": [ ... ]
    }
  ]
}
```

`runs[0].tool.driver.rules[]` is the catalog of rules referenced by `results[]`. Each rule has a stable `id` you can map back to internal categories.

## Result shape

Each item in `runs[0].results[]`:

```json
{
  "ruleId": "sql-injection",
  "ruleIndex": 0,
  "level": "error",
  "message": { "text": "Unsanitized user input flows into a SQL query." },
  "locations": [
    {
      "physicalLocation": {
        "artifactLocation": { "uri": "src/handler/users.go" },
        "region": {
          "startLine": 42,
          "startColumn": 13,
          "endLine": 42,
          "endColumn": 56,
          "snippet": { "text": "db.Query(\"SELECT * FROM users WHERE id=\" + id)" }
        }
      }
    }
  ],
  "codeFlows": [ ... ],
  "properties": {
    "severity": "critical",
    "category": "injection",
    "cvss": 9.8,
    "type": "vuln"
  }
}
```

`level` mapping:

| SAST and SCA severity | SARIF level |
|------|-------------|
| `critical`, `high` | `error` |
| `medium` | `warning` |
| `low`, `info` | `note` |

`properties.type` distinguishes the finding kind: `vuln`, `secret`, `oss_vuln`, `compliance`, `extscan`.

## Code flows

For taint flow findings (SAST), `result.codeFlows[]` describes the source-to-sink path:

```json
"codeFlows": [
  {
    "threadFlows": [
      {
        "locations": [
          {
            "location": {
              "physicalLocation": {
                "artifactLocation": { "uri": "src/handler/users.go" },
                "region": { "startLine": 38 }
              },
              "message": { "text": "Source: user input from URL parameter" }
            }
          },
          {
            "location": {
              "physicalLocation": {
                "artifactLocation": { "uri": "src/handler/users.go" },
                "region": { "startLine": 42 }
              },
              "message": { "text": "Sink: SQL query construction" }
            }
          }
        ]
      }
    ]
  }
]
```

For secret findings, the location is the line where the secret was detected. For SCA findings, the location points at the dependency manifest line that pinned the vulnerable version.

## Filtering SARIF post-export

### Critical/high only

```bash
jq '.runs[0].results |= map(select(.properties.severity == "critical" or .properties.severity == "high"))' \
  results.sarif > results-filtered.sarif
```

### Secrets only

```bash
jq '.runs[0].results |= map(select(.properties.type == "secret"))' \
  results.sarif > secrets.sarif
```

### Group by rule

```bash
jq '.runs[0].results | group_by(.ruleId) | map({rule: .[0].ruleId, count: length})' \
  results.sarif
```

## GitHub Code Scanning integration

GitHub Actions auto-ingests SARIF v2.1 via `github/codeql-action/upload-sarif`. Pattern:

```yaml
- name: Run SAST and SCA
  run: sl analyze --app ${{ env.APP_NAME }} --java --wait .

- name: Export SARIF
  if: always()
  run: sl sarif export --app ${{ env.APP_NAME }} --report-file results.sarif

- name: Upload to GitHub Code Scanning
  if: always()
  uses: github/codeql-action/upload-sarif@v3
  with:
    sarif_file: results.sarif
    category: harness-sast-sca
```

`if: always()` ensures the SARIF upload happens even when `sl check-analysis` fails the build.

## Azure DevOps integration

Pipeline task pattern:

```yaml
- task: PublishCodeAnalysisLogs@1
  inputs:
    sarifFile: results.sarif
    artifactName: harness-sast-sca-results
```

ADO consumes SARIF via the SARIF SAST Scans Tab extension.

## Common pitfalls

- **Empty `results[]`**  -  either no findings, or the export ran before `--wait` completed. Make sure `sl analyze --wait` finished before exporting.
- **`ruleIndex` mismatches**  -  `ruleIndex` is per-run. If you concatenate multiple SARIF files manually, re-index. Better: keep one file per scan.
- **Truncated snippets**  -  SARIF caps the `snippet.text` at a reasonable length. If you need the full source line, look at the file at the indicated path.
- **Path mismatches**  -  paths in `artifactLocation.uri` are relative to the scan root. If your CI clones into `/workspace/src/...`, set `--vcs-prefix-correction` on `sl analyze` so URIs match the repo root.
- **`--report-file` vs stdout**  -  `sl sarif export` writes to a file; there's no `-` for stdout. Pipe with `cat` if you need stdout.

## See also

- `sl-cli-reference.md`  -  CLI surface
- `rest-api-reference.md`  -  REST endpoints (alternative path to the same data)
- `build-rules-yaml.md`  -  `shiftleft.yml` rules
