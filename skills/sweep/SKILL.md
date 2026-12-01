---
name: sweep
description: Audit stale worktrees, folders and temp agent docs, then remove only what you approve.
disable-model-invocation: true
---

# Sweep

Removal is permanent, so every sweep has two halves: an **audit** that gathers evidence, and removals the user approves item by item. A candidate leaves only on approval.

## 1. Read the workspace rules

Read the `AGENTS.md` at the workspace root (`$SWEEP_ROOT`, set in `~/dotfiles/.env`) and the keep-list it names (`KEEP.md`). If `SWEEP_ROOT` is unset, ask the user for the workspace root. Keep-list checkouts stay, and edits to the keep-list need the user's confirmation.

## 2. Audit worktrees and folders

Run the audit with the workspace root and the keep-list checkouts:

```sh
~/.claude/skills/sweep/audit.sh "$SWEEP_ROOT" <each checkout named in KEEP.md>
```

It prints one TSV row per linked worktree and per other top-level folder: branch, PR state, modified and untracked counts, commits on no remote, whether HEAD is in the default branch, local ignored files that aren't regenerable (`.env`, `.local-certs`), last change date, and whether a process or `hc` terminal is using it. Its `tier` column is a first sort:

- **live**: a process or terminal is in it. Keep.
- **open-pr**: the branch has an open PR. Keep.
- **dirty**: uncommitted changes. Keep unless the user approves losing them after seeing `git -C <path> status` and `git diff --stat`.
- **check**: unpushed commits, untracked files, or a non-git folder. Show the evidence: `git log --oneline HEAD --not --remotes`, the untracked paths, or the folder's contents and size.
- **safe**: clean, nothing unpushed, and either in the default branch or behind a merged or closed PR. Propose removal.

A closed (unmerged) PR still has its commits on the remote; say so when proposing it. Name any `.env` or `.local-certs` files a removal would delete.

## 3. Audit temp docs

List the agent docs left by `council`, `boss` and plan mode:

```sh
ls -lt /tmp/council /tmp/boss /tmp/orchestrate 2>/dev/null
find ~/.claude/plans -type f -mtime +14 | wc -l
```

A topic folder is **live** when it changed in the last day, a live folder links to it, or `hc ls` shows a terminal using it. Propose removing the rest; for plans, propose files older than 14 days. Leave `/tmp/claude-*` alone: Claude Code owns it. Loose docs at the workspace root are the user's; list them, with dates, as **check**.

## 4. Propose and get approval

Show one table per tier: path, branch, PR, the evidence behind the tier, and what removal deletes. Ask for approval by group (all **safe** items, then each **check** and **dirty** item by name). Done when every candidate has an approve or keep answer.

## 5. Remove

- Approved worktrees: `git -C <main checkout> worktree remove <path>`. Add `--force` only for a dirty worktree the user approved by name. Then `git -C <main checkout> worktree prune`.
- Local branches are a separate question. For removed worktrees whose branch is merged or closed, ask once; delete with `git branch -D` (squash merges need `-D`) only those the user names.
- Approved folders and temp docs: `rm -rf <path>`, one path per approved item.

Re-run the audit and confirm each approved path is gone and every kept path remains.

## 6. Report

List what was removed, the branches deleted, what was kept and why, and the disk space freed (`du -sh` before removal).
