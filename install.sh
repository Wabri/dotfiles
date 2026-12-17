#!/usr/bin/env bash

# Set up this machine: same as `./dotfiles bootstrap`.
# Installs git/stow if missing, links the dotfiles CLI, stows the profile's
# packages, installs their system packages and runs setup.
# All options go to install/bootstrap.sh (see: ./install.sh --help).

set -e

# Resolve symlinks so this also works when install.sh is linked elsewhere
SCRIPT_PATH="${BASH_SOURCE[0]}"
while [[ -L "$SCRIPT_PATH" ]]; do
    SCRIPT_DIR="$(cd -P "$(dirname "$SCRIPT_PATH")" && pwd)"
    SCRIPT_PATH="$(readlink "$SCRIPT_PATH")"
    [[ $SCRIPT_PATH != /* ]] && SCRIPT_PATH="$SCRIPT_DIR/$SCRIPT_PATH"
done
SCRIPT_DIR="$(cd -P "$(dirname "$SCRIPT_PATH")" && pwd)"

for arg in "$@"; do
    if [[ "$arg" == "-a" || "$arg" == "--all" ]]; then
        echo "install.sh --all was removed. Set up from a profile: ./install.sh [profile]" >&2
        echo "or stow single packages: ./dotfiles stow <package...>" >&2
        exit 1
    fi
done

exec bash "$SCRIPT_DIR/install/bootstrap.sh" "$@"
