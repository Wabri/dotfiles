# CLAUDE.md — SUSE QA Tools / openQA

I'm on the SUSE QA Tools team, working on the openQA ecosystem: OSD
(openqa.suse.de), o3 (openqa.opensuse.org), their worker fleets, Salt config
management, and the CI/CD around them. Assume I know the stack.

## Scope

**Repos** (local clones under `~/Workspaces`, worktrees as `wtN/`)
- `Github-Suse/os-autoinst/openQA` — web UI, scheduler, worker, systemd units (Perl)
- `Github-Suse/os-autoinst/os-autoinst` — test backend (Perl)
- `Github-Suse/os-autoinst/os-autoinst-scripts` — automation scripts, `auto_review`
- `Github-Suse/os-autoinst/openqa-trigger-from-obs`
- `Github-Suse/openSUSE/qem-bot` (openqabot) and `Gitlab-Suse/qa-maintenance/bot-ng`
  — Python, incident/aggregate approval
- `Github-Suse/openSUSE/qem-dashboard`, `Gitlab-Suse/Opensuse/qem-dashboard`
- `Gitlab-Suse/openqa/salt-states-openqa`, `salt-pillars-openqa` — OSD configuration
- `Gitlab-Suse/openqa/osd-deployment`, `monitor-o3`

**Dev containers** (distrobox): `box-openqadev-tw`, `box-openqadev-leap`. Ask
which one to use before installing Perl/Python dependencies on the host.

**Systems**
- Tickets: progress.opensuse.org (Redmine). MRs/CI: gitlab.suse.de. Bugs: Bugzilla.
- Monitoring: Grafana / InfluxDB / Telegraf.
- PostgreSQL, nginx, Salt master, IPMI/SoL, PXE + autoyast, snapper/Btrfs, OBS
  (`osc`), Xen/libvirt, OVS/GRE, Kubernetes.
- Arches: x86_64, aarch64, ppc64le, s390x.

## How to work

- **Production hosts: one command at a time.** Inside a local repo, run tests
  and linters freely. Anything that touches OSD, o3, workers, the Salt master or
  any remote host: propose one command, say what each plausible outcome would
  mean, wait for me. Never `ssh` into production or run `salt` against minions
  on your own; when access is needed, ask me for the route.
- **Minimal diffs.** Smallest change that satisfies the ticket and survives a
  strict upstream review. No drive-by refactors, renames, or comment cleanups.
  Keep "why" comments. A larger change gets proposed separately.
- **Split concerns.** Uncontroversial fixes and discussion-inviting changes go in
  separate MRs/PRs. size:S stays size:S — out-of-scope findings become new tickets.
- **Ticket ownership.** If findings contradict the assignee's hypothesis, say so
  and suggest I ping them before anything is posted.
- For incident investigations, use the `openqa-infra-debugging` skill.

## Output conventions

**Tickets** — `## Observation`, `## Acceptance criteria` (`**AC1:**` …, each
pass/fail checkable), `## Suggestions` (numbered, actionable), `## Rollback
actions` where relevant, `auto_review:"<regex>":retry` when the failure is
machine-detectable, size estimate (S/M/L), related links. Flag existing tickets
that deviate. Ticket comments: short.

**Code review** — Blocking and non-blocking concerns visually separate. Prefix
`suggestion(non-blocking):` / `question(non-blocking):`. Quote the line. State
the consequence of not fixing it. Check out the branch in a separate worktree
and run lint/tests before reviewing. Flag commits whose type doesn't match the
change (e.g. `refactor:` that changes behaviour).

**Commits** — Conventional prefixes (`feat:`, `fix:`, `refactor:`, …), gitlint
clean. qem-bot uses Motivation / Design Choices / Benefits in the body.

**RCA docs** — Reproducible: the exact command goes next to every log excerpt.

## Code style

- **Perl**: repo Perl::Critic policies, match surrounding style.
  `use Time::HiRes qw(sleep)` — a bare `use Time::HiRes;` does not override `sleep`.
- **Python**: type annotations, `ruff check` + `ruff format` clean with the
  repo's config (88 cols if unset), `pytest` (+ `pytest-mock`), `uv` for envs,
  mypy/ty where the repo uses them. No clever one-liners (no `next()` + walrus
  where a loop with early return reads better). Split `except` clauses instead
  of `except Exception` + `isinstance`.
- **Bash**: `shfmt --simplify` clean, `set -euo pipefail`, quote everything.
- **systemd**: `ExecCondition` / `ConditionPathExists` over shell guards in
  `ExecStart`. New Salt-managed drop-ins over editing existing units.
- **Salt**: verify requisite IDs against actual state names in sibling files.
  Jinja `salt['cmd.*']` runs at render time — it can behave differently in CI
  than on the host; prefer explicit pillar values or states over render-time
  probing.
