#!/usr/bin/env bash
# Installs (or removes) the `sol` command, and optionally its bash completion.
# Usage: ./install.sh [--completion] [DIR] [--uninstall]
set -euo pipefail

VERSION="1.1.0"
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$HERE/sol"
COMPLETION_SRC="$HERE/_sol"

want_completion=0
do_uninstall=0
target=""

for arg in "$@"; do
    case $arg in
        -h|--help)
            cat <<EOF
install.sh ${VERSION} — install the sol command

Usage: ./install.sh [options] [DIR]

  DIR                where to install sol (default: /usr/local/bin, else ~/.local/bin)
  --completion       also install bash completion as _sol
  --uninstall        remove sol (and its completion) instead of installing
  -h, --help         show this help
EOF
            exit 0
            ;;
        --completion) want_completion=1 ;;
        --uninstall)  do_uninstall=1 ;;
        -*)           echo "Unknown option: $arg (try --help)" >&2; exit 1 ;;
        *)            target=$arg ;;
    esac
done

# Default target: /usr/local/bin when writable, otherwise ~/.local/bin.
if [[ -d /usr/local/bin && -w /usr/local/bin ]]; then
    DEFAULT_DIR=/usr/local/bin
elif [[ -d "$HOME/.local/bin" && -w "$HOME/.local/bin" ]]; then
    DEFAULT_DIR="$HOME/.local/bin"
else
    DEFAULT_DIR=/usr/local/bin        # needs root; sudo is used below
fi
DEST_DIR="${target:-$DEFAULT_DIR}"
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

# Completion goes to the same prefix when possible, otherwise the user's own dir.
completion_dir() {
    local candidates=("$HOME/.local/share/bash-completion/completions")
    if [[ "$DEST_DIR" == /usr/local/bin || "$DEST_DIR" == /usr/bin ]]; then
        candidates=("/usr/share/bash-completion/completions" "/usr/local/share/bash-completion/completions" "${candidates[@]}")
    fi
    local d
    for d in "${candidates[@]}"; do
        if [[ -d "$d" && -w "$d" ]] || { [[ ! -d "$d" ]] && can_write_parent "$d"; }; then
            printf '%s' "$d"
            return 0
        fi
    done
    printf '%s' "${candidates[0]}"
}
can_write_parent() {
    local d=$1
    while [[ ! -d "$d" ]]; do d="$(dirname "$d")"; done
    [[ -w "$d" ]]
}

if (( do_uninstall )); then
    removed=0
    if [[ -e "$DEST" ]]; then
        if writable; then rm -f "$DEST"; else priv rm -f "$DEST"; fi
        echo "Removed: $DEST"
        removed=1
    fi
    cdir="$(completion_dir)"
    if [[ -e "$cdir/_sol" ]]; then
        if [[ -w "$cdir" ]]; then rm -f "$cdir/_sol"; else priv rm -f "$cdir/_sol"; fi
        echo "Removed: $cdir/_sol"
        removed=1
    fi
    (( removed )) || echo "Nothing to remove."
    exit 0
fi

[[ -f "$SRC" ]] || { echo "sol not found next to install.sh" >&2; exit 1; }

# On a fresh system /usr/local/bin may not exist at all, which made
# `install` fail with "No such file or directory"; create the target first.
if [[ ! -d "$DEST_DIR" ]]; then
    priv mkdir -p "$DEST_DIR"
fi

if writable; then install -m 0755 "$SRC" "$DEST"
else priv install -m 0755 "$SRC" "$DEST"; fi

echo "Installed: $DEST"

if (( want_completion )); then
    if [[ ! -f "$COMPLETION_SRC" ]]; then
        echo "Note: _sol not found next to install.sh; skipping completion." >&2
    else
        cdir="$(completion_dir)"
        if [[ ! -d "$cdir" ]]; then
            if can_write_parent "$cdir"; then mkdir -p "$cdir"; else priv mkdir -p "$cdir"; fi
        fi
        if [[ -w "$cdir" ]]; then install -m 0644 "$COMPLETION_SRC" "$cdir/_sol"
        else priv install -m 0644 "$COMPLETION_SRC" "$cdir/_sol"; fi
        echo "Completion: $cdir/_sol"
        echo "Open a new shell (or run: source $cdir/_sol) to enable it."
    fi
fi

# Warn when the directory is not on PATH.
case ":$PATH:" in
    *":$DEST_DIR:"*) ;;
    *) echo "Note: $DEST_DIR is not on your PATH. Add it, e.g.:" \
            "echo 'export PATH=\"$DEST_DIR:\$PATH\"' >> ~/.profile" ;;
esac

echo "Run: sol help"
