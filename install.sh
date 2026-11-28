#!/usr/bin/env bash
set -Eeuo pipefail

# Optional host dependency helper for common Linux distributions.
if [[ "$(uname -s)" != Linux ]]; then
  echo "LapioPlays-FreeRoot requires a Linux environment. On Windows, use WSL2; on macOS, use a Linux VM/container."
  exit 1
fi

missing=()
for cmd in bash curl tar python3; do
  command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
done

if ((${#missing[@]})); then
  echo "Missing host tools: ${missing[*]}"
  if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
    if command -v apt-get >/dev/null 2>&1; then
      apt-get update && apt-get install -y bash curl tar python3 ca-certificates xz-utils
    elif command -v dnf >/dev/null 2>&1; then
      dnf install -y bash curl tar python3 ca-certificates xz
    elif command -v yum >/dev/null 2>&1; then
      yum install -y bash curl tar python3 ca-certificates xz
    elif command -v pacman >/dev/null 2>&1; then
      pacman -Sy --noconfirm bash curl tar python ca-certificates xz
    elif command -v apk >/dev/null 2>&1; then
      apk add --no-cache bash curl tar python3 ca-certificates xz
    elif command -v zypper >/dev/null 2>&1; then
      zypper --non-interactive install bash curl tar python3 ca-certificates xz
    else
      echo "No supported package manager found. Install the missing tools manually."
      exit 1
    fi
  else
    echo "Run this helper as root to install missing host dependencies, or install them manually."
    exit 1
  fi
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$SCRIPT_DIR/root.sh" "$@"
