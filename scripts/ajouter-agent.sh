#!/usr/bin/env bash
# Crée un agent : dossier ~/<nom> (dépôt git, CLAUDE.md, etat.md), ligne dans le tableau
# du CLAUDE.md commun, service claude-agent@<nom> activé (relancé au démarrage).
#
#   bash scripts/ajouter-agent.sh <nom> "<rôle en une phrase>"
#
# Avec l'utilisateur des agents (le script appelle sudo pour systemd). Idempotent : sur
# un dossier qui existe, ne réécrit rien et se contente d'activer le service.
. "$(dirname "$0")/commun.sh"
exiger_non_root
socle=$(cd "$(dirname "$0")/.." && pwd)

nom=${1:?usage : ajouter-agent.sh <nom> \"<rôle>\"}
role=${2:-}
[[ $nom =~ ^[a-z][a-z0-9-]*$ ]] || stop "nom invalide (minuscules, chiffres, tirets) : $nom"
[ -f /etc/systemd/system/claude-agent@.service ] || stop "service modèle absent : lancer 04-orchestrateur.sh d'abord"
d="$HOME/$nom"

etape "Dossier $d"
if [ -d "$d" ]; then
  ok "existe déjà, contenu inchangé"
else
  [ -n "$role" ] || stop "rôle manquant pour un nouvel agent"
  mkdir -p "$d"
  titre="$(tr '[:lower:]' '[:upper:]' <<<"${nom:0:1}")${nom:1}"
  # Les modèles ne contiennent que des balises @…@ : sed avec un séparateur rare.
  r=$(printf '%s' "$role" | sed 's/[\\|&]/\\&/g')
  sed -e "s|@NOM_TITRE@|$titre|g" -e "s|@NOM@|$nom|g" -e "s|@ROLE@|$r|g" "$socle/modeles/agent/CLAUDE.md" >"$d/CLAUDE.md"
  sed -e "s|@NOM@|$nom|g" "$socle/modeles/agent/etat.md" >"$d/etat.md"
  git -C "$d" init -q -b main
  git -C "$d" add -A && git -C "$d" commit -qm "Création de l'agent $nom"
  ok "CLAUDE.md, etat.md, dépôt git"
fi

etape "Tableau des agents"
commun="$HOME/infra/claude/CLAUDE.md"
if [ ! -f "$commun" ]; then
  ok "pas de CLAUDE.md commun ($commun) : rien à ajouter"
elif grep -qF "| \`~/$nom\` |" "$commun"; then
  ok "déjà listé"
else
  [ -n "$role" ] || role="(à préciser)"
  ligne="| ${nom^} | \`~/$nom\` | $role |"
  # insère après la dernière ligne du tableau des agents
  awk -v l="$ligne" '
    /^\|/ { dans=1; print; next }
    dans && !fait { print l; fait=1 }
    { dans=0; print }
    END { if (!fait) print l }' "$commun" >"$commun.tmp" && mv "$commun.tmp" "$commun"
  git -C "$HOME/infra" add claude/CLAUDE.md && git -C "$HOME/infra" commit -qm "Agent $nom ajouté au tableau commun" || true
  ok "ajouté dans $commun"
fi

etape "Service claude-agent@$nom"
sudo systemctl enable --now "claude-agent@$nom" >/dev/null 2>&1
sleep 5
if systemctl is-active -q "claude-agent@$nom"; then
  ok "actif"
else
  stop "le service ne démarre pas : journalctl -u claude-agent@$nom -n 30"
fi
echo
echo "Console de l'agent (ce qu'il affiche au démarrage) :"
tmux -L "agent-$nom" capture-pane -p -t "agent-$nom" 2>/dev/null | grep -v '^\s*$' | tail -15 | sed 's/^/   | /'
echo
echo "Si la console attend une réponse (confiance dans le dossier, activation de Remote Control…) :"
echo "   tmux -L agent-$nom attach    puis répondre ; se détacher : Ctrl-b puis d"
echo "L'agent apparaît ensuite dans l'app Claude sous le nom « $nom »."
