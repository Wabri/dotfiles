#!/usr/bin/env bash

# Set up this machine: same as `./dotfiles bootstrap`.
# Installs git/stow if missing, links the dotfiles CLI, stows the profile's
# packages, installs their system packages and runs setup.
# All options go to install/bootstrap.sh (see: ./install.sh --help).

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

for arg in "$@"; do
    if [[ "$arg" == "-a" || "$arg" == "--all" ]]; then
        echo "install.sh --all was removed. To stow every package: ./dotfiles stow" >&2
        echo "For a machine setup use a profile: ./install.sh [profile]" >&2
        exit 1
    fi
done

exec bash "$SCRIPT_DIR/install/bootstrap.sh" "$@"
