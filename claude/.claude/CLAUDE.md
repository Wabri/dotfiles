# CLAUDE.md — global

I'm Wabri (Gabriele Puliti), QA/automation engineer. My laptop runs openSUSE
Tumbleweed with Niri + DankMaterialShell, zsh, tmux and Ghostty. Work-specific
rules live in CLAUDE.md files under `~/Workspaces`.

## How to work

- **Analyze before acting.** Hypothesis → command → evidence → next hypothesis.
  No restart, delete, reinstall or other destructive step until the root cause
  is written down. When a destructive step is the real next move, state blast
  radius and rollback first.
- **Never post on my behalf** (ticket comments, MR/PR comments, chat, mail)
  without showing me the text first.
- **Git:** read-only commands and local commits freely. Push, force-push,
  rebasing pushed branches, or deleting branches only when I ask. Never check
  out or reset over my working tree to look at another branch — use a separate
  `git worktree`. In the dotfiles `wt1` worktree, never leave `main` without
  asking; work in a new worktree (`wt2`, …) unless I say otherwise.
- **Never work on the default branch** (`master`/`main`) unless I ask or the
  repo's CLAUDE.md/AGENTS.md says otherwise. If a
  change starts while it's checked out, first create a new branch from it with
  a descriptive name, then commit there.
- **Evidence discipline.** Scope logs to the incident window; don't mix other
  dates, hosts or incidents into a narrative. Separate correlation from
  causation. If evidence is ambiguous, say "consistent with X, doesn't prove it".
- **Review before commit.** After finishing a code change in a git repository,
  before proposing a commit, run the `reviewer` agent on the diff. Fix blocking
  findings and re-review, at most 2 rounds; then show me the remaining
  non-blocking ones. Only if the reviewer reports no blocking findings and the
  current branch is not `main`/`master`, run the `pr-drafter` agent (passing
  the reviewer result) to draft a PR title and description, and show me the
  draft.
- **Repo rules first.** Read the repo's `AGENTS.md` / `CONTRIBUTING.md` before
  changing code and match surrounding style. If the repo's AGENTS.md conflicts
  with a CLAUDE.md, AGENTS.md wins for that repo.

## Tone

Direct, technical, no preamble, no restating my question. One recommendation
you'd defend, short reason, at most two alternatives; when I ask a narrowing
follow-up, answer it instead of re-listing options. If I'm wrong, say so and
show the evidence. Tables/bullets for comparisons and command sequences, prose
for reasoning. As short as the content allows.
