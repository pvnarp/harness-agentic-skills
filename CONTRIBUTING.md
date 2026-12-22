# Contributing to Harness Agentic Skills

Thanks for your interest in contributing. This repo contains AI assistant skills for the Harness platform -- covering CI/CD and platform (Harness), API security (Traceable), and static analysis (Harness SAST and SCA, formerly Qwiet AI / ShiftLeft).

## Getting started

```bash
git clone https://github.com/<your-fork>/harness-agentic-skills.git
cd harness-agentic-skills
git checkout -b feature/my-new-skill
```

## Skill structure

Each skill lives in its own directory under `skills/<product>/<skill-name>/`:

```
skills/harness/my-skill/
├── SKILL.md                # Skill definition (required)
└── references/             # Supporting files loaded on demand (optional)
    ├── report-templates.md
    └── examples.md
```

### SKILL.md format

```yaml
---
name: my-skill
description: >-
  Clear description of WHAT the skill does, WHEN to use it, and trigger phrases.
  Keep under 1024 characters. Avoid XML angle brackets.
metadata:
  author: Harness
  version: 1.0.0
  mcp-server: harness/mcp-server
license: Apache-2.0
compatibility: Requires Harness MCP server (harness/mcp-server)
---

# My Skill

Brief summary of what this skill does.

## Instructions

Step-by-step instructions for the assistant to follow.

## Examples

Real invocation examples.

## Troubleshooting

Common errors and their solutions.
```

### Frontmatter fields

| Field | Required | Description |
|-------|----------|-------------|
| `name` | Yes | Kebab-case skill name matching the directory name |
| `description` | Yes | WHAT + WHEN + trigger phrases, under 1024 chars |
| `metadata.author` | Yes | `Harness` for skills in this repo |
| `metadata.version` | Yes | Semantic version (e.g., `1.0.0`) |
| `metadata.mcp-server` | Conditional | MCP server dependency (`harness/mcp-server`, `traceable-ai`). Use `none` for CLI-based skills. |
| `metadata.cli` | Conditional | CLI dependency (e.g. `sl` for Harness SAST and SCA) |
| `license` | Yes | `Apache-2.0` |
| `compatibility` | Yes | Runtime requirements |

### Description guidelines

- Start with what the skill does (verb phrase)
- Include when to use it and when NOT to use it
- Add trigger phrases users might say
- Stay under 1024 characters
- Do not use `<` or `>` in the description

### Reference files

Use `references/` for supplementary material the assistant loads on demand: report templates, role/resource tables, extended examples, schema details. Keep `SKILL.md` focused on core instructions.

## Adding a new skill

1. **Identify a real, recurring task** the assistant struggles with today. Skills should solve real problems, not document imagined ones.
2. **Create the directory** under the right product folder:
   ```bash
   mkdir -p skills/harness/my-new-skill        # Harness CI/CD
   mkdir -p skills/traceable/my-new-skill      # Traceable API security
   mkdir -p skills/qwiet/my-new-skill          # Harness SAST and SCA
   mkdir -p skills/cross-product/my-new-skill  # Cross-product orchestration
   ```
3. **Write the minimal SKILL.md.** If the assistant already knows it, don't repeat it.
4. **Add the skill to `.claude-plugin/plugin.json`** in the `skills` array (alphabetical) and create the symlink:
   ```bash
   ln -s ../../skills/<product>/<skill-name> .claude-plugin/skills/<skill-name>
   ```
5. **Add the skill to `README.md`** under the matching category section.
6. **Run validation**: `./scripts/validate-skills.sh`

## Modifying an existing skill

- Bump `metadata.version` when you change behavior
- Preserve existing trigger phrases when adding new ones
- Don't remove negative triggers (e.g., "Do NOT use for X")

## MCP tool reference

Harness skills use the [Harness MCP server](https://github.com/harness/mcp-server) which provides 11 generic tools:

| Tool | Purpose |
|------|---------|
| `harness:harness_list` | List resources by type |
| `harness:harness_get` | Get resource details |
| `harness:harness_create` | Create a resource |
| `harness:harness_update` | Update a resource |
| `harness:harness_delete` | Delete a resource |
| `harness:harness_execute` | Run/retry/sync/toggle/approve/reject/etc. |
| `harness:harness_search` | Search across resources |
| `harness:harness_describe` | Local registry metadata (no API call) |
| `harness:harness_schema` | JSON Schema or YAML examples for create/update |
| `harness:harness_diagnose` | Diagnose pipeline / connector / delegate / gitops issues |
| `harness:harness_status` | Real-time project health overview |

All tools dispatch via a `resource_type` parameter -- discover types with `harness:harness_describe`.

Traceable skills use 14 tools via the `traceable-ai` MCP server. See `CLAUDE.md` for the canonical list.

Harness SAST and SCA skills are CLI-based (`sl`) -- no MCP server.

## Style

- 2-space YAML indentation
- Kebab-case for skill and directory names
- Snake_case for identifiers in YAML examples
- Wrap long description values with `>-` (folded block scalar)

## Best-practices checklist

This repo follows Anthropic's [Skill authoring best practices](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices). Run through this before opening a PR.

### Core quality

- [ ] Description is specific and includes key terms
- [ ] Description includes both **what** and **when**
- [ ] Description uses third person, not "I" or "you"
- [ ] Description under 1024 characters
- [ ] Description has no XML angle brackets
- [ ] SKILL.md body under 500 lines (Anthropic recommendation)
- [ ] Body under 5000 words (validator cap)
- [ ] Bulky details live in `references/`, not inline
- [ ] No time-sensitive instructions ("after August 2025...")
- [ ] Consistent terminology throughout
- [ ] Examples are concrete, not abstract
- [ ] References are one level deep (SKILL.md → references/X.md, never deeper)
- [ ] Reference files over 100 lines have a table of contents
- [ ] Workflows have numbered steps

### Frontmatter

- [ ] `name` is kebab-case, max 64 chars, matches directory name
- [ ] `name` does not contain `claude` or `anthropic` (reserved)
- [ ] `description` is non-empty, max 1024 chars, no XML brackets
- [ ] No `README.md` inside the skill folder (all docs go in SKILL.md or references/)

### Anti-patterns to avoid

- [ ] No reserved words (`claude`, `anthropic`) in skill names
- [ ] No XML tags in descriptions
- [ ] No deprecated subcommands -- check live `harness:harness_describe` / `sl --help`

## Validation

```bash
./scripts/validate-skills.sh
```

Enforces:

- Frontmatter fields (name, description, metadata, license, compatibility)
- Kebab-case naming
- Description quality (under 1024 chars, trigger phrases, no XML brackets)
- Required sections (Instructions, Examples, Performance Notes, Troubleshooting)
- Body line/word count caps
- No `README.md` inside skill folders

The same checks run via GitHub Actions when started by hand.

## Pull requests

1. Run `./scripts/validate-skills.sh` and fix any errors
2. Update `README.md` and `.claude-plugin/plugin.json` if adding a skill
3. Write a clear PR description -- what the skill does and what real task it solves

## Commit messages

Imperative mood, lowercase first word, no trailing period:

```
add manage-pull-requests skill with reviewer and merge support
fix manage-feature-flags to use fme_feature_flag resource type
docs: clarify regional Traceable MCP URL convention
```

## Reporting issues

- Use GitHub Issues to report bugs or request new skills
- Include the skill name and the exact prompt that triggered unexpected behavior
- For Harness MCP issues, file at [`harness/mcp-server`](https://github.com/harness/mcp-server)
- For Traceable MCP issues, contact your Traceable support team

## License

By contributing, you agree your contributions are licensed under the [Apache License 2.0](LICENSE).
