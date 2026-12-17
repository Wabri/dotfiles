#!/usr/bin/env bash

# Setup tasks for dotfiles (zsh, nvim, tmux, asdf)

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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

set_zsh_as_default() {
    if ! command -v zsh &> /dev/null; then
        log_warning "Zsh is not installed, skipping shell change"
        return 0
    fi

    local current_shell=$(basename "$SHELL")

    if [[ "$current_shell" == "zsh" ]]; then
        log_success "Zsh is already the default shell"
        return 0
    fi

    log_info "Setting zsh as default shell..."

    local zsh_path=$(which zsh)

    # Check if zsh is in /etc/shells
    if ! grep -q "^$zsh_path$" /etc/shells; then
        log_warning "Adding $zsh_path to /etc/shells"
        if ! echo "$zsh_path" | sudo tee -a /etc/shells > /dev/null; then
            log_error "Failed to add $zsh_path to /etc/shells"
            return 1
        fi
    fi

    # Change shell
    if chsh -s "$zsh_path"; then
        log_success "Default shell set to zsh (restart your terminal to apply)"
    else
        log_error "Failed to change default shell"
        return 1
    fi
}

setup_nvim() {
    if ! command -v nvim &> /dev/null; then
        log_warning "Neovim is not installed, skipping nvim setup"
        return 0
    fi

    log_info "Setting up Neovim..."

    # Check if using lazy.nvim or packer
    local nvim_config="$HOME/.config/nvim/init.lua"

    if [[ -f "$nvim_config" ]]; then
        log_info "Run ':Lazy sync' or ':PackerSync' in Neovim to install plugins"
        log_success "Neovim config is ready"
    else
        log_warning "Neovim config not found at $nvim_config"
    fi
}

setup_tmux() {
    if ! command -v tmux &> /dev/null; then
        log_warning "Tmux is not installed, skipping tmux setup"
        return 0
    fi

    log_info "Setting up Tmux..."

    # Check for TPM (Tmux Plugin Manager)
    local tpm_dir="$HOME/.tmux/plugins/tpm"

    if [[ ! -d "$tpm_dir" ]]; then
        log_info "Installing TPM (Tmux Plugin Manager)..."
        if ! git clone https://github.com/tmux-plugins/tpm "$tpm_dir"; then
            log_error "Failed to install TPM"
            return 1
        fi
        log_success "TPM installed. Press 'prefix + I' in tmux to install plugins"
    else
        log_success "TPM is already installed"
    fi
}

enable_systemd_services() {
    log_info "Checking for systemd user services..."

    local systemd_user_dir="$HOME/.config/systemd/user"

    if [[ ! -d "$systemd_user_dir" ]]; then
        log_warning "No systemd user services found"
        return 0
    fi

    # Trailing slash: descend even if user/ itself is a stow symlink.
    # -type l: units stowed as per-file symlinks. maxdepth 1: skip *.wants/.
    local services=() unit
    while IFS= read -r -d '' unit; do
        # Skip dangling links and masked units (links to /dev/null);
        # enabling them fails.
        [[ -e "$unit" ]] || continue
        [[ "$(readlink -f "$unit")" == /dev/null ]] && continue
        services+=("$(basename "$unit")")
    done < <(find "$systemd_user_dir/" -maxdepth 1 -name "*.service" \( -type f -o -type l \) -print0 | sort -zu)

    if [[ ${#services[@]} -eq 0 ]]; then
        log_warning "No systemd user services found"
        return 0
    fi

    log_info "Found ${#services[@]} systemd user service(s)"

    local rc=0

    for service in "${services[@]}"; do
        log_info "Enable $service? [y/N]"
        read -p "" -n 1 -r
        echo ""

        if [[ $REPLY =~ ^[Yy]$ ]]; then
            if systemctl --user enable "$service"; then
                log_success "Enabled: $service"
            else
                log_error "Failed to enable: $service"
                rc=1
            fi
        fi
    done

    return $rc
}

install_fonts() {
    log_info "Updating font cache..."

    if command -v fc-cache &> /dev/null; then
        if ! fc-cache -fv > /dev/null 2>&1; then
            log_error "Failed to update font cache"
            return 1
        fi
        log_success "Font cache updated"
    else
        log_warning "fc-cache not found, skipping font cache update"
    fi
}

setup_asdf() {
    # Update this version periodically - check https://github.com/asdf-vm/asdf/releases
    local ASDF_VERSION="v0.18.1"

    if [[ ! -d "$HOME/.asdf" ]]; then
        log_info "ASDF version manager not found. Install it? [y/N]"
        read -p "" -n 1 -r
        echo ""

        if [[ $REPLY =~ ^[Yy]$ ]]; then
            log_info "Installing ASDF $ASDF_VERSION..."
            if ! git clone https://github.com/asdf-vm/asdf.git "$HOME/.asdf" --branch "$ASDF_VERSION"; then
                log_error "Failed to install ASDF"
                return 1
            fi
            log_success "ASDF installed. Restart your shell to use it"
        fi
    else
        log_success "ASDF is already installed"
    fi
}

# Run every task even if one fails; set -e would otherwise stop at the
# first non-zero return. Note: set -e is disabled inside functions called
# from `||`, so each task checks its own commands and returns 1 on failure.
run_task() {
    local name="$1"
    shift
    if ! "$@"; then
        FAILED_TASKS+=("$name")
    fi
    echo ""
}

main() {
    FAILED_TASKS=()

    echo ""
    log_info "Running setup tasks..."
    echo ""

    run_task zsh set_zsh_as_default
    run_task nvim setup_nvim
    run_task tmux setup_tmux
    run_task systemd enable_systemd_services
    run_task fonts install_fonts
    run_task asdf setup_asdf

    if [[ ${#FAILED_TASKS[@]} -gt 0 ]]; then
        log_error "Setup finished with failures: ${FAILED_TASKS[*]}"
        log_warning "Note: You may need to log out and back in for all changes to take effect"
        exit 1
    fi

    log_success "Setup tasks completed!"
    echo ""
    log_warning "Note: You may need to log out and back in for all changes to take effect"
}

main "$@"
