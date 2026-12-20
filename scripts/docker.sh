#!/usr/bin/env bash
# Docker (dépôt officiel) + accès de l'utilisateur des agents.
#
#   sudo bash scripts/docker.sh <utilisateur>
#
# Attention : Docker contourne ufw. Toujours publier les ports sur 127.0.0.1
# ("127.0.0.1:3000:3000") et passer par le reverse proxy.
. "$(dirname "$0")/commun.sh"
exiger_root; exiger_apt
u=${1:?usage : docker.sh <utilisateur>}

etape "Docker"
if command -v docker >/dev/null; then
  ok "déjà installé : $(docker --version)"
else
  . /etc/os-release
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL "https://download.docker.com/linux/$ID/gpg" -o /etc/apt/keyrings/docker.asc
  chmod a+r /etc/apt/keyrings/docker.asc
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/$ID ${VERSION_CODENAME} stable" \
    >/etc/apt/sources.list.d/docker.list
  apt-get update -qq
  apt_installer docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  ok "$(docker --version)"
fi
systemctl enable --now docker >/dev/null 2>&1
usermod -aG docker "$u"
ok "$u dans le groupe docker (effectif à sa prochaine connexion / au redémarrage des agents)"
