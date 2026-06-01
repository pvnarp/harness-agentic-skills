# FME workflow reference

Visual flow + state machine for FME (Split.io) feature flag operations through the Harness MCP. Use as a quick reference when guiding users through flag lifecycle decisions.

## Contents

- [Resource hierarchy](#resource-hierarchy)
- [Identifier convention](#identifier-convention)
- [Lifecycle state machine](#lifecycle-state-machine)
- [Operation map](#operation-map)
- [Decision tree for flag changes](#decision-tree-for-flag-changes)
- [Required body shapes (canonical)](#required-body-shapes-canonical)
  - [Create flag](#create-flag)
  - [Set treatments + default rule per environment](#set-treatments-default-rule-per-environment)
  - [Kill / restore (emergency switch)](#kill-restore-emergency-switch)
  - [Archive / unarchive (workspace state)](#archive-unarchive-workspace-state)
  - [Update metadata](#update-metadata)
- [Common errors and what they mean](#common-errors-and-what-they-mean)
- [Rule-based segments](#rule-based-segments)
- [Discovery flow (typical session)](#discovery-flow-typical-session)
- [See also](#see-also)

## Resource hierarchy

```
fme_workspace (scope all FME work to one of these)
  ├── fme_environment           (per-env contexts: prod, staging, dev)
  ├── fme_rollout_status        (enum lookup for status filter)
  ├── fme_feature_flag          (the flag itself - workspace-scoped)
  │     └── fme_feature_flag_definition  (per-environment treatments + rules)
  ├── fme_rule_based_segment    (segments for targeting)
  │     └── fme_rule_based_segment_definition  (per-environment segment behavior)
```

## Identifier convention

Every FME call needs `params.workspace_id`. Most flag operations also need `feature_flag_name` (not a UUID  -  the literal flag name). Per-environment operations add `environment_id`.

## Lifecycle state machine

```
                    ┌─────────────┐
                    │   created   │  ◀─── harness:harness_create fme_feature_flag
                    └──────┬──────┘
                           │
           harness:harness_create  │  fme_feature_flag_definition
            (per env)      │
                           ▼
                    ┌─────────────┐         ┌─────────────┐
                    │   active    │◀───────▶│   killed    │
                    │  (in env)   │         │  (in env)   │
                    └──────┬──────┘         └──────┬──────┘
                           │                       │
                           │  harness:harness_execute kill │
                           │ ◀─────────────────────┤
                           │                       │
                           │  harness:harness_execute      │
                           │     restore           │
                           │ ─────────────────────▶│
                           │
       harness:harness_execute     │
          archive          ▼
                    ┌─────────────┐
                    │  archived   │  ◀─── (workspace-level state, not env-level)
                    └──────┬──────┘
                           │
                           │  harness:harness_execute unarchive
                           ▼
                       (back to active)

                    ┌─────────────┐
                    │   deleted   │  ◀─── harness:harness_delete (terminal)
                    └─────────────┘
```

## Operation map

| Operation | Tool call | Scope of effect |
|-----------|-----------|-----------------|
| Create flag | `harness:harness_create fme_feature_flag` | Workspace-wide |
| Update metadata (description/tags/rolloutStatus) | `harness:harness_update fme_feature_flag` | Workspace-wide |
| Set treatments + rules in env | `harness:harness_create fme_feature_flag_definition` | Per environment |
| Kill flag in env (emergency switch) | `harness:harness_execute fme_feature_flag action=kill` | Per environment |
| Restore killed flag in env | `harness:harness_execute fme_feature_flag action=restore` | Per environment |
| Archive flag (soft delete) | `harness:harness_execute fme_feature_flag action=archive` | Workspace-wide |
| Unarchive flag | `harness:harness_execute fme_feature_flag action=unarchive` | Workspace-wide |
| Hard delete | `harness:harness_delete fme_feature_flag` | Permanent |

## Decision tree for flag changes

```
User wants to disable a flag for safety
├── In one environment only?  ──▶ kill (emergency switch in that env)
└── Everywhere, semi-permanent? ──▶ archive (workspace-level)

User wants to remove a flag entirely
├── Has dependent objects (segments using it)?  ──▶ Resolve dependents first, then delete
└── Clean removal possible? ──▶ harness:harness_delete

User wants to change rollout %
└── ──▶ harness:harness_update fme_feature_flag_definition (per environment)

User wants to add new tags / change description
└── ──▶ harness:harness_update fme_feature_flag (workspace metadata)
```

## Required body shapes (canonical)

### Create flag

```yaml
params:
  workspace_id: <workspace-uuid>
  traffic_type_id: <traffic-type-uuid>
body:
  name: <flag-name>            # required
  description: <text>           # optional
  tags: [<tag>, <tag>]         # optional
```

### Set treatments + default rule per environment

```yaml
params:
  workspace_id: <workspace-uuid>
  feature_flag_name: <flag-name>
  environment_id: <env-uuid>
body:
  treatments:
    - { name: "on" }
    - { name: "off" }
  defaultTreatment: "off"
  defaultRule:
    - { treatment: "off", size: 100 }
```

### Kill / restore (emergency switch)

```yaml
params:
  workspace_id: <workspace-uuid>
  feature_flag_name: <flag-name>
  environment_id: <env-uuid>
body: {}      # no body required
```

### Archive / unarchive (workspace state)

```yaml
params:
  workspace_id: <workspace-uuid>
  feature_flag_name: <flag-name>
body: {}      # no body required
```

### Update metadata

```yaml
params:
  workspace_id: <workspace-uuid>
  feature_flag_name: <flag-name>
body:
  description: <new description>
  tags: [<tag1>, <tag2>]      # auto-wrapped to [{name: tag1}, ...] by the server
  rolloutStatus:
    id: <rollout-status-uuid>
```

## Common errors and what they mean

| Error | Likely cause | Fix |
|-------|--------------|-----|
| `workspace_id required` | Missing `params.workspace_id` | Resolve via `harness:harness_list fme_workspace` |
| `traffic_type_id required` on create | Missing `params.traffic_type_id` | Look up traffic types in the workspace |
| 404 on `kill`/`restore` | Flag not present in that environment | Check `fme_feature_flag_definition` first to confirm env binding |
| 409 on `archive` | OPA policy denied the action | Inspect / amend policy via `/creating-policies` |
| 409 on `unarchive` | Flag has dependent objects (segments) | Resolve dependents first |
| 409 on `delete` | Flag still has definitions in environments | Either delete each env definition first, or archive instead |

## Rule-based segments

Segments group users / sessions for shared targeting across multiple flags. They mirror the flag pattern:

```
fme_rule_based_segment (workspace-scoped)
  └── fme_rule_based_segment_definition (per-environment)
        ├── execute action: enable      (turn on segment in env)
        ├── execute action: disable     (turn off segment in env)
        └── execute action: change_request (submit change for approval)
```

Use a segment when the same user / session group is targeted by multiple flags, so you change membership in one place rather than per-flag.

## Discovery flow (typical session)

```
1. harness:harness_list fme_workspace                           # find the workspace
2. harness:harness_list fme_environment params.workspace_id=... # pick an env
3. harness:harness_list fme_feature_flag filters.workspace_id=. # browse flags
   (optional) filters.name="prefix"
   (optional) filters.tags="billing"
   (optional) filters.rollout_status_id=<uuid>
4. harness:harness_get fme_feature_flag                         # inspect one
5. (optional) harness:harness_list fme_feature_flag_definition  # see env-specific rules
```

## See also

- `/managing-feature-flags` skill  -  full lifecycle walkthrough
- Harness MCP `mcp-tools-cheatsheet.md`  -  generic tool reference
- Harness MCP `resource-conventions.md`  -  scope rules and identifier conventions
