#!/usr/bin/env bash
set -euo pipefail

CLAUDE_DIR="${CLAUDE_HOME:-$HOME/.claude}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

mkdir -p "$CLAUDE_DIR/commands"
cp "$SCRIPT_DIR/commands/handoff.md" "$CLAUDE_DIR/commands/handoff.md"

echo "Installed /handoff to $CLAUDE_DIR/commands/handoff.md"
echo "Run /handoff me in Claude Code to verify it picks up your git identity."
