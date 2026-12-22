#!/usr/bin/env bash

# Set up a machine from a profile: dependencies, CLI, stow, packages, setup

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(dirname "$SCRIPT_DIR")"
PROFILES_DIR="$DOTFILES_DIR/profiles"
STATE_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/profile"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

log_success() {
    echo -e "${GREEN}✓${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

log_error() {
    echo -e "${RED}✗${NC} $1"
}

log_step() {
    echo ""
    echo -e "${CYAN}${BOLD}▸ [$1/5] $2${NC}"
    echo ""
}

show_help() {
    cat << EOF
Usage: $(basename "$0") [OPTIONS] [PROFILE]

Set up this machine from a profile in profiles/<PROFILE>.txt:
  1. install git and stow if missing
  2. install the dotfiles CLI
  3. stow the profile's packages
  4. install their system packages (plus core packages.txt)
  5. run setup tasks

Without PROFILE it uses the profile saved by the last bootstrap, then
profiles/<hostname>.txt. Safe to run again.

OPTIONS:
    -h, --help      Show this help message
    -l, --list      List available profiles
    -y, --yes       Don't ask for confirmation (setup tasks still ask)

EXAMPLES:
    $(basename "$0") daedalus     # Set up from profiles/daedalus.txt
    $(basename "$0")              # Saved profile or profiles/<hostname>.txt

EOF
}

# Prints the packages of a profile, one per line
read_profile() {
    local line
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%$'\r'}"
        line="${line#"${line%%[![:space:]]*}"}"   # trim leading whitespace
        line="${line%"${line##*[![:space:]]}"}"   # trim trailing whitespace
        [[ "$line" =~ ^# ]] && continue
        [[ -z "$line" ]] && continue
        echo "$line"
    done < "$PROFILES_DIR/$1.txt"
}

list_profiles() {
    local file name
    for file in "$PROFILES_DIR"/*.txt; do
        [[ -f "$file" ]] || continue
        name="$(basename "$file" .txt)"
        echo "  $name: $(read_profile "$name" | tr '\n' ' ')"
    done
}

resolve_profile() {
    local requested="$1" host

    if [[ -n "$requested" ]]; then
        echo "$requested"
        return
    fi

    local saved=""
    [[ -f "$STATE_FILE" ]] && saved="$(cat "$STATE_FILE")"
    if [[ -n "$saved" ]] && [[ "$saved" != */* ]] && [[ -f "$PROFILES_DIR/$saved.txt" ]]; then
        echo "$saved"
        return
    elif [[ -n "$saved" ]]; then
        log_warning "Saved profile '$saved' ($STATE_FILE) not found, trying hostname" >&2
    fi

    host="${HOSTNAME:-$(cat /etc/hostname 2>/dev/null || true)}"
    host="${host%%.*}"
    echo "${host,,}"
}

confirm() {
    [[ "$AUTO_YES" == true ]] && return 0
    # No terminal (read fails): treat as "no"; use -y for unattended runs
    read -p "$1 [Y/n] " -n 1 -r || { echo ""; log_warning "No input; use -y to run unattended" >&2; return 1; }
    echo ""
    [[ ! $REPLY =~ ^[Nn]$ ]]
}

ensure_dependencies() {
    local missing=() dep
    for dep in git stow; do
        command -v "$dep" &> /dev/null || missing+=("$dep")
    done

    if [[ ${#missing[@]} -eq 0 ]]; then
        log_success "git and stow are installed"
        return 0
    fi

    log_warning "Missing: ${missing[*]}"
    if ! confirm "Install them now (needs sudo)?"; then
        log_error "Cannot continue without: ${missing[*]}"
        exit 1
    fi

    if command -v zypper &> /dev/null; then
        sudo zypper install -y "${missing[@]}"
    elif command -v apt &> /dev/null; then
        sudo apt update && sudo apt install -y "${missing[@]}"
    elif command -v dnf &> /dev/null; then
        sudo dnf install -y "${missing[@]}"
    elif command -v pacman &> /dev/null; then
        sudo pacman -S --noconfirm "${missing[@]}"
    else
        log_error "No supported package manager found; install ${missing[*]} by hand"
        exit 1
    fi
}

print_manual_steps() {
    local packages=" $* " steps=() step i=1

    [[ "$packages" == *" zsh "* ]] && steps+=("Log out and back in so zsh becomes your login shell")
    [[ "$packages" == *" nvim "* ]] && steps+=("Open Neovim and run :Lazy sync")
    [[ "$packages" == *" tmux "* ]] && steps+=("In tmux, press prefix + I to install plugins")
    if [[ "$packages" == *" claude "* ]]; then
        steps+=("Link the SUSE CLAUDE.md into the SUSE workspaces (see claude/README.md)")
        steps+=("Recreate ~/.claude/settings.json (not in the repo)")
    fi
    [[ "$packages" == *" opencode "* && "$packages" != *" claude "* ]] && steps+=("Stow claude too: opencode's reviewer/pr-drafter agents and instructions come from ~/.claude")
    [[ "$packages" == *" opencode "* ]] && steps+=("Create ~/.secrets/helmcode_url and ~/.secrets/helmcode_suse_api_key (one value each, no trailing newline, chmod 600)")
    steps+=("Install the flatpaks you want: flatpak install flathub <app-id> (see packages.flatpak.txt)")
    if ! command -v dotfiles &> /dev/null; then
        local cli_dir="\$HOME/.local/bin"
        [[ ! -e "$HOME/.local/bin/dotfiles" ]] && [[ -e "$HOME/bin/dotfiles" ]] && cli_dir="\$HOME/bin"
        steps+=("Add the CLI to PATH in this shell: export PATH=\"$cli_dir:\$PATH\"")
    fi

    echo ""
    log_info "Remaining manual steps:"
    for step in "${steps[@]}"; do
        echo "  $i. $step"
        i=$((i + 1))
    done
    echo ""
}

main() {
    AUTO_YES=false
    local requested=""

    while [[ $# -gt 0 ]]; do
        case "$1" in
            -h|--help)
                show_help
                exit 0
                ;;
            -l|--list)
                list_profiles
                exit 0
                ;;
            -y|--yes)
                AUTO_YES=true
                shift
                ;;
            -*)
                log_error "Unknown option: $1"
                show_help
                exit 1
                ;;
            *)
                if [[ -n "$requested" ]]; then
                    log_error "Only one profile can be given"
                    exit 1
                fi
                requested="$1"
                shift
                ;;
        esac
    done

    if [[ $EUID -eq 0 ]]; then
        log_error "Run as your user, not root (sudo is used where needed)"
        exit 1
    fi

    local profile
    profile="$(resolve_profile "$requested")"

    if [[ -z "$profile" ]] || [[ "$profile" == */* ]] || [[ ! -f "$PROFILES_DIR/$profile.txt" ]]; then
        log_error "Profile not found: ${profile:-<none>}"
        echo "Available profiles:"
        list_profiles
        echo ""
        echo "Pass one of them, or create profiles/<name>.txt with one stow package per line."
        exit 1
    fi

    local packages=() unknown=() pkg
    while IFS= read -r pkg; do
        packages+=("$pkg")
    done < <(read_profile "$profile")

    if [[ ${#packages[@]} -eq 0 ]]; then
        log_error "Profile '$profile' lists no packages"
        exit 1
    fi
    for pkg in "${packages[@]}"; do
        case "$pkg" in
            install|profiles|.*|*/*) unknown+=("$pkg") ;;
            *) [[ -d "$DOTFILES_DIR/$pkg" ]] || unknown+=("$pkg") ;;
        esac
    done
    if [[ ${#unknown[@]} -gt 0 ]]; then
        log_error "Profile '$profile' lists unknown or non-stowable packages: ${unknown[*]}"
        exit 1
    fi

    log_info "Profile: $profile"
    log_info "Packages: ${packages[*]}"
    echo ""
    if ! confirm "Set up this machine with this profile?"; then
        log_info "Cancelled"
        exit 0
    fi

    log_step 1 "Dependencies"
    ensure_dependencies

    log_step 2 "dotfiles CLI"
    bash "$SCRIPT_DIR/cli.sh"

    log_step 3 "Stowing packages"
    if ! bash "$SCRIPT_DIR/stow.sh" "${packages[@]}"; then
        log_error "Some packages could not be stowed"
        echo "  See what is in the way: dotfiles preview <package>"
        echo "  Move those files aside, then run bootstrap again (it is safe to rerun)."
        exit 1
    fi

    # Remember the profile for later runs, status and update
    mkdir -p "$(dirname "$STATE_FILE")"
    echo "$profile" > "$STATE_FILE"

    log_step 4 "System packages"
    local pkg_args=("${packages[@]}") pkg_rc=0 packages_ok=true
    [[ "$AUTO_YES" == true ]] && pkg_args=(--yes "${pkg_args[@]}")
    bash "$SCRIPT_DIR/packages.sh" "${pkg_args[@]}" || pkg_rc=$?
    if [[ $pkg_rc -eq 3 ]]; then
        log_warning "System packages skipped; setup will skip tools that aren't installed"
        packages_ok=false
    elif [[ $pkg_rc -ne 0 ]]; then
        log_error "Package installation failed; fix it and run bootstrap again"
        exit 1
    fi

    log_step 5 "Setup tasks"
    local setup_ok=true
    bash "$SCRIPT_DIR/setup.sh" || setup_ok=false

    echo ""
    if [[ "$setup_ok" == true ]] && [[ "$packages_ok" == true ]]; then
        log_success "Bootstrap of '$profile' complete"
    else
        [[ "$packages_ok" == true ]] || log_warning "Bootstrap of '$profile' incomplete: system packages were skipped"
        [[ "$setup_ok" == true ]] || log_warning "Bootstrap of '$profile' incomplete: some setup tasks failed (see above)"
        log_info "Run bootstrap again to finish (safe to rerun)"
    fi

    print_manual_steps "${packages[@]}"

    [[ "$setup_ok" == true ]] && [[ "$packages_ok" == true ]]
}

main "$@"
