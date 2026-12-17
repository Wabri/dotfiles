---
name: review-pr
description: Review a GitHub pull request or GitLab merge request given as URL or number (e.g. os-autoinst/openQA, os-autoinst-scripts, qem-bot, salt-states-openqa on gitlab.suse.de). Checks it out in a separate worktree, runs lint/tests, and drafts review comments split into blocking and non-blocking. Use when asked to review a PR or MR.
---

# Review a PR / MR

## 1. Identify it

From the URL: host (github.com or gitlab.suse.de), project, number. Find the
local clone under `~/Workspaces` (repo paths are listed in the SUSE CLAUDE.md)
and the **remote whose URL matches the project** — often not `origin`, which
may be my fork (e.g. in openQA the upstream remote is `os-autoinst`). If there
is no matching remote, use the project URL as `<remote>` in step 3; the refs
below still work.

## 2. Get the context

- **GitHub** (public API, no login needed):
  ```bash
  curl -s https://api.github.com/repos/<owner>/<repo>/pulls/<n> \
    | jq '{title, body, base: .base.ref, head: .head.label, author: .user.login}'
  ```
- **GitLab** (gitlab.suse.de needs a login, there is no `glab`): ask me to
  paste the description, target branch and any open discussions.
- If it references a ticket, ask me to paste it; don't fetch progress.opensuse.org.

## 3. Check it out in a separate worktree

From one of the repo's worktrees (`wtN`), so the review worktree lands next to it:

```bash
# Explicit refs, so this works with a remote name or a URL;
# '+' so a re-review after a force-push still updates them
git fetch <remote> +<target-branch>:refs/review/base-<n>
git fetch <remote> +pull/<n>/head:refs/review/head-<n>            # GitHub
git fetch <remote> +merge-requests/<n>/head:refs/review/head-<n>  # GitLab
git worktree add --detach ../review-<n> refs/review/head-<n>
```

If `../review-<n>` already exists (earlier review), update it instead:
`git -C ../review-<n> checkout --detach refs/review/head-<n>`.

Never check out the PR over one of my worktrees. The shell's working
directory does not persist between commands, so never rely on `cd`: use the
refs (step 4) or prefix each command with `cd <absolute path to review-<n>> &&`
(step 5).

## 4. Understand the change

```bash
head=refs/review/head-<n>
base=$(git merge-base refs/review/base-<n> "$head")
git log --oneline "$base".."$head"
git diff --stat "$base" "$head"
git diff "$base" "$head"
```

Read the repo's `AGENTS.md` / `CONTRIBUTING.md`, then the changed code with its
surrounding context and callers, not just the diff hunks.

## 5. Run lint and tests

Run what the repo's AGENTS.md prescribes for the touched area (ask which dev
container to use if needed), each command as
`cd <absolute path to review-<n>> && <command>`. Record each command and its result. If something
can't be run, say so instead of guessing.

## 6. Check

- Correctness: edge cases, error paths, behaviour changes callers rely on.
- Tests: changed behaviour is covered; tests would fail without the change.
- Scope: minimal diff, one concern per PR, no drive-by refactors; a size:S
  ticket gets a size:S change.
- Commits: conventional prefix matches the change (a `refactor:` that changes
  behaviour is wrong), gitlint clean.
- Compatibility: config, settings, DB migrations, API, stored formats.

## 7. Report

1. **Summary:** what the PR does in two lines, and a verdict: approve /
   approve with suggestions / request changes.
2. **Blocking:** for each, `path:line`, the quoted line, the problem, the
   evidence (test output, reasoning you can show), and the consequence of not
   fixing it.
3. **Non-blocking:** prefixed `suggestion(non-blocking):` or
   `question(non-blocking):`, with the quoted line and the consequence.
4. **Commits:** any type/content mismatch.
5. **Tests run:** commands and results.
6. **Draft comments:** one per finding, ready to paste at its line. Never post
   them — posting is mine.

## 8. Clean up

Ask me before removing the review worktree, then from another worktree:
`git worktree remove ../review-<n>` and
`git update-ref -d refs/review/base-<n>; git update-ref -d refs/review/head-<n>`.
