#!/usr/bin/env bash
# Lays the base for the agents and starts the orchestrator (the infra agent):
#   - template unit claude-agent@.service in /etc/systemd/system
#   - ~/infra: the infra agent's repository, holding the shared CLAUDE.md and settings,
#     linked from ~/.claude/ (edited in ~/infra, so they are versioned)
#   - claude-agent@infra enabled
#
#   bash scripts/04-orchestrator.sh       (as the agents' user, once Claude is logged in)
. "$(dirname "$0")/lib.sh"
need_not_root
repo=$(cd "$(dirname "$0")/.." && pwd)
[ "$repo" = "$REPO_DIR" ] || die "clone this repository into $REPO_DIR (the CLAUDE.md files point there); it is in $repo"

step "Claude login"
claude=$HOME/.local/bin/claude
[ -x "$claude" ] || die "Claude Code missing: run 03-claude.sh"
"$claude" auth status 2>/dev/null | grep -q '"loggedIn": *true' \
  || die "Claude is not logged in: do the login step (BOOTSTRAP-LOCAL.md, step 4)"
ok "logged in"

step "Template unit claude-agent@"
sed -e "s|@USER@|$(id -un)|g" -e "s|@HOME@|$HOME|g" "$repo/systemd/claude-agent@.service" \
  | sudo tee /etc/systemd/system/claude-agent@.service >/dev/null
sudo systemctl daemon-reload
ok "/etc/systemd/system/claude-agent@.service"

step "Orchestrator folder ~/infra"
if [ -d "$HOME/infra/.git" ]; then
  ok "already exists"
else
  mkdir -p "$HOME/infra/claude"
  cp "$repo/templates/infra/CLAUDE.md" "$HOME/infra/CLAUDE.md"
  cp "$repo/templates/shared/CLAUDE.md" "$HOME/infra/claude/CLAUDE.md"
  cp "$repo/templates/settings.json" "$HOME/infra/claude/settings.json"
  git -C "$HOME/infra" init -q -b main
  git -C "$HOME/infra" add -A && git -C "$HOME/infra" commit -qm "Create the infra agent"
  ok "CLAUDE.md, claude/CLAUDE.md (shared), claude/settings.json, git repository"
fi

step "Shared instructions and settings (~/.claude/)"
mkdir -p "$HOME/.claude"
for f in CLAUDE.md settings.json; do
  target="$HOME/infra/claude/$f"; link="$HOME/.claude/$f"
  if [ -L "$link" ] && [ "$(readlink -f "$link")" = "$target" ]; then ok "$f already linked"; continue; fi
  if [ -e "$link" ]; then mv "$link" "$link.before-madness"; ok "existing $f kept as $f.before-madness"; fi
  ln -s "$target" "$link"; ok "~/.claude/$f -> ~/infra/claude/$f"
done

step "Infra agent"
exec bash "$repo/scripts/add-agent.sh" infra
