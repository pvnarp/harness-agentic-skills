# Harness Agentic Skills

Repo of AI assistant skills for Harness CI/CD & platform, Traceable API security, and Harness SAST and SCA (formerly Qwiet AI / ShiftLeft).

This file is for **contributors working inside this repo**. End users get skills via the plugin (`.claude-plugin/`) or by copying skill folders to `~/.claude/skills/` -- they do not need this file.

For the full skill catalog, see `README.md`. For authoring rules, frontmatter spec, and the best-practices checklist, see `CONTRIBUTING.md`.

## Where things live

- `skills/<product>/<skill-name>/SKILL.md` -- one skill per directory. Frontmatter drives discovery.
- `skills/<product>/references/` -- supplementary material loaded on demand. One level deep only.
- `.claude-plugin/plugin.json` -- registers all skills for the plugin install.
- `.claude-plugin/skills/<skill-name>` -- symlink into `skills/<product>/<skill-name>`.
- `scripts/validate-skills.sh` -- frontmatter and structure validator. Runs in CI.
- `examples/harness/` -- reference YAML for Harness resources.

## Working rules

When **adding a skill**, do all four or the plugin and catalog drift out of sync:

1. Create `skills/<product>/<skill-name>/SKILL.md` with the frontmatter described in `CONTRIBUTING.md`.
2. Add the skill to `.claude-plugin/plugin.json` (alphabetical) and create the symlink under `.claude-plugin/skills/`.
3. Add the skill to the catalog section of `README.md`.
4. Run `./scripts/validate-skills.sh` -- must pass with 0 errors.

When **modifying** an existing skill, bump `metadata.version` and preserve existing trigger phrases.

CLI-based skills (currently the `qwiet/` family) declare `metadata.tool` instead of `metadata.mcp-server`. Do not put a `README.md` inside a skill folder -- the validator rejects it.

## Backends in use

- **Harness MCP** (`harness/mcp-server`): 11 generic tools dispatched by `resource_type` across 33 toolsets. Discover types with `harness:harness_describe` (no API call). Use `harness:harness_schema` for create/update payloads.
- **Traceable MCP** (region-scoped, e.g. `https://api.us1.traceable.ai/mcp`): 14 GraphQL-oriented tools. Auth header is `Authorization: <token>` (no `Bearer`).
- **Harness SAST and SCA** (CLI-only): `sl` binary plus REST at `https://app.shiftleft.io/api/v4`. No MCP server.

Full tool tables live in `CONTRIBUTING.md`.

## Calling conventions

**Harness MCP:**
- Ask for org and project if not known (or rely on `HARNESS_DEFAULT_ORG_ID` / `HARNESS_DEFAULT_PROJECT_ID`).
- Verify referenced resources exist with `harness:harness_list` before creating dependents.
- If the user pastes a Harness UI URL, pass it as the `url` parameter -- identifiers auto-extract.
- Set `HARNESS_SKIP_ELICITATION=1` for autonomous runs that must not block on confirmations.

**Traceable MCP** -- standard sequence for any data query:
1. `get_query_time_range` (always first)
2. `get_attribute_mappings(scope)` -- scopes: `API`, `SERVICE`, `DOMAIN`, `DOMAIN_EVENT`
3. `get_graphql_query_template_details(query_name, query_type)`
4. `execute_graphql_query(meta, query)`
5. `get_display_urls(scope, ids)` for UI deep links

Special prerequisites: call `get_threat_activity_timerange` before any `threatActivity` query, and `get_vuln_enum_filter_supported_values` before any `vulnerabilitiesV3` query.

GraphQL syntax patterns and the domain model live in `skills/traceable/references/query-guide.md` and `skills/traceable/references/domain-model.md` -- that's the source of truth, don't duplicate it here.
