#!/usr/bin/env bash
# Installe Claude Code pour l'utilisateur des agents (installeur officiel, dans ~/.local/bin).
#
#   bash scripts/03-claude.sh        (avec l'utilisateur des agents, pas root)
#
# La connexion au compte Claude se fait ensuite à la main : voir AMORCAGE-LOCAL.md, étape 4.
. "$(dirname "$0")/commun.sh"
exiger_non_root

etape "Claude Code"
if [ -x "$HOME/.local/bin/claude" ]; then
  ok "déjà installé : $("$HOME/.local/bin/claude" --version 2>/dev/null || echo '?')"
else
  curl -fsSL https://claude.ai/install.sh | bash
fi
grep -q '.local/bin' "$HOME/.profile" 2>/dev/null \
  || echo 'export PATH="$HOME/.local/bin:$PATH"' >>"$HOME/.profile"
"$HOME/.local/bin/claude" --version >/dev/null || stop "claude ne se lance pas"
ok "$HOME/.local/bin/claude"
