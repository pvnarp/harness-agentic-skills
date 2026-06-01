# Pipeline shorthand reference

How to trigger pipeline runs without authoring full inputs YAML, plus runtime input patterns and v0 vs v1 differences.

## Contents

- [CI codebase shorthand on `harness:harness_execute pipeline run`](#ci-codebase-shorthand-on-harnessexecute-pipeline-run)
- [Inputs (runtime variables)](#inputs-runtime-variables)
- [Input sets](#input-sets)
- [Overlay input sets](#overlay-input-sets)
- [v0 vs v1 differences](#v0-vs-v1-differences)
  - [v0 (`pipeline`)](#v0-pipeline)
  - [v1 (`pipeline_v1`)](#v1-pipelinev1)
  - [Which to use?](#which-to-use)
- [Triggers](#triggers)
- [Pipeline retry vs interrupt](#pipeline-retry-vs-interrupt)
- [Approval instances](#approval-instances)
- [See also](#see-also)

## CI codebase shorthand on `harness:harness_execute pipeline run`

When you pass certain top-level keys to a pipeline `run` action, the MCP auto-expands them into the canonical `properties.ci.codebase.build` structure. You don't need to nest them manually.

| Shorthand key | Auto-expands to |
|---------------|-----------------|
| `branch: "main"` | `build.type: "branch"`, `build.spec.branch: "main"` |
| `tag: "v1.2.0"` | `build.type: "tag"`, `build.spec.tag: "v1.2.0"` |
| `pr_number: 42` | `build.type: "PR"`, `build.spec.number: 42` |
| `commit_sha: "abc123"` | `build.type: "commit"`, `build.spec.commitSha: "abc123"` |

Example:

```
harness:harness_execute(
  resource_type="pipeline",
  action="run",
  resource_id="my_ci_pipeline",
  body={
    "branch": "feature/auth",
    "inputs": {
      "image_tag": "feature-auth-build"
    }
  }
)
```

The MCP wraps this into the proper inputs YAML before calling the platform.

## Inputs (runtime variables)

Beyond the codebase shorthand, pipelines have **runtime inputs**  -  fields marked `<+input>` in the YAML. Pass them via the `inputs` key in the run body:

```
body:
  branch: "main"
  inputs:
    image_tag: "v2.5.0"
    target_env: "staging"
    deploy_strategy: "RollingUpdate"
```

Discover what inputs a pipeline expects via `runtime_input_template`:

```
harness:harness_get(resource_type="runtime_input_template", resource_id="<pipeline_id>", org_id=..., project_id=...)
```

This returns a stub YAML showing every `<+input>` field grouped by stage / step.

## Input sets

If the same pipeline gets run with the same inputs repeatedly, save them as an `input_set`:

```
harness:harness_create(resource_type="input_set", ...)
  body:
    identifier: "production_release_inputs"
    name: "Production Release"
    pipeline:
      identifier: my_ci_pipeline
      stages:
        - stage:
            identifier: deploy
            spec:
              variables:
                - name: target_env
                  value: production
```

Then trigger the run referencing the input set:

```
harness:harness_execute(resource_type="pipeline", action="run", resource_id="my_ci_pipeline",
  body={"input_set_references": ["production_release_inputs"]}
)
```

## Overlay input sets

`overlayInputSet_v1` lets you compose multiple input sets into one (e.g. `base_inputs` + `prod_overrides`). Useful for layered config.

## v0 vs v1 differences

### v0 (`pipeline`)

- YAML wrapper: `pipeline:` at top
- Stages have `type:` (Deployment, CI, Approval, Custom, etc.)
- Steps have `type:` (Run, ShellScript, K8sRollingDeploy, etc.) and `spec:`
- Variables: `variables: [{name, type, value}]`
- Heavier syntax, more explicit

Example minimal v0:

```yaml
pipeline:
  name: My CI
  identifier: my_ci
  projectIdentifier: <proj>
  orgIdentifier: <org>
  stages:
    - stage:
        name: build
        identifier: build
        type: CI
        spec:
          execution:
            steps:
              - step:
                  name: Run tests
                  identifier: run_tests
                  type: Run
                  spec:
                    shell: Sh
                    command: npm test
```

### v1 (`pipeline_v1`)

- Top-level `pipeline:` still required, but the body is much flatter
- Stages and steps are simple lists with implicit types
- Less ceremony, friendlier for AI authoring

Example minimal v1 (from `harness:harness_schema(resource_type='pipeline_v1', example='minimal-v1')`):

```yaml
pipeline:
  name: Simple Build
  identifier: simple_build
  stages:
    - name: build
      steps:
        - type: run
          spec:
            shell: sh
            command: |
              echo "Building..."
              npm install
              npm test
```

### Which to use?

- **New pipelines:** prefer v1. Cleaner YAML, better LLM support, same execution.
- **Existing v0:** keep, or use `/migrating-pipelines` to convert.
- **AI agent pipelines:** v1 (alias `agent-pipeline` resource type).

## Triggers

Triggers are scoped per pipeline. Create them via:

```
harness:harness_create(resource_type="trigger", params={"pipeline_id": "<pipeline_id>"}, body={...})
```

Required body fields: `name`, `identifier`, `pipelineIdentifier` (must match the pipeline_id), `source`. Common source types:

- **Webhook (GitHub/Bitbucket/GitLab):** `source.type: "Webhook"`, `source.spec.type: "Github"`, etc.
- **Scheduled (cron):** `source.type: "Scheduled"`, `source.spec.type: "Cron"`, `source.spec.spec.expression: "0 8 * * *"`
- **Artifact:** `source.type: "Artifact"`, `source.spec.type: "DockerRegistry"`, etc.

Discover full trigger structure via `harness:harness_schema(resource_type='trigger_v1')`.

## Pipeline retry vs interrupt

Two different actions with two different mental models:

- **`harness:harness_execute resource_type=pipeline action=retry`**: retry a pipeline using an old execution as the starting state. Pass `params.execution_id` (the failed execution to retry from) and `resource_id` (the pipeline). Retries from the failed stage.
- **`harness:harness_execute resource_type=execution action=interrupt`**: interrupt a still-running execution. Pass `params.interrupt_type` to choose Abort, Pause, Resume, MarkAsSuccess, or Retry.

Use retry for "the build broke, try again with the same inputs". Use interrupt for "stop / pause / nudge a run that's currently in progress".

## Approval instances

Approvals show up in pipelines as Approval stages (Harness or Jira/ServiceNow). To approve / reject:

```
harness:harness_execute(resource_type="approval_instance", action="approve",
  filters={"execution_id": "<exec_id>"})
```

The MCP looks up the open approval instance for that execution.

## See also

- `mcp-tools-cheatsheet.md` - tool reference
- `harness-schema-recipes.md` - how to use harness:harness_schema
- `resource-conventions.md` - scope rules
- `/running-pipelines` skill - the runtime-focused walkthrough
- `/creating-pipelines-v1` skill - v1 authoring
- `/migrating-pipelines` skill - v0 to v1 conversion
