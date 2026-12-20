#!/usr/bin/env bash
# Crée (ou reprend) l'utilisateur qui fera tourner les agents, lui donne les clés SSH
# du compte qui lance le script et sudo sans mot de passe (les agents travaillent seuls :
# un sudo qui attend un mot de passe les bloque).
#
#   sudo bash scripts/01-utilisateur.sh [utilisateur]     (défaut : agent)
#
# Idempotent. Beaucoup d'hébergeurs livrent déjà un compte (ubuntu, debian…) : on peut le
# réutiliser en le passant en argument.
. "$(dirname "$0")/commun.sh"
exiger_root; exiger_apt

u=${1:-agent}
[[ $u =~ ^[a-z_][a-z0-9_-]*$ ]] || stop "nom d'utilisateur invalide : $u"

etape "Utilisateur $u"
if id "$u" >/dev/null 2>&1; then
  ok "existe déjà"
else
  adduser --disabled-password --gecos "" "$u" >/dev/null
  ok "créé (sans mot de passe : connexion par clé uniquement)"
fi
h=$(getent passwd "$u" | cut -d: -f6)

etape "Clés SSH"
source_cles=""
for f in "${SUDO_USER:+$(getent passwd "$SUDO_USER" | cut -d: -f6)/.ssh/authorized_keys}" /root/.ssh/authorized_keys; do
  [ -n "$f" ] && [ -s "$f" ] && { source_cles=$f; break; }
done
install -d -m 700 -o "$u" -g "$u" "$h/.ssh"
touch "$h/.ssh/authorized_keys"
if [ -n "$source_cles" ] && [ "$source_cles" != "$h/.ssh/authorized_keys" ]; then
  # ajoute les clés absentes, sans dupliquer
  sort -u "$h/.ssh/authorized_keys" "$source_cles" -o "$h/.ssh/authorized_keys"
  ok "clés reprises de $source_cles"
fi
chown "$u:$u" "$h/.ssh/authorized_keys"; chmod 600 "$h/.ssh/authorized_keys"
[ -s "$h/.ssh/authorized_keys" ] || stop "aucune clé dans $h/.ssh/authorized_keys : en ajouter une avant de continuer"
ok "$(wc -l <"$h/.ssh/authorized_keys") clé(s) autorisée(s)"

etape "sudo sans mot de passe"
echo "$u ALL=(ALL) NOPASSWD:ALL" >/etc/sudoers.d/90-agents
chmod 440 /etc/sudoers.d/90-agents
visudo -cq -f /etc/sudoers.d/90-agents || { rm -f /etc/sudoers.d/90-agents; stop "règle sudo invalide"; }
ok "/etc/sudoers.d/90-agents"

etape "Paquets de base"
apt-get update -qq
apt_installer git tmux curl ca-certificates gnupg ufw unattended-upgrades
ok "git, tmux, curl, ufw, unattended-upgrades"

echo
echo "Fini. AVANT de passer à la suite : ouvrir une NOUVELLE connexion ssh $u@<ip> et vérifier qu'elle marche."
