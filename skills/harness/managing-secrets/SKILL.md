---
name: managing-secrets
description: >-
  Browse Harness Secret metadata via MCP, and guide users to author or rotate secrets through the
  channels that actually support writes (Harness UI, Terraform, GitOps, pipeline secret references).
  Use when asked to create a secret, store credentials, manage API keys, set up SSH keys, configure
  WinRM credentials, rotate secrets, list secrets, look up which secret manager backs a value, or
  reference secrets in pipelines. Trigger phrases: create secret, secret text, secret file, SSH key,
  API key, password, credentials, secret manager, store secret, list secrets, find secret.
metadata:
  author: Harness
  version: 2.0.0
  mcp-server: harness/mcp-server
license: Apache-2.0
compatibility: Requires Harness MCP server (harness/mcp-server, formerly harness-mcp-v2)
---

# Create / Manage Secrets

> **Important.** The `secret` resource type in the Harness MCP is **read-only** today. `harness:harness_list` and `harness:harness_get` work and return metadata (the value is never returned). `harness:harness_create`, `harness:harness_update`, and `harness:harness_delete` are not exposed for secrets via MCP. To create or rotate secrets, use one of the alternate paths in [Authoring secrets](#authoring-secrets) below.

## What this skill uses

| Tool | Resource Type | Purpose |
|------|--------------|---------|
| `harness:harness_list` | `secret` | List existing secrets (metadata only) |
| `harness:harness_get` | `secret` | Get a single secret's metadata (no value) |
| `harness:harness_describe` | `secret` | Confirm the live operations and filter fields |

## Instructions

### Step 1: Discover what already exists

Filter by name, secret manager, scope, or tags. Use `include_all_secrets_accessible_at_scope=true` to also pull inherited org/account secrets when querying at project scope.

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "secret"
  org_id: "<org>"
  project_id: "<project>"
  filters:
    type: "SecretText"     # or SecretFile | SSHKey | WinRmCredentials
    secret_manager_identifiers: "harnessSecretManager"
    search_term: "api"
    include_all_secrets_accessible_at_scope: true
```

### Step 2: Get a single secret

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "secret"
  resource_id: "<secret_identifier>"
  org_id: "<org>"
  project_id: "<project>"
```

Returns: `identifier`, `name`, `type`, `secretManagerIdentifier`, scope info, tags. The actual secret value is **never** returned.

### Step 3: Pick the right scope

| Scope | Visibility | MCP parameters |
|-------|-----------|----------------|
| Project | Visible only within the project | `org_id` + `project_id` |
| Organization | Visible across all projects in the org | `org_id` only |
| Account | Visible across all orgs and projects | `resource_scope: "account"` (no org_id/project_id) |

### Authoring secrets

Pick one of these paths to actually create/update/delete a secret. The MCP read tools above let you verify each result.

#### Option A  -  Harness UI (easiest)

1. Account / Org / Project Settings -> Secrets.
2. New Secret -> pick type (Text / File / SSH Key / WinRM Credentials).
3. Reference an external secret manager (Vault / AWS SM / Azure KV / GCP SM) or use the built-in `harnessSecretManager`.

#### Option B  -  Terraform (`harness/harness` provider)

```hcl
resource "harness_platform_secret_text" "github_pat" {
  identifier              = "github_pat"
  name                    = "GitHub PAT"
  org_id                  = "default"
  project_id              = "platform"
  description             = "GitHub PAT for CI checks"
  tags                    = ["module:ci"]
  secret_manager_identifier = "harnessSecretManager"
  value_type              = "Inline"
  value                   = var.github_pat   # injected from a secret-aware source
}
```

For SSH keys and WinRM credentials, use `harness_platform_secret_sshkey` and `harness_platform_secret_winrm`.

#### Option C  -  GitOps / Harness Code (entity YAML)

Author the secret YAML in your Harness Code repo and reconcile via the platform's Git Experience. Example SecretText body (camelCase, NG convention):

```yaml
secret:
  type: SecretText
  name: github_pat
  identifier: github_pat
  description: GitHub PAT for CI checks
  orgIdentifier: default
  projectIdentifier: platform
  tags: {}
  spec:
    secretManagerIdentifier: harnessSecretManager
    valueType: Inline
    value: <+input>
```

#### Option D  -  Pipeline `Run` step (for rotation in CI)

Use a pipeline step that calls the platform secrets API directly with a PAT-scoped service account. This is the canonical path for automated rotation. Wrap the call in a feature flag or approval gate for production-tier secrets.

#### Option E  -  Built-in secret manager via the Harness API

If you need a programmatic create that doesn't require Terraform/UI, the platform exposes `POST /v1/secrets` (org/project-scoped) and `POST /v2/secrets` (account-scoped). These endpoints accept the same YAML body as Option C. They are not currently surfaced via MCP, so call them directly with the user's PAT.

## Referencing secrets in pipelines

```yaml
# Project scope: no prefix
<+secrets.getValue("github_pat")>

# Org scope: org. prefix
<+secrets.getValue("org.github_pat")>

# Account scope: account. prefix
<+secrets.getValue("account.github_pat")>
```

In connector configuration:

```yaml
connector:
  spec:
    authentication:
      spec:
        tokenRef: github_pat
```

In service / step variables:

```yaml
variables:
  - name: DB_PASSWORD
    type: Secret
    value: <+secrets.getValue("db_password")>
```

## Naming conventions

| Secret type | Pattern | Example |
|-------------|---------|---------|
| API keys | `{service}_api_key` | `github_api_key` |
| Passwords | `{system}_password` | `prod_db_password` |
| Tokens | `{provider}_token` | `slack_token` |
| SSH keys | `ssh_{purpose}` | `ssh_deploy_key` |
| Certificates | `{service}_cert` | `ssl_prod_cert` |

Identifier must match: `^[a-zA-Z_][0-9a-zA-Z_]{0,127}$`

## Examples

### "Show me all secrets in the payments project"

```
harness:harness_list resource_type=secret with org_id and project_id
```

### "Find any secret named 'github_pat'"

```
harness:harness_list resource_type=secret filters.search_term="github_pat" include_all_secrets_accessible_at_scope=true
```

### "Look up which secret manager backs db_password"

```
harness:harness_get resource_type=secret resource_id="db_password"  -  inspect spec.secretManagerIdentifier
```

### "Create a GitHub PAT secret at project scope"

Direct user to Option A (UI) or Option B (Terraform) above. Show the Terraform snippet inline if the project already uses Terraform; show the UI walkthrough otherwise.

### "Rotate the prod db password"

Use Option D (pipeline rotation) for automated rotation, or Option A (UI) for one-off.

## Related skills

**Composes with** (skills commonly invoked together):
- [`/managing-roles`](../managing-roles/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/creating-connectors`](../creating-connectors/SKILL.md)
- [`/creating-pipelines`](../creating-pipelines/SKILL.md)

## Performance Notes

- `harness:harness_list` is paginated; default page size 20, max 100.
- The `include_all_secrets_accessible_at_scope` filter pulls inherited secrets too  -  use it sparingly on large accounts.
- Never log secret values. The MCP doesn't return them, but pipeline `Run` steps that handle them must use `<+secrets.getValue(...)>` references, not literal strings.

## Troubleshooting

### Secret not accessible in pipeline

1. Check scope: project secrets have no prefix, org secrets need `org.`, account secrets need `account.`.
2. Verify the pipeline's project can see the secret's scope.
3. Confirm the user / service account running the pipeline has `core_secret_view` permission.

### External secret manager errors

1. Verify the secret manager connector is healthy (`harness:harness_get` on the connector + `harness:harness_diagnose` for connectors).
2. For Vault: include `#key` suffix for specific keys (e.g. `secret/data/prod/db#password`).
3. For AWS Secrets Manager: ensure IAM allows `secretsmanager:GetSecretValue`.
4. Delegate must have network access to the external secret manager.

### "Operation not supported" on harness:harness_create / update / delete

Expected  -  the MCP exposes secrets read-only. Use one of the authoring paths in [Authoring secrets](#authoring-secrets).

## Security best practices

- Prefer external secret managers (Vault, AWS SM) for production secrets.
- Scope secrets as narrowly as possible: project over org over account.
- Never output secret values in pipeline logs.
- Rotate secrets regularly and update references.
- Audit secret reads via the `/reporting-audit-events` skill.
