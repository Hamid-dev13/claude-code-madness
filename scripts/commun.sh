# Fonctions partagées par les scripts d'amorçage (à sourcer, pas à lancer).
set -euo pipefail

etape() { printf '\n== %s\n' "$*"; }
ok()    { printf '   ok : %s\n' "$*"; }
stop()  { printf '   ARRÊT : %s\n' "$*" >&2; exit 1; }

exiger_root() { [ "$(id -u)" -eq 0 ] || stop "à lancer avec sudo"; }
exiger_non_root() { [ "$(id -u)" -ne 0 ] || stop "à lancer avec l'utilisateur des agents, pas root"; }

exiger_apt() {
  command -v apt-get >/dev/null || stop "ces scripts visent Debian/Ubuntu (apt). Ailleurs : adapter à la main."
  . /etc/os-release
  case "${ID:-} ${ID_LIKE:-}" in
    *debian*|*ubuntu*) ;;
    *) stop "distribution non prévue : ${PRETTY_NAME:-inconnue}" ;;
  esac
}

apt_installer() { DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "$@" >/dev/null; }
