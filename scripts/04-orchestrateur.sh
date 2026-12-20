#!/usr/bin/env bash
# Pose le socle des agents et lance l'orchestrateur (l'agent infra) :
#   - service modèle claude-agent@.service dans /etc/systemd/system
#   - ~/infra : dépôt de l'agent infra, avec le CLAUDE.md commun et les réglages communs,
#     liés depuis ~/.claude/ (on les édite dans ~/infra, ils sont versionnés)
#   - claude-agent@infra activé
#
#   bash scripts/04-orchestrateur.sh       (avec l'utilisateur des agents, une fois Claude connecté)
. "$(dirname "$0")/commun.sh"
exiger_non_root
socle=$(cd "$(dirname "$0")/.." && pwd)
[ "$socle" = "$HOME/socle" ] || stop "le socle doit être cloné dans ~/socle (les CLAUDE.md y renvoient), il est dans $socle"

etape "Connexion Claude"
claude=$HOME/.local/bin/claude
[ -x "$claude" ] || stop "Claude Code absent : lancer 03-claude.sh"
"$claude" auth status 2>/dev/null | grep -q '"loggedIn": *true' \
  || stop "Claude n'est pas connecté : faire l'étape de connexion (AMORCAGE-LOCAL.md, étape 4)"
ok "connecté"

etape "Service modèle claude-agent@"
sed -e "s|@UTILISATEUR@|$(id -un)|g" -e "s|@HOME@|$HOME|g" "$socle/systemd/claude-agent@.service" \
  | sudo tee /etc/systemd/system/claude-agent@.service >/dev/null
sudo systemctl daemon-reload
ok "/etc/systemd/system/claude-agent@.service"

etape "Dossier de l'orchestrateur ~/infra"
if [ -d "$HOME/infra/.git" ]; then
  ok "existe déjà"
else
  mkdir -p "$HOME/infra/claude"
  cp "$socle/modeles/infra/CLAUDE.md" "$HOME/infra/CLAUDE.md"
  cp "$socle/modeles/commun/CLAUDE.md" "$HOME/infra/claude/CLAUDE.md"
  cp "$socle/modeles/settings.json" "$HOME/infra/claude/settings.json"
  git -C "$HOME/infra" init -q -b main
  git -C "$HOME/infra" add -A && git -C "$HOME/infra" commit -qm "Création de l'agent infra"
  ok "CLAUDE.md, claude/CLAUDE.md (commun), claude/settings.json, dépôt git"
fi

etape "Consignes et réglages communs (~/.claude/)"
mkdir -p "$HOME/.claude"
for f in CLAUDE.md settings.json; do
  cible="$HOME/infra/claude/$f"; lien="$HOME/.claude/$f"
  if [ -L "$lien" ] && [ "$(readlink -f "$lien")" = "$cible" ]; then ok "$f déjà lié"; continue; fi
  if [ -e "$lien" ]; then mv "$lien" "$lien.avant-socle"; ok "$f existant gardé en $f.avant-socle"; fi
  ln -s "$cible" "$lien"; ok "~/.claude/$f → ~/infra/claude/$f"
done

etape "Agent infra"
exec bash "$socle/scripts/ajouter-agent.sh" infra
