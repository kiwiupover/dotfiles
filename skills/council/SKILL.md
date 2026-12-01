---
name: council
description: Trigger this if the user says 'council'. For 'planning council', use planning-council instead.
---

# Council

Run the `polish` skill on the change first, so the council reviews fixed code.

Before convening, also address outstanding PR comments and run the relevant checks, so the council gets the updated implementation. If the user wants to discard the implementation and explore new ideas, skip fixes to code being replaced.

## Roles

Three delegates, one role each. Every command names its model explicitly, so a Codex config default can't swap it.

| Role       | Model               | Lens                                                                                                                                                                                                                 |
| ---------- | ------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Sceptic    | GPT Sol 6.2, medium | Break it: what fails in production, what hurts in six months, which assumptions are untested. It holds its ground whatever the others might say.                                                                     |
| Simplifier | Claude Opus         | Cut or reuse: each cut with what it removes and whether it changes behaviour, and a challenge to polish's reuse inventory (`~/.claude/skills/polish/DESIGN-PASS.md` check 1) from its own search of the main branch. |
| Domain fit | GPT Sol 6.2, medium | Does it fit the codebase's concepts and boundaries, and will the next agent copy a bad pattern from it?                                                                                                              |

If the user's instructions name other council members, use those. If a member is unavailable, report it instead of substituting.

## Run them

Run each delegate as an interactive agent in its own Herdr tab, started with hc (see the `hc` and `herdr-app` skills), in parallel:

- Write the brief to a file, for example `/tmp/council/<topic>/brief.md`: the request, the context, the scope, the plan's path when there is one, polish's reuse inventory when it produced one, and the three role lenses above. Ask each delegate to end its final reply with its findings and its score. Tell it: review only; no file edits, commits, pushes or comments; temporary files go in `/tmp`.
- Get the current space's id from `herdr-app ls`, and label each delegate's terminal `herdr.space=<id>` so it shows as a tab.
- Sceptic: `hc run --bg --name council-sceptic --cwd <repo> --label herdr.space=<id> codex --no-daemon -m gpt-6.2-sol -s read-only -a never -c model_reasoning_effort="medium" "<prompt>"`
- Simplifier: `hc run --bg --name council-simplifier --cwd <repo> --label herdr.space=<id> claude --model opus --permission-mode auto --disallowedTools=Edit,Write,NotebookEdit "<prompt>"`
- Domain fit: `hc run --bg --name council-domain-fit --cwd <repo> --label herdr.space=<id> codex --no-daemon -m gpt-6.2-sol -s read-only -a never -c model_reasoning_effort="medium" "<prompt>"`
- Pass the brief by path and name the role, for example "Read /tmp/council/<topic>/brief.md and follow it as the Sceptic." Wait with `hc wait --children any`, then read each final reply with `hc read <name> --lines 400`.

For review or feedback, keep their work read-only, as the commands above do. Collect their responses and summarize the useful findings, disagreements, and recommended next steps. Once their results are in, kill and remove their terminals (`hc kill`, `hc rm`), unless the user wants to talk to them.

Stay busy while they run: when a result arrives, check its findings against the code at once and decide what to fix while the other delegates run. Hold file edits until every delegate reviewing the same checkout has finished. If the user's instructions mark a delegate as non-blocking, carry on without it; treat a late result as feedback and leave its score out.

## Review against the plan

When the work has a plan, every delegate also checks it through their own lens:

- Does the diff do what the plan says, and nothing more?
- Does it follow each entry in the plan's **Design decisions**? A departure is a finding even when the code is good.
- Is any step the plan calls for missing?

Each finding names the plan section it rests on.

## Rounds and scores

For a code review, ask each delegate for a score out of 10. Count each full review pass as one round. A fresh review after fixes starts a new round.

If you agree with their recommendations, make the changes and request a fresh review after. Continue until all three delegates are satisfied with the outcome.

Fight to keep scope limited across rounds. Weigh the Simplifier's cuts against the additions the others propose: an addition earns its place with a concrete failure it prevents; otherwise take the cut.

## Report

If the work ends in a pull request, tell the user the results. 

```markdown
## Council review

Rounds: 2

| Role       | Model         | Round 1 | Round 2 |
| ---------- | ------------- | ------- | ------- |
| Sceptic    | GPT Sol 6.2   | 7/10    | 9/10    |
| Simplifier | Claude Opus   | 8/10    | 10/10   |
| Domain fit | GPT Sol 6.2   | 7/10    | 9/10    |
```

If a delegate gives no score, write `no score`. Otherwise, put the results in the final reply only.
