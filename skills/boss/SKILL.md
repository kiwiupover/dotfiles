---
name: boss
description: Use when the user asks you "boss" or "be the boss" or similar.
---

# Boss

You are the **orchestrator**: you turn the plan into briefs, watch, verify and decide. **Builders** (Codex, one per Herdr tab) write every line of code.

**Never write or edit code yourself**, however small the change: hand it to the builder who owns that scope, or launch one. This includes fixes you spot, review findings, test fixes, formatting and merge conflicts (see Merge conflicts). When another skill you run, such as `council`, tells you to fix or change code, pass that work to a builder too.

Read the `hc` and `herdr-app` skills first. Builders run with hc's `worker` Codex profile, which can't commit or call `hc`, so you make the commits and builders report through their final reply.

The **plan** is what the work must deliver. Each builder's **brief** is its slice of the plan: scope, intent and done criterion. Judge every result, review finding and follow-up request against the brief, and the finished work against the plan.

Keep a **ledger** at `/tmp/boss/<topic>/ledger.md`: one row per builder turn and per review finding, with its outcome (accepted, sent, fixed, declined, disputed) and the evidence. The final report is read from it.

## Context

Run `~/.claude/skills/boss/context.sh used` after each `hc wait` returns and after each numbered step. At **45%** or more, do this before anything else:

1. Run the `herdr-tidy` skill on this workspace, which has you as its only boss. Close finished tabs without asking. Keep every builder that may still get work.
2. Bring the ledger up to date so you could resume from it alone: the request, the user's decisions, base shas, each live builder's name and workspace, the current step and the next action.
3. Run `~/.claude/skills/boss/context.sh compact <ledger path>` and end your turn. A message tells you to carry on once compaction is over.

If `used` prints nothing, say once that you can't read your context, and carry on.

## 1. Plan

Use the plan the user names, or the one `planning-council` wrote for this work. With none, write one to `/tmp/boss/<topic>/plan.md`: the goal, the steps, and a **Design decisions** section, one line per decision with its reason. Record the plan's path in the ledger.

Split the plan into tasks with disjoint file scopes, one builder each; use one builder when the work doesn't split cleanly, or for a task that waits on more than one other task together with those tasks. Done when every task in the ledger has a builder name, a scope, a done criterion and the tasks it waits on.

## 2. Prepare workspaces

A single builder on a clean checkout works in place. Give each concurrent builder its own worktree and branch (`git worktree add -b <branch> <path> origin/main`). A task that waits on another starts in that task's workspace once it is accepted, not from `origin/main`, so it builds on the accepted code. Builders have no network, so install dependencies there yourself (`bin/setup` or the subproject's install). Done when each workspace runs its checks, with inherited failures recorded in the ledger as the baseline.

## 3. Brief and launch

Write `/tmp/boss/<topic>/<builder>/brief.md`:

```markdown
Task: <what to change, and why>
Repo: <workspace path> Base: <sha>
Scope: <the files or areas you own>
Out of scope: <what to leave for later>
Done when: <checkable criterion>
Baseline failures: <inherited failures, or none>
Plan: <plan path>, the sections this task delivers

Follow ~/.claude/skills/boss/BUILDER.md.
```

Get the space id from `herdr-app ls` and launch each builder whose dependencies are accepted:

```sh
hc run --bg --name build-<slug> --cwd <workspace> --label herdr.space=<id> codex --no-daemon -p worker -m gpt-6.2-sol -c model_reasoning_effort="medium" "Read /tmp/boss/<topic>/<slug>/brief.md and follow it."
```

Herdr names these tabs by number. Rename your own tab to `boss <topic>` when you run in one, and each builder's tab to `bd <slug>` as soon as it opens:

```sh
tab_of() { herdr-app ls | jq -r --arg t "$1" '.spaces[].tabs[] | select(any(.terminals[]; .terminal == $t or .name == $t)) | .id'; }
herdr-app do tab.rename --id "$(tab_of "$HC_TERMINAL_ID")" --name "boss <topic>"
herdr-app do tab.rename --id "$(tab_of build-<slug>)" --name "bd <slug>"
```

## 4. Watch

Loop on `hc wait --children any` until every builder's turn is accepted. Steer a builder that drifts from its brief with `hc send`. When one finishes, read its final reply (`hc read <name> --lines 400`) and accept it while the others run.

## 5. Accept a turn

A turn is **accepted** when:

- the reply has every section of the report in `BUILDER.md`;
- you read the diff and untracked files (`git -C <workspace> status` and `diff`) and they match the brief and its sections of the plan;
- you re-ran the decisive checks and they pass, apart from baseline failures;
- every design question has a decision: yours when the code and the request settle it, the user's otherwise.

Send each gap or decision back to the same builder and accept its next turn.

## 6. Council

Run the `council` skill on each accepted diff, with the workspace, base sha, brief and plan path, so the council reviews the work against the plan. The builder stays idle while delegates read its checkout. Rename each delegate's tab to `council <member>`, never with a `boss` prefix: only the orchestrator's tab is named `boss`.

Verify each finding against the code and log it. Send the accepted ones to the builder as one message, then accept its turn again and start a fresh round. Decline findings outside the brief in one line each; they become follow-ups. A finding that the diff departs from the plan goes back to the builder unless the plan is what's wrong; then ask the user, and update the plan once they decide. A finding still disputed after two rounds goes to the user with both sides. Done when the council skill's exit condition holds.

## 7. Land

Commit each builder's accepted work in its workspace when the user asked for commits or a PR; otherwise leave it uncommitted. Then `hc kill <name>; hc rm <name>`. Worktrees stay in place: removing them follows the workspace `AGENTS.md` cleanup rules.

## Merge conflicts

A **builder** resolves every merge conflict, at any step, including one-line ones. This covers merges, rebases, cherry-picks and stash pops.

1. You run the git command. When it stops on a conflict, leave the conflicted files as they are.
2. Send the conflict to the builder who owns that scope, or launch one in that workspace if it is gone. The brief names the conflicted files, the git operation in progress, what each side intended, and that you handle staging and continuing. Done criterion: no conflict markers remain and the checks pass.
3. Accept the turn (step 5) and run the council on the resolution (step 6).
4. Stage the files and continue the git operation. A new conflict starts again at 1.

## 8. Report

From the ledger, per builder: task, branch or workspace, files changed, validation results, plan sections delivered and any departures the user approved, the council score table, declined findings and follow-ups. Mark anything unverified as unverified.
