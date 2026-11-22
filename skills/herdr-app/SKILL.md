---
name: herdr-app
description: Herdr window control. Use to create, name, focus, split or close the Herdr spaces (workspaces), tabs and panes the person sees. To start, prompt, wait on or read agents and programs, use hc.
---

Run `herdr-app --skill` and follow the guide it prints. It comes from the installed app, so it matches this version.

Use only `herdr-app` and `hc` for the Herdr app. The older `herdr` CLI drives the old terminal multiplexer and can't reach the app.

Create spaces with `herdr-app do space.new --name … --folder …`. Labelling a new `hc` terminal with an unknown `herdr.space` id also makes a space, but the app names it after the folder.

Closing the last terminal in a space closes the space. Keep one tab open, or start the next tab first, when you swap tasks.
