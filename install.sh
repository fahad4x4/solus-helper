#!/usr/bin/env bash
# Installs the `sol` command to /usr/local/bin
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)/sol"
[[ -f "$SRC" ]] || { echo "sol not found next to install.sh"; exit 1; }
SUDO=""; (( EUID == 0 )) || SUDO="sudo"
$SUDO install -m 0755 "$SRC" /usr/local/bin/sol
echo "Installed: /usr/local/bin/sol  —  run: sol help"
