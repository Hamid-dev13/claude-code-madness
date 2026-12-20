#!/usr/bin/env bash
# Installs Claude Code for the agents' user (official installer, into ~/.local/bin).
#
#   bash scripts/03-claude.sh        (as the agents' user, not root)
#
# Logging in to the Claude account comes next, by hand: see BOOTSTRAP-LOCAL.md, step 4.
. "$(dirname "$0")/lib.sh"
need_not_root

step "Claude Code"
if [ -x "$HOME/.local/bin/claude" ]; then
  ok "already installed: $("$HOME/.local/bin/claude" --version 2>/dev/null || echo '?')"
else
  curl -fsSL https://claude.ai/install.sh | bash
fi
grep -q '.local/bin' "$HOME/.profile" 2>/dev/null \
  || echo 'export PATH="$HOME/.local/bin:$PATH"' >>"$HOME/.profile"
"$HOME/.local/bin/claude" --version >/dev/null || die "claude does not start"
ok "$HOME/.local/bin/claude"
