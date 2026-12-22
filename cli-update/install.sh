#!/bin/bash
# Installs ai-cli-update into ~/.local/bin and schedules it. Safe to run again to upgrade.
#   ./install.sh [--at HH:MM] [--no-apps]
#   curl -fsSL https://raw.githubusercontent.com/izowooi/crispy-app/main/cli-update/install.sh | bash
set -euo pipefail

main() {
  [ "$(uname)" = Darwin ] || { echo "macOS only" >&2; exit 1; }
  [ "$(id -u)" != 0 ] || { echo "Run without sudo." >&2; exit 1; }
  local url="https://raw.githubusercontent.com/izowooi/crispy-app/main/cli-update/bin/ai-cli-update"
  local dest="$HOME/.local/bin/ai-cli-update" here="${BASH_SOURCE[0]:-}" src
  tmp=$(mktemp)
  trap 'rm -f "$tmp"' EXIT
  src="$(dirname "$here")/bin/ai-cli-update"
  if [ -n "$here" ] && [ -f "$src" ]; then
    cp "$src" "$tmp"
  else
    curl -fsSL --retry 3 "$url" -o "$tmp"
  fi
  /bin/bash -n "$tmp" # refuse a truncated or broken download
  mkdir -p "$HOME/.local/bin"
  install -m 755 "$tmp" "$dest"
  /bin/bash "$dest" enable "$@"
  case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) echo "PATH: ~/.local/bin/ai-cli-update" ;;
  esac
}

main "$@"
