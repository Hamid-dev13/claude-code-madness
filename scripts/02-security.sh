#!/usr/bin/env bash
# SSH with keys only, firewall (only 22/tcp gets in), automatic security updates.
# Ports 80 and 443 are opened later by caddy.sh, only if you host websites.
#
#   sudo bash scripts/02-security.sh <user>
#
# Refuses to turn passwords off if the user has no key: you don't lock yourself out.
. "$(dirname "$0")/lib.sh"
need_root; need_apt

u=${1:?usage: 02-security.sh <user>}
h=$(getent passwd "$u" | cut -d: -f6) || die "unknown user: $u"
[ -s "$h/.ssh/authorized_keys" ] || die "$u has no SSH key: run 01-user.sh first"

step "SSH: keys only"
# sshd keeps the FIRST value it reads: the 00- prefix wins over the providers' files
# (50-cloud-init.conf often sets PasswordAuthentication yes).
install -d /etc/ssh/sshd_config.d
cat >/etc/ssh/sshd_config.d/00-hardening.conf <<'EOF'
# Keys only (read before the other files in this folder, so it wins)
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
EOF
grep -qE '^\s*Include\s+/etc/ssh/sshd_config.d/' /etc/ssh/sshd_config \
  || die "sshd_config does not include sshd_config.d/: put these 3 lines at the top of sshd_config by hand"
sshd -t || { rm -f /etc/ssh/sshd_config.d/00-hardening.conf; die "invalid SSH config, nothing changed"; }
# sshd reads its config on each new connection; the reload is only for the running daemon.
systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null || true
sshd -T 2>/dev/null | grep -E '^(passwordauthentication|permitrootlogin) ' | sed 's/^/   /'

step "Firewall"
ufw allow 22/tcp >/dev/null
ufw --force enable >/dev/null
ok "everything incoming blocked except 22/tcp (Claude needs no port: Remote Control connects out)"

step "Automatic security updates"
apt_install unattended-upgrades
cat >/etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF
ok "unattended-upgrades on (security only; run apt upgrade by hand now and then)"
