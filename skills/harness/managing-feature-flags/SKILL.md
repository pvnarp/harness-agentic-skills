---
name: managing-feature-flags
description: >-
 Manage Harness FME (Split.io) feature flags via MCP. List flags by workspace with name/tag/rollout
 filters, get flag metadata, create flags, update description/tags/rollout-status, kill or restore
 flags in a specific environment, archive or unarchive flags, and delete flags. Also manage
 rule-based segments. Use when asked to create a feature flag, kill switch, enable/disable a
 feature in an environment, manage rollouts, archive a flag, or work with rule-based segments.
 Trigger phrases: feature flag, FME, Split.io, kill flag, restore flag, archive flag, rollout
 status, rule-based segment, segment definition.
metadata:
 author: Harness
 version: 2.0.0
 mcp-server: harness/mcp-server
license: Apache-2.0
compatibility: Requires Harness MCP server (harness/mcp-server, formerly harness-mcp-v2)
---

# Manage Feature Flags (FME)

## What this skill uses

**Harness MCP tools:** `harness:harness_create`, `harness:harness_delete`, `harness:harness_describe`, `harness:harness_execute`, `harness:harness_get`, `harness:harness_list`, `harness:harness_update`
**Resource types:** `fme_environment`, `fme_feature_flag`, `fme_feature_flag_definition`, `fme_rollout_status`, `fme_workspace`
**References:** [`references/fme-workflow.md`](references/fme-workflow.md)

> **See also:** [`references/fme-workflow.md`](references/fme-workflow.md) - FME workflow walkthrough (lifecycle state machine, identifier convention, decision tree).

Harness Feature Flags now run on the Split.io API surface (FME - Feature Management & Experimentation). All operations are scoped to an FME **workspace**, not an org/project. The lifecycle for flag toggles is `kill` (turn off in an env) → `restore` (turn back on); `archive`/`unarchive` is a workspace-level state.

> **Identifier convention:** flags are addressed by `workspace_id` + `feature_flag_name`. Discover workspace IDs via `fme_workspace`, environment IDs via `fme_environment`, and rollout status IDs via `fme_rollout_status`.

## Instructions

### Step 1: Resolve workspace and environment

```
Call MCP tool: harness:harness_list
Parameters:
 resource_type: "fme_workspace"
```

```
Call MCP tool: harness:harness_list
Parameters:
 resource_type: "fme_environment"
 params:
 workspace_id: "<workspace-uuid>"
```

(Optional) discover rollout status IDs for filtering or update:

```
Call MCP tool: harness:harness_list
Parameters:
 resource_type: "fme_rollout_status"
 params:
 workspace_id: "<workspace-uuid>"
```

### Step 2: List flags

Pagination uses `offset` + `size` (max 50, default 20).

```
Call MCP tool: harness:harness_list
Parameters:
 resource_type: "fme_feature_flag"
 filters:
 workspace_id: "<workspace-uuid>" # required
 name: "dark" # optional partial match
 tags: "billing" # optional
 rollout_status_id: "<rs-uuid>" # optional
 offset: 0
 size: 20
```

### Step 3: Get a flag

```
Call MCP tool: harness:harness_get
Parameters:
 resource_type: "fme_feature_flag"
 params:
 workspace_id: "<workspace-uuid>"
 feature_flag_name: "dark_mode"
```

### Step 4: Create a flag

Requires `workspace_id` + `traffic_type_id` (look up traffic types in the FME workspace).

```
Call MCP tool: harness:harness_create
Parameters:
 resource_type: "fme_feature_flag"
 params:
 workspace_id: "<workspace-uuid>"
 traffic_type_id: "<traffic-type-uuid>"
 body:
 name: "dark_mode"
 description: "Enable dark mode UI theme"
 tags: ["ui", "experiment"]
```

### Step 5: Define treatments and rules per environment

Treatments, defaultTreatment, and defaultRule live on the per-environment **definition**:

```
Call MCP tool: harness:harness_create
Parameters:
 resource_type: "fme_feature_flag_definition"
 params:
 workspace_id: "<workspace-uuid>"
 feature_flag_name: "dark_mode"
 environment_id: "<env-uuid>"
 body:
 treatments:
 - name: "on"
 - name: "off"
 defaultTreatment: "off"
 defaultRule:
 - treatment: "off"
 size: 100
```

Update an existing definition with `harness:harness_update` using the same params shape.

### Step 6: Kill / restore a flag in an environment

`kill` turns the flag off in a specific environment (acts as an emergency switch). `restore` re-enables it.

```
Call MCP tool: harness:harness_execute
Parameters:
 resource_type: "fme_feature_flag"
 action: "kill"
 params:
 workspace_id: "<workspace-uuid>"
 feature_flag_name: "dark_mode"
 environment_id: "<env-uuid>"
```

```
Call MCP tool: harness:harness_execute
Parameters:
 resource_type: "fme_feature_flag"
 action: "restore"
 params:
 workspace_id: "<workspace-uuid>"
 feature_flag_name: "dark_mode"
 environment_id: "<env-uuid>"
```

### Step 7: Update metadata (description, tags, rollout status)

Uses JSON Patch under the hood - provide the fields you want changed:

```
Call MCP tool: harness:harness_update
Parameters:
 resource_type: "fme_feature_flag"
 params:
 workspace_id: "<workspace-uuid>"
 feature_flag_name: "dark_mode"
 body:
 description: "Toggle dark mode for the new design system"
 tags: ["ui", "design-system"]
 rolloutStatus:
 id: "<rollout-status-uuid>"
```

### Step 8: Archive / unarchive

Archive (subject to OPA policy):

```
Call MCP tool: harness:harness_execute
Parameters:
 resource_type: "fme_feature_flag"
 action: "archive"
 params:
 workspace_id: "<workspace-uuid>"
 feature_flag_name: "dark_mode"
```

Unarchive (returns 409 if dependents exist):

```
Call MCP tool: harness:harness_execute
Parameters:
 resource_type: "fme_feature_flag"
 action: "unarchive"
 params:
 workspace_id: "<workspace-uuid>"
 feature_flag_name: "dark_mode"
```

### Step 9: Delete

```
Call MCP tool: harness:harness_delete
Parameters:
 resource_type: "fme_feature_flag"
 params:
 workspace_id: "<workspace-uuid>"
 feature_flag_name: "dark_mode"
```

## Rule-based segments

Segments group users for targeting. They live alongside flags in a workspace.

| Resource type | Operations |
|---------------|-----------|
| `fme_rule_based_segment` | list, get, create, delete |
| `fme_rule_based_segment_definition` | list, update, plus execute actions `enable`, `disable`, `change_request` |

Pattern mirrors flags - use `workspace_id` + segment name as identifiers.

## FME resource map (cheat sheet)

| Resource Type | Purpose |
|---------------|---------|
| `fme_workspace` | List workspaces |
| `fme_environment` | List environments in a workspace |
| `fme_feature_flag` | Flag CRUD + kill/restore/archive/unarchive |
| `fme_feature_flag_definition` | Per-environment treatments and rules |
| `fme_rollout_status` | Rollout status enum lookup |
| `fme_rule_based_segment` | Segment CRUD |
| `fme_rule_based_segment_definition` | Segment per-env definition + enable/disable + change-request approvals |

## Examples

- "Kill the dark_mode flag in production" → `harness:harness_execute fme_feature_flag action=kill` with environment_id
- "Restore dark_mode in production" → `harness:harness_execute fme_feature_flag action=restore`
- "Create a billing-flag in the platform workspace tagged 'billing'" → `harness:harness_create fme_feature_flag` with body.name and body.tags
- "Archive the legacy-search flag" → `harness:harness_execute fme_feature_flag action=archive`
- "Tag dark_mode with 'design-system'" → `harness:harness_update fme_feature_flag` with body.tags
- "Show all flags rolled out in the platform workspace" → `harness:harness_list fme_feature_flag` with filters.rollout_status_id

## Related skills

**Composes with** (skills commonly invoked together):
- [`/running-pipelines`](../running-pipelines/SKILL.md)
- [`/deploying-securely`](../deploying-securely/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/reporting-audit-events`](../reporting-audit-events/SKILL.md)

## Performance Notes

- List operations are paginated (`offset`/`size`, max 50).
- Resolve workspace and environment IDs once and cache - they're stable.
- Kill is an emergency switch; pair it with a runbook step that calls restore once the issue clears.

## Troubleshooting

- **"workspace_id required"** - every FME call needs `params.workspace_id`. Resolve via `harness:harness_list fme_workspace` first.
- **"traffic_type_id required" on create** - look up traffic types in the FME workspace and pass `params.traffic_type_id`.
- **Kill/restore returns 404** - verify the flag exists in that environment with `harness:harness_list fme_feature_flag_definition` filtered by `environment_id`.
- **Archive fails with 409** - OPA policy denied the action. Either remediate the policy violation or use `/creating-policies` to inspect/edit it.
- **Unarchive fails with 409** - flag has dependents. Resolve dependents first.
- **Schema check** - run `harness:harness_describe(resource_type='fme_feature_flag')` for the live schema if unsure.
