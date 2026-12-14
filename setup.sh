#!/usr/bin/env bash
# Cross-platform installer for Vim Minimal IDE.
# Usage:
#   git clone https://github.com/osiic/vim.git ~/.vim-config && cd ~/.vim-config && ./setup.sh
#   curl -fsSL https://raw.githubusercontent.com/osiic/vim/main/setup.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/osiic/vim/main/setup.sh | bash -s -- --config-only

set -euo pipefail

REPO_URL="${VIM_REPO_URL:-https://github.com/osiic/vim.git}"
DEFAULT_DIR="$HOME/.vim-config"
BACKUP_DIR="$HOME/.vim_backup_$(date +%Y%m%d_%H%M%S)"
CONFIG_ONLY=false

for arg in "$@"; do
    case "$arg" in
        --config-only) CONFIG_ONLY=true ;;
        -h|--help)
            cat <<'EOF'
Usage: setup.sh [OPTIONS]

Options:
  --config-only   Only deploy ~/.vimrc and ~/.vim/undo (skip package install)
  -h, --help      Show this help message
EOF
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

echo "=== Minimal IDE Vim (Cross-Platform Setup) ==="

run_sudo() {
    if [ "$(id -u)" -eq 0 ]; then
        "$@"
    elif command -v sudo >/dev/null 2>&1; then
        if sudo -n true 2>/dev/null; then
            sudo "$@"
        else
            echo "Note: Sudo requires password. Running sudo..."
            sudo "$@" || echo "Warning: Package install via sudo skipped or failed."
        fi
    elif command -v doas >/dev/null 2>&1; then
        doas "$@" || echo "Warning: Package install via doas skipped or failed."
    else
        echo "Warning: root/sudo privilege not available. Ensure vim & git are installed manually."
    fi
}

# ------------------------------------------------------------------------------
# 1. Tentukan direktori sumber config (local repo atau clone jika via curl | bash)
# ------------------------------------------------------------------------------
DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
    CANDIDATE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    if [ -f "$CANDIDATE_DIR/.vimrc" ]; then
        DIR="$CANDIDATE_DIR"
    fi
fi

if [ -z "$DIR" ]; then
    DIR="$DEFAULT_DIR"
    if ! command -v git >/dev/null 2>&1; then
        echo "Error: git is required when running via pipe. Install git first." >&2
        exit 1
    fi
    if [ ! -d "$DIR/.git" ]; then
        if [ -e "$DIR" ]; then
            mv "$DIR" "${DIR}.backup.$(date +%Y%m%d_%H%M%S)"
        fi
        echo "Cloning Vim config into $DIR..."
        git clone "$REPO_URL" "$DIR"
    fi
fi

# Auto-update hanya jika standalone repo (bukan git submodule) dan working tree bersih
if [ -d "$DIR/.git" ] && git -C "$DIR" remote get-url origin >/dev/null 2>&1; then
    echo "Checking for upstream updates from GitHub..."
    if [ -z "$(git -C "$DIR" status --porcelain 2>/dev/null || true)" ]; then
        git -C "$DIR" fetch origin main --quiet 2>/dev/null || true
        LOCAL_HASH=$(git -C "$DIR" rev-parse HEAD 2>/dev/null || true)
        REMOTE_HASH=$(git -C "$DIR" rev-parse origin/main 2>/dev/null || true)
        if [ -n "$REMOTE_HASH" ] && [ "$LOCAL_HASH" != "$REMOTE_HASH" ]; then
            echo "Pulling latest config from GitHub..."
            git -C "$DIR" pull --ff-only origin main || true
        else
            echo "Vim configuration is up to date."
        fi
    else
        echo "Local changes detected in $DIR; skipping auto-pull."
    fi
fi

# ------------------------------------------------------------------------------
# 2. Deteksi Package Manager & Install Vim + Git
# ------------------------------------------------------------------------------
install_packages() {
    if command -v vim >/dev/null 2>&1 && command -v git >/dev/null 2>&1; then
        return 0
    fi

    echo "Installing required packages (vim, git)..."
    if command -v pkg >/dev/null 2>&1; then
        echo "-> Detected: Termux (Android)"
        pkg update -y && pkg install -y vim git
    elif command -v apt-get >/dev/null 2>&1; then
        echo "-> Detected: Debian / Ubuntu / Mint / PopOS"
        DEBIAN_FRONTEND=noninteractive run_sudo apt-get update -y
        DEBIAN_FRONTEND=noninteractive run_sudo apt-get install -y --no-install-recommends vim git
    elif command -v pacman >/dev/null 2>&1; then
        echo "-> Detected: Arch Linux / Manjaro / EndeavourOS"
        run_sudo pacman -S --needed --noconfirm vim git
    elif command -v emerge >/dev/null 2>&1; then
        echo "-> Detected: Gentoo"
        run_sudo emerge --ask=n app-editors/vim dev-vcs/git
    elif command -v dnf >/dev/null 2>&1; then
        echo "-> Detected: Fedora / RHEL / CentOS"
        run_sudo dnf install -y vim git
    elif command -v zypper >/dev/null 2>&1; then
        echo "-> Detected: openSUSE"
        run_sudo zypper --non-interactive install -y vim git
    elif command -v apk >/dev/null 2>&1; then
        echo "-> Detected: Alpine Linux"
        run_sudo apk add --no-cache vim git
    elif command -v xbps-install >/dev/null 2>&1; then
        echo "-> Detected: Void Linux"
        run_sudo xbps-install -Sy vim git
    elif command -v nix-env >/dev/null 2>&1; then
        echo "-> Detected: NixOS"
        nix-env -iA nixpkgs.vim nixpkgs.git
    elif command -v brew >/dev/null 2>&1; then
        echo "-> Detected: macOS (Homebrew)"
        brew install vim git
    else
        echo "Warning: No supported package manager found. Please ensure vim & git are installed."
    fi
}

if [ "$CONFIG_ONLY" = false ]; then
    install_packages
fi

# ------------------------------------------------------------------------------
# 3. Direktori Undo History
# ------------------------------------------------------------------------------
mkdir -p "$HOME/.vim/undo"

# ------------------------------------------------------------------------------
# 4. Safe Backup .vimrc lama jika ada file/symlink berbeda
# ------------------------------------------------------------------------------
if [ -f "$HOME/.vimrc" ] || [ -L "$HOME/.vimrc" ]; then
    CURRENT_TARGET="$(readlink -f "$HOME/.vimrc" 2>/dev/null || true)"
    SRC_TARGET="$(readlink -f "$DIR/.vimrc" 2>/dev/null || true)"
    if [ "$CURRENT_TARGET" != "$SRC_TARGET" ]; then
        mkdir -p "$BACKUP_DIR"
        echo "Backing up existing ~/.vimrc -> $BACKUP_DIR/"
        mv "$HOME/.vimrc" "$BACKUP_DIR/"
    fi
fi

# ------------------------------------------------------------------------------
# 5. Pasang Symlink .vimrc
# ------------------------------------------------------------------------------
ln -sfn "$DIR/.vimrc" "$HOME/.vimrc"

echo "=== Vim Minimal IDE Ready! ==="
echo "Run 'vim' | Open File Tree: <Space>e"
