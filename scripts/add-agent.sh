#!/usr/bin/env bash
# Creates an agent: folder ~/<name> (git repository, CLAUDE.md, state.md), a row in the
# shared CLAUDE.md's agent table, and the claude-agent@<name> service (restarted on boot).
#
#   bash scripts/add-agent.sh <name> "<role in one sentence>"
#
# As the agents' user (the script calls sudo for systemd). Idempotent: on an existing
# folder it rewrites nothing and only enables the service.
. "$(dirname "$0")/lib.sh"
need_not_root
repo=$(cd "$(dirname "$0")/.." && pwd)

name=${1:?usage: add-agent.sh <name> \"<role>\"}
role=${2:-}
[[ $name =~ ^[a-z][a-z0-9-]*$ ]] || die "invalid name (lowercase, digits, dashes): $name"
[ -f /etc/systemd/system/claude-agent@.service ] || die "template unit missing: run 04-orchestrator.sh first"
d="$HOME/$name"

step "Folder $d"
if [ -d "$d" ]; then
  ok "already exists, left as is"
else
  [ -n "$role" ] || die "a new agent needs a role"
  mkdir -p "$d"
  title="${name^}"
  r=$(printf '%s' "$role" | sed 's/[\\|&]/\\&/g')
  sed -e "s|@TITLE@|$title|g" -e "s|@NAME@|$name|g" -e "s|@ROLE@|$r|g" "$repo/templates/agent/CLAUDE.md" >"$d/CLAUDE.md"
  sed -e "s|@NAME@|$name|g" "$repo/templates/agent/state.md" >"$d/state.md"
  git -C "$d" init -q -b main
  git -C "$d" add -A && git -C "$d" commit -qm "Create the $name agent"
  ok "CLAUDE.md, state.md, git repository"
fi

step "Agent table"
shared="$HOME/infra/claude/CLAUDE.md"
if [ ! -f "$shared" ]; then
  ok "no shared CLAUDE.md ($shared): nothing to add"
elif grep -qF "| \`~/$name\` |" "$shared"; then
  ok "already listed"
else
  [ -n "$role" ] || role="(to be defined)"
  row="| ${name^} | \`~/$name\` | $role |"
  # insert after the last row of the agent table
  awk -v l="$row" '
    /^\|/ { inside=1; print; next }
    inside && !done { print l; done=1 }
    { inside=0; print }
    END { if (!done) print l }' "$shared" >"$shared.tmp" && mv "$shared.tmp" "$shared"
  git -C "$HOME/infra" add claude/CLAUDE.md && git -C "$HOME/infra" commit -qm "Add the $name agent to the shared table" || true
  ok "added to $shared"
fi

step "Service claude-agent@$name"
sudo systemctl enable --now "claude-agent@$name" >/dev/null 2>&1
sleep 5
if systemctl is-active -q "claude-agent@$name"; then
  ok "running"
else
  die "the service does not start: journalctl -u claude-agent@$name -n 30"
fi
echo
echo "Agent console (what it shows on startup):"
tmux -L "agent-$name" capture-pane -p -t "agent-$name" 2>/dev/null | grep -v '^\s*$' | tail -15 | sed 's/^/   | /'
echo
echo "If the console waits for an answer (trust this folder, enable Remote Control…):"
echo "   tmux -L agent-$name attach    then answer; detach with Ctrl-b then d"
echo "The agent then shows up in the Claude app as \"$name\"."
