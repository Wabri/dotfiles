# dotfiles

- Work and commit directly on `main` in `wt1`. This overrides the global
  "never work on the default branch" rule for this repo.
- **`wt1` never leaves `main` without asking.** Never switch its branch, detach
  HEAD, reset it, or remove it: `~/.claude` (global CLAUDE.md, agents, skills)
  and the SUSE CLAUDE.md files are symlinked into this worktree, so changing
  its branch changes Claude's own configuration for every session.
- If a separate branch is needed (e.g. for a PR), work in a new worktree
  (`wt2`, …) by default unless I tell you otherwise, leaving `wt1` alone.
- Packages are GNU stow directories; stow `claude` with `--no-folding` (see
  `claude/README.md`).
