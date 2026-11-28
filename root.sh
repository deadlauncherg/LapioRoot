#!/usr/bin/env bash
set -Eeuo pipefail

# LapioPlays-FreeRoot: PRoot userspace installer.
# PRoot simulates root inside the selected rootfs; it does not grant host root.

APP_NAME="LapioPlays-FreeRoot"
BASE_DIR="${LAPIOPLAYS_HOME:-${HOME:-/tmp}/.lapioplays}"
BIN_DIR="$BASE_DIR/bin"
ROOTFS_DIR="$BASE_DIR/rootfs"
STATE_FILE="$BASE_DIR/.distribution"
PROOT_BIN="${PROOT_BIN:-$(command -v proot || true)}"

CYAN='\033[1;36m'; GREEN='\033[1;32m'; YELLOW='\033[1;33m'; RED='\033[1;31m'; MAGENTA='\033[1;35m'; RESET='\033[0m'

info() { printf "${CYAN}[LapioPlays]${RESET} %s\n" "$*"; }
success() { printf "${GREEN}[LapioPlays]${RESET} %s\n" "$*"; }
warn() { printf "${YELLOW}[LapioPlays]${RESET} %s\n" "$*"; }
error() { printf "${RED}[LapioPlays ERROR]${RESET} %s\n" "$*" >&2; }
die() { error "$*"; exit 1; }

cleanup() { [[ -n "${TMP_DIR:-}" && -d "${TMP_DIR:-}" ]] && rm -rf "$TMP_DIR"; }
trap cleanup EXIT

need_command() {
    command -v "$1" >/dev/null 2>&1 || die "Required command '$1' is missing. Install it and try again."
}

check_host() {
    [[ "$(uname -s)" == Linux ]] || die "Linux host required."
    need_command curl
    need_command tar
    need_command python3
    need_command mkdir
    need_command chmod
    mkdir -p "$BASE_DIR" "$BIN_DIR"
}

get_arch() {
    case "$(uname -m)" in
        x86_64|amd64) printf 'amd64' ;;
        aarch64|arm64) printf 'arm64' ;;
        *) die "Unsupported CPU architecture: $(uname -m). Supported: x86_64 and aarch64." ;;
    esac
}

ensure_proot() {
    if [[ -n "$PROOT_BIN" && -x "$PROOT_BIN" ]]; then
        return
    fi

    if command -v proot >/dev/null 2>&1; then
        PROOT_BIN="$(command -v proot)"
        return
    fi

    local arch url target
    arch="$(get_arch)"
    target="$BIN_DIR/proot"
    if [[ "$arch" == amd64 ]]; then
        url="https://static.proot.me/proot-x86_64"
    else
        # Official static ARM binary; if this host's distro package is available,
        # installing 'proot' from its package manager is the preferred fallback.
        url="https://raw.githubusercontent.com/foxytouxxx/freeroot/main/proot-aarch64"
    fi

    info "Downloading PRoot for $arch..."
    if ! curl -fL --retry 3 --connect-timeout 20 "$url" -o "$target"; then
        rm -f "$target"
        die "Could not download PRoot. Install it with your host package manager (for Debian/Ubuntu: apt install proot) and rerun."
    fi
    chmod 755 "$target"
    "$target" --version >/dev/null 2>&1 || die "Downloaded PRoot binary did not run on this host. Install proot using the host package manager."
    PROOT_BIN="$target"
    success "PRoot is ready."
}

latest_rootfs_url() {
    local distro="$1" release="$2" arch="$3" index tmp stamp candidate
    index="https://images.linuxcontainers.org/images/${distro}/${release}/${arch}/default"
    tmp="$(mktemp)"

    if ! curl -fLsS --retry 3 --connect-timeout 20 "$index/" -o "$tmp"; then
        rm -f "$tmp"
        die "Could not read rootfs index: $index/ (check network/SSL certificates)."
    fi

    stamp="$(python3 - "$tmp" <<'PYROOTFS'
import html, re, sys
from pathlib import Path
from urllib.parse import unquote
text = html.unescape(Path(sys.argv[1]).read_text(encoding='utf-8', errors='replace'))
found = set()
# Extract href values regardless of whether the colon is URL-encoded.
for match in re.finditer(r"href\s*=\s*['\"]([^'\"]+)['\"]", text, re.I):
    value = unquote(match.group(1)).rstrip('/')
    hit = re.search(r"(\d{8}_\d{2}:\d{2})$", value)
    if hit:
        found.add(hit.group(1))
# Fallback for non-Apache directory listings or altered HTML.
if not found:
    found.update(re.findall(r"(\d{8}_\d{2}:\d{2})(?:/|%2F|\b)", unquote(text)))
print(max(found) if found else '')
PYROOTFS
)"
    rm -f "$tmp"
    [[ -n "$stamp" ]] || die "No dated rootfs snapshots found at $index/. The server response did not contain a valid snapshot listing."

    for candidate in rootfs.tar.xz rootfs.tar.gz; do
        if curl -fLsS --range 0-0 --connect-timeout 20 "$index/$stamp/$candidate" -o /dev/null 2>/dev/null; then
            printf '%s/%s/%s\n' "$index" "$stamp" "$candidate"
            return 0
        fi
    done
    die "Snapshot $stamp exists, but its rootfs archive could not be reached at $index/$stamp/."
}

write_branding() {
    local rootfs="$1" bashrc="$1/root/.bashrc"
    mkdir -p "$rootfs/root" "$rootfs/etc"
    touch "$bashrc"
    if ! grep -q 'LAPIOPLAYS_FREEROOT_START' "$bashrc" 2>/dev/null; then
        cat >> "$bashrc" <<'BASHRC'

# LAPIOPLAYS_FREEROOT_START
export HOME=/root
export USER=root
export LOGNAME=root
export HOSTNAME=lapioplays
export PS1='\[\e[1;36m\]root@lapioplays\[\e[0m\]:\[\e[1;34m\]\w\[\e[0m\]# '
__lapioplays_prompt() {
    local rc=$?
    if [[ ${LAPIOPLAYS_FIRST_PROMPT:-1} == 1 ]]; then
        printf '\033[1;35m[LapioPlays] Environment ready.\033[0m\n'
        unset LAPIOPLAYS_FIRST_PROMPT
    else
        printf '\033[1;35m[LapioPlays] Command completed (exit: %s)\033[0m\n' "$rc"
    fi
}
PROMPT_COMMAND=__lapioplays_prompt
# LAPIOPLAYS_FREEROOT_END
BASHRC
    fi

    cat > "$rootfs/etc/motd" <<'MOTD'
  _                    ____  _             _
 | |    __ _ _ __  (_)  |  _ \| | __ _ _   _| |___
 | |   / _` | '_ \ | | | |_) | |/ _` | | | | / __|
 | |__| (_| | |_) || | |  __/| | (_| | |_| | \__ \
 |_____\__,_| .__/ |_|_|_|   |_|\__,_|\__,_|_|___/
             |_|          FreeRoot

       Code Anywhere. Build Anything.
MOTD
}

install_distro() {
    local label="$1" distro="$2" release="$3" arch="$4" url archive
    if [[ -x "$ROOTFS_DIR/bin/bash" && -f "$STATE_FILE" && "$(cat "$STATE_FILE")" == "$distro:$release:$arch" ]]; then
        success "$label is already installed."
        return
    fi

    [[ ! -e "$ROOTFS_DIR" ]] || die "A different or incomplete rootfs exists at $ROOTFS_DIR. Choose 'Remove existing environment' first."
    url="$(latest_rootfs_url "$distro" "$release" "$arch")"
    TMP_DIR="$(mktemp -d "$BASE_DIR/.install.XXXXXX")"
    archive="$TMP_DIR/rootfs.archive"

    info "Downloading $label root filesystem..."
    curl -fL --retry 3 --connect-timeout 20 "$url" -o "$archive" || die "Rootfs download failed. Check network and disk space."
    mkdir -p "$ROOTFS_DIR"
    info "Extracting root filesystem..."
    if ! tar -xf "$archive" --no-same-owner -C "$ROOTFS_DIR"; then
        rm -rf "$ROOTFS_DIR"
        die "Rootfs extraction failed. The incomplete files were removed."
    fi
    [[ -x "$ROOTFS_DIR/bin/bash" || -x "$ROOTFS_DIR/bin/sh" ]] || {
        rm -rf "$ROOTFS_DIR"
        die "Downloaded archive does not contain a valid Linux rootfs."
    }
    write_branding "$ROOTFS_DIR"
    printf '%s:%s:%s\n' "$distro" "$release" "$arch" > "$STATE_FILE"
    success "$label installed successfully."
}

enter_rootfs() {
    [[ -x "$ROOTFS_DIR/bin/bash" || -x "$ROOTFS_DIR/bin/sh" ]] || die "No installed environment found. Run the installer first."

    # Copy host DNS/hosts configuration so package managers can resolve mirrors.
    [[ ! -f /etc/resolv.conf ]] || cp -L /etc/resolv.conf "$ROOTFS_DIR/etc/resolv.conf" 2>/dev/null || true
    [[ ! -f /etc/hosts ]] || cp /etc/hosts "$ROOTFS_DIR/etc/hosts" 2>/dev/null || true
    mkdir -p "$ROOTFS_DIR/tmp" "$ROOTFS_DIR/root"
    write_branding "$ROOTFS_DIR"

    local -a binds
    binds=(-b /dev -b /proc)
    [[ ! -d /sys ]] || binds+=(-b /sys)

    printf '\n'
    success "Starting LapioPlays Linux. Type 'exit' to return."
    printf '\n'
    set +e
    "$PROOT_BIN" -0 --kill-on-exit -L -r "$ROOTFS_DIR" "${binds[@]}" -w /root \
        /usr/bin/env -i HOME=/root USER=root LOGNAME=root HOSTNAME=lapioplays \
        TERM="${TERM:-xterm-256color}" LANG=C.UTF-8 \
        PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
        LAPIOPLAYS_FIRST_PROMPT=1 /bin/bash --login
    local status=$?
    set -e
    printf '\n'
    info "Linux session closed (exit: $status)."
}

remove_environment() {
    if [[ -d "$ROOTFS_DIR" ]]; then
        printf 'This will permanently delete: %s\n' "$ROOTFS_DIR"
        read -r -p 'Type DELETE to confirm: ' confirm
        [[ "$confirm" == DELETE ]] || { warn "Cancelled."; return; }
        rm -rf "$ROOTFS_DIR" "$STATE_FILE"
        success "Environment removed."
    else
        warn "No installed environment to remove."
    fi
}

main() {
    check_host
    ensure_proot
    local arch choice
    arch="$(get_arch)"

    while true; do
        printf '\n%b' "$CYAN"
        cat <<'BANNER'
============================================
             LAPIOPLAYS FREEROOT
============================================
BANNER
        printf '%b' "$RESET"
        printf ' Host architecture: %s\n' "$arch"
        printf ' Storage: %s\n\n' "$BASE_DIR"
        printf '  [1] Debian 12 (Bookworm)\n'
        printf '  [2] Ubuntu 22.04 (Jammy)\n'
        printf '  [3] Ubuntu 24.04 (Noble)\n'
        printf '  [4] Launch installed Linux\n'
        printf '  [5] Remove installed Linux\n'
        printf '  [0] Exit\n\n'
        read -r -p 'LapioPlays > Select an option: ' choice || exit 0

        case "$choice" in
            1) install_distro 'Debian 12' debian bookworm "$arch"; enter_rootfs ;;
            2) install_distro 'Ubuntu 22.04' ubuntu jammy "$arch"; enter_rootfs ;;
            3) install_distro 'Ubuntu 24.04' ubuntu noble "$arch"; enter_rootfs ;;
            4) enter_rootfs ;;
            5) remove_environment ;;
            0) success "Thanks for using LapioPlays-FreeRoot."; exit 0 ;;
            *) warn "Invalid option. Choose 0-5." ;;
        esac
    done
}

main "$@"
