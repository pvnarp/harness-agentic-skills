# Resource conventions

Rules for scoping, identifiers, parameters, and decoding common error messages from the Harness MCP. Skills point here instead of repeating these every time.

## Contents

- [Scope rules](#scope-rules)
  - [Common scope errors](#common-scope-errors)
- [Identifier conventions](#identifier-conventions)
- ["Missing required filter" error catalog](#missing-required-filter-error-catalog)
- [URL auto-extraction](#url-auto-extraction)
- [Compact vs verbose responses](#compact-vs-verbose-responses)
- [Pagination](#pagination)
- [Filter syntax](#filter-syntax)
- [See also](#see-also)

## Scope rules

Harness resources live at one of three scopes: **account**, **org**, or **project**. The MCP injects scope based on these signals:

- `resource_scope: "account"`  -  query at account level. Omits `org_id` / `project_id`.
- `resource_scope: "org"`  -  query at org level. Requires `org_id`. Omits `project_id`.
- `resource_scope: "project"`  -  query at project level. Requires both `org_id` and `project_id`.
- If `resource_scope` is omitted, the MCP picks the default scope for that resource type and uses `HARNESS_DEFAULT_ORG_ID` / `HARNESS_DEFAULT_PROJECT_ID` from your env.

A resource type's default scope is in `harness:harness_describe(resource_type='<type>')` under `scope`. Most resource types support multiple scopes (`supportedScopes`); some are scope-locked (e.g. `audit_event` is account, `sei_dora_metric` is project, `sei_team` is account).

### Common scope errors

| Error | What it means | Fix |
|-------|---------------|-----|
| `does not support account scope. Supported scopes: project` | You're at the wrong scope. | Pass `org_id` and `project_id`. |
| `Set HARNESS_ORG and HARNESS_PROJECT, or pass org_id and project_id on the tool call.` | No defaults set, no scope passed. | Either set the env vars or pass scope per call. |
| `HTTP 404 Not Found` on `eval_*` types at account scope | Eval resources live at project scope. | Pass org_id + project_id. |

## Identifier conventions

Most resource types use a **single primary identifier** (`pipeline.identifier`, `service.identifier`, `connector.identifier`, etc.) that you pass as `resource_id`.

Some need **nested identifiers** in `params`. Common ones:

| Resource type(s) | Required `params` |
|-------------------|-------------------|
| `pull_request`, `pr_*` | `repo_id`, `pr_number` |
| `branch`, `commit`, `file_content`, `tag`, `repo_rule` | `repo_id` |
| `artifact`, `artifact_version`, `artifact_file` | `registry_id` (and `artifact_id`, `version_id` for nested) |
| `eval_dataset_item` | `dataset_id` |
| `eval_metric_set_entry` | `set_id` |
| `eval_run_item` | `run_id` |
| `eval_suite_evaluation` | `suite_id` |
| `fme_*` | `workspace_id` (FME flags need workspace + name) |
| `chaos_*` | usually `experiment_id`, sometimes `experiment_run_id` |
| `database_*` | `dbschema_id` for instance/snapshot lookups |

## "Missing required filter" error catalog

The MCP's filter validation is strict. Many list operations require specific filters. Common errors:

| Resource | Required filter | Why |
|----------|----------------|-----|
| `trigger` | `filters.pipeline_id` | Triggers are scoped to a pipeline. |
| `infrastructure` | `filters.environment_id` (error message says "environment: null" but the real cause is missing `environment_id`) | Infrastructure lives inside an environment. |
| `pull_request`, `pr_*` | `params.repo_id`, sometimes `pr_number` | PRs are scoped to a repo. |
| `artifact_security` | `filters.source_id` | Drill from `scs_artifact_source` first. |
| `scs_compliance_result` | `filters.artifact_id` | Drill from `artifact_security` first. |
| `scs_bom_violation` | `filters.enforcement_id` | Drill from enforcement summary first. |
| `approval_instance` | `filters.execution_id` | Approvals are scoped to an execution. |
| `scs_artifact_component` | `filters.artifact_id` | Components live inside an artifact. |
| `eval_dataset_item` | `filters.dataset_id` | Items live inside a dataset. |
| `eval_run_item` | `filters.run_id` | Items belong to a run. |
| `eval_suite_evaluation` | `filters.suite_id` | Members belong to a suite. |
| `chaos_experiment` (filter by infra) | both `filters.environment_id` AND `filters.infra_id` | Backend ignores either alone. |
| `sei_dora_metric` | `team_ref_id`, `dateStart`, `dateEnd`, `granularity` | DORA metric needs full time and team scope. |

## URL auto-extraction

Every Harness MCP tool accepts `url`. Paste a UI URL and identifiers auto-extract:

```
harness:harness_get(url="https://app.harness.io/ng/account/<acct>/all/orgs/<org>/projects/<proj>/pipelines/<id>/pipeline-studio")
```

Works for:
- Pipelines, executions, services, environments, connectors, secrets, infrastructures, registries
- PRs (extracts `repo_id` + `pr_number`)
- Code repos, branches, commits
- IDP scorecards, GitOps applications, chaos experiments
- Audit events, security issues

Use it whenever the user pastes a UI link  -  saves you the parameter dance.

## Compact vs verbose responses

`harness:harness_list` defaults to `compact=true` (strips verbose metadata). For full payloads pass `compact=false`. Compact mode is usually what you want for human display.

## Pagination

Default `size=20`, max `size=100`. Page is 0-indexed. Always paginate when listing  -  don't assume the first page is everything. For some resources (cost data, audit events, executions), totals can be very large.

## Filter syntax

`harness:harness_list` accepts filters as:

```yaml
filters:
  search_term: "keyword"     # most resources
  type: "DOCKER"             # enum filters from listFilterFields
  tags: '{"env":"prod"}'     # tag filters as JSON string
```

Discover available filters per type via `harness:harness_describe(resource_type='<type>')` under `listFilterFields`.

## See also

- `mcp-tools-cheatsheet.md` - the 11 tools and when to reach for each
- `harness-schema-recipes.md` - YAML schema fetching for create/update bodies
