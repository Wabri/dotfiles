# Installation scripts

Reference for the scripts behind the `dotfiles` CLI. For the quick start see
the [main README](../README.md).

## Layout

```
dotfiles              # CLI entry point; dispatches to the scripts below
install.sh            # Wrapper: runs install/bootstrap.sh with the same arguments
profiles/             # <machine>.txt: stow packages per machine (not a package)
install/
├── bootstrap.sh      # Set up a machine from a profile (chains the scripts below)
├── cli.sh            # Links `dotfiles` into ~/.local/bin (or ~/bin)
├── stow.sh           # Stow / unstow / preview / list packages
├── packages.sh       # Install system packages from packages.txt files
└── setup.sh          # Post-stow setup tasks (zsh, nvim, tmux, systemd, fonts, asdf)
```

| CLI command | Runs |
|---|---|
| `dotfiles stow …` | `install/stow.sh …` |
| `dotfiles unstow …` | `install/stow.sh --unstow …` |
| `dotfiles preview …` | `install/stow.sh --preview …` |
| `dotfiles list` | `install/stow.sh --list` |
| `dotfiles packages …` | `install/packages.sh …` |
| `dotfiles setup` | `install/setup.sh` |
| `dotfiles bootstrap …` | `install/bootstrap.sh …` |

`profiles`, `status`, `diff`, `commit`, `push` and `update` are implemented in
the `dotfiles` script itself.

## `install/cli.sh`

Symlinks the repo's `dotfiles` script to `~/.local/bin/dotfiles` (falls back to
`~/bin`, creates `~/.local/bin` if neither exists). An existing symlink is
replaced; an existing regular file is moved to `dotfiles.backup`. Warns if the
target directory isn't in `PATH`.

## `install.sh`

```bash
./install.sh daedalus       # same as ./dotfiles bootstrap daedalus
./install.sh                # bootstrap with the saved or hostname profile
./install.sh --help         # bootstrap's help
```

A wrapper kept for the familiar name: every argument goes to
`install/bootstrap.sh`. The old `--all` mode (stow every package) is gone.

## `install/bootstrap.sh`

```bash
install/bootstrap.sh [OPTIONS] [PROFILE]
```

| Option | Description |
|---|---|
| `-h, --help` | Show help |
| `-l, --list` | List profiles and their packages |
| `-y, --yes` | No confirmation prompts (setup's per-service/asdf prompts still ask) |

Profile resolution: the argument, else the profile saved by the last
bootstrap (`${XDG_STATE_HOME:-~/.local/state}/dotfiles/profile`), else
`profiles/<hostname>.txt` (lowercase, domain stripped). Unknown profiles or
packages that don't exist (or `install`, `profiles`, hidden dirs) abort
before anything changes. Profile lines are trimmed (CRLF is fine). A saved
profile that no longer exists falls back to the hostname.

Steps:

1. Install `git`/`stow` if missing (asks; uses zypper, apt, dnf or pacman).
2. `install/cli.sh` (links the CLI).
3. `install/stow.sh <profile packages>`. On a conflict it stops: check with
   `dotfiles preview <pkg>`, move the files aside, run bootstrap again.
4. Saves the profile, then `install/packages.sh <profile packages>`
   (`--yes` with `-y`). If you decline that prompt, bootstrap continues but
   ends as "incomplete" with a non-zero exit.
5. `install/setup.sh`; failures are reported, exit non-zero.

Then it prints the remaining manual steps for the profile (login shell,
`:Lazy sync`, `prefix + I`, SUSE `CLAUDE.md` links, `settings.json`,
flatpaks, `PATH`). Every step is idempotent, so rerunning is safe; that is
also how you apply packages added to the profile later.

`dotfiles status` and `dotfiles update` warn about profile packages that are
not stowed (`dotfiles profiles` shows the saved one).

## `install/stow.sh`

```bash
install/stow.sh [-u | -n] PACKAGES...
install/stow.sh -l | --stowed
```

| Option | Description |
|---|---|
| `-h, --help` | Show help |
| `-u, --unstow` | Remove symlinks (`stow -D`) |
| `-n, --preview` | Dry run: for each link stow would create, show whether it is new, replaces an existing file (with a diff) or is already linked. A directory stow would fold shows up as a single entry |
| `--stowed` | Print packages that have any link in `$HOME`, skipping (with a warning) those that conflict; used by `dotfiles update` |
| `-l, --list` | List packages: `✓` stowed, `◐` partially stowed (e.g. new files after a `git pull`), `○` not stowed, `✗` conflicts with existing files or stow error |

Package names are required: without them `stow.sh` exits with an error
instead of acting on every package. `--list` and `--stowed` consider every
top-level directory except hidden ones, `install/`, `scripts/` and
`profiles/`.

Details:

- Target is always `$HOME`.
- Before stowing, missing shared dirs the package uses (`~/.config`,
  `~/.local/bin`, `~/.local/share`, see `SHARED_DIRS`) are created, so stow
  doesn't turn a missing one into a link into the repo. Nothing is created
  through an existing link. `preview` doesn't create them, so
  on a fresh `$HOME` it may show e.g. `.config` as one link.
- Packages in `NO_FOLDING_PACKAGES` (currently `claude`, `git` and `opencode`) are stowed with
  `--no-folding`, so the target directories stay real directories and runtime
  state never ends up in the repo.
- When stowing creates new links for a package that has a `packages.txt`, it
  reminds you to run `dotfiles packages <pkg>`.
- A conflict (an existing real file at the target) makes stow fail for that
  package; the stow output is printed and the script exits non-zero after
  processing the rest. Use `preview` to see the conflicting files, then move
  them away and retry.

## `install/packages.sh`

```bash
install/packages.sh                 # core packages only
install/packages.sh nvim zsh        # core + nvim + zsh
install/packages.sh --all           # core + every <dir>/packages.txt
```

| Option | Description |
|---|---|
| `-h, --help` | Show help |
| `-a, --all` | Core + all per-directory package lists; directory names given with it are ignored |
| `-y, --yes` | Install without asking for confirmation (declining the prompt exits 3) |
| `-c, --core-only` | Core only (same as no arguments); error if combined with `--all` or directory names |

- **Core** packages (`packages.txt` at repo root) are always included.
- Per-tool lists live in `<dir>/packages.txt`, one package per line. Only lines
  that *start* with `#` and empty lines are skipped: no indented or trailing
  comments, and a line is split on whitespace.
- Packages are deduplicated, listed, and installed only after a `[y/N]`
  confirmation.
- Package manager is auto-detected in this order: `zypper`, `apt`, `dnf`,
  `pacman`. Names are passed through unchanged, so a name that differs between
  distros must be fixed by hand.
- Refuses to run as root; it calls `sudo` itself for the install.
- `packages.flatpak.txt` is **not** read by this script; install those with
  `flatpak install flathub <app-id>`.

## `install/setup.sh`

Runs these tasks in order. A task whose tool is not installed is skipped with
a warning. If a task fails (e.g. `chsh`, `git clone`, `systemctl --user
enable`), the remaining tasks still run; the failed ones are listed at the end
and the script exits non-zero.

1. **zsh**: if not already the login shell, adds it to `/etc/shells` (with
   `sudo`) if missing, then runs `chsh -s`.
2. **Neovim**: checks for `~/.config/nvim/init.lua` and reminds you to run
   `:Lazy sync`.
3. **tmux**: clones TPM into `~/.tmux/plugins/tpm` if missing; then press
   `prefix + I` in tmux.
4. **systemd user services**: for each `*.service` under
   `~/.config/systemd/user/`, asks `[y/N]` and runs `systemctl --user enable`.
   Works whether stow linked a parent directory, `user/` itself or each unit
   file. Only top-level units are offered (not `*.wants/`, masked or dangling units), and
   timers are not offered; they are enabled by the committed `*.wants/` links.
5. **Fonts**: `fc-cache -fv`.
6. **asdf**: if `~/.asdf` is missing, asks `[y/N]` and clones the version
   pinned in `ASDF_VERSION` in `install/setup.sh`.

## `dotfiles update`

1. Asks `[y/N]` if the tree has uncommitted changes.
2. Runs `git fetch`. If that fails, nothing is changed.
3. Records the packages that have links in `$HOME` (`install/stow.sh
   --stowed`) and unstows them, so links to files removed upstream are cleaned
   up. Packages that currently conflict are skipped with a warning and keep
   their links. If unstowing fails, it restows and stops.
4. Fast-forwards to the fetched upstream (`git merge --ff-only`). If local and
   remote have diverged, it stops after restowing; merge or rebase by hand.
5. Restows the recorded packages, skipping any removed upstream.

If interrupted (Ctrl-C, closed pipe) after step 3, it restows before exiting.
Packages you never stowed are left alone. A package that conflicts only after
the update stays unlinked and `update` exits non-zero; check `dotfiles list`.

`commit` stages everything with `git add -A`; check `dotfiles status` first.

## Troubleshooting

| Problem | Fix |
|---|---|
| `GNU Stow is not installed` | Install `stow` with your package manager |
| `Could not detect package manager` | Install packages from `packages.txt` by hand, or add your manager to `detect_package_manager` and `install_packages` in `install/packages.sh` |
| Stow conflict on a package | `dotfiles preview <pkg>`, move the listed files away, `dotfiles stow <pkg>` |
| `chsh` fails | Run `chsh -s "$(which zsh)"` yourself and enter your password |
| A systemd user service fails | `systemctl --user status <svc>`, `journalctl --user -u <svc>` |
| New fonts not visible | `fc-cache -fv`, restart the application |

## Writing scripts

- `#!/usr/bin/env bash` and `set -e`. For independent tasks, use a runner
  like `run_task` in `setup.sh` that records failures and keeps going.
- `set -e` is disabled inside functions called from an `if`/`while`
  condition, after `!`, or on the left of `&&`/`||`: check each command that
  can fail and `return 1` explicitly.
- Use the shared logging helpers: `log_info`, `log_success`, `log_warning`,
  `log_error`.
- Quote variables, use `[[ ]]`.
- Ask before anything destructive or that needs `sudo`.
- Check syntax with `bash -n <script>` and update this file.
