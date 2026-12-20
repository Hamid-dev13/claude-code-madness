#!/usr/bin/env bash
# SSH par clé uniquement, pare-feu (22, 80, 443/tcp), mises à jour de sécurité automatiques.
#
#   sudo bash scripts/02-securite.sh <utilisateur>
#
# Refuse de couper les mots de passe si l'utilisateur n'a pas de clé : on ne s'enferme pas dehors.
. "$(dirname "$0")/commun.sh"
exiger_root; exiger_apt

u=${1:?usage : 02-securite.sh <utilisateur>}
h=$(getent passwd "$u" | cut -d: -f6) || stop "utilisateur inconnu : $u"
[ -s "$h/.ssh/authorized_keys" ] || stop "$u n'a aucune clé SSH : lancer 01-utilisateur.sh d'abord"

etape "SSH : clés uniquement"
# Le premier réglage lu gagne : le préfixe 00- passe avant les fichiers des hébergeurs
# (50-cloud-init.conf remet souvent PasswordAuthentication yes).
install -d /etc/ssh/sshd_config.d
cat >/etc/ssh/sshd_config.d/00-durcissement.conf <<'EOF'
# Clés SSH uniquement (prime sur les autres fichiers de ce dossier, lus après)
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
EOF
grep -qE '^\s*Include\s+/etc/ssh/sshd_config.d/' /etc/ssh/sshd_config \
  || stop "sshd_config n'inclut pas sshd_config.d/ : reporter ces 3 lignes en tête de sshd_config à la main"
sshd -t || { rm -f /etc/ssh/sshd_config.d/00-durcissement.conf; stop "config SSH invalide, rien changé"; }
# sshd relit sa config à chaque connexion ; le reload ne sert qu'au démon déjà lancé.
systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null || true
sshd -T 2>/dev/null | grep -E '^(passwordauthentication|permitrootlogin) ' | sed 's/^/   /'

etape "Pare-feu"
ufw allow 22/tcp >/dev/null; ufw allow 80/tcp >/dev/null; ufw allow 443/tcp >/dev/null
ufw --force enable >/dev/null
ok "$(ufw status | grep -c ALLOW) règles : 22, 80, 443/tcp"

etape "Mises à jour de sécurité automatiques"
apt_installer unattended-upgrades
cat >/etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF
ok "unattended-upgrades actif (sécurité seulement ; apt upgrade à la main de temps en temps)"
