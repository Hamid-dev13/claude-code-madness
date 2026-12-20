#!/usr/bin/env bash
# Caddy (dépôt officiel, version récente) : reverse proxy + HTTPS automatique.
# Un fichier par site dans /etc/caddy/sites/<nom>.caddy, importés par le Caddyfile.
#
#   sudo bash scripts/caddy.sh [mail-pour-lets-encrypt]
#
# Évite le paquet caddy de la distribution s'il est ancien (une 2.6 a posé des soucis
# de certificat ZeroSSL et de HTTP/3 avec Chromium récent).
. "$(dirname "$0")/commun.sh"
exiger_root; exiger_apt
mail=${1:-}

etape "Caddy"
if ! [ -f /etc/apt/sources.list.d/caddy-stable.list ]; then
  apt_installer debian-keyring debian-archive-keyring apt-transport-https
  curl -fsSL 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' \
    | gpg --dearmor --yes -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
  curl -fsSL 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' \
    >/etc/apt/sources.list.d/caddy-stable.list
  apt-get update -qq
fi
apt_installer caddy
ok "$(caddy version | cut -d' ' -f1)"

etape "Caddyfile"
install -d /etc/caddy/sites
if grep -q 'import /etc/caddy/sites/' /etc/caddy/Caddyfile 2>/dev/null; then
  ok "déjà en place"
else
  [ -f /etc/caddy/Caddyfile ] && cp /etc/caddy/Caddyfile /etc/caddy/Caddyfile.origine
  {
    if [ -n "$mail" ]; then printf '{\n\temail %s\n}\n\n' "$mail"; fi
    echo '# Un fichier par site, géré par l agent infra :'
    echo 'import /etc/caddy/sites/*.caddy'
  } >/etc/caddy/Caddyfile
  # import d'un motif sans fichier : Caddy refuse ; un site vide le satisfait.
  [ -n "$(ls /etc/caddy/sites/*.caddy 2>/dev/null)" ] || echo '# (aucun site pour l instant)' >/etc/caddy/sites/_vide.caddy
  ok "/etc/caddy/Caddyfile (l'ancien : Caddyfile.origine)"
fi
caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile >/dev/null 2>&1 || stop "Caddyfile invalide"
systemctl enable caddy >/dev/null 2>&1
systemctl reload caddy 2>/dev/null || systemctl restart caddy
ok "caddy actif"
