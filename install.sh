#!/usr/bin/env bash
# Installs the `sol` command into a directory on your PATH.
# Usage: ./install.sh [DIR]     (default: /usr/local/bin, else ~/.local/bin)
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)/sol"
[[ -f "$SRC" ]] || { echo "sol not found next to install.sh" >&2; exit 1; }

# Default target: /usr/local/bin when writable, otherwise ~/.local/bin.
if [[ -d /usr/local/bin && -w /usr/local/bin ]]; then
    DEFAULT_DIR=/usr/local/bin
elif [[ -d "$HOME/.local/bin" && -w "$HOME/.local/bin" ]]; then
    DEFAULT_DIR="$HOME/.local/bin"
else
    DEFAULT_DIR=/usr/local/bin        # needs root; sudo is used below
fi
DEST_DIR="${1:-$DEFAULT_DIR}"
DEST="$DEST_DIR/sol"

# For a missing directory, writability is decided by its nearest existing ancestor.
can_create() {
    local d="$DEST_DIR"
    while [[ ! -d "$d" ]]; do d="$(dirname "$d")"; done
    [[ -w "$d" ]]
}
writable() {
    if [[ -d "$DEST_DIR" ]]; then [[ -w "$DEST_DIR" && ( ! -e "$DEST" || -w "$DEST" ) ]]
    else can_create; fi
}

SUDO=""
if (( EUID != 0 )) && ! writable; then
    command -v sudo >/dev/null 2>&1 || {
        echo "Cannot write to $DEST_DIR and sudo is not installed. Try: ./install.sh \"$HOME/.local/bin\"" >&2
        exit 1
    }
    SUDO=sudo
fi
priv() { if [[ -n "$SUDO" ]]; then sudo "$@"; else "$@"; fi; }

# On a fresh system /usr/local/bin may not exist at all, which is what made
# `install` fail with "No such file or directory"; create the target first.
if [[ ! -d "$DEST_DIR" ]]; then
    priv mkdir -p "$DEST_DIR"
fi

if writable; then install -m 0755 "$SRC" "$DEST"
else priv install -m 0755 "$SRC" "$DEST"; fi

echo "Installed: $DEST"

# Warn when the directory is not on PATH.
case ":$PATH:" in
    *":$DEST_DIR:"*) ;;
    *) echo "Note: $DEST_DIR is not on your PATH. Add it, e.g.:" \
            "echo 'export PATH=\"$DEST_DIR:\$PATH\"' >> ~/.profile" ;;
esac

echo "Run: sol help"
