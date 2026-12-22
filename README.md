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

**New machine:**
```bash
sudo zypper install git            # or apt/dnf/pacman; stow is installed for you
git clone https://github.com/Wabri/dotfiles.git ~/Workspaces/Github-Wabri/Personal/dotfiles/wt1
cd ~/Workspaces/Github-Wabri/Personal/dotfiles/wt1
./install.sh daedalus              # or just ./install.sh on a host with profiles/<hostname>.txt
```

This runs `dotfiles bootstrap`: installs `stow` if missing, the `dotfiles` CLI
(into `~/.local/bin`), stows the packages listed in `profiles/<profile>.txt`,
installs their system packages, runs setup, and prints the remaining manual
steps. It is safe to run again. The clone path matters: `claude/README.md`
and `systemd-user` (git-auto-sync, units using `/home/wabri`) assume it.

**Profiles:** `profiles/<name>.txt` lists the stow packages of one machine,
one per line (lines starting with `#` are comments). Bootstrap remembers the profile;
`dotfiles status` and `dotfiles update` then warn about profile packages that
are not stowed. For a new machine, copy a profile, adjust it, commit it.

`./install.sh [profile]` is the same as `./dotfiles bootstrap [profile]`;
`./dotfiles` also works straight from the clone before it is installed.

**By hand** (single configs):
```bash
./dotfiles stow nvim zsh           # from the clone; install/cli.sh links it into ~/.local/bin
dotfiles packages nvim zsh         # core packages.txt is always included
dotfiles setup                     # zsh, nvim, tmux, systemd user services, fonts, asdf
```

`stow`, `unstow` and `preview` always need package names; there is no
"all packages" default.

**Using the CLI:**
```bash
dotfiles help                    # Show all commands
dotfiles list                    # List packages (✓ stowed, ◐ partial, ○ available, ✗ conflict); alias: ls
dotfiles stow nvim zsh           # Stow specific configs (names required)
dotfiles unstow sway             # Remove symlinks for a package (names required)
dotfiles preview sway            # Dry run: show what would be linked, with file diffs
dotfiles packages nvim zsh       # Install packages for specific tools; alias: pkg
dotfiles packages --all          # Install packages for every tool
dotfiles setup                   # Run setup tasks
dotfiles bootstrap [profile]     # Set up this machine from a profile (-y: fewer prompts)
dotfiles profiles                # List profiles (* = this machine's)
dotfiles status                  # Branch, changes, ahead/behind, profile check; alias: st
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
- 🛠️ Development tools: tmux, asdf (the tool is cloned by `dotfiles setup`; `asdf/.tool-versions` is gitignored, so that stow package exists only locally)
- 🌿 `git`: global git excludes at `~/.config/git/ignore` (git's default path; don't set `core.excludesFile`), ignoring the files templates and direnv add to projects. Stowed with `--no-folding` automatically, so `~/.config/git` stays a real directory
- 🎨 Bars, launchers, notifications, lock: waybar, rofi, wofi, fuzzel, mako, dunst, swaync, swaylock, picom
- 📦 Apps: logseq, spicetify, browsir
- ⚙️ `systemd-user`: user units (git-auto-sync timer, konveyor widgets), the `git-auto-sync` script, and a link that enables DankMaterialShell under niri
- 📁 `templates`: [tmux-tsaheylu](https://github.com/Wabri/Tmux-tsaheylu) project templates in `~/Templates/Tmux-Tsaheylu`: `default` (applied to every new/cloned project), `go`, `rust`, `python`, `node`, `perl` (this worktree's `lib/` and `script/` first on `PERL5LIB`/`PATH`). Applying one (`prefix T`) appends each of its files to the file with the same name in the project root, so keep templates flat. `~/Templates` links into this repo: create `~/Templates/Tmux-Tsaheylu/<name>/` and commit it, using `git add -f` for `.envrc`/`.tool-versions` (this repo's `.gitignore` ignores them)
- 🔧 `scripts`: helpers for `~/.local/bin` (`dotfiles stow scripts`); not listed by `dotfiles list`
- 🧠 `opencode`: [opencode](https://opencode.ai) config with the Helmcode provider (default `helmcode/deepseek-v4.1-flash-1214`) and deny rules that keep the agent from opening credential files (`~/.secrets`, `~/.ssh`, `~/.aws`, …, and `.envrc`/`.netrc` read directly). They are not a sandbox: shell globs can get around them, and inside a project a search such as `grep -r` or the grep tool, or `env` (what direnv exported), can still show `.envrc` contents. It shares the Claude Code setup: opencode reads `CLAUDE.md` files (global and per directory, but a directory's `AGENTS.md` takes precedence over its `CLAUDE.md`) and `~/.claude/skills` itself, and the `reviewer`/`pr-drafter` agents take their prompts from `~/.claude/agents/{reviewer,pr-drafter}.md`, so stow `claude` too. The URL and API key are read from `~/.secrets/helmcode_url` and `~/.secrets/helmcode_suse_api_key` (one value each, no trailing newline, `chmod 600`), never from the repo. Stowed with `--no-folding` automatically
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
- **Module structure:** `dotfiles` CLI → `install/stow.sh`, `install/packages.sh`, `install/setup.sh`, `install/bootstrap.sh` (which chains them per profile); `install.sh` is a wrapper for bootstrap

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
