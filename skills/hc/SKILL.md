---
name: hc
description: hc (herdr-core) runs agents and programs in persistent terminals. Use to delegate work to a Codex or Claude worker, send it prompts, wait for its result and read its output, or to run a slow command without blocking yourself.
---

Run `hc --skill` and follow the guide it prints. It comes from the installed core, so it matches this version.

On this machine:

- Start Codex coding workers with the `worker` profile: `codex --no-daemon -p worker`. It never asks for approval and writes only inside its working folder, `/tmp` and the uv and pnpm caches. Its sandbox can't commit (`.git` is read-only) or reach hc, so the orchestrator waits with `hc wait`, reads the result and makes the commits.
- Put a long brief in a file and give the worker its path, rather than pasting it through `hc send`.
- To show a worker as a tab in a Herdr space, add `--label herdr.space=<space id>`; get the id from `herdr-app ls`.
