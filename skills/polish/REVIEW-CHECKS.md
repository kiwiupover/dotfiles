# Review checks

Checks that polish's passes reach by pointer, grouped by the pass that runs them. Each check is a question to answer against the diff, then the usual fix. Every check ends with hits or an explicit "none".

## Correctness

- **docs-claims.** Does any README, comment, docstring, help text, or UI copy state something this change never ran or verified, or something the code contradicts? Does it mention a feature only a later PR adds, hard-code a number the code owns (a limit, count, or timeout), or overstate what the tool automates? Fix: state only what is true here, have the code or server supply the number, and let the script prompt the user.
- **scope-after-filter.** Does a query filter rows (by flag, organization, status, or date) and then keep one row per user, session, or key? The decision must be made for the row that was kept, not for any row that passed the filter. Fix: pick the row first, then apply the flag or scope check to it.
- **tests-prove-the-fix.** For each bug fix, guard, or skip reason, would at least one test fail if it were removed? Confirm by deleting the line locally and running the tests. A test that captures a result asserts on it. Fix: add or tighten the test until it goes red without the fix.

## Simplicity

- **stack-fit.** For stacked PRs, fetch every PR in the stack. Review one PR's diff, but answer "is this used?" against the top of the stack. Is everything added here used by the end of the stack? Does a later PR make this addition redundant? Does this PR add something only a later PR needs (options, props, enum values, or copy for a feature that doesn't exist yet)? Fix: remove it, or move it to the PR that uses it.

## Double check

- **failure-paths.** Where is an error caught and only logged, and what retries it? Does each "X will handle it" comment point at something that actually runs on a schedule or trigger, rather than a one-off script, and does that recovery cover the lost work? Fix: the same transaction, or a sweep that retries.
- **destructive-defaults.** Does anything overwrite or delete a user's file or data, especially one git doesn't track? Does a prompt default to yes? Is the "already exists" case handled? Does a script leave the user in a different directory? Fix: skip when the file exists, default to no, overwrite only on an explicit force, and restore the working directory.
- **reads-that-write.** Does opening a page, a GET, a render effect, or a query function cause a write, a queued job, or an audit record (such as a PHI access log) for something the user didn't choose to open? Fix: do the work on the server at the event that matters (create, approve), and load sensitive data only on an explicit action.
