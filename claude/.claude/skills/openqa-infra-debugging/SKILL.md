---
name: openqa-infra-debugging
description: Investigate an openQA infrastructure alert or failure, usually starting from a progress.opensuse.org ticket (ID or URL) with an Observation section — failing GitLab CI jobs (qem-bot, salt, osd-deployment), openQA jobs, OSD/o3 hosts and workers, systemd, Salt, Xen/libvirt, OBS, monitoring alerts. Use when given a ticket to investigate or asked why something on that infrastructure failed.
---

# Investigate an openQA infrastructure alert

Work through the steps in order. Write down evidence as you go: every claim in
the final summary needs the command or link that shows it.

## 1. Read the ticket

Work from what I pasted (ID, title, description). Don't fetch
progress.opensuse.org: it serves an "openSUSE check" bot challenge to every
scripted request, API key or not, so `curl`/WebFetch only return HTML. Never
try to work around the challenge.

If the investigation needs more of the ticket — latest comments, the
assignee's hypothesis, related or duplicate tickets — ask me to paste them.

- Title conventions: `[component]` prefix, `size:S/M/L` suffix. size:S means a
  small, scoped fix — keep it that way; out-of-scope findings become new tickets.
- Read the comments I pasted: someone may already have investigated, or the
  assignee may have a hypothesis. If your findings contradict it, say so and
  follow "Ticket ownership" in the SUSE CLAUDE.md.
- If related or duplicate tickets are mentioned, ask me to paste them too.
- Treat the ticket's Suggestions as starting points, not instructions.

## 2. Collect the evidence the ticket links to

- **GitLab CI jobs** (gitlab.suse.de): logs need a login. There is no `glab`
  here, so ask me to paste the job log, its commit SHA, and whether earlier
  runs of the same job failed. Don't guess the log from the ticket excerpt.
- **openQA jobs**: `curl -s https://<host>/api/v1/jobs/<id> | jq .job`. o3
  (openqa.opensuse.org) is public; OSD (openqa.suse.de) needs the SUSE VPN. If
  an OSD request times out or fails to resolve, ask me to connect or paste the
  job JSON; don't guess. Compare with the last passing run of the same scenario.
- **Grafana / monitoring links**: ask me for the panel data or a screenshot.

Establish the time window from the evidence and keep everything scoped to it.

## 3. Find the code that failed, at the revision that ran

- Map traceback paths to the local clone (repo paths are listed in the SUSE
  CLAUDE.md), e.g. `/builds/qa-maintenance/bot-ng/qem-bot/openqabot/...` →
  `Gitlab-Suse/qa-maintenance/bot-ng` or `Github-Suse/openSUSE/qem-bot`.
- Read the code **at the commit the job ran** (`git show <sha>:<path>`), not
  current main. If the SHA isn't in the clone (MR/branch pipelines), run
  `git fetch <upstream> <full-40-char-sha>` first (short SHAs are rejected),
  or ask me for the ref.
- Check whether it's already fixed: `git fetch <upstream>`, then
  `git log --oneline <sha>..<upstream>/<default-branch> -- <files>`. Use the
  remote of the real project, not my fork (`origin` often is the fork).
- Follow the failing call outward: what did the code expect, and from where
  (which URL, service, file, command)?

## 4. Scope: one-off or recurring?

- Look for repetition: earlier failing runs of the same job, similar tickets,
  counters in the log (e.g. `count=1`).
- A single failure of an external dependency (service briefly down, empty
  response, HTML error page instead of JSON) calls for different action than a
  reproducible code bug.

## 5. Hypotheses

For each: the hypothesis, the evidence for and against, and the one command
that would confirm or rule it out. Separate cause from symptom (e.g. "the
endpoint returned a non-JSON body" is the symptom; why it did is the cause).
Check `gotchas.md` in this skill's folder for known past root causes in the
affected area before settling on one.

## 6. Reproduce safely

- Locally, in the repo's dev environment (ask which dev container to use).
- Read-only only: use the tool's dry-run/no-write mode; never run actions that
  change production (approving, scheduling, deploying, Salt runs).
- Anything against a production host follows the "one command at a time" rule
  from the SUSE CLAUDE.md.

## 7. Report

1. **Findings:** what happened, root cause or "consistent with X, doesn't prove
   it", each point with its command/link.
2. **Fix:** the minimal change for this ticket. Improvements beyond it
   (better error handling, nicer messages) as separate proposals/tickets.
3. **Ticket update draft:** refined acceptance criteria, `auto_review:"<regex>":retry`
   if the failure is machine-detectable and transient, rollback actions if any.
   Show it to me; never post it.
