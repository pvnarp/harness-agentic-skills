# Harness MCP tools cheatsheet

The Harness MCP server (`harness/mcp-server`, formerly `thisrohangupta/harness-mcp-v2`) exposes **11 generic tools** that dispatch to **196+ resource types in 32+ toolsets**. Every tool routes via the `resource_type` parameter, so the same `harness:harness_list` works for pipelines, services, secrets, FME flags, eval datasets, and chaos experiments.

This cheatsheet is the canonical "what tool do I reach for?" reference. Skills link here instead of restating the same table.

## The 11 tools

| Tool | Use it when... | Key parameters |
|------|---------------|----------------|
| `harness:harness_list` | You want many of something, possibly filtered or paginated | `resource_type`, `filters`, `params`, `org_id`, `project_id`, `page`, `size`, `search_term` |
| `harness:harness_get` | You have one ID and want full detail | `resource_type`, `resource_id`, `params`, scope |
| `harness:harness_create` | You're authoring a new resource | `resource_type`, `body`, scope |
| `harness:harness_update` | You're modifying an existing resource | `resource_type`, `resource_id`, `body`, scope |
| `harness:harness_delete` | You're removing a resource (uses elicitation) | `resource_type`, `resource_id`, scope |
| `harness:harness_execute` | You're running an action: `run`, `retry`, `sync`, `toggle`, `approve`, `reject`, `kill`, `restore`, `archive`, etc. | `resource_type`, `action`, `resource_id` (or `params`), optional `body` |
| `harness:harness_search` | You want a fast cross-resource keyword hit | `query`, optional `resource_type` filter |
| `harness:harness_describe` | You want to know what a resource type supports without an API call | `resource_type` (or `search_term`, or `toolset`) |
| `harness:harness_schema` | You want the canonical YAML / JSON Schema for a create/update body | `resource_type` (one of: `pipeline_v1`, `template_v1`, `trigger_v1`, `inputSet_v1`, `overlayInputSet_v1`, `service_v1`, `infra_v1`, `agent-pipeline`, `connector`, `environment`, `service`, `secret`, `infrastructure`), optional `path`, `example`, `example_search` |
| `harness:harness_diagnose` | A pipeline / connector / delegate / gitops_application failed | `resource_type`, `url` (paste an execution URL  -  auto-extracts identifiers) |
| `harness:harness_status` | Project-level health check (executions, services, delegates) | `org_id`, `project_id` |

> **URL shortcut.** Every tool accepts a `url` parameter. Paste any Harness UI URL and identifiers (org, project, resource type, ID, repo_id, pr_number, execution_id) are auto-extracted. Use this aggressively  -  it eliminates a lot of parameter wrangling.

## Discovery flow

When you don't know what resource type to use, walk this short ladder:

1. `harness:harness_describe()`  -  full registry index (toolsets + resource types).
2. `harness:harness_describe(search_term='<keyword>')`  -  keyword search across name, description, aliases.
3. `harness:harness_describe(resource_type='<type>')`  -  full schema: operations, executeActions, listFilterFields, identifierFields, bodySchemas.
4. `harness:harness_schema(resource_type='<type>')`  -  for YAML-bodied resources, fetch canonical schema and examples.

## Toolsets (32 high-level groupings)

| Toolset | Common resource types |
|---------|----------------------|
| `pipelines` | pipeline, pipeline_v1, execution, trigger, input_set, approval_instance |
| `agents` | agent (AI agents) |
| `services` | service |
| `environments` | environment |
| `connectors` | connector, connector_catalogue |
| `infrastructure` | infrastructure |
| `secrets` | secret (read-only via MCP  -  see `/managing-secrets` for authoring paths) |
| `logs` | execution_log |
| `audit` | audit_event |
| `delegates` | delegate, delegate_token |
| `repositories` | repository, branch, commit, file_content, tag, repo_rule, space_rule |
| `registries` | registry, artifact, artifact_version, artifact_file |
| `templates` | template (v0), template_v1 |
| `dashboards` | dashboard, dashboard_data |
| `idp` | idp_entity, scorecard, scorecard_check, idp_score, idp_score_summary, idp_workflow, idp_tech_doc |
| `pull-requests` | pull_request, pr_reviewer, pr_comment, pr_check, pr_activity |
| `feature-flags` | fme_workspace, fme_environment, fme_feature_flag, fme_feature_flag_definition, fme_rollout_status, fme_rule_based_segment, fme_rule_based_segment_definition |
| `gitops` | gitops_agent, gitops_application, gitops_cluster, gitops_repository, gitops_applicationset, gitops_repo_credential, gitops_app_event, gitops_pod_log, gitops_managed_resource, gitops_resource_action, gitops_dashboard, gitops_app_resource_tree, gitops_cluster_link |
| `chaos` | chaos_experiment, chaos_experiment_run, chaos_probe, chaos_experiment_template, chaos_input_set, chaos_infrastructure, chaos_k8s_infrastructure, chaos_hub, chaos_fault, chaos_application_map, chaos_guard_*, chaos_recommendation, chaos_risk, chaos_dr_test, discovered_namespace, discovered_service, discovered_network_map (25 types) |
| `ccm` | cost_perspective, cost_breakdown, cost_timeseries, cost_summary, cost_recommendation, cost_anomaly, cost_category, cost_account_overview, cost_commitment, cost_filter_value, unit_metric (15 types) |
| `sei` | sei_metric, sei_productivity_metric, sei_dora_metric, sei_team, sei_team_detail, sei_org_tree, sei_org_tree_detail, sei_business_alignment, sei_ai_usage, sei_ai_adoption, sei_ai_impact, sei_ai_raw_metric |
| `scs` | scs_artifact_source, artifact_security, scs_artifact_component, scs_component_search, scs_component_dependencies, scs_chain_of_custody, scs_compliance_result, scs_bom_violation, code_repo_security, scs_component_remediation, scs_remediation_pr, scs_auto_pr_config, scs_component_enrichment, scs_component_vulnerability, scs_oss_risk_summary, scs_project_security_overview, scs_sbom, scs_sbom_drift, scs_component_drift |
| `sto` | security_issue, security_issue_filter, pipeline_security_issue, pipeline_security_step, security_exemption |
| `dbops` | database_schema, database_instance, database_snapshot_object, database_default_authoring_instance, database_llm_authoring_pipeline, database_execute_llm_authoring_pipeline |
| `access_control` | user, user_group, service_account, role, role_assignment, resource_group, permission |
| `settings` | setting |
| `platform` | organization, project |
| `visualizations` | visual_timeline, visual_stage_flow, visual_health_dashboard, visual_pie_chart, visual_bar_chart, visual_timeseries, visual_architecture |
| `governance` | policy, policy_set, policy_evaluation |
| `freeze` | freeze_window, global_freeze |
| `overrides` | service_override |
| `ai-evals` | eval_dataset, eval_dataset_item, evaluation, eval_run, eval_run_item, eval_run_by_eval, eval_metric, eval_metric_set, eval_metric_set_entry, eval_suite, eval_suite_evaluation, eval_suite_run, eval_target, eval_model, eval_annotation, eval_analytics, eval_git_settings, eval_registry_item |
| `iacm` | iacm_workspace, iacm_module, iacm_resource, iacm_workspace_costs, iacm_activity_resource_change |

## Notable env vars

- `HARNESS_API_KEY` - Harness PAT (required)
- `HARNESS_DEFAULT_ORG_ID` / `HARNESS_DEFAULT_PROJECT_ID` - default scope when calls omit it
- `HARNESS_BASE_URL` - non-default tenants (e.g. `app2.harness.io`, `app3.harness.io`, `se3.harness.io`)
- `HARNESS_SKIP_ELICITATION=1` - disable interactive confirmations for autonomous runs
- `HARNESS_ALLOW_HTTP=1` - allow non-HTTPS endpoints (local dev only)

## See also

- `resource-conventions.md` - scoping rules, identifier conventions, error messages
- `harness-schema-recipes.md` - when to use `path` vs `example_search` vs `example`
- `built-in-roles-and-permissions.md` - the Harness-managed `_*` roles
- `pipeline-shorthand-reference.md` - CI codebase shorthand and runtime input patterns
