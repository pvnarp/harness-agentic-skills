# `harness:harness_schema` recipes

`harness:harness_schema` is the canonical way to discover create/update body shapes for YAML-defined resources. This reference shows when to use each parameter combination and what's available.

## Contents

- [Supported resource types](#supported-resource-types)
- [Parameter precedence](#parameter-precedence)
- [Recipe 1: "What does this resource type look like?" (top-level summary)](#recipe-1-what-does-this-resource-type-look-like-top-level-summary)
- [Recipe 2: "Show me a specific section" (drill-down)](#recipe-2-show-me-a-specific-section-drill-down)
- [Recipe 3: "Find an example by keyword" (example_search)](#recipe-3-find-an-example-by-keyword-examplesearch)
- [Recipe 4: "Give me the full example YAML" (example)](#recipe-4-give-me-the-full-example-yaml-example)
- [Bundled examples for `pipeline_v1`](#bundled-examples-for-pipelinev1)
- [Live entity schemas](#live-entity-schemas)
- [Recipe 5: "I just want a working example, not a schema"](#recipe-5-i-just-want-a-working-example-not-a-schema)
- [Common pitfalls](#common-pitfalls)
- [See also](#see-also)

## Supported resource types

`harness:harness_schema` only works for resource types where the body is YAML-defined. The full list:

- `pipeline_v1` (and `agent-pipeline`)
- `template_v1`
- `trigger_v1`
- `inputSet_v1` / `overlayInputSet_v1`
- `service_v1`
- `infra_v1`
- `connector` (live entity schema, scope-aware)
- `environment` (live entity schema)
- `service` (live entity schema)
- `secret` (live entity schema)
- `infrastructure` (live entity schema)

For everything else (FME flags, eval resources, chaos, SCS, etc.), use `harness:harness_describe(resource_type='<type>')` and read the `bodySchema.fields[]` array directly.

## Parameter precedence

When you pass multiple of these, precedence is:

```
example > example_search > path > (no param = top-level summary)
```

## Recipe 1: "What does this resource type look like?" (top-level summary)

```
harness:harness_schema(resource_type='pipeline_v1')
```

Returns:
- `fields[]`: top-level field names with types and required flags
- `available_sections[]`: drillable sub-schemas (`pipeline`, `stages`, `steps`, `Clone`, `Repository`, etc.)
- `examples_available[]`: bundled example names (for v1 schemas)
- `hint`: usage tip

Use this first to map the structure.

## Recipe 2: "Show me a specific section" (drill-down)

```
harness:harness_schema(resource_type='pipeline_v1', path='stages')
```

`path` is dot-separated. Drill into nested types:

```
harness:harness_schema(resource_type='pipeline_v1', path='steps')
harness:harness_schema(resource_type='trigger_v1', path='trigger_source')
harness:harness_schema(resource_type='trigger_v1', path='scheduled_trigger')
```

Use this when the top-level summary mentions a section you don't recognize.

## Recipe 3: "Find an example by keyword" (example_search)

```
harness:harness_schema(resource_type='pipeline_v1', example_search='nodejs ci')
harness:harness_schema(resource_type='pipeline_v1', example_search='helm-deploy')
harness:harness_schema(example_search='approval')   # global search across all schemas
```

Returns matching example names + descriptions. Then fetch the full one with `example`.

## Recipe 4: "Give me the full example YAML" (example)

```
harness:harness_schema(resource_type='pipeline_v1', example='minimal-v1')
harness:harness_schema(resource_type='pipeline_v1', example='ci-docker-build-v1')
harness:harness_schema(resource_type='pipeline_v1', example='k8s-rolling-deploy-v1')
```

Returns a complete YAML snippet. Adapt it for your use case rather than authoring from scratch.

## Bundled examples for `pipeline_v1`

| Example | Description |
|---------|-------------|
| `minimal-v1` | Single run step pipeline |
| `agent-pipeline` | AI agent pipeline (also via `agent-pipeline` resource type) |
| `helm-deploy-v1` | Helm chart deployment |
| `ci-docker-build-v1` | CI Docker build & push |
| `terraform-approval-v1` | Terraform with approval gate |
| `multi-region-hotfix-v1` | Multi-region hotfix pattern |
| `ecs-fargate-deploy-v1` | ECS Fargate deployment |
| `k8s-blue-green-v1` | Kubernetes blue-green |
| `pr-teardown-v1` | PR-triggered teardown |
| `k8s-rolling-deploy-v1` | Kubernetes rolling deploy |
| `k8s-canary-deploy-v1` | Kubernetes canary deploy |
| `ecs-blue-green-v1` | ECS blue-green |
| `serverless-lambda-v1` | Serverless Lambda |
| `tanzu-deploy-v1` | Tanzu deployment |
| `azure-web-app-v1` | Azure Web App |
| `custom-deployment-v1` | Custom deployment template |
| `parallel-environments-v1` | Parallel environment deploys |
| `gitops-sync-v1` | GitOps sync pipeline |

Use `example_search='<keyword>'` to surface what's available before fetching by name.

## Live entity schemas

`connector`, `environment`, `service`, `secret`, `infrastructure` schemas are fetched live from the NG `/yaml-schema` endpoint. They support a `scope` parameter:

```
harness:harness_schema(resource_type='connector', scope='account')
harness:harness_schema(resource_type='connector', scope='org', org_id='default')
harness:harness_schema(resource_type='connector', scope='project', org_id='default', project_id='myproj')
```

Live schemas can vary slightly by scope (e.g. some connector types are restricted at certain scopes). Always pass the scope you'll actually create at.

## Recipe 5: "I just want a working example, not a schema"

For pipeline-like types, skip the schema and start with an example:

```
harness:harness_schema(resource_type='pipeline_v1', example_search='<your scenario>')
```

For non-YAML resources (fme_*, eval_*, chaos_*, scs_*), use the example payloads embedded in the `bodySchema.description` returned by `harness:harness_describe(resource_type='<type>')`.

## Common pitfalls

- **Schema returns `total: 0` for example_search**  -  the keyword doesn't match any example. Try broader terms or omit `resource_type` to search all schemas.
- **`available_sections` is huge** (e.g. environment has 60+ sections)  -  that's all the manifest types Harness supports. Drill into the section you care about; don't try to enumerate.
- **`example=` returns nothing**  -  the example name was wrong. Use `example_search` first to discover names.
- **Live entity schemas need `scope`**  -  connector/environment/service/secret/infrastructure default to account scope; for org/project schemas pass `scope` + IDs.

## See also

- `mcp-tools-cheatsheet.md` - the 11 tools (harness:harness_schema is one)
- `resource-conventions.md` - scope rules
- `pipeline-shorthand-reference.md` - CI codebase shorthand for run-time
