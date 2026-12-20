#!/usr/bin/env bash
# Caddy (official repository, recent version): reverse proxy + automatic HTTPS.
# Opens 80 (Let's Encrypt challenge, redirect to HTTPS) and 443 in the firewall.
# One file per site in /etc/caddy/sites/<name>.caddy, imported by the Caddyfile.
#
#   sudo bash scripts/caddy.sh [email-for-lets-encrypt]
#
# Avoids the distribution's caddy package when it is old (a 2.6 gave us ZeroSSL
# certificate failures and HTTP/3 hangs with recent Chromium).
. "$(dirname "$0")/lib.sh"
need_root; need_apt
email=${1:-}

step "Caddy"
if ! [ -f /etc/apt/sources.list.d/caddy-stable.list ]; then
  apt_install debian-keyring debian-archive-keyring apt-transport-https
  curl -fsSL 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' \
    | gpg --dearmor --yes -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
  curl -fsSL 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' \
    >/etc/apt/sources.list.d/caddy-stable.list
  apt-get update -qq
fi
apt_install caddy
ok "$(caddy version | cut -d' ' -f1)"

step "Caddyfile"
install -d /etc/caddy/sites
if grep -q 'import /etc/caddy/sites/' /etc/caddy/Caddyfile 2>/dev/null; then
  ok "already in place"
else
  [ -f /etc/caddy/Caddyfile ] && cp /etc/caddy/Caddyfile /etc/caddy/Caddyfile.orig
  {
    if [ -n "$email" ]; then printf '{\n\temail %s\n}\n\n' "$email"; fi
    echo '# One file per site, managed by the infra agent:'
    echo 'import /etc/caddy/sites/*.caddy'
  } >/etc/caddy/Caddyfile
  # an import pattern with no file may be refused: an empty site file satisfies it
  [ -n "$(ls /etc/caddy/sites/*.caddy 2>/dev/null)" ] || echo '# (no site yet)' >/etc/caddy/sites/_empty.caddy
  ok "/etc/caddy/Caddyfile (previous one: Caddyfile.orig)"
fi
caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile >/dev/null 2>&1 || die "invalid Caddyfile"
systemctl enable caddy >/dev/null 2>&1
systemctl reload caddy 2>/dev/null || systemctl restart caddy
ok "caddy running"

step "Firewall: web ports"
ufw allow 80/tcp >/dev/null; ufw allow 443/tcp >/dev/null
ok "80 and 443/tcp open"
