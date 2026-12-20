#!/usr/bin/env bash
# Creates (or reuses) the user that runs the agents, gives it the SSH keys of the account
# running this script, and passwordless sudo (agents work unattended: a sudo that waits
# for a password blocks them).
#
#   sudo bash scripts/01-user.sh [user]     (default: agent)
#
# Idempotent. Many providers ship an account already (ubuntu, debian…): pass it to reuse it.
. "$(dirname "$0")/lib.sh"
need_root; need_apt

u=${1:-agent}
[[ $u =~ ^[a-z_][a-z0-9_-]*$ ]] || die "invalid user name: $u"

step "User $u"
if id "$u" >/dev/null 2>&1; then
  ok "already exists"
else
  adduser --disabled-password --gecos "" "$u" >/dev/null
  ok "created (no password: key login only)"
fi
h=$(getent passwd "$u" | cut -d: -f6)

step "SSH keys"
src=""
for f in "${SUDO_USER:+$(getent passwd "$SUDO_USER" | cut -d: -f6)/.ssh/authorized_keys}" /root/.ssh/authorized_keys; do
  [ -n "$f" ] && [ -s "$f" ] && { src=$f; break; }
done
install -d -m 700 -o "$u" -g "$u" "$h/.ssh"
touch "$h/.ssh/authorized_keys"
if [ -n "$src" ] && [ "$src" != "$h/.ssh/authorized_keys" ]; then
  sort -u "$h/.ssh/authorized_keys" "$src" -o "$h/.ssh/authorized_keys"   # merge, no duplicates
  ok "keys copied from $src"
fi
chown "$u:$u" "$h/.ssh/authorized_keys"; chmod 600 "$h/.ssh/authorized_keys"
[ -s "$h/.ssh/authorized_keys" ] || die "no key in $h/.ssh/authorized_keys: add one before going on"
ok "$(wc -l <"$h/.ssh/authorized_keys") authorized key(s)"

step "Passwordless sudo"
echo "$u ALL=(ALL) NOPASSWD:ALL" >/etc/sudoers.d/90-agents
chmod 440 /etc/sudoers.d/90-agents
visudo -cq -f /etc/sudoers.d/90-agents || { rm -f /etc/sudoers.d/90-agents; die "invalid sudo rule"; }
ok "/etc/sudoers.d/90-agents"

step "Base packages"
apt-get update -qq
apt_install git tmux curl ca-certificates gnupg ufw unattended-upgrades
ok "git, tmux, curl, ufw, unattended-upgrades"

echo
echo "Done. BEFORE going on: open a NEW connection, ssh $u@<ip>, and check that it works."
