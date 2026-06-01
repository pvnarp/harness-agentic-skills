# Harness Agentic Skills

> **TL;DR.** Drop-in AI assistant skills that turn **Claude Code** into a productive operator across **[Harness](https://harness.io) CI/CD & platform**, **[Traceable](https://traceable.ai) API security**, and **[Harness SAST and SCA](https://www.harness.io/products/sast-sca)** (formerly Qwiet AI / ShiftLeft). Clone, gather a handful of tokens, run `setup.sh`, and start asking Claude Code to build pipelines, audit APIs, and scan code.

[![License: Apache 2.0](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE)

```
You: /creating-pipelines build-and-deploy our payment-service to staging
You: /discovering-shadow-apis on the prod environment, last 30 days
You: /qwiet-analyzing the current repo and gate CI on critical findings
You: /deploying-securely payment-service to staging
```

Each `/<skill>` is a `SKILL.md` file under `skills/`. Claude Code discovers skills from each `SKILL.md`'s frontmatter -- the `description` field tells Claude when to fire it -- and follows that skill's instructions, calling Harness MCP, Traceable MCP, or the `sl` CLI as needed. The repo's `CLAUDE.md` is contributor-only context (rules for adding skills, validation, layout); end users do not need to copy it.

> **Tested on:** Claude Code only. Skills are plain Markdown so other tools that support project instructions (Cursor, GitHub Copilot, Codex, Windsurf) can theoretically consume them, but those flows are not validated.

---

## Table of contents

1. [What you'll need](#1-what-youll-need)
2. [Install](#2-install)
3. [Smoke test](#3-smoke-test)
4. [Using with Claude Code](#4-using-with-claude-code)
5. [Example workflows](#5-example-workflows)
6. [What's in the catalog](#6-whats-in-the-catalog)
7. [How a skill actually runs](#7-how-a-skill-actually-runs)
8. [Project structure](#8-project-structure)
9. [Validation](#9-validation)
10. [Troubleshooting](#10-troubleshooting)
11. [Contributing](#11-contributing)

---

## 1. What you'll need

Collect these values before running setup. Most installation pain comes from missing or wrong-region credentials -- get them up front and the rest is mechanical.

### Required for any product

- [ ] **[Claude Code](https://claude.com/claude-code)** installed.
- [ ] **Git** and **Node.js 20+** (for `npx`, used to launch MCP servers).

### Harness MCP (CI/CD, GitOps, SCS, STO, AI Evals)

- [ ] **Harness PAT** (Personal Access Token).
- [ ] **Harness account base URL** if your tenant isn't `https://app.harness.io`.
- [ ] **Default org and project IDs** (optional, but recommended).

### Traceable MCP (API security)

- [ ] **Traceable platform token**.
- [ ] **Tenant region URL** in the form `https://api.<region>.traceable.ai/mcp`. The subdomain matches whatever region your Traceable UI lives on.

### Harness SAST and SCA (CLI-only, no MCP today)

- [ ] **`sl` CLI binary** installed and on `$PATH`.
- [ ] **SAST/SCA org ID**.
- [ ] **SAST/SCA access token**.

### Suggested: a single env file

Drop the values into `~/.config/harness-skills/.env` (chmod 600) so you never paste a secret on the command line:

```bash
# Harness MCP
export HARNESS_API_KEY="<your-harness-pat>"
export HARNESS_BASE_URL="https://app.harness.io"
export HARNESS_DEFAULT_ORG_ID="<org-id>"
export HARNESS_DEFAULT_PROJECT_ID="<project-id>"

# Traceable MCP
export TRACEABLE_PLATFORM_TOKEN="<your-traceable-platform-token>"
export TRACEABLE_API_ENDPOINT="api.us1.traceable.ai"

# Harness SAST and SCA
export SHIFTLEFT_ORG_ID="<your-org-id>"
export SHIFTLEFT_ACCESS_TOKEN="<your-access-token>"
```

Then `source ~/.config/harness-skills/.env` once per shell.

---

## 2. Install

Pick your install path. **Option A** is the recommended Claude Code plugin install. **Option B** is a manual copy -- useful if you don't want a plugin or want to cherry-pick skills.

### Option A - Claude Code plugin (recommended)

#### Step 1 - Clone the repo

```bash
git clone https://github.com/<owner>/harness-agentic-skills.git
cd harness-agentic-skills
```

#### Step 2 - Source your env (if you made one)

```bash
source ~/.config/harness-skills/.env
```

#### Step 3 - Run the bootstrap

```bash
./setup.sh
```

`setup.sh` registers both MCP servers with Claude Code (user scope), verifies the `sl` CLI, and installs the skills plugin. It prompts for any value not already in your env.

If you'd rather configure manually:

```bash
# Harness MCP
claude mcp add harness -s user \
  -e HARNESS_API_KEY="$HARNESS_API_KEY" \
  -e HARNESS_BASE_URL="${HARNESS_BASE_URL:-https://app.harness.io}" \
  -e HARNESS_DEFAULT_ORG_ID="$HARNESS_DEFAULT_ORG_ID" \
  -- npx -y harness-mcp-v2

# Traceable MCP (use the regional URL that matches your tenant)
claude mcp add traceable-ai -s user --transport http \
  "https://${TRACEABLE_API_ENDPOINT}/mcp" \
  --header "Authorization: $TRACEABLE_PLATFORM_TOKEN"

# Harness SAST and SCA CLI
sl auth --org "$SHIFTLEFT_ORG_ID" --token "$SHIFTLEFT_ACCESS_TOKEN"
```

#### Step 4 - Install the skills plugin

```bash
# Add this repo as a local marketplace (one-time per machine)
claude plugin marketplace add "$(pwd)" --scope user

# Install the plugin
claude plugin install harness-agentic-skills@harness-agentic-skills
```

Verify:

```bash
claude plugin list
# expect: harness-agentic-skills@harness-agentic-skills  enabled
```

To uninstall later:

```bash
claude plugin uninstall harness-agentic-skills
claude plugin marketplace remove harness-agentic-skills
```

#### Step 5 - Confirm everything is wired up

```bash
claude mcp list
# expect both: harness ... ✓ Connected   and   traceable-ai ... ✓ Connected

[ -f "$HOME/.shiftleft/config.json" ] && echo "sl is authenticated" || echo "Run sl auth"
```

You're done. Skills are available in any Claude Code session as `/<skill-name>`.

---

### Option B - Manual install (no plugin)

Use this if you want to cherry-pick skills, run without the plugin system, or already have a `~/.claude/skills/` workflow.

Claude Code auto-loads skills placed under `~/.claude/skills/` (user scope) or `<project>/.claude/skills/` (project scope). Each skill's folder is the unit you copy.

#### Copy all 57 skills (user scope)

```bash
git clone https://github.com/<owner>/harness-agentic-skills.git
cd harness-agentic-skills

mkdir -p ~/.claude/skills
cp -R skills/harness/*        ~/.claude/skills/
cp -R skills/traceable/*      ~/.claude/skills/
cp -R skills/qwiet/*          ~/.claude/skills/
cp -R skills/cross-product/*  ~/.claude/skills/
```

#### Copy a single skill

```bash
cp -R skills/traceable/discovering-shadow-apis ~/.claude/skills/
```

#### Project-scoped install (only for one repo)

```bash
mkdir -p /path/to/your-project/.claude/skills
cp -R skills/harness/creating-pipelines /path/to/your-project/.claude/skills/
```

#### Verify

```bash
ls ~/.claude/skills/
# expect: analyzing-auth-coverage, creating-pipelines, ... etc
```

Open Claude Code (`claude`) and type `/` -- the skill names should autocomplete.

You still need to configure the MCP servers (Step 3 above) and `sl` CLI for the skills to actually call Harness/Traceable/SAST APIs. The skill files describe behavior; the MCP servers do the work.

---

## 3. Smoke test

Once `claude mcp list` is green and skills are installed (Option A or B), try one prompt per product. Each is a tiny read-only call that confirms credentials and connectivity.

### Harness - list pipelines

```
List all pipelines in my default Harness project.
```

Expected: Claude calls `harness:harness_list` with `resource_type: "pipeline"`. If your default org/project is set, it returns names + identifiers. If not, Claude asks for them.

### Traceable - count APIs

```
How many APIs are in our Traceable inventory? Use a 7-day window.
```

Expected: Claude calls `traceable-ai:get_query_time_range`, then `traceable-ai:execute_graphql_query` against the `entities` query for scope `API`. Returns a total count.

### Harness SAST and SCA - list apps

```
List all apps registered in my Harness SAST and SCA org.
```

Expected: Claude shells out to `sl` and the REST API and returns the app names.

If all three pass you're ready to use the catalog.

---

## 4. Using with Claude Code

If you used Option A (plugin), skills are available in any Claude Code session, regardless of working directory:

```bash
claude
```

If you used Option B (manual copy to `~/.claude/skills/`), same thing -- Claude Code auto-loads them.

Just describe what you want -- "create a CI pipeline for my Node.js service", "show me shadow APIs in prod", "scan this repo for secrets". Claude picks the matching skill and follows its instructions. You can also invoke a specific skill directly: `/creating-pipelines build a CI pipeline for ...`.

---

## 5. Example workflows

Real multi-skill chains. Each starts with a single prompt; Claude picks the right skill, and that skill chains into others via the `## Related skills` section in each `SKILL.md`. You don't have to know which skills to call -- Claude figures out the dependency graph.

Examples are ordered from **read-only / analytical** (safe to run anywhere) to **mutating** (creates, deploys, opens PRs) at the bottom.

---

### Read-only: inventory, posture, and analysis

These workflows query, summarize, and report. They don't change anything in Harness, Traceable, or your repos -- safe to try first.

#### Map your API attack surface

> "Show me every external-facing API across our prod environments, ranked by risk, with PII exposure and auth gaps called out."

1. [`/mapping-environments`](skills/traceable/mapping-environments/SKILL.md) -- enumerate environments, services, domains.
2. [`/inventorying-apis`](skills/traceable/inventorying-apis/SKILL.md) -- catalog of APIs across them.
3. [`/mapping-attack-surface`](skills/traceable/mapping-attack-surface/SKILL.md) -- external-facing subset with scoring.
4. [`/analyzing-pii-exposure`](skills/traceable/analyzing-pii-exposure/SKILL.md) + [`/analyzing-auth-coverage`](skills/traceable/analyzing-auth-coverage/SKILL.md) -- PII flows and unauthenticated endpoints.
5. [`/prioritizing-findings`](skills/traceable/prioritizing-findings/SKILL.md) -- composite ranking.

#### Find shadow and zombie APIs

> "What APIs are live in prod that aren't in our OpenAPI spec, and which haven't seen traffic in 30 days?"

1. [`/discovering-shadow-apis`](skills/traceable/discovering-shadow-apis/SKILL.md) -- undocumented and zombie APIs with risk.
2. [`/tracking-api-changes`](skills/traceable/tracking-api-changes/SKILL.md) -- inventory drift, new/removed endpoints.
3. [`/engineering-deep-dive`](skills/traceable/engineering-deep-dive/SKILL.md) -- pull sample spans for the suspicious ones.

#### Quarterly CISO security briefing

> "Build a CISO briefing covering API security posture, code security findings, and DORA metrics for Q3."

1. [`/inventorying-apis`](skills/traceable/inventorying-apis/SKILL.md) -- scope of APIs in the org.
2. [`/discovering-shadow-apis`](skills/traceable/discovering-shadow-apis/SKILL.md), [`/analyzing-pii-exposure`](skills/traceable/analyzing-pii-exposure/SKILL.md), [`/analyzing-auth-coverage`](skills/traceable/analyzing-auth-coverage/SKILL.md) -- dimension-specific risk lenses.
3. [`/assessing-risk`](skills/traceable/assessing-risk/SKILL.md) + [`/prioritizing-findings`](skills/traceable/prioritizing-findings/SKILL.md) -- composite risk score and top findings.
4. [`/reporting-security-posture`](skills/harness/reporting-security-posture/SKILL.md) -- SCS / STO platform summary.
5. [`/reporting-dora-metrics`](skills/harness/reporting-dora-metrics/SKILL.md) -- delivery health.
6. [`/briefing-ciso`](skills/traceable/briefing-ciso/SKILL.md) -- synthesize the executive narrative.

Or in one command: [`/reviewing-security-posture`](skills/cross-product/reviewing-security-posture/SKILL.md), which orchestrates all of the above.

#### Audit a noisy pipeline

> "Pipeline `payments-deploy` has been flaky all week. Show me failure patterns and the worst offenders."

1. [`/visualizing-pipelines`](skills/harness/visualizing-pipelines/SKILL.md) -- Gantt timelines and stage flow DAGs across recent runs.
2. [`/debugging-pipelines`](skills/harness/debugging-pipelines/SKILL.md) -- diagnose specific failed executions.
3. [`/reporting-dora-metrics`](skills/harness/reporting-dora-metrics/SKILL.md) -- change-failure rate, lead time impact.
4. [`/reporting-audit-events`](skills/harness/reporting-audit-events/SKILL.md) -- who changed what on the pipeline before it broke.

#### Cloud cost review

> "Show me top cost drivers in AWS this month, anomalies, and Harness CCM recommendations we haven't acted on."

1. [`/analyzing-costs`](skills/harness/analyzing-costs/SKILL.md) -- perspectives, breakdowns, anomalies, recommendations.
2. [`/checking-gitops-status`](skills/harness/checking-gitops-status/SKILL.md) -- correlate spend with what's actually deployed.

#### Compliance evidence pull

> "Pull the audit trail and SBOM evidence I need for our SOC 2 review of the last 90 days."

1. [`/reporting-audit-events`](skills/harness/reporting-audit-events/SKILL.md) -- audit trails (SOC 2, GDPR, HIPAA filtering).
2. [`/reporting-security-posture`](skills/harness/reporting-security-posture/SKILL.md) -- SBOMs, BOM violations, chain-of-custody attestations.
3. [`/reporting-compliance`](skills/traceable/reporting-compliance/SKILL.md) -- API findings mapped to SOC 2, PCI-DSS, OWASP, HIPAA, GDPR.

#### Active threat triage (read-only)

> "We're seeing a spike in 500 errors on the checkout API and security thinks it's an attack. Investigate and tell me what's happening."

1. [`/investigating-threats`](skills/traceable/investigating-threats/SKILL.md) -- threat activity, actor IPs, attack patterns.
2. [`/responding-to-incidents`](skills/traceable/responding-to-incidents/SKILL.md) -- blast radius, lateral movement check.
3. [`/engineering-deep-dive`](skills/traceable/engineering-deep-dive/SKILL.md) -- per-API root cause with sample spans.

(See the **mutating** section below for the full incident-to-hotfix flow.)

#### Review a pull request before merging

> "Review PR #482 -- what does it change, who reviewed it, are checks green, and does the diff touch any sensitive paths?"

1. [`/managing-pull-requests`](skills/harness/managing-pull-requests/SKILL.md) -- PR details, comments, reviewers, checks, activity.
2. [`/managing-code-repos`](skills/harness/managing-code-repos/SKILL.md) -- file content and protection rules on the touched paths.
3. [`/qwiet-reviewing-findings`](skills/qwiet/qwiet-reviewing-findings/SKILL.md) -- delta findings vs. base branch.

#### Baseline an API's normal behavior

> "Establish a behavior baseline for `/checkout` and tell me what's drifted in the last 7 days."

1. [`/baselining-api-behavior`](skills/traceable/baselining-api-behavior/SKILL.md) -- normal patterns and anomalies.
2. [`/benchmarking-posture`](skills/traceable/benchmarking-posture/SKILL.md) -- compare across environments / time.

---

### Mutating: changes Harness, opens PRs, deploys

These workflows create resources, open PRs, run pipelines, or modify state. Review the plan before approving.

#### Onboard a new microservice end-to-end

> "Set up Harness for our new `payments-api` service: GitHub connector, secrets for the build, a Kubernetes service definition, a staging environment, and a CI pipeline that builds and pushes a Docker image."

1. [`/managing-secrets`](skills/harness/managing-secrets/SKILL.md) -- browse existing secrets, surface what to author via UI / Terraform.
2. [`/creating-connectors`](skills/harness/creating-connectors/SKILL.md) -- GitHub + Docker registry connectors.
3. [`/creating-services`](skills/harness/creating-services/SKILL.md) -- Kubernetes service with manifest references.
4. [`/creating-environments`](skills/harness/creating-environments/SKILL.md) -- staging env.
5. [`/creating-infrastructures`](skills/harness/creating-infrastructures/SKILL.md) -- K8s infra in staging.
6. [`/creating-pipelines`](skills/harness/creating-pipelines/SKILL.md) -- CI pipeline with Docker build/push.
7. [`/creating-triggers`](skills/harness/creating-triggers/SKILL.md) -- webhook trigger on PR merge.

#### Active threat triage to deployed hotfix

> "We're seeing a spike in 500 errors on the checkout API and the security team thinks it's an attack. Investigate, find the root cause, and ship a hotfix."

1. [`/investigating-threats`](skills/traceable/investigating-threats/SKILL.md) -- threat activity, actor IPs, attack patterns.
2. [`/responding-to-incidents`](skills/traceable/responding-to-incidents/SKILL.md) -- blast radius, lateral movement check.
3. [`/engineering-deep-dive`](skills/traceable/engineering-deep-dive/SKILL.md) -- per-API root cause with sample spans.
4. [`/going-incident-to-fix`](skills/cross-product/going-incident-to-fix/SKILL.md) orchestrates:
   - [`/managing-pull-requests`](skills/harness/managing-pull-requests/SKILL.md) for the fix PR
   - [`/qwiet-analyzing`](skills/qwiet/qwiet-analyzing/SKILL.md) to confirm no new findings
   - [`/running-pipelines`](skills/harness/running-pipelines/SKILL.md) for the hotfix deploy
   - [`/managing-approvals`](skills/harness/managing-approvals/SKILL.md) for the prod approval gate
5. [`/remediating-vulnerabilities`](skills/traceable/remediating-vulnerabilities/SKILL.md) -- verify the fix dropped the threat indicator post-deploy.

#### Block a CVE-vulnerable dependency before it ships

> "Find every artifact in our supply chain that uses log4j-core 2.14.1 and open remediation PRs."

1. [`/reporting-security-posture`](skills/harness/reporting-security-posture/SKILL.md) drills via:
   - `scs_component_search` to find every artifact using the vulnerable component.
   - `scs_component_remediation` to identify the safe upgrade target version.
   - `scs_remediation_pr` to open one PR per affected repo.
2. [`/managing-pull-requests`](skills/harness/managing-pull-requests/SKILL.md) -- track / merge the PRs as they get approved.
3. [`/qwiet-analyzing`](skills/qwiet/qwiet-analyzing/SKILL.md) -- run SAST/SCA on each fixed branch to confirm.
4. [`/creating-policies`](skills/harness/creating-policies/SKILL.md) -- add a policy that blocks future builds containing this CVE.

#### Secure deployment with code + API gates

> "Deploy `inventory-api` to staging with full security validation."

[`/deploying-securely`](skills/cross-product/deploying-securely/SKILL.md) chains:

1. [`/qwiet-analyzing`](skills/qwiet/qwiet-analyzing/SKILL.md) -- SAST/SCA scan; gate on critical findings.
2. [`/qwiet-reviewing-findings`](skills/qwiet/qwiet-reviewing-findings/SKILL.md) -- review and triage.
3. [`/running-pipelines`](skills/harness/running-pipelines/SKILL.md) -- CI build + deploy to staging.
4. [`/inventorying-apis`](skills/traceable/inventorying-apis/SKILL.md) -- confirm the new endpoints registered.
5. [`/analyzing-auth-coverage`](skills/traceable/analyzing-auth-coverage/SKILL.md) + [`/discovering-shadow-apis`](skills/traceable/discovering-shadow-apis/SKILL.md) -- confirm no new unauth or shadow endpoints landed.
6. Decision: rollback or promote to prod.

#### Migrate a v0 pipeline to v1

> "Convert our `payments-deploy` v0 pipeline to v1 syntax and open a PR with the new YAML."

1. [`/migrating-pipelines`](skills/harness/migrating-pipelines/SKILL.md) -- generate the v1 equivalent.
2. [`/creating-pipelines-v1`](skills/harness/creating-pipelines-v1/SKILL.md) -- validate and apply.
3. [`/managing-pull-requests`](skills/harness/managing-pull-requests/SKILL.md) -- open the PR with the diff.

#### Roll out a feature flag with safety gates

> "Ship `new-checkout` as a feature flag at 5% in prod, then ramp to 50% if error rate stays flat for 24h."

1. [`/managing-feature-flags`](skills/harness/managing-feature-flags/SKILL.md) -- create flag, segments, 5% rollout, change request.
2. [`/baselining-api-behavior`](skills/traceable/baselining-api-behavior/SKILL.md) -- confirm error-rate baseline before ramp.
3. [`/managing-approvals`](skills/harness/managing-approvals/SKILL.md) -- gate the 50% step on human approval.

#### Set up nightly LLM regression evals

> "I built a support agent. Set up nightly evals to catch quality regressions."

1. [`/managing-secrets`](skills/harness/managing-secrets/SKILL.md) -- register the model API key.
2. [`/managing-ai-evals`](skills/harness/managing-ai-evals/SKILL.md) -- dataset + model + target + metric set + evaluation, then a suite with a cron schedule.
3. [`/creating-agent-templates`](skills/harness/creating-agent-templates/SKILL.md) (optional) -- if the target itself is a Harness agent.
4. [`/reporting-dora-metrics`](skills/harness/reporting-dora-metrics/SKILL.md) -- fold AI usage / impact metrics into the DORA report.

#### Run a chaos experiment against staging

> "Run a pod-delete chaos experiment against the `checkout` deployment in staging and confirm the SLO held."

1. [`/running-chaos-experiments`](skills/harness/running-chaos-experiments/SKILL.md) -- ChaosGuard-gated pod-delete experiment.
2. [`/baselining-api-behavior`](skills/traceable/baselining-api-behavior/SKILL.md) -- confirm error / latency stayed within baseline during the blast.
3. [`/checking-gitops-status`](skills/harness/checking-gitops-status/SKILL.md) -- verify the deployment self-healed.

---

## 6. What's in the catalog

Run `ls skills/*/` for the live list. As of writing:

### Harness - CI/CD & Platform

**Pipeline & Execution** -- `/creating-pipelines`, `/creating-pipelines-v1`, `/creating-triggers`, `/managing-templates`, `/running-pipelines`, `/managing-approvals`, `/debugging-pipelines`, `/visualizing-pipelines`, `/migrating-pipelines`

**Infrastructure & Resources** -- `/creating-services`, `/creating-environments`, `/creating-infrastructures`, `/creating-connectors`, `/managing-secrets`, `/managing-overrides`, `/managing-iacm`

**Code & Pull Requests** -- `/managing-code-repos`, `/managing-pull-requests`

**Access Control & Feature Flags** -- `/managing-users`, `/managing-roles`, `/managing-feature-flags`

**Observability & Governance** -- `/analyzing-costs`, `/reporting-security-posture`, `/reporting-dora-metrics`, `/checking-gitops-status`, `/running-chaos-experiments`, `/reporting-audit-events`, `/creating-policies`, `/creating-agent-templates`, `/managing-ai-evals`, `/managing-database-devops`

### Traceable - API Security

**Foundational** -- `/inventorying-apis`, `/assessing-risk`, `/mapping-environments`

**Investigation** -- `/discovering-shadow-apis`, `/analyzing-pii-exposure`, `/analyzing-auth-coverage`, `/investigating-threats`, `/mapping-attack-surface`

**Reporting** -- `/briefing-ciso`, `/engineering-deep-dive`, `/prioritizing-findings`, `/reporting-compliance`

**Operations** -- `/remediating-vulnerabilities`, `/responding-to-incidents`, `/tracking-api-changes`, `/baselining-api-behavior`, `/benchmarking-posture`, `/orchestrating-traceable-skills`

### Harness SAST and SCA - Static Analysis

`/qwiet-analyzing`, `/qwiet-reviewing-findings`, `/qwiet-managing-policies`, `/qwiet-scanning-secrets`, `/qwiet-integrating`

> The folder is `skills/qwiet/` for continuity -- the product is now Harness SAST and SCA.

### Cross-Product Orchestration

`/deploying-securely`, `/going-incident-to-fix`, `/reviewing-security-posture`

For full descriptions, see [`CLAUDE.md`](CLAUDE.md).

---

## 7. How a skill actually runs

Mental model when you type `/creating-pipelines ...`:

```
You ──▶ Claude Code ──▶ reads CLAUDE.md ──▶ matches "/creating-pipelines"
                                                │
                                                ├──▶ loads skills/harness/creating-pipelines/SKILL.md
                                                │
                                                └──▶ follows the skill's instructions
                                                          │
                                                          ├──▶ calls Harness MCP (harness_schema, harness_list, harness_create, ...)
                                                          │       which talks to https://app.harness.io
                                                          │
                                                          ├──▶ for Traceable skills: calls Traceable MCP at api.<region>.traceable.ai
                                                          │
                                                          └──▶ for Harness SAST and SCA skills: shells out to sl and the REST API
```

The skill files are the system prompts that turn a generic LLM into a Harness-aware operator. The MCP servers are the hands.

---

## 8. Project structure

```
harness-agentic-skills/
├── CLAUDE.md                        # Canonical router (Claude Code reads this)
├── README.md                        # This file
├── CONTRIBUTING.md                  # How to add or modify skills
├── LICENSE                          # Apache 2.0
├── setup.sh                         # Bootstrap MCP servers + sl CLI + plugin
├── .claude-plugin/
│   ├── plugin.json                  # Claude Code plugin manifest
│   ├── marketplace.json             # Local marketplace manifest
│   └── skills/                      # Symlinks to skills/* (used by the plugin)
├── .github/
│   └── workflows/validate-skills.yml  # CI: runs validate-skills.sh on PRs
├── scripts/
│   └── validate-skills.sh           # Frontmatter + format validator
├── skills/
│   ├── harness/                     # Harness CI/CD & platform (MCP-backed)
│   ├── traceable/                   # Traceable API security (MCP-backed)
│   │   └── references/              # Shared GraphQL guide + domain model
│   ├── qwiet/                       # Harness SAST and SCA (CLI-backed)
│   └── cross-product/               # Orchestration across 2+ products
└── examples/
    └── harness/                     # Reference YAML examples
```

---

## 9. Validation

```bash
./scripts/validate-skills.sh
```

Enforces:

- YAML frontmatter (name, description, metadata, license, compatibility)
- Kebab-case naming
- Description under 1024 chars with trigger phrases, no XML brackets
- Required sections (Instructions, Examples, Performance Notes, Troubleshooting)
- 5000-word body cap, 500-line warning

GitHub Actions runs the same checks on every PR (`.github/workflows/validate-skills.yml`).

---

## 10. Troubleshooting

### `claude mcp list` shows the server but it's not Connected

- **Wrong PAT scope.** Harness PATs need at least *Account Viewer* + the resources the skill touches (e.g. *Pipeline Edit*). Generate a broader PAT and re-add the server.
- **HTTPS-only.** The MCP refuses `http://` URLs by default. Either switch to HTTPS or set `HARNESS_ALLOW_HTTP=1` (local dev only).
- **Token expired.** PATs default to 90 days. Rotate via the Harness UI and re-run `claude mcp add`.

### Traceable MCP returns 401

- **Wrong region.** A `us1` token can't talk to `api.eu.traceable.ai/mcp`. Match the host to your tenant.
- **Wrong header format.** The header is `Authorization: <token>` -- no `Bearer` prefix.

### `sl auth` fails

- **Token format.** Harness SAST and SCA access tokens are JWTs (long base64-ish strings starting with `eyJ`). If yours doesn't, you've copied the org ID instead of the token.
- **Org ID mismatch.** The org ID on the token must match the `--org` you pass.

### Skills don't appear in Claude Code

- **Plugin install:** check `claude plugin list`. If the plugin isn't listed, re-run Step 4.
- **Manual install:** check `ls ~/.claude/skills/` -- the directories must be at this path, not nested deeper.
- **MCP not loaded:** MCP servers register at Claude Code startup. After `claude mcp add ...`, fully exit Claude Code and relaunch -- new tools won't appear in an existing session.

---

## 11. Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for the full guide on adding or modifying skills.

Quick rules:
- One skill per directory under `skills/<product>/<skill-name>/SKILL.md`
- Add the skill to `CLAUDE.md`, `README.md`, and `.claude-plugin/plugin.json`
- Run `./scripts/validate-skills.sh` before opening a PR
- For CLI-based skills, declare `metadata.cli` instead of `metadata.mcp-server`

---

## License

[Apache License 2.0](LICENSE)
