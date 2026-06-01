---
name: managing-templates
description: >-
  Full Harness template lifecycle via MCP - list, search, get, create, update, delete templates and
  track usage / references. Supports v0 templates (Step, Stage, Pipeline, StepGroup) and v1
  templates (unified). Mark configurable fields with `<+input>` for runtime inputs. Use when asked
  to create, list, find, update, or analyze templates - including impact analysis before changes,
  finding unused templates, and tracking version adoption. Trigger phrases: create template, manage
  template, step template, stage template, pipeline template, reusable step, template YAML,
  template usage, who uses template, template impact, unused template, template adoption.
metadata:
  author: Harness
  version: 1.0.0
  mcp-server: harness/mcp-server
license: Apache-2.0
compatibility: Requires Harness MCP server (harness/mcp-server, formerly harness-mcp-v2)
---

# Manage Templates

## What this skill uses

**Harness MCP tools:** `harness:harness_create`, `harness:harness_delete`, `harness:harness_get`, `harness:harness_list`, `harness:harness_schema`, `harness:harness_search`, `harness:harness_update`
**Resource types:** `template`

End-to-end template management - authoring, listing, updating, deleting, and tracking usage. Replaces the older `/create-template` and `/template-usage` skills, which both became thin wrappers over the same generic MCP calls.

## Schema discovery (do this first)

Before hand-rolling YAML, fetch the live schema. It is authoritative and saves field-name guessing:

- `harness:harness_schema(resource_type='template')` for v0 (Step / Stage / Pipeline / StepGroup)
- `harness:harness_schema(resource_type='template_v1')` for v1 (unified template format)
- Add `path='<dotted.section>'` to drill into a specific section
- Add `example_search='<keyword>'` to find a working example by keyword
- Add `example='<example-name>'` to fetch the full example YAML

For new templates, prefer `template_v1` unless an existing v0 catalog enforces otherwise.

## Resource types

| Resource type | Operations | Use it for |
|---------------|-----------|------------|
| `template` (v0) | list, get, create, update, delete | Step, Stage, Pipeline, StepGroup templates |
| `template_v1` | list, get, create, update, delete | Unified template format (recommended for new templates) |

## Instructions

### Step 1: Discover what already exists

Search across all scopes:

```
Call MCP tool: harness:harness_search
Parameters:
  query: "docker-build-push"
  resource_types: ["template"]
  max_per_type: 10
  compact: true
```

Or list at a specific scope:

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "template"
  org_id: "<org>"
  project_id: "<project>"
  search_term: "docker"
```

### Step 2: Read a template (with usage references)

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "template"
  resource_id: "<template_identifier>"
  org_id: "<org>"
  project_id: "<project>"
```

Returns the YAML, version history, and `referredEntities` - which pipelines and other templates reference this one.

### Step 3: Create a template

#### Step template (single step definition)

```yaml
template:
  name: Docker Build Push
  identifier: docker_build_push
  versionLabel: "1.0.0"
  type: Step
  orgIdentifier: <org>
  projectIdentifier: <project>
  spec:
    type: BuildAndPushDockerRegistry
    spec:
      connectorRef: <+input>
      repo: <+input>
      tags: <+input>
      dockerfile: Dockerfile
      context: .
    timeout: 15m
```

#### Stage template (deployment stage)

```yaml
template:
  name: K8s Deploy Stage
  identifier: k8s_deploy_stage
  versionLabel: "1.0.0"
  type: Stage
  spec:
    type: Deployment
    spec:
      deploymentType: Kubernetes
      service:
        serviceRef: <+input>
      environment:
        environmentRef: <+input>
        infrastructureDefinitions:
          - identifier: <+input>
      execution:
        steps:
          - step:
              identifier: rollout
              name: Rollout
              type: K8sRollingDeploy
              spec: { skipDryRun: false }
              timeout: 10m
        rollbackSteps:
          - step:
              identifier: rollback
              name: Rollback
              type: K8sRollingRollback
              spec: {}
              timeout: 10m
    failureStrategies:
      - onFailure:
          errors: [AllErrors]
          action: { type: StageRollback }
```

#### Pipeline template (full reusable CI/CD)

```yaml
template:
  name: Standard CI/CD
  identifier: standard_cicd
  versionLabel: "1.0.0"
  type: Pipeline
  spec:
    stages:
      - stage:
          identifier: build
          name: Build
          type: CI
          spec:
            cloneCodebase: true
            platform:
              os: Linux
              arch: Amd64
            runtime: { type: Cloud, spec: {} }
            execution:
              steps:
                - step:
                    identifier: build
                    name: Build
                    type: Run
                    spec:
                      shell: Bash
                      command: <+input>
```

#### StepGroup template (reusable group)

```yaml
template:
  name: Test Suite
  identifier: test_suite
  versionLabel: "1.0.0"
  type: StepGroup
  spec:
    steps:
      - step:
          identifier: unit_tests
          name: Unit Tests
          type: Run
          spec:
            shell: Bash
            command: <+input>
      - step:
          identifier: integration_tests
          name: Integration Tests
          type: Run
          spec:
            shell: Bash
            command: <+input>
```

#### Push to MCP

```
Call MCP tool: harness:harness_create
Parameters:
  resource_type: "template"
  org_id: "<org>"
  project_id: "<project>"
  body: <the template YAML above>
```

### Step 4: Update a template version

`versionLabel` must be unique per identifier. Bump it for any update.

```
Call MCP tool: harness:harness_update
Parameters:
  resource_type: "template"
  resource_id: "<template_identifier>"
  org_id: "<org>"
  project_id: "<project>"
  body: <updated template YAML with new versionLabel>
```

### Step 5: Delete

```
Call MCP tool: harness:harness_delete
Parameters:
  resource_type: "template"
  resource_id: "<template_identifier>"
  org_id: "<org>"
  project_id: "<project>"
```

### Step 6: Reference a template in a pipeline

```yaml
- stage:
    identifier: deploy
    name: Deploy
    template:
      templateRef: k8s_deploy_stage
      versionLabel: "1.0.0"
      templateInputs:
        type: Deployment
        spec:
          service:
            serviceRef: my_service
          environment:
            environmentRef: prod
```

## Runtime inputs (`<+input>`)

Mark any configurable field as `<+input>` so consumers provide values at use-time:

```yaml
spec:
  connectorRef: <+input>          # User selects connector
  repo: <+input>                   # User provides repo name
  tags:
    - <+input>                     # User provides tag
    - <+pipeline.sequenceId>       # Fixed expression
```

## Template scopes

| Scope | Visibility | Query parameters |
|-------|-----------|-----------------|
| Account | All orgs and projects | No org_id, no project_id |
| Organization | All projects in the org | org_id only |
| Project | Only within the project | org_id + project_id |

## Usage / impact analysis

The MCP doesn't expose a native "list referrers" operation. Track usage via the `referredEntities` field on `harness:harness_get` responses. For impact analysis before a breaking change:

1. `harness:harness_search query="<template name>" resource_types=["template"]` - find the template across scopes.
2. `harness:harness_get resource_type=template resource_id=<id>` - read `referredEntities`.
3. For each referrer, optionally `harness:harness_get` it to confirm.
4. Build a referrer report (see Examples).

## Examples

- "Create a Docker build/push step template" - generate Step template with `BuildAndPushDockerRegistry`, push via `harness:harness_create`
- "Make a reusable K8s deployment stage" - generate Stage template with `Deployment` type
- "Build a standard CI/CD pipeline template" - generate Pipeline template with CI + CD stages
- "Which pipelines use the docker-build-push template?" - `harness:harness_get` and inspect `referredEntities`
- "Impact analysis: I want to update k8s-deploy" - `harness:harness_get`, list referrers, summarize blast radius
- "Find unused templates in our account" - list all templates at account scope, `harness:harness_get` each, filter to those with empty `referredEntities`
- "Track version adoption of ci-stage" - `harness:harness_search`, then `harness:harness_get` each referring pipeline to see which `versionLabel` they pin

## Related skills

**Composes with** (skills commonly invoked together):
- [`/creating-pipelines`](../creating-pipelines/SKILL.md)
- [`/creating-pipelines-v1`](../creating-pipelines-v1/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/running-pipelines`](../running-pipelines/SKILL.md)
- [`/creating-policies`](../creating-policies/SKILL.md)

## Performance Notes

- Always bump `versionLabel` on update - same versionLabel returns `INVALID_VERSION`.
- Mark all configurable fields with `<+input>` to maximize reuse.
- For impact analysis, paginate the referrer list - account-level templates can have many.
- Test the new versionLabel in one pipeline before distributing.

## Troubleshooting

### Create / update errors
- `DUPLICATE_IDENTIFIER` - template exists; bump `versionLabel` and use `harness:harness_update` instead.
- `INVALID_VERSION` - `versionLabel` must be unique per identifier.
- Identifier pattern: `^[a-zA-Z_][0-9a-zA-Z_]{0,127}$` - no hyphens.

### Reference errors at use time
- `TEMPLATE_NOT_FOUND` - check `templateRef` and scope (account / org / project).
- `VERSION_NOT_FOUND` - verify `versionLabel` exists. Use `harness:harness_get` to list available versions.
- Missing `templateInputs` - provide all `<+input>` values when consuming.

### Usage data incomplete
- Account-level templates can be referenced from any org/project - check all scopes.
- Paginate fully when listing referrers.
- Templates can nest (a Pipeline template can reference Stage templates) - both kinds of references appear in `referredEntities`.
