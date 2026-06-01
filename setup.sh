#!/usr/bin/env bash
# Bootstrap script for harness-agentic-skills
# Configures both MCP servers (Harness + Traceable), verifies the Harness
# SAST and SCA CLI (`sl`), and installs the skills plugin into Claude Code.

set -euo pipefail

green()  { printf '\033[0;32m%s\033[0m\n' "$1"; }
red()    { printf '\033[0;31m%s\033[0m\n' "$1"; }
yellow() { printf '\033[0;33m%s\033[0m\n' "$1"; }

echo "================================"
echo "Harness Agentic Skills Setup"
echo "================================"
echo ""

# --- Harness MCP ---
echo "1. Harness MCP Server"
echo "---------------------"

if [[ -z "${HARNESS_API_KEY:-}" ]]; then
  read -rp "Enter your Harness PAT (Personal Access Token): " HARNESS_API_KEY
fi

HARNESS_BASE_URL="${HARNESS_BASE_URL:-https://app.harness.io}"

if [[ -z "${HARNESS_DEFAULT_ORG_ID:-}" ]]; then
  read -rp "Enter your default Harness org ID: " HARNESS_DEFAULT_ORG_ID
fi

if command -v claude &>/dev/null; then
  claude mcp add harness -s user \
    -e "HARNESS_API_KEY=$HARNESS_API_KEY" \
    -e "HARNESS_BASE_URL=$HARNESS_BASE_URL" \
    -e "HARNESS_DEFAULT_ORG_ID=$HARNESS_DEFAULT_ORG_ID" \
    -- npx -y harness-mcp-v2
  green "Harness MCP configured for Claude Code (user scope)"
else
  yellow "Claude Code CLI not found. Install from https://claude.com/claude-code"
  echo "Manual setup: claude mcp add harness -s user -e HARNESS_API_KEY=<pat> -e HARNESS_BASE_URL=$HARNESS_BASE_URL -e HARNESS_DEFAULT_ORG_ID=<org> -- npx -y harness-mcp-v2"
fi

echo ""

# --- Traceable MCP ---
echo "2. Traceable MCP Server"
echo "-----------------------"

if [[ -z "${TRACEABLE_PLATFORM_TOKEN:-}" ]]; then
  read -rp "Enter your Traceable platform token: " TRACEABLE_PLATFORM_TOKEN
fi

# Region defaults: us1, us9, eu (override with TRACEABLE_REGION or paste a full URL).
TRACEABLE_REGION="${TRACEABLE_REGION:-us1}"
TRACEABLE_API_URL="${TRACEABLE_API_URL:-https://api.${TRACEABLE_REGION}.traceable.ai/mcp}"
read -rp "Traceable MCP URL [$TRACEABLE_API_URL]: " input_url
TRACEABLE_API_URL="${input_url:-$TRACEABLE_API_URL}"

if command -v claude &>/dev/null; then
  claude mcp add traceable-ai -s user --transport http \
    "$TRACEABLE_API_URL" \
    --header "Authorization: $TRACEABLE_PLATFORM_TOKEN"
  green "Traceable MCP configured for Claude Code (user scope)"
else
  yellow "Claude Code CLI not found."
  echo "Manual setup: claude mcp add traceable-ai -s user --transport http $TRACEABLE_API_URL --header 'Authorization: <token>'"
fi

echo ""

# --- Harness SAST and SCA CLI (formerly Qwiet AI / ShiftLeft) ---
echo "3. Harness SAST and SCA CLI ('sl')"
echo "----------------------------------"

if command -v sl &>/dev/null; then
  SL_VERSION=$(sl --version 2>/dev/null || echo "unknown")
  green "sl CLI found: $SL_VERSION"

  if [[ -f "$HOME/.shiftleft/config.json" ]]; then
    green "Harness SAST and SCA authentication configured"
  else
    yellow "Not authenticated. Run: sl auth --org <org-id> --token <access-token>"
  fi
else
  yellow "sl CLI not found."
  echo "Install instructions: https://developer.harness.io/docs/sast-and-sca (or the legacy Qwiet/ShiftLeft docs) and run: sl auth --org <org-id> --token <access-token>"
fi

echo ""

# --- Plugin install (Claude Code) ---
echo "4. Skills plugin"
echo "----------------"

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if command -v claude &>/dev/null; then
  if claude plugin list 2>/dev/null | grep -q "harness-agentic-skills"; then
    green "harness-agentic-skills plugin already installed"
  else
    if claude plugin marketplace list 2>/dev/null | grep -q "harness-agentic-skills"; then
      green "Marketplace already registered"
    else
      claude plugin marketplace add "$REPO_DIR" --scope user
    fi
    claude plugin install harness-agentic-skills@harness-agentic-skills
    green "Skills plugin installed (user scope)"
  fi
else
  yellow "Claude Code CLI not found - skipping plugin install."
  echo "Install instructions:"
  echo "  claude plugin marketplace add $REPO_DIR --scope user"
  echo "  claude plugin install harness-agentic-skills@harness-agentic-skills"
fi

echo ""
echo "================================"
green "Setup complete!"
echo ""
echo "Next steps:"
echo "  1. Restart Claude Code for MCP and plugin changes to take effect"
echo "  2. Run 'claude' from any directory - skills are now globally available"
echo "  3. Try: /creating-pipelines, /inventorying-apis, /qwiet-analyzing"
echo "================================"
