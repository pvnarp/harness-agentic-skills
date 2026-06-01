# Harness SAST and SCA REST API reference

The REST API is the source of truth for programmatic queries. The `sl` CLI is a thin wrapper for the most common workflows; for everything else (listing apps, paginating findings, exporting reports), call the API directly.

> **Base URL:** `https://app.shiftleft.io/api/v4`
> **Auth:** `Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN`
> **Org scope:** Most endpoints are under `/orgs/$SHIFTLEFT_ORG_ID/...`

The hostname remains `shiftleft.io` post-rebrand  -  it's the platform's API hostname, not a UI hostname.

## Contents

- [Authentication](#authentication)
- [Endpoint catalog](#endpoint-catalog)
  - [Applications](#applications)
  - [Findings](#findings)
  - [Scans (versions)](#scans-versions)
  - [SBOM / SCA](#sbom-sca)
  - [Policies](#policies)
  - [Teams](#teams)
  - [Users](#users)
- [Response shape](#response-shape)
- [Pagination](#pagination)
- [Rate limits](#rate-limits)
- [Common queries](#common-queries)
  - [Count open findings by severity](#count-open-findings-by-severity)
  - [Find apps with critical CVEs](#find-apps-with-critical-cves)
  - [Mark a finding as fixed](#mark-a-finding-as-fixed)
- [Webhooks](#webhooks)
- [See also](#see-also)

## Authentication

Always pass the access token as a Bearer header:

```bash
curl -s -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
  "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/..."
```

Tokens are created in the SAST and SCA UI under **Account Settings → Access Tokens**. They're long JWTs starting with `eyJ`.

## Endpoint catalog

### Applications

```bash
# List all apps
GET /orgs/{orgId}/apps

# Get one app
GET /orgs/{orgId}/apps/{appName}

# Delete an app (and all its scans)
DELETE /orgs/{orgId}/apps/{appName}
```

Example:

```bash
curl -s -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
  "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/apps" \
  | jq '.response[] | {name, id, lastScanId}'
```

### Findings

```bash
# List findings for an app
GET /orgs/{orgId}/apps/{appName}/findings

# Filter by severity, type, status, version
GET /orgs/{orgId}/apps/{appName}/findings?severity=critical,high
GET /orgs/{orgId}/apps/{appName}/findings?type=secret
GET /orgs/{orgId}/apps/{appName}/findings?type=oss_vuln
GET /orgs/{orgId}/apps/{appName}/findings?status=open
GET /orgs/{orgId}/apps/{appName}/findings?version=<scan-id>

# Update a finding's status
PATCH /orgs/{orgId}/apps/{appName}/findings/{findingId}
Body: { "status": "fixed" | "ignore" | "3rdparty" | "unset" }

# Bulk modify by tag (mirrors `sl modify-findings`)
POST /orgs/{orgId}/apps/{appName}/findings/bulk
```

Common query params:

| Param | Values | Notes |
|-------|--------|-------|
| `severity` | `critical`, `high`, `medium`, `low`, `info` | Comma-separated |
| `type` | `vuln`, `secret`, `oss_vuln`, `compliance`, `extscan` | Comma-separated |
| `status` | `open`, `fixed`, `ignored`, `3rdparty` | Default returns all |
| `version` | scan ID | Filter to one scan |
| `category` | OWASP category | Filter by category |

Example: top-priority findings for a CI gate:

```bash
curl -s -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
  "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/apps/$APP/findings?severity=critical,high&status=open" \
  | jq '.response.findings[] | {title, severity, file: .dataflow.source.file, line: .dataflow.source.line}'
```

### Scans (versions)

```bash
# List scans for an app
GET /orgs/{orgId}/apps/{appName}/versions

# Get a specific scan
GET /orgs/{orgId}/apps/{appName}/versions/{scanId}

# Compare two scans (delta)
GET /orgs/{orgId}/apps/{appName}/versions/{baseScanId}/delta?target={targetScanId}
```

### SBOM / SCA

```bash
# Download SBOM for a scan
GET /orgs/{orgId}/apps/{appName}/versions/{scanId}/sbom

# OSS dependencies for an app
GET /orgs/{orgId}/apps/{appName}/oss-dependencies
```

### Policies

```bash
# List policies
GET /orgs/{orgId}/policies

# Get a specific policy
GET /orgs/{orgId}/policies/{policyId}

# Default policy assignments
GET /orgs/{orgId}/policy-assignments
```

For pushing / pulling policies, prefer the `sl policy` CLI commands (which call this API under the hood).

### Teams

```bash
GET /orgs/{orgId}/teams
GET /orgs/{orgId}/teams/{teamId}
```

### Users

```bash
GET /orgs/{orgId}/users
GET /orgs/{orgId}/users/{userId}
```

## Response shape

Most list endpoints return:

```json
{
  "ok": true,
  "response": {
    "items": [...],
    "total": 42,
    "page": 0,
    "page_size": 100
  }
}
```

Single-item endpoints typically return:

```json
{
  "ok": true,
  "response": { ... }
}
```

Errors:

```json
{
  "ok": false,
  "error": "Description",
  "code": "ERROR_CODE"
}
```

## Pagination

Most list endpoints accept `page` (0-indexed) and `page_size` (default 100, max 200). Always paginate when listing  -  totals can be large.

```bash
PAGE=0
while : ; do
  resp=$(curl -s -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
    "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/apps/$APP/findings?page=$PAGE&page_size=200")
  count=$(echo "$resp" | jq '.response.findings | length')
  [ "$count" -eq 0 ] && break
  echo "$resp" | jq '.response.findings[]'
  PAGE=$((PAGE+1))
done
```

## Rate limits

The platform applies per-org rate limits (typical: 60 requests/minute on read endpoints, lower on write). Handle 429 responses with exponential backoff.

## Common queries

### Count open findings by severity

```bash
curl -s -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
  "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/apps/$APP/findings?status=open" \
  | jq '.response.findings | group_by(.severity) | map({severity: .[0].severity, count: length})'
```

### Find apps with critical CVEs

```bash
for app in $(curl -s -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
    "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/apps" | jq -r '.response[].name'); do
  count=$(curl -s -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
    "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/apps/$app/findings?type=oss_vuln&severity=critical&status=open" \
    | jq '.response.findings | length')
  [ "$count" -gt 0 ] && echo "$app: $count critical CVEs"
done
```

### Mark a finding as fixed

```bash
curl -s -X PATCH -H "Authorization: Bearer $SHIFTLEFT_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"status":"fixed"}' \
  "https://app.shiftleft.io/api/v4/orgs/$SHIFTLEFT_ORG_ID/apps/$APP/findings/$FINDING_ID"
```

## Webhooks

The platform supports webhooks for scan-completed and finding-created events. Configure in **Account Settings → Integrations → Webhooks** (UI only; no public CLI/API for managing webhooks today).

## See also

- `sl-cli-reference.md`  -  CLI surface
- `build-rules-yaml.md`  -  `shiftleft.yml` schema
- `sarif-output-shape.md`  -  SARIF export format
- `harness-sast-sca-rebrand-faq.md`  -  why the API hostname is still `shiftleft.io`
