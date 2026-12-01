---
name: herdr-tidy
description: Close tabs in the current Herdr space whose agents are idle or done. Use to tidy up a workspace.
---

<objective>
Close the tabs in this Herdr space (workspace) whose agents have finished. Leave everything else running.
</objective>

<workflow>
1. List the candidates: `python3 ~/.claude/skills/herdr-tidy/scripts/idle_tabs.py`. A tab qualifies only when **every** terminal in it runs an agent whose status is `idle` or `done`, as do the helpers that would end with it. Tabs with a plain shell, a dev server, an unknown status, or any agent still `working` or `blocked` never qualify, and the tab you're running in is always skipped.
2. Check whether any candidate, or its helpers, holds something that's still needed:
   - an agent waiting for an answer to a question;
   - an agent that will get more work, such as a worker awaiting review fixes;
   - a report or result that nobody has saved yet. If it exists only in a terminal, read it with `hc read <terminal> --lines 200` and save it to a file before closing.
3. Show the user the list, with each tab's name and agents. Close the tabs once the user confirms. Close without asking when the user has already said to close everything idle, or when you are the boss (see the `boss` skill) tidying your own workspace.
4. Close the tabs you chose: `python3 ~/.claude/skills/herdr-tidy/scripts/idle_tabs.py --close <tab_id> ...`. With no ids, `--close` closes every candidate.
5. Report which tabs you closed and which you kept, and why.
</workflow>

<notes>
- Closing a tab ends its terminals and their helpers. A Claude session can still be resumed later with `claude --resume`, but its terminal scrollback is lost.
- The script reads `herdr-app ls`, `hc ls` and `hc get`, and closes whole tabs with `herdr-app do tab.close`.
</notes>
