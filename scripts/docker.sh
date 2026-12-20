#!/usr/bin/env bash
# Docker (official repository) + access for the agents' user.
#
#   sudo bash scripts/docker.sh <user>
#
# Careful: Docker bypasses ufw. Always publish ports on 127.0.0.1
# ("127.0.0.1:3000:3000") and go through the reverse proxy.
. "$(dirname "$0")/lib.sh"
need_root; need_apt
u=${1:?usage: docker.sh <user>}

step "Docker"
if command -v docker >/dev/null; then
  ok "already installed: $(docker --version)"
else
  . /etc/os-release
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL "https://download.docker.com/linux/$ID/gpg" -o /etc/apt/keyrings/docker.asc
  chmod a+r /etc/apt/keyrings/docker.asc
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/$ID ${VERSION_CODENAME} stable" \
    >/etc/apt/sources.list.d/docker.list
  apt-get update -qq
  apt_install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  ok "$(docker --version)"
fi
systemctl enable --now docker >/dev/null 2>&1
usermod -aG docker "$u"
ok "$u in the docker group (takes effect on its next login / when the agents restart)"
