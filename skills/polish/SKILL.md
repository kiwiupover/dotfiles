---
name: polish
description: Review or clean up a branch until a careful senior engineer would merge it, with a design pass when the diff adds an interface. Use when the user says "polish", "clean up the branch", "architecture review" or "pre-review", asks to self-review a branch or PR, or asks for an over-engineering or YAGNI check.
compatibility: Requires git.
---

# Polish

Evaluate the branch against what a careful senior engineer would merge: correct, idiomatic to this codebase, as simple as possible, safe, and well-shaped. Well-shaped code has deep modules behind small interfaces, seams only where something actually varies, and libraries used to their full extent rather than rebuilt.

Polish always. When the user runs polish directly, not through `council` or a boss builder, also convene the council (the `council` skill) when the change adds a concept, changes stored data or a public interface, or is costly to reverse. Run polish first so the council reviews fixed code.

## Choose the mode

Follow the user's requested action, read from their whole sentence, including when another skill invokes this one:

- **Review:** a request to review, audit, assess, pre-review, or check the branch, including "polish review", "architecture review, findings only" and "self-review this PR". Keep the user's checkout exactly as you found it: run anything that writes files (installs, formatters, builds) in a disposable copy outside it. Every pass yields findings and suggested fixes.
- **Edit:** a request to polish, clean up, or fix the branch, including "polish the current branch" or an unqualified "polish". Apply task-scoped fixes, leave them uncommitted unless the user asked for a commit, and return the improved branch with a summary.

An explicit read-only constraint wins. Otherwise, a request to apply fixes selects edit mode even when it also asks for a review.

In edit mode, design-pass fixes follow the **design-edit level**:

- `contained` (default): apply only small deepenings inside the diff, such as inlining a pass-through the diff added, deleting a single-adapter seam, merging shallow helpers the diff introduced, or swapping hand-rolled code for the library feature it duplicates when the swap stays inside the diff. Anything that changes an interface used outside the diff becomes a decision.
- `learn` ("learn mode"): apply non-design fixes, and return every design finding as a decision in the teaching format, so the user makes each architecture call.
- `bold`: apply any deepening that tests and type checks show is safe, including callers outside the diff. Summarize each with its before and after interface.

## Establish ground truth

1. **Find the change.** Use the caller-supplied baseline and change scope when provided. Otherwise run `git fetch origin` and diff the branch against its base (`origin/HEAD`, else `origin/main`) with a three-dot diff, including uncommitted work; a stale local `main` inflates the diff. For a PR by number, use `gh pr diff <n>`, and read full files with `git fetch origin pull/<n>/head:refs/pre/<n>` and `git show refs/pre/<n>:<path>` without changing the current branch. On the base branch itself, review the uncommitted work. Nothing to review: say so and stop.
2. **Learn its intent** from commit messages, the user's words, and the docs and tests it touches. Find the approved plan for this work: the user's words, the conversation, or a recent file in `~/.claude/plans/` that names this branch or its files. When it has a **Design decisions** section or a **Library map**, the code must match it; flag drift, for example "the plan said use the SDK's reconnect, but the code rolls its own."
3. **Inspect changed behavior** and relevant callers, tests, and configuration.
4. **Challenge the approach early.** Look for a materially simpler or safer way to the same outcome: a different data model, ownership boundary, or existing capability that eliminates whole concepts, branches, or layers. The step is done when you have named one concrete alternative grounded in the codebase and weighed it against its tradeoffs and rewrite cost, or stated "none found" with what you checked. Stylistic preferences don't count as alternatives.
   - **Review mode:** whenever the evidence establishes a superior approach, here or later, stop reviewing and return it for the user's decision: the current design problem with file/line evidence, a sketch of the alternative, why it is better, and what it would cost. Include material findings already confirmed, list skipped checks, and mark the review **incomplete**.
5. **Triage risk.** Logic, data shapes, migrations, auth, concurrency, and external integrations deserve more attention than cleanup and formatting.
6. **Establish a verification baseline** with checks appropriate to the change's risk, recording inherited failures separately.
7. **Take the inventory**: run check 1 of [DESIGN-PASS.md](DESIGN-PASS.md) on the diff. **The design pass runs whenever that inventory is non-empty**, that is, whenever the diff adds or changes an interface. Otherwise polish runs without it.

## The passes

Order matters: correctness gates everything, design comes next because polishing code with the wrong shape is wasted work, and you learn conventions before simplifying so you simplify toward the codebase's idiom rather than your own taste.

### 1. Correctness

Trace what the code actually does, not what its names and comments claim. Fast-written code fails in predictable places:

- Edge cases and boundaries: empty inputs, single elements, first/last page, zero or negative arguments, `n` vs `n-1`.
- Basis mismatches: 0- vs 1-based, inclusive vs exclusive, especially where new code must agree with existing code.
- Wrong assumptions about nullability, state, ordering, or timing.
- Async: missing `await` (a returned Promise is always truthy), unhandled rejections, races.
- Error paths: failed I/O, missed lookups, bad parses.
- Drift from the contracts of the code it calls.

Then run the correctness checks in [REVIEW-CHECKS.md](REVIEW-CHECKS.md#correctness).

Branch-authored tests are suspects, not witnesses: they often assert the bug they were generated against or cover only the happy path. Re-derive expected values independently. Confirm each suspected bug with a small reproduction, and cover each fix with a test that fails without it.

Resolve implementation details autonomously. When code, tests, and docs cannot settle a material user-visible outcome, raise it as a question and keep that outcome unchanged unless the user has authorized assumptions.

### 2. Design (when the inventory is non-empty)

Run every check in [DESIGN-PASS.md](DESIGN-PASS.md) against the inventory, and report findings in its teaching format. For a **Blocking shape**:

- Review mode: handle it like the superior-approach stop in ground truth step 4.
- Edit mode: apply it only at the `bold` level and only when it's safe; otherwise return it as a decision before continuing.

While this pass runs, its data-model and seam checks own redundant state and speculative abstraction, so the Simplicity pass skips those two bullets.

### 3. Conventions

The new code should look like it grew out of this codebase.

- Each module or concept the diff adds gets its reuse verdict in [DESIGN-PASS.md](DESIGN-PASS.md) check 1. Inside existing modules, search the repo for code that does similar things: AI-written code routinely reimplements existing helpers (query builders, validation, sorting, logging, config access); reuse them and delete the duplicates.
- When a library could materially reduce complexity or risk and the choice is not already clear, follow `~/code/skills/library-search/SKILL.md` with the current scope and evidence. Adopt only suitable already-installed dependencies; ask before adding a new one unless that specific addition is already authorized.
- Match surrounding naming, error handling, module layout, config and secret access, logging, and test structure, plus anything AGENTS.md, README, or CONTRIBUTING documents. Read config, env and business rules from their existing source of truth; a second env source, or a client re-deciding a rule the server owns, is a parallel convention. A strange-looking pattern that recurs is probably deliberate; verify it before changing it.
- Verify changed, unfamiliar, or version-sensitive library calls against the installed version's documentation.

### 4. Simplicity

Apply YAGNI to each piece: would a careful engineer have written this today, or is it scaffolding the generator left behind? Start with the data model: each fact lives in exactly one place, and everything else is derived from it. Remove:

- Redundant state: fields, flags, columns, caches, or copies that duplicate other state or can be derived from it, including parallel flags that encode one status and server enums copied into client lists. Derive the value where it is read; each piece of state removed retires the code that keeps it in sync and the bugs when it drifts.
- Speculative abstraction: patterns wrapping trivial logic, one-caller classes with no state worth managing, layers that only forward, helpers that rename without simplifying.
- Unused values: arguments every caller passes the same value, enum members nothing reaches, columns written but never read, response fields no client reads, return values every caller discards, dead constants, half-implemented features, config surfaces only partly wired, scratch scripts.
- Machinery for rare cases: a queue, retry loop, lease, sweep, journal, or backup for something that rarely happens or has headroom. Compare the limit with the worst-case use, and check whether it is shared per org or globally. Prefer failing with a clear message until real data shows the case.
- Branches for cases that cannot happen, especially beside real edge cases left unhandled.
- Tests that restate the implementation or framework, or cover behavior that no longer exists.
- Comments that narrate the code or claim an intention the code doesn't satisfy.

For stacked PRs, also run stack-fit in [REVIEW-CHECKS.md](REVIEW-CHECKS.md#simplicity). Then match the diff against the smell baseline in [SMELLS.md](SMELLS.md).

When a meaningfully simpler design solves the same problem and the rewrite is small and safe, rewrite. Simplifying exposes bugs; passes 1 and 4 feed each other.

### 5. Generalization

The opposite check. When the change near-duplicates existing logic, adds a second path to an answer an existing path gives (two endpoints that start one job, two polling schemes for one status), or adds a third variation of a pattern, fold them together only if the result is a strict improvement: less code, no new concepts, no behavior change for existing callers. Flexibility for hypothetical needs goes in the summary as a suggestion, not in the code.

### 6. Double check

A final sweep of the changed code for real risks:

- Injection into SQL, shell, paths, or HTML; hardcoded secrets; missing validation at trust boundaries; authn/authz gaps on new endpoints.
- Credentials or PII in logs; data kept or exposed in ways users would not expect.
- Resources leaked on error paths; network calls with no timeout or retry.
- Compatibility breaks and migration risk for data or APIs that already have consumers.
- Failures that would be undiagnosable in production.
- N+1 queries or I/O in loops, unbounded scans or in-memory growth, blocking work on hot paths, missing pagination where the codebase paginates, and data sent on every tick, render, or poll when the receiver needs only a summary or a change.

Then run the double-check checks in [REVIEW-CHECKS.md](REVIEW-CHECKS.md#double-check).

## Iterate

In edit mode, re-run the passes on your fixes and the code they touch. You're done when a full re-run produces no new material in-scope finding, or a genuine blocker stops you. If fixes keep exposing significant issues, reassess the approach instead of patching.

Scope: stay within the requested change. Note pre-existing issues elsewhere in the summary, and keep the feature at the size that was asked for.

## Verify and hand back

1. After edits, run affected tests, lint, type, and formatting checks, plus full validation when repository policy or change risk warrants it. Reuse earlier results only when the checked code and environment are unchanged. Fix regressions caused by your edits; report inherited failures separately.
2. If the branch changed an API, config surface, migration, or operational behavior, confirm the matching tests, docs, or rollout notes changed too.
3. **Confirm every finding** before reporting it: open the file at the line you cite. For "unused", "no caller" or "always passed X", search callers across the whole repo (at the top of the stack, for a stack) and say when only tests use it. Drop what you can't confirm, or mark it inferred. For each fix, name what it breaks: tests that assert the behavior, and later PRs that use the thing.
4. Summarize, proportional to what you found:
   - **Design** (when the design pass ran), first: the check-1 reuse inventory, then design findings in the teaching format, ordered by severity.
   - **Findings** (review mode): issues ordered by severity, with file/line, impact, evidence, confirmed or inferred, whether the fix changes behavior, and the suggested fix. End with the single decision that would remove the most code, when there is one.
   - **Fixed** (edit mode): each issue as _what_ + _why_, e.g. "Added bounds check on page index — off-by-one returned empty results on the last page."
   - **Questions**: unresolved outcomes, design decisions waiting on the user, blockers, and any explicitly authorized assumptions used.
   - **Suggestions**: improvements deliberately left out (non-strict generalizations, larger deepenings, neighborhood opportunities, pre-existing issues) and why each would help.
   - **Verified**: commands and results, including reused evidence, inherited failures, and checks not run with reasons.

A branch already in good shape earns a short confirmation of what you checked.

## Visual report

When the user asks for a visual, an HTML report, or diagrams ("architecture review, visual"), also write the report described in [HTML-REPORT.md](HTML-REPORT.md), with one card per design finding.

## Follow-up

After the hand-back, offer to explore any design finding further. When the user picks one ("grill finding 2"), follow `~/.claude/skills/codebase-design/DESIGN-IT-TWICE.md`: frame the constraints, run parallel sub-agents that design very different interfaces, then compare them on depth, locality, and seam placement and recommend one.
