---
name: running-chaos-experiments
description: >-
  Create, list, run, stop, and inspect Harness Chaos Engineering experiments via MCP. Discover the
  chaos environment + infrastructure to compose `infra_id`, browse experiment / fault / probe
  templates, author experiment manifests (pod-delete, CPU stress, network loss, node drain, EC2
  stop, ECS task stop, GCP VM kill, etc.), and trigger runs with runtime variable overrides. Use
  when user says "chaos experiment", "chaos engineering", "resilience test", "fault injection",
  "blast radius experiment", or wants to test system reliability. Trigger phrases: chaos test,
  fault injection, resilience test, pod delete, CPU stress, network fault, chaos run, chaos infra,
  chaos probe, chaos hub.
metadata:
  author: Harness
  version: 3.1.0
  mcp-server: harness/mcp-server
license: Apache-2.0
compatibility: Requires Harness MCP server (harness/mcp-server, formerly harness-mcp-v2)
---

# Chaos Experiment

## What this skill uses

**Harness MCP tools:** `harness:harness_create`, `harness:harness_execute`, `harness:harness_get`, `harness:harness_list`
**Resource types:** `chaos_application_map`, `chaos_environment`, `chaos_experiment`, `chaos_experiment_run`, `chaos_experiment_template`, `chaos_experiment_variable`, `chaos_fault`, `chaos_input_set`, `chaos_k8s_infrastructure`, `chaos_probe`, `chaos_probe_in_run`, `discovered_namespace`, `discovered_network_map`, `discovered_service`
**References:** [`references/chaos-fault-catalog.md`](references/chaos-fault-catalog.md)

> **See also:** [`references/chaos-fault-catalog.md`](references/chaos-fault-catalog.md) - chaos fault catalog (Kubernetes / cloud / Linux faults, runtime variables).

Drive Harness Chaos Engineering via MCP. The full toolset spans 25+ resource types; this skill covers the path that matters most for operators: discover -> author -> run -> inspect.

> **Manifest is a JSON-string field.** `chaos_experiment.create` takes `manifest` as a serialized JSON string of the experiment YAML, not a structured object. The simplest authoring path is `chaos_experiment_template.create_from_template` (clone an existing template and tweak), not hand-rolled manifests. Hand-roll only when you genuinely need a one-off.

## Resource map (essentials)

| Resource type | Purpose |
|---------------|---------|
| `chaos_environment` | Chaos environments (separate from regular Harness environments) |
| `chaos_infrastructure` | Linux infrastructure connectors |
| `chaos_k8s_infrastructure` | Kubernetes infrastructure connectors |
| `chaos_hub` | Fault hubs (collections of available faults) |
| `chaos_fault` / `chaos_fault_template` | Available faults and their templates |
| `chaos_probe` / `chaos_probe_template` | Health probes used during runs |
| `chaos_experiment` | Experiments (list, get, create, delete, run, stop) |
| `chaos_experiment_template` | Reusable experiment templates; supports `create_from_template` |
| `chaos_experiment_run` | Run history and results (read-only) |
| `chaos_experiment_variable` | Runtime variables; list before running |
| `chaos_input_set` | Saved variable presets for reuse across runs |
| `chaos_application_map` | App-map binding; emits `workload=` and `service=` system tags |
| `chaos_guard_rule` / `chaos_guard_condition` | ChaosGuard policies that gate experiment runs |
| `chaos_recommendation` / `chaos_risk` | Surface-driven recommendations and risk scoring |
| `discovered_namespace` / `discovered_service` / `discovered_network_map` | Service discovery feeding app maps |

## Instructions

### Step 1: Discover the target infrastructure

Chaos experiments need a composite `infra_id` in the form `"{environment_id}/{infrastructure_id}"`. Build it from the chaos environment + infrastructure entities.

List chaos environments:

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "chaos_environment"
  org_id: "<org>"
  project_id: "<project>"
```

List Kubernetes infrastructures in the chosen environment (only `status=ACTIVE` AND `isChaosEnabled=true` are valid):

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "chaos_k8s_infrastructure"
  org_id: "<org>"
  project_id: "<project>"
  filters:
    environment_id: "<env-id>"
```

For Linux, Windows, Container, or CloudFoundry infrastructures, use `chaos_infrastructure` instead. Compose `infra_id`:

```
infra_id = "<env-identifier>/<infra-identifier>"   # e.g. "demo/qaauto1"
```

### Step 1.5: (Optional) Use Service Discovery for target selection

If the user has a Service Discovery (SD) agent installed in the cluster, they can target experiments at automatically discovered workloads instead of hand-rolling target selectors. The flow:

1. SD agent (eBPF-based) discovers namespaces, services, workloads, and inter-service connections in the cluster.
2. List discovered entities to inspect what the agent sees:
   ```
   Call MCP tool: harness:harness_list
   Parameters:
     resource_type: "discovered_namespace"
     filters: { agent_identity: "<sd-agent-id>", environment_id: "<env-id>" }
   ```
   ```
   Call MCP tool: harness:harness_list
   Parameters:
     resource_type: "discovered_service"
     filters: { agent_identity: "<sd-agent-id>", environment_id: "<env-id>", namespace: "<ns>" }
     compact: false   # IMPORTANT - default compact mode strips spec.kubernetes.* (workloads, pods, ports)
   ```
3. Inspect SD network maps - the user's curated subset of discovered services + connections:
   ```
   Call MCP tool: harness:harness_list
   Parameters:
     resource_type: "discovered_network_map"
     filters: { agent_identity: "<sd-agent-id>", environment_id: "<env-id>" }
   ```
4. The user (or an automation rule) promotes the SD network map into a `chaos_application_map`. Experiments bound to that application map automatically get `workload=<name>` and `service=<name>` system tags - no hand-authored target selectors needed.

When the user asks "why is my service missing from the application map?", inspect `discovered_service` and `discovered_network_map` to debug whether SD discovered it, and whether it was selected into the network map.

### Step 2: Browse available faults / probes / templates

Faults are the actual chaos actions (pod-delete, CPU-hog, network-loss, etc.). Probes are health checks. Templates package both.

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "chaos_fault"
  org_id: "<org>"
  project_id: "<project>"
```

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "chaos_probe"
  org_id: "<org>"
  project_id: "<project>"
```

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "chaos_experiment_template"
  org_id: "<org>"
  project_id: "<project>"
```

### Step 3: Two paths to create an experiment

#### Path A (recommended for most): clone from a template

```
Call MCP tool: harness:harness_execute
Parameters:
  resource_type: "chaos_experiment_template"
  action: "create_from_template"
  resource_id: "<template-uuid>"
  org_id: "<org>"
  project_id: "<project>"
  body:
    name: "checkout-pod-delete"
    infra_id: "demo/qaauto1"
    infra_type: "KubernetesV2"
```

This clones the template's manifest and binds it to your infra. Cheaper than authoring.

#### Path B: hand-roll a manifest

Required body: `name`, `manifest` (JSON-string of the YAML), `infra_id` (composite), `infra_type` (enum: `Kubernetes` | `KubernetesV2` | `Linux` | `Windows` | `CloudFoundry` | `Container`). Optional: `description`, `tags`, `cron_syntax`, `experiment_type`, `identity` (auto-generated from name if omitted).

Field derivation rules:
- `id`: from `spec.experimentId` in the manifest (UUID v4  -  generate new for create)
- `identity`: derived from name (lowercase, strip non-alphanumeric, max 47 chars). Immutable on update.
- `manifest`: experiment YAML parsed to JSON, then serialized to a compact JSON string

Minimal pod-delete example (KubernetesV2):

```yaml
# Author the experiment YAML first:
apiVersion: litmuschaos.io/v1beta1
kind: ChaosExperiment
metadata:
  name: checkout-pod-delete
  namespace: hce
spec:
  cleanupPolicy: delete
  experimentId: <new-uuid-v4>
  experimentRunId: ""
  faultRef:
    - identity: pod-delete
      infraId: qaauto1                  # short ID inside the manifest
      name: pod-delete-001
      values:
        - { name: TOTAL_CHAOS_DURATION, value: 60 }
        - { name: CHAOS_INTERVAL, value: 10 }
        - { name: PODS_AFFECTED_PERC, value: 50 }
  infraId: demo/qaauto1                  # composite at top level
  infraType: KubernetesV2
  serviceAccountName: litmus
  vertices:
    - name: v-1
      start:
        faults:
          - { name: pod-delete-001 }
    - name: v-end
      end:
        faults:
          - { name: pod-delete-001 }
```

Then call:

```
Call MCP tool: harness:harness_create
Parameters:
  resource_type: "chaos_experiment"
  org_id: "<org>"
  project_id: "<project>"
  body:
    name: "checkout-pod-delete"
    identity: "checkoutpoddelete"
    manifest: "<the above YAML, parsed to JSON, serialized as a compact string>"
    infra_id: "demo/qaauto1"
    infra_type: "KubernetesV2"
    description: "Kill 50% of checkout pods over 60s to test recovery."
    tags: ["module:checkout", "scenario:resilience"]
```

For Linux / Windows experiments: `metadata.namespace`, `spec.serviceAccountName`, and `spec.experimentRunId` are absent; `spec.infraType` is `"Linux"` / `"Windows"`; `spec.infraId` is the UUID alone (the top-level body `infra_id` is still composite).

### Step 4: Run an experiment

Discover required runtime variables first:

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "chaos_experiment_variable"
  resource_id: "<experiment_id>"
  org_id: "<org>"
  project_id: "<project>"
```

Optionally list saved input sets:

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "chaos_input_set"
  filters:
    experiment_id: "<experiment_id>"
```

Trigger the run. Body shape depends on how the user wants to provide values:

```
Call MCP tool: harness:harness_execute
Parameters:
  resource_type: "chaos_experiment"
  action: "run"
  resource_id: "<experiment_id>"
  org_id: "<org>"
  project_id: "<project>"
  body:
    runtime_inputs:
      experiment:
        - { name: TOTAL_CHAOS_DURATION, value: "120" }
      tasks:
        pod-delete-001:
          - { name: PODS_AFFECTED_PERC, value: "30" }
```

Or use a saved input set as-is:

```
body:
  inputset_identity: "<input-set-identity>"
```

`runtime_inputs`/`experiment_variables`/`tasks` and `inputset_identity` are **mutually exclusive**. If `runtime_inputs` is present, `inputset_identity` is silently ignored.

The response includes `notifyId`, `experimentRunId`, `experimentId`, and `experimentName`. Poll `chaos_experiment_run` for status.

### Step 5: Stop an experiment

```
Call MCP tool: harness:harness_execute
Parameters:
  resource_type: "chaos_experiment"
  action: "stop"
  resource_id: "<experiment_id>"
  params:
    experiment_run_id: "<run_id>"
    force: false
```

Omit `experiment_run_id` to stop all runs currently in `Running` phase. `force=true` immediately marks the run Stopped in the database; `false` requests a graceful stop on the cluster.

### Step 6: Inspect results

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "chaos_experiment_run"
  filters:
    experiment_id: "<experiment_id>"
```

```
Call MCP tool: harness:harness_get
Parameters:
  resource_type: "chaos_experiment_run"
  resource_id: "<run_id>"
```

For a per-run probe trace:

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "chaos_probe_in_run"
  filters:
    experiment_run_id: "<run_id>"
```

### Step 7: Find experiments by target

The backend auto-emits system tags on create:
- `fault=<faultName>` (always)
- `probe=<probeID>` (always)
- `workload=<workloadName>` and `service=<serviceName>` (when bound to a `chaos_application_map`)

Filter by tag substring (AND match across multiple):

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "chaos_experiment"
  filters:
    tags: "fault=pod-delete,workload=payments-api"
```

Or filter by app map identity:

```
Call MCP tool: harness:harness_list
Parameters:
  resource_type: "chaos_experiment"
  filters:
    target_network_map_ids: "<app-map-identity>"
```

## Common fault types

| Fault | Use case |
|-------|----------|
| `pod-delete` | Kill pods, test pod recovery / restart |
| `pod-cpu-hog` | Stress CPU, test throttling and HPA |
| `pod-memory-hog` | Consume memory, test OOM handling |
| `pod-network-loss` | Drop packets, test retry / circuit-breakers |
| `pod-network-latency` | Add latency, test timeouts and SLOs |
| `node-drain` | Drain K8s nodes, test pod rescheduling |
| `gcp-vm-kill` | Stop GCP VMs |
| `aws-ec2-stop` | Stop EC2 instances |
| `aws-ecs-task-stop` | Stop ECS tasks |

Use `chaos_fault` list (filter by infrastructure type) to discover all faults available in your account.

## Examples

- "Run the weekly pod-delete drill on checkout" -> list `chaos_experiment` filtered by `tags=fault=pod-delete,workload=checkout`, get experiment_id, then `harness:harness_execute action=run`.
- "Create a 60s CPU stress experiment on payments-api" -> Path A clone from a template, or Path B with manifest authored client-side.
- "What faults can I run on Linux infra?" -> `harness:harness_list chaos_fault` and filter by infra type.
- "Show all experiments using the new-cmd-probe" -> `harness:harness_list chaos_experiment filters.tags=probe=new-cmd-probe`.
- "Stop the running blast-radius drill" -> `harness:harness_execute chaos_experiment action=stop` (omit `experiment_run_id` to stop all).
- "Cancel any chaos experiment that violates ChaosGuard" -> list `chaos_guard_rule`, see which rules are evaluating; the platform blocks the run automatically.

## Related skills

**Prerequisites** (skills typically run before this one):
- [`/creating-infrastructures`](../creating-infrastructures/SKILL.md)

**Composes with** (skills commonly invoked together):
- [`/debugging-pipelines`](../debugging-pipelines/SKILL.md)

**Follow-ups** (skills commonly chained after this one):
- [`/reporting-audit-events`](../reporting-audit-events/SKILL.md)

## Performance Notes

- Cloning from `chaos_experiment_template` is much cheaper than hand-rolling and stays current with the catalog.
- Tag filters are AND substring matches; use them to scope listings before paginating runs.
- For high-volume run polling, prefer `chaos_experiment_run.list` filtered by `experiment_id` over fetching by run_id one at a time.
- The `harness:harness_get chaos_experiment` endpoint requires the internal UUID, not the identity slug. If you only have the slug, list first with `experiment_name=<slug>` to resolve.

## Troubleshooting

- **"infra type is not supported"**  -  `infra_type` is a strict enum (`Kubernetes`, `KubernetesV2`, `Linux`, `Windows`, `CloudFoundry`, `Container`). Case-sensitive (with one alias `windows` -> `Windows`). Empty/invalid will fail.
- **`infra_id` not found**  -  must be composite `env/infra` for all types, even Linux. Discover via Step 1.
- **Manifest validation fails**  -  `apiVersion` must end in `/v1alpha1`, `/v1alpha2`, or `/v1beta1`. For K8s v1beta1, `spec.faultRef` must contain at least one fault.
- **`harness:harness_get chaos_experiment` returns "no documents"**  -  you passed the identity slug instead of the UUID. List first to resolve.
- **`is_identity` toggle**  -  when calling `chaos_experiment.run` or `chaos_experiment_variable.list`, the backend defaults to interpreting `experiment_id` as a slug (`is_identity=true`). For other calls, default is UUID. If a call fails with "no documents", flip the toggle.
- **`tags=workload=...` returns nothing**  -  the system tag is only emitted when the experiment is bound to a `chaos_application_map` (i.e. `targetNetworkMapID` is set). Use `target_network_map_ids` filter instead, or the manifest's raw target selectors.
- **Run blocked by ChaosGuard**  -  inspect `chaos_guard_rule` and `chaos_guard_condition` for the policy that fired. Either remediate or request a policy exception.
