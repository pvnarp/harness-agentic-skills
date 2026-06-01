# Harness SAST and SCA rebrand FAQ

The product was acquired and rebranded. This is the one place that explains what changed and what didn't, so individual skills can stay focused on the work.

## Naming history

| When | Name | Notes |
|------|------|-------|
| Original | **ShiftLeft** | Founded 2017, focused on CPG-based static analysis |
| ~2023 | **Qwiet AI** | Rename, AI-assisted features added |
| Current | **Harness SAST and SCA** | Acquired by Harness, integrated into the Harness platform |

## What changed

| Element | Status |
|---------|--------|
| Product name (UI, marketing, docs) | **Changed** to "Harness SAST and SCA" |
| Pricing / packaging | Now part of Harness platform pricing |
| Support channels | Harness support |
| Roadmap | Aligned with Harness platform |

## What did NOT change

| Element | Why unchanged |
|---------|--------------|
| `sl` CLI binary name | Backwards compatibility for existing CI integrations |
| `sl --help` self-description | Updated to "Harness SAST and SCA" |
| `$HOME/.shiftleft/config.json` config path | Backwards compatibility |
| `SHIFTLEFT_*` env vars | Backwards compatibility (`SHIFTLEFT_ACCESS_TOKEN`, `SHIFTLEFT_ORG_ID`, etc.) |
| `app.shiftleft.io` API hostname | Existing integrations depend on it |
| `https://app.shiftleft.io/api/v4` REST base URL | Existing integrations depend on it |
| Internal product modules (NG SAST, OSS SCA, secrets) | Same engines |
| Output formats (SARIF, JSON, build rules YAML) | Same schemas |

The CLI and API surface are intentionally stable. The rebrand is a UX / branding layer; the integration contract is unchanged.

## Why is the folder still called `qwiet/`?

This skills repo has `skills/qwiet/` as the folder name. Reasons:

1. **Continuity for users**. Slash commands like `/qwiet-analyzing` were already in muscle memory. Renaming the folder would break the slash command without delivering value.
2. **CLI mental model**. The CLI is `sl`, not `harness-sast-sca`, so a folder named `harness-sast-sca/` doesn't actually match what users invoke.
3. **Brand-name churn**. Best to wait for one cycle of stability before renaming again.

Each skill body adds a one-line "Branding note" callout reminding users the product is now Harness SAST and SCA. The folder can be renamed in a future major version if the muscle-memory cost decays.

## Why are env vars still `SHIFTLEFT_*` and `QWIET_*`?

`sl analyze` accepts both prefixes:

- `SHIFTLEFT_*`  -  most env vars (auth, scan flags, behavior)
- `QWIET_*`  -  a few flags added during the Qwiet phase (`QWIET_DISABLE_MULTI_LANGUAGE_ANALYSIS`, `QWIET_GITIGNORE_ROOT`)

These are not migrated to `HARNESS_*` because that prefix would collide with platform-wide Harness env vars in CI. Keep using the historical names; they'll continue to work.

## Why does the API hostname stay `app.shiftleft.io`?

The platform's API hostname is `app.shiftleft.io`. There's no plan to migrate this to a Harness subdomain in the short term. It's an API endpoint, not a user-facing URL  -  invisible to most users. Migrating would force every customer's CI to update tokens and base URLs, which has no business benefit.

## Where are the docs?

| Topic | Source of truth |
|-------|-----------------|
| CLI surface | `sl <cmd> --help` (this is the only fully-current source) |
| API endpoints | `app.shiftleft.io/api/v4` documentation (slowly being migrated to developer.harness.io) |
| Build rules schema | `shiftleft.yml` reference + this repo's `build-rules-yaml.md` |
| Product features | `developer.harness.io/docs/security-testing-orchestration` (newer) and `docs.shiftleft.io` (legacy, mostly still accurate) |

When references conflict, **trust the CLI's own `--help` output** over external docs.

## Is there an MCP server?

**No.** As of authoring, Harness SAST and SCA does not expose an MCP server. Skills are CLI- and REST-driven only. If/when an MCP appears, the skills can grow MCP integration alongside the existing CLI paths  -  they don't conflict.

## Skill conventions in this repo

- All Qwiet skills include a "Branding note" callout near the top.
- Skill descriptions mention "Harness SAST and SCA (formerly Qwiet AI / ShiftLeft)" once for searchability.
- CLI commands stay as `sl ...`. Don't try to alias them.
- Env vars stay as `SHIFTLEFT_*` / `QWIET_*`. Don't try to migrate them.
- API base stays as `https://app.shiftleft.io/api/v4`.

## See also

- `sl-cli-reference.md`  -  full CLI surface
- `build-rules-yaml.md`  -  `shiftleft.yml` schema
- `rest-api-reference.md`  -  REST endpoints
- `sarif-output-shape.md`  -  SARIF format
