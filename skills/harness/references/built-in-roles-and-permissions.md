# Built-in roles and permissions

Harness ships ~30 managed roles (identifiers prefixed with `_`). They're maintained by the platform and updated as new modules ship. Don't try to modify them  -  create custom roles instead if you need a different bundle of permissions.

This reference catalogs the standard roles by module, plus the permission discovery flow for authoring custom roles.

## Contents

- [Discovery commands](#discovery-commands)
- [Catalog by module](#catalog-by-module)
  - [Project / Org / Account level](#project-org-account-level)
  - [Pipelines / CI/CD](#pipelines-cicd)
  - [Code / GitOps](#code-gitops)
  - [Artifact Registry](#artifact-registry)
  - [Feature Flags (FME)](#feature-flags-fme)
  - [IDP (Internal Developer Portal)](#idp-internal-developer-portal)
  - [STO (Security Testing Orchestration)](#sto-security-testing-orchestration)
  - [SEI (Software Engineering Insights)](#sei-software-engineering-insights)
  - [CDE (Cloud Development Environments)](#cde-cloud-development-environments)
  - [Chaos Engineering](#chaos-engineering)
  - [CET (Continuous Error Tracking)](#cet-continuous-error-tracking)
  - [Other modules](#other-modules)
- [Permission naming pattern](#permission-naming-pattern)
- [Authoring custom roles](#authoring-custom-roles)
- [Resource groups](#resource-groups)
- [See also](#see-also)

## Discovery commands

```
# List all roles in a project
harness:harness_list resource_type=role org_id=<org> project_id=<proj> size=50

# Get a specific role's permissions
harness:harness_get resource_type=role resource_id=_project_admin org_id=<org> project_id=<proj>

# List all permissions available for binding into roles
harness:harness_list resource_type=permission
```

## Catalog by module

### Project / Org / Account level

| Role | Purpose |
|------|---------|
| `_project_admin` | Full admin within a project |
| `_project_viewer` | Read-only across all project resources |
| `_organization_admin` | Full admin across all projects in the org |
| `_account_admin` | Full admin across the entire account |

### Pipelines / CI/CD

| Role | Purpose |
|------|---------|
| `_pipeline_executor` | Run pipelines but not edit them |

### Code / GitOps

| Role | Purpose |
|------|---------|
| `_code_admin` | Full Harness Code admin |
| `_code_contributor` | Push code, open PRs |
| `_code_reviewer` | Review and approve PRs |
| `_code_viewer` | Read-only access to repos |
| `_gitops_admin_role` | Full GitOps admin (sync, rollback, manage applications) |

### Artifact Registry

| Role | Purpose |
|------|---------|
| `_artifact_registry_admin` | Manage registries, repositories, and policies |
| `_artifact_registry_contributor` | Push artifacts |
| `_artifact_registry_viewer` | Read-only |
| `_artifact_registry_security_approver` | Approve security exemptions on artifacts |

### Feature Flags (FME)

| Role | Purpose |
|------|---------|
| `_feature_flag_admin_role` | Legacy Harness FF admin (full control) |
| `_feature_flag_manage_role` | Legacy Harness FF manage (no delete) |
| `_fme_administrator` | Full FME (Split.io) admin |
| `_fme_manager` | Manage FME flags and segments |

### IDP (Internal Developer Portal)

| Role | Purpose |
|------|---------|
| `_idp_admin` | Manage IDP catalog, scorecards, workflows |
| `_idp_workflow_executor` | Run IDP workflows but not edit |

### STO (Security Testing Orchestration)

| Role | Purpose |
|------|---------|
| `_sto_secops_role` | Approve / reject security exemptions; manage findings |
| `_sto_developer_role` | Triage findings, request exemptions |
| `_sto_service_account` | Service account role for automated STO scans |

### SEI (Software Engineering Insights)

| Role | Purpose |
|------|---------|
| `_sei_collections_admin` | Manage data collections |
| `_sei_team_manager` | Manage SEI teams |
| `_sei_viewer` | Read-only access to SEI dashboards |

### CDE (Cloud Development Environments)

| Role | Purpose |
|------|---------|
| `_cde_admin` | Full CDE admin |
| `_cde_creator` | Create CDEs but not manage others |
| `_cde_user` | Use CDEs |

### Chaos Engineering

| Role | Purpose |
|------|---------|
| `_chaos_admin` | Full Chaos Engineering admin |

### CET (Continuous Error Tracking)

| Role | Purpose |
|------|---------|
| `_cet_admin` | Full CET admin |

### Other modules

| Role | Purpose |
|------|---------|
| `_iro_admin` | Internal Reliability Operations admin |
| `_llm_gateway_user` | Use the LLM gateway |

## Permission naming pattern

Custom roles bundle individual permissions. Permissions follow:

```
<module>_<resource>_<action>
```

Examples:
- `core_pipeline_view`, `core_pipeline_edit`, `core_pipeline_execute`, `core_pipeline_delete`
- `core_secret_view`, `core_secret_edit`
- `core_connector_view`, `core_connector_edit`, `core_connector_access`
- `chaos_chaos_admin`, `chaos_chaos_edit`, `chaos_chaos_run`

Use `harness:harness_list resource_type=permission` to see the full set for a given account.

## Authoring custom roles

```
harness:harness_create resource_type=role
  body:
    identifier: my_custom_role
    name: "My Custom Role"
    description: "Read pipelines, edit secrets only"
    permissions:
      - core_pipeline_view
      - core_secret_view
      - core_secret_edit
    allowedScopeLevels:
      - project
```

Then bind to users / groups / service accounts via `role_assignment`:

```
harness:harness_create resource_type=role_assignment
  org_id=<org>
  project_id=<proj>
  body:
    resourceGroupIdentifier: _all_project_level_resources
    roleIdentifier: my_custom_role
    principal:
      identifier: <user_or_group_id>
      type: USER       # or USER_GROUP | SERVICE_ACCOUNT
```

## Resource groups

Roles are paired with resource groups to scope what they apply to. Built-in resource groups:

- `_all_resources_including_child_scopes`  -  everything visible at this scope and below
- `_all_account_level_resources`  -  account scope only
- `_all_organization_level_resources`  -  org scope
- `_all_project_level_resources`  -  project scope

Create custom resource groups via `harness:harness_create resource_type=resource_group` to scope to specific pipelines, services, environments, etc.

## See also

- `mcp-tools-cheatsheet.md` - generic tool reference
- `resource-conventions.md` - scope rules and identifier conventions
- `/managing-roles` skill - higher-level role / assignment / resource group lifecycle
- `/managing-users` skill - user, user group, service account management
