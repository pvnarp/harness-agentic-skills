# Eval YAML import / export

`evaluation` and `eval_suite` both support YAML-based bulk authoring via the `import_yaml` execute action. This is the fastest path to set up a new eval (creates target + dataset + metric set + evaluation in one call) or a new suite (creates suite + member evaluations in one call).

## Contents

- [When to use YAML import](#when-to-use-yaml-import)
- [`evaluation` import (creates target + dataset + metric set + eval)](#evaluation-import-creates-target-dataset-metric-set-eval)
  - [Minimal evaluation YAML](#minimal-evaluation-yaml)
  - [`dry_run: true` semantics](#dryrun-true-semantics)
  - [`auto_run: true` semantics](#autorun-true-semantics)
- [`eval_suite` import (creates suite + member evaluations)](#evalsuite-import-creates-suite-member-evaluations)
  - [Minimal suite YAML](#minimal-suite-yaml)
- [Export YAML](#export-yaml)
- [Storage modes](#storage-modes)
- [CI pattern: import + run on every PR](#ci-pattern-import-run-on-every-pr)
- [Common pitfalls](#common-pitfalls)
- [See also](#see-also)

## When to use YAML import

| Scenario | Best path |
|----------|-----------|
| One-off eval setup, exploring | Step-by-step `harness:harness_create` per resource (see main skill) |
| Standardized eval template across projects | `evaluation` `import_yaml` with `dry_run: true` first |
| Suite of related evals (regression bundle) | `eval_suite` `import_yaml` |
| GitOps-style version control | `git_source` on each eval / suite + `import_yaml` from CI |
| Migrating evals across environments | Export from source, import to target |

## `evaluation` import (creates target + dataset + metric set + eval)

```
harness:harness_execute resource_type=evaluation action=import_yaml
  org_id=<org> project_id=<project>
  body:
    yaml_content: |
      <full evaluation YAML>
    dry_run: true            # always run dry first
    auto_run: false          # set true to trigger a run on success
```

### Minimal evaluation YAML

```yaml
evaluation:
  name: "support-bot-quality"
  description: "Quality regressions for support-bot-v3"
  sampling_strategy: "all"
  concurrency: 5
  cost_limit_usd: 25
  timeout_per_item_ms: 30000

  target:
    name: "support-bot-v3"
    type: "prompt"
    config:
      prompt_ref: "<eval_registry_item-uuid>"
      model_id: "<eval_model-uuid>"
    is_active: true

  dataset:
    name: "Support QA v1"
    identifier: "support_qa_v1"
    storage_type: "managed"
    items:
      - input: { question: "What is our SLA?" }
        expected: { answer: "99.9% uptime" }
      - input: { question: "How do I reset my password?" }
        expected: { answer: "Use the password reset link" }

  metric_set:
    name: "support-quality"
    judge_model_id: "<eval_model-uuid>"
    entries:
      - metric_id: "<metric-uuid-1>"
        threshold: 0.85
      - metric_id: "<metric-uuid-2>"
        threshold: 4.0
```

The import resolves cross-references (`prompt_ref`, `model_id`, `metric_id`) by UUID  -  pre-create the registry items + models + metrics, or use `eval_registry_item` import for those too.

### `dry_run: true` semantics

Validates the YAML, resolves references, but creates nothing. Returns:
- `valid: true/false`
- `errors[]` if any (with field path + reason)
- `would_create[]` listing what entities would be created on a real apply

Always run dry first. Catches missing refs, wrong field names, schema drift.

### `auto_run: true` semantics

After successful create, immediately triggers an `evaluation run`. Returns the run_id. Useful for CI pipelines that want to import + evaluate in one step.

## `eval_suite` import (creates suite + member evaluations)

```
harness:harness_execute resource_type=eval_suite action=import_yaml
  org_id=<org> project_id=<project>
  body:
    yaml_content: |
      <full suite YAML>
    dry_run: true
```

### Minimal suite YAML

```yaml
suite:
  name: "Nightly Regressions"
  description: "Catches model drift on the support agent"
  purpose: "release_gate"
  pass_strategy: "all_must_pass"
  is_blocking: true
  schedule:
    cron: "0 2 * * *"
    timezone: "UTC"
    enabled: true

  evaluations:
    - name: "support-bot-correctness"
      description: "Factual correctness on support QA dataset"
      target_id: "<existing-target-uuid>"
      dataset_id: "<existing-dataset-uuid>"
      metric_set_id: "<existing-metric-set-uuid>"
      sampling_strategy: "all"
      is_required: true
      position: 0

    - name: "support-bot-tone"
      target_id: "<existing-target-uuid>"
      dataset_id: "<existing-dataset-uuid>"
      metric_set_id: "<existing-tone-metric-set-uuid>"
      sampling_strategy: "random"
      sample_size: 50
      is_required: true
      position: 1
```

A suite import resolves member evaluations by reference (existing UUIDs) or creates new ones inline. The member evaluations follow the same shape as standalone evaluation YAML.

## Export YAML

```
harness:harness_execute resource_type=evaluation action=export_yaml resource_id=<eval-uuid>

harness:harness_execute resource_type=eval_suite action=export_yaml resource_id=<suite-uuid>

harness:harness_execute resource_type=eval_target action=export_yaml resource_id=<target-uuid>
```

Returns a denormalized YAML document containing the entity + all referenced sub-entities. Useful for:
- Version-controlling evals in git
- Migrating evals between environments (export from staging, import to prod)
- Sharing eval templates across projects

## Storage modes

Both `evaluation` and `eval_suite` (and `eval_target`, `eval_dataset`, `eval_metric_set`) support two storage modes:

| Storage mode | Behavior |
|--------------|----------|
| `managed` (default) | Harness stores the entity definition. Updates via API. |
| `git` | Entity is stored in a git repo. Harness reads from there each run. |

For git mode, provide `git_source`:

```yaml
storage_type: "git"
git_source:
  connector_ref: "<harness-git-connector-id>"
  repo: "my-evals"
  branch: "main"
  file_path: "evals/support-bot-quality.yaml"
```

Then commits to the file are reflected on next run. Pair with the `branch` parameter on `evaluation run` / `eval_suite run` to test against a PR branch:

```
harness:harness_execute resource_type=evaluation action=run resource_id=<eval-uuid>
  body:
    branch: "pr-1234-update-prompt"
```

## CI pattern: import + run on every PR

```yaml
# In your CI pipeline:
- step:
    name: Validate eval YAML
    type: Run
    spec:
      command: |
        # Dry-run validate the YAML in this PR
        harness_cli execute evaluation import_yaml \
          --body '{"yaml_content": "$(cat evals/support-bot.yaml)", "dry_run": true}'

- step:
    name: Run eval against PR branch
    type: Run
    spec:
      command: |
        # If validate passes, run the eval
        harness_cli execute evaluation run \
          --resource-id $EVAL_ID \
          --body '{"branch": "$PR_BRANCH"}'
```

(Adjust to your CI invocation pattern; the API calls are what matter.)

## Common pitfalls

- **`yaml_content` is a string, not a YAML object**  -  the API expects a string containing YAML, not a parsed YAML object. Stringify before sending.
- **Forgetting `dry_run`**  -  first import attempts often have schema drift. Always validate first.
- **References to UUIDs not yet created**  -  when importing a suite that references existing evaluations, those evals must already exist. Either pre-create them or include them inline as `evaluations[]` in the suite YAML.
- **`auto_run: true` without resources ready**  -  auto-run will fail if the target's model `api_key_secret_ref` isn't resolvable. Test with `dry_run` first, then `auto_run: false`, run manually, then enable auto-run.
- **Schema drift**  -  eval YAML evolves with the platform. `harness:harness_describe(resource_type='evaluation')` and `harness:harness_describe(resource_type='eval_suite')` are the live source of truth for body fields.

## See also

- `/managing-ai-evals` skill  -  full eval lifecycle walkthrough
- Harness MCP `mcp-tools-cheatsheet.md`  -  generic tool reference
