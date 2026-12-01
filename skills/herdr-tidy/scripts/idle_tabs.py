#!/usr/bin/env python3
"""List, or close, tabs in the caller's Herdr space whose agents have all finished.

A tab qualifies only when every terminal in it runs an agent that is idle or done, and so does every
helper that would end with it. The caller's own tab is never touched.

  idle_tabs.py                     print the qualifying tabs as JSON
  idle_tabs.py --close             close all of them, then print what was closed
  idle_tabs.py --close TAB_ID ...  close only these, each only if it still qualifies
"""

import json
import os
import subprocess
import sys

FINISHED = {"idle", "done"}


def run(*args: str) -> str:
    return subprocess.run(args, capture_output=True, text=True, check=True).stdout


def helpers_of(address: str, terminals: list[dict]) -> list[dict]:
    """Live terminals that would end when `address` ends, at any depth."""
    found = []
    for child in terminals:
        if child.get("parent") != address or child["state"] != "live":
            continue
        if json.loads(run("hc", "get", child["address"]))["die_with_parent"]:
            found += [child, *helpers_of(child["address"], terminals)]
    return found


def idle_tabs() -> list[dict]:
    me = os.environ.get("HC_TERMINAL_ID")
    spaces = json.loads(run("herdr-app", "ls"))["spaces"]
    mine = [
        (space, tab)
        for space in spaces
        for tab in space["tabs"]
        if any(t["terminal"] == me for t in tab["terminals"])
    ]
    if not mine:
        sys.exit("This terminal is not in a Herdr tab, so there is no space to tidy.")
    space, own_tab = mine[0]
    terminals = json.loads(run("hc", "ls", "--json"))["terminals"]
    tabs = []
    for tab in space["tabs"]:
        panes = tab["terminals"]
        if tab["id"] == own_tab["id"] or not panes:
            continue
        if not all(t["app"] and t["status"] in FINISHED for t in panes):
            continue
        helpers = [h for t in panes for h in helpers_of(t["terminal"], terminals)]
        if any(h.get("status") not in FINISHED or h["address"] == me for h in helpers):
            continue
        tabs.append(
            {
                "tab_id": tab["id"],
                "name": tab["name"],
                "terminals": [{k: t[k] for k in ("terminal", "name", "app", "status")} for t in panes],
                "helpers": [h["address"] for h in helpers],
            }
        )
    return tabs


def main() -> None:
    args = sys.argv[1:]
    if args and args[0] != "--close":
        sys.exit(__doc__)
    tabs = idle_tabs()
    if not args:
        print(json.dumps({"idle": tabs}, indent=2))
        return
    wanted = args[1:]
    if wanted:
        skipped = sorted(set(wanted) - {tab["tab_id"] for tab in tabs})
        tabs = [tab for tab in tabs if tab["tab_id"] in wanted]
    else:
        skipped = []
    for tab in tabs:
        run("herdr-app", "do", "tab.close", json.dumps({"id": tab["tab_id"], "confirmed": True}))
    print(json.dumps({"closed": tabs, "no_longer_qualifies": skipped}, indent=2))


if __name__ == "__main__":
    main()
