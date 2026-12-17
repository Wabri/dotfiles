# Wabri's Dotfiles

***Forever work in progress***

This repository contains my personal dotfiles and configuration files for various applications and tools I use daily. The goal is to maintain a clean, efficient, and personalized development environment.

## Requirements

- `git` and `stow` (required)
- Used daily on openSUSE Tumbleweed. Package installation also supports
  Debian/Ubuntu (`apt`), Fedora (`dnf`) and Arch (`pacman`), but those are not
  regularly tested.

## Installation

Each top-level directory is a GNU Stow package: its contents mirror `$HOME`
and get symlinked there.

**Quick start:**
```bash
# Clone the repository
git clone https://github.com/Wabri/dotfiles.git ~/dotfiles
cd ~/dotfiles

# Install the CLI (links 'dotfiles' into ~/.local/bin)
./install-cli.sh

# Stow specific configs
dotfiles stow nvim zsh

# Install packages for the configs you stowed (core packages.txt is always included)
dotfiles packages nvim zsh

# Run setup tasks (zsh, nvim, tmux, systemd user services, fonts, asdf)
dotfiles setup
```

To stow **everything** in one go, run `./install.sh` instead of
`dotfiles stow`. It checks dependencies and stows all packages, but does not
install packages or run setup.

**Using the CLI:**
```bash
dotfiles help                    # Show all commands
dotfiles list                    # List packages (✓ stowed, ◐ partial, ○ available, ✗ conflict); alias: ls
dotfiles stow nvim zsh           # Stow specific configs (no args = all packages)
dotfiles unstow sway             # Remove symlinks for a package (no args = ALL packages)
dotfiles preview sway            # Dry run: show what would be linked, with file diffs
dotfiles packages nvim zsh       # Install packages for specific tools; alias: pkg
dotfiles packages --all          # Install packages for every tool
dotfiles setup                   # Run setup tasks
dotfiles status                  # Branch, uncommitted changes, ahead/behind; alias: st
dotfiles diff                    # Show differences between local and remote
dotfiles commit "message"        # Stage ALL changes (git add -A) and commit
dotfiles push                    # Push local commits to remote
dotfiles update                  # Pull and refresh the packages you have stowed; alias: up
dotfiles version                 # Show CLI version, branch and commit
```

Flatpak apps in `packages.flatpak.txt` are not installed by the CLI:
`flatpak install flathub <app-id>`.

Full script reference and troubleshooting: [install/README.md](install/README.md).

### What's included

- 🖥️ Window managers / desktops: niri, sway, hyprland, i3wm, gnome
- 💻 Terminals: ghostty, alacritty, kitty
- 🐚 Shells: zsh, bash
- ✏️ Editors: Neovim (extensive plugin setup), vim
- 🛠️ Development tools: tmux, git, asdf (the tool is cloned by `dotfiles setup`; `asdf/.tool-versions` is gitignored, so that stow package exists only locally)
- 🎨 Bars, launchers, notifications, lock: waybar, rofi, wofi, fuzzel, mako, dunst, swaync, swaylock, picom
- 📦 Apps: logseq, spicetify, browsir
- ⚙️ `systemd-user`: user units (git-auto-sync timer, konveyor widgets), the `git-auto-sync` script, and a link that enables DankMaterialShell under niri
- 📁 `templates`: `~/Templates` project templates (Tmux-Tsaheylu)
- 🔧 `scripts`: helpers for `~/.local/bin`. Skipped when stowing all packages; stow it explicitly with `dotfiles stow scripts`
- 🤖 `claude`: Claude Code config. Stowed with `--no-folding` automatically; see [claude/README.md](claude/README.md) for the parts that need manual linking

## Contributing

**Adding a new tool configuration:**
```bash
# 1. Create directory structure
mkdir -p mytool/.config/mytool

# 2. Add your config files
cp ~/.config/mytool/* mytool/.config/mytool/

# 3. Add packages (optional)
echo "mytool" > mytool/packages.txt

# 4. Exclude packages.txt from stowing
echo "packages.txt" > mytool/.stow-local-ignore

# 5. Test it
dotfiles preview mytool
dotfiles stow mytool
```

**Making changes:**
- Use `dotfiles preview` before stowing
- Test on a clean system if possible
- Keep commit messages clear and descriptive

## Development

**Architecture:**
- **Why Bash?** Universal on Linux, no runtime dependencies, easy to read/modify
- **Why GNU Stow?** Simple symlink management, handles directories automatically, battle-tested
- **Module structure:** `dotfiles` CLI → `install/stow.sh`, `install/packages.sh`, `install/setup.sh`; `install.sh` is a one-shot wrapper around `install/stow.sh`

**Code style:**
- Use `set -e` for fail-fast behavior. Scripts that run independent tasks
  (`install/setup.sh`) collect failures instead and report them at the end.
  Remember that `set -e` is off inside functions called from an `if`/`while`
  condition, after `!`, or on the left of `&&`/`||`, so those must check
  their own commands
- Consistent logging: `log_info`, `log_success`, `log_warning`, `log_error`
- Quote variables: `"$variable"` not `$variable`
- Use `[[ ]]` for conditions, not `[ ]`

**Known limitations:**
- Existing real files at a target make stow fail for that package. Run
  `dotfiles preview <pkg>` to see them, move them away, then stow again
- Package names are passed to the package manager as-is; some don't exist or
  are named differently outside openSUSE
