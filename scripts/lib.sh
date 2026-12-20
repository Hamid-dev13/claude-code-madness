# Helpers shared by the bootstrap scripts (source it, don't run it).
set -euo pipefail

step() { printf '\n== %s\n' "$*"; }
ok()   { printf '   ok: %s\n' "$*"; }
die()  { printf '   STOP: %s\n' "$*" >&2; exit 1; }

need_root()     { [ "$(id -u)" -eq 0 ] || die "run with sudo"; }
need_not_root() { [ "$(id -u)" -ne 0 ] || die "run as the agents' user, not root"; }

need_apt() {
  command -v apt-get >/dev/null || die "these scripts target Debian/Ubuntu (apt). Elsewhere: adapt by hand."
  . /etc/os-release
  case "${ID:-} ${ID_LIKE:-}" in
    *debian*|*ubuntu*) ;;
    *) die "unsupported distribution: ${PRETTY_NAME:-unknown}" ;;
  esac
}

apt_install() { DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "$@" >/dev/null; }

# Where this repository must live on the VPS (the CLAUDE.md files point here).
REPO_DIR="$HOME/claude-code-madness"
