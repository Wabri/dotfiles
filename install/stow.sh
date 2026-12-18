#!/usr/bin/env bash

# Stow dotfiles to home directory

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(dirname "$SCRIPT_DIR")"
TARGET_DIR="$HOME"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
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

check_stow() {
    if ! command -v stow &> /dev/null; then
        log_error "GNU Stow is not installed. Please install it first."
        exit 1
    fi
}

# Packages whose target dir also holds runtime state (e.g. ~/.claude) must
# never be folded into a single dir symlink, or that state lands in the repo.
NO_FOLDING_PACKAGES=(claude git opencode)

stow_flags() {
    local package="$1" p
    for p in "${NO_FOLDING_PACKAGES[@]}"; do
        if [[ "$p" == "$package" ]]; then
            echo "--no-folding"
            return
        fi
    done
    return 0
}

get_stow_packages() {
    local packages=()

    # Get all directories that contain dotfiles (exclude hidden dirs, scripts, install, profiles)
    for dir in "$DOTFILES_DIR"/*; do
        local dirname="$(basename "$dir")"
        if [[ -d "$dir" ]] && [[ ! "$dirname" =~ ^\. ]] && [[ "$dirname" != "scripts" ]] && [[ "$dirname" != "install" ]] && [[ "$dirname" != "profiles" ]]; then
            packages+=("$dirname")
        fi
    done

    echo "${packages[@]}"
}

# Shared dirs that must stay real directories. If one is missing, stow
# would fold it into a link to the first package that has it, and files
# other apps create there would land in the repo.
SHARED_DIRS=(.config .local/bin .local/share)

# True if $TARGET_DIR/<rel> or any parent below $TARGET_DIR is a symlink.
path_has_symlink() {
    local rel="$1"
    while [[ -n "$rel" ]] && [[ "$rel" != "." ]]; do
        [[ -L "$TARGET_DIR/$rel" ]] && return 0
        rel="$(dirname "$rel")"
    done
    return 1
}

ensure_shared_dirs() {
    local package="$1" dir
    for dir in "${SHARED_DIRS[@]}"; do
        [[ -d "$DOTFILES_DIR/$package/$dir" ]] || continue
        [[ -e "$TARGET_DIR/$dir" ]] && continue
        # Never mkdir through a link (it would write into the repo), and
        # leave dangling links for stow to report as a conflict.
        path_has_symlink "$dir" && continue
        mkdir -p "$TARGET_DIR/$dir"
    done
}

stow_package() {
    local package="$1"

    log_info "Stowing: $package"
    ensure_shared_dirs "$package"

    # Capture first: piping into `grep -q` kills stow with SIGPIPE before it
    # creates the links, while still reporting success.
    local stow_output
    if ! stow_output=$(stow $(stow_flags "$package") -d "$DOTFILES_DIR" -t "$TARGET_DIR" -v "$package" 2>&1); then
        log_error "Failed to stow: $package"
        echo "$stow_output"
        return 1
    fi

    if grep -q "LINK" <<< "$stow_output"; then
        log_success "Stowed: $package"

        # Check if package has dependencies
        if [[ -f "$DOTFILES_DIR/$package/packages.txt" ]]; then
            echo ""
            log_info "Package '$package' has dependencies"
            echo -e "  Install them with: ${BLUE}dotfiles packages $package${NC}"
            echo ""
        fi

        return 0
    else
        log_warning "Already stowed or no changes: $package"
        return 0
    fi
}

unstow_package() {
    local package="$1"

    log_info "Unstowing: $package"

    if stow $(stow_flags "$package") -d "$DOTFILES_DIR" -t "$TARGET_DIR" -D -v "$package" 2>&1; then
        log_success "Unstowed: $package"
        return 0
    else
        log_error "Failed to unstow: $package"
        return 1
    fi
}

preview_package() {
    local package="$1"

    log_info "Preview: $package"
    echo ""

    # First show what stow would do (capture both stdout and stderr, allow errors)
    local stow_output=$(stow $(stow_flags "$package") -d "$DOTFILES_DIR" -t "$TARGET_DIR" -n -v "$package" 2>&1) || true

    if [[ -z "$stow_output" ]]; then
        log_info "  No changes (already stowed)"
        echo ""
        return 0
    fi

    # Parse stow output to find files that would be linked
    local files_to_link=()
    while IFS= read -r line; do
        if [[ "$line" =~ LINK:\ (.*)\ =\>\ (.*) ]]; then
            local link_path="${BASH_REMATCH[1]}"
            files_to_link+=("$link_path")
        fi
    done <<< "$stow_output"

    # If no LINK lines found, check for conflicts and manually find files
    if [[ ${#files_to_link[@]} -eq 0 ]]; then
        # Find all files in the package directory (exclude .stow-local-ignore and packages.txt)
        while IFS= read -r file; do
            local rel_path="${file#$DOTFILES_DIR/$package/}"
            files_to_link+=("$rel_path")
        done < <(find "$DOTFILES_DIR/$package" -type f -not -name ".stow-local-ignore" -not -name "packages.txt")
    fi

    # Show diff for each file
    for link_path in "${files_to_link[@]}"; do
        local target_file="$TARGET_DIR/$link_path"
        local source_file="$DOTFILES_DIR/$package/$link_path"

        echo -e "${CYAN}File: $link_path${NC}"

        if [[ -f "$target_file" ]] && [[ ! -L "$target_file" ]]; then
            # File exists and is not a symlink - show diff
            echo -e "${YELLOW}  → Will replace existing file with symlink${NC}"
            echo ""

            if command -v diff &> /dev/null; then
                # Show actual content diff
                echo "  Content changes:"
                diff -u "$target_file" "$source_file" 2>/dev/null | tail -n +3 | while IFS= read -r diffline; do
                    if [[ "$diffline" =~ ^\- ]]; then
                        echo -e "  ${RED}$diffline${NC}"
                    elif [[ "$diffline" =~ ^\+ ]]; then
                        echo -e "  ${GREEN}$diffline${NC}"
                    elif [[ "$diffline" =~ ^@ ]]; then
                        echo -e "  ${BLUE}$diffline${NC}"
                    else
                        echo "  $diffline"
                    fi
                done || echo -e "  ${YELLOW}(Binary file or no diff tool)${NC}"
            fi
        elif [[ -L "$target_file" ]]; then
            # Already a symlink
            local current_target=$(readlink "$target_file")
            echo -e "${BLUE}  → Already symlinked to: $current_target${NC}"
        else
            # New file
            echo -e "${GREEN}  → Will create new symlink${NC}"

            if [[ -f "$source_file" ]] && command -v wc &> /dev/null; then
                local lines=$(wc -l < "$source_file")
                echo -e "  ${BLUE}  New file: $lines lines${NC}"

                # Show first few lines
                echo "  Preview (first 10 lines):"
                head -10 "$source_file" 2>/dev/null | while IFS= read -r line; do
                    echo -e "  ${GREEN}+ $line${NC}"
                done
            fi
        fi
        echo ""
    done

    # Show stow simulation warnings
    if echo "$stow_output" | grep -q "WARNING\|ERROR"; then
        echo -e "${YELLOW}Stow warnings:${NC}"
        echo "$stow_output" | grep "WARNING\|ERROR" | while IFS= read -r line; do
            echo "  $line"
        done
        echo ""
    fi
}

show_help() {
    cat << EOF
Usage: $(basename "$0") [-u | -n] PACKAGES...
       $(basename "$0") -l | --stowed

Stow dotfiles to home directory using GNU Stow.

OPTIONS:
    -h, --help      Show this help message
    -u, --unstow    Unstow (remove symlinks) instead of stow
    -l, --list      List packages (✓ stowed, ◐ partial, ○ available, ✗ conflict)
    -n, --preview   Preview changes without applying (dry run)
    --stowed        Print packages that have links in \$HOME, except conflicting ones

EXAMPLES:
    $(basename "$0") nvim zsh     # Stow only nvim and zsh
    $(basename "$0") -u sway      # Unstow sway
    $(basename "$0") -l           # List all packages with status
    $(basename "$0") -n nvim      # Preview nvim changes (dry run)

EOF
}

# True if any target in $TARGET_DIR is a symlink into this package (a file
# link, or a directory link when stow folded it).
package_in_use() {
    local package="$1"
    local pkg_dir="$DOTFILES_DIR/$package"
    local path rel target

    while IFS= read -r -d '' path; do
        rel="${path#"$pkg_dir"/}"
        target="$TARGET_DIR/$rel"
        if [[ -L "$target" ]] && [[ "$(readlink -f "$target")" == "$(readlink -f "$path")" ]]; then
            return 0
        fi
    done < <(find "$pkg_dir" -mindepth 1 -print0)

    return 1
}

# Prints the package state, based on stow's dry run and existing links:
#   conflict  - stow would abort (e.g. a real file is in the way)
#   stowed    - nothing left to link, and links into the package exist
#   partial   - some links exist, but stow would create more
#   available - no links into the package
package_status() {
    local package="$1"
    local stow_output

    if ! stow_output=$(stow $(stow_flags "$package") -d "$DOTFILES_DIR" -t "$TARGET_DIR" -n -v "$package" 2>&1); then
        echo "conflict"
    elif ! package_in_use "$package"; then
        echo "available"
    elif grep -q "LINK:" <<< "$stow_output"; then
        echo "partial"
    else
        echo "stowed"
    fi
}

list_stowed_packages() {
    local packages=($(get_stow_packages)) package

    for package in "${packages[@]}"; do
        if package_in_use "$package"; then
            # Unstowing a conflicting package would drop its working links
            # and the restow would fail, so leave it alone.
            if [[ "$(package_status "$package")" == "conflict" ]]; then
                log_warning "Skipping $package: conflicts with existing files (see: dotfiles preview $package)" >&2
                continue
            fi
            echo "$package"
        fi
    done
}

list_packages() {
    local packages=($(get_stow_packages))

    echo "Dotfile packages:"
    for package in "${packages[@]}"; do
        case "$(package_status "$package")" in
            stowed)    echo -e "  ${GREEN}✓${NC} $package" ;;
            partial)   echo -e "  ${YELLOW}◐${NC} $package (partially stowed, run: dotfiles stow $package)" ;;
            available) echo -e "  ${YELLOW}○${NC} $package" ;;
            conflict)  echo -e "  ${RED}✗${NC} $package (conflicts, see: dotfiles preview $package)" ;;
        esac
    done
}

main() {
    check_stow

    local action="stow"
    local selected_packages=()

    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -h|--help)
                show_help
                exit 0
                ;;
            -u|--unstow)
                action="unstow"
                shift
                ;;
            -l|--list)
                list_packages
                exit 0
                ;;
            --stowed)
                list_stowed_packages
                exit 0
                ;;
            -n|--preview)
                action="preview"
                shift
                ;;
            *)
                selected_packages+=("$1")
                shift
                ;;
        esac
    done

    # Never default to "all packages": stowing (or unstowing) everything by
    # accident links configs for every WM/tool, or drops every link.
    if [[ ${#selected_packages[@]} -eq 0 ]]; then
        log_error "No packages given"
        echo "  Name them, e.g.: dotfiles $action nvim zsh   (see: dotfiles list)"
        echo "  To set up this machine's packages: dotfiles bootstrap"
        exit 1
    fi

    log_info "Action: $action"
    log_info "Target: $TARGET_DIR"
    log_info "Packages: ${selected_packages[*]}"
    echo ""

    local failed=0

    for package in "${selected_packages[@]}"; do
        package="${package%/}"   # allow tab-completed "nvim/"
        # "" or "." would make stow link the whole repo root into $HOME
        case "$package" in
            ""|.|..|*/*|.*|install|profiles)
                log_error "Not a stow package: '$package'"
                failed=$((failed + 1))
                continue
                ;;
        esac
        if [[ ! -d "$DOTFILES_DIR/$package" ]]; then
            log_error "Package not found: $package"
            failed=$((failed + 1))
            continue
        fi

        case "$action" in
            stow)
                stow_package "$package" || failed=$((failed + 1))
                ;;
            unstow)
                unstow_package "$package" || failed=$((failed + 1))
                ;;
            preview)
                preview_package "$package"
                ;;
        esac
    done

    echo ""

    if [[ $failed -eq 0 ]]; then
        log_success "All operations completed successfully"
    else
        log_error "$failed operation(s) failed"
        exit 1
    fi
}

main "$@"
