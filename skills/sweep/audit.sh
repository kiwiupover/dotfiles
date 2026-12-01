#!/usr/bin/env bash
# Usage: audit.sh <workspace-root> <keep-checkout>...
# One TSV row per linked worktree of each keep checkout, plus one per other
# top-level folder, with the facts a removal decision needs and a suggested tier.
set -uo pipefail

root="$1"; shift
keep=("$@")

regenerable='node_modules|\.venv|__pycache__|_cache/|\.pytest_cache|\.ruff_cache|\.mypy_cache|dist/|\.turbo|\.expo|\.tanstack|coverage|\.DS_Store|tsbuildinfo|\.tsbuild|\.pnpm-store|^ios/|^android/|expo-env\.d\.ts'
cwds="$(lsof -d cwd -Fn 2>/dev/null | sed -n 's/^n//p' | sort -u)"
terminals="$(hc ls 2>/dev/null)"
pr_cache="$(mktemp -d)"

prs_for() {
  local main="$1" slug file
  slug="$(git -C "$main" remote get-url origin 2>/dev/null | sed -E 's#.*github.com[:/]##; s#\.git$##')"
  [[ -z "$slug" ]] && return
  file="$pr_cache/${slug//\//_}.tsv"
  [[ -f "$file" ]] || gh pr list --repo "$slug" --state all --author @me --limit 500 \
    --json headRefName,number,state --jq '.[] | [.headRefName, "#\(.number) \(.state)"] | @tsv' >"$file" 2>/dev/null
  cat "$file"
}

is_live() {
  local p="$1"
  grep -qxF "$p" <<<"$cwds" || grep -qF "$p/" <<<"$cwds" || grep -qF "$p" <<<"$terminals"
}

printf 'path\tkind\tbranch\tpr\tmodified\tuntracked\tunpushed\tin_main\tignored_local\tlast_change\tlive\ttier\n'

listed=" "
for k in "${keep[@]}"; do
  main="$root/$k"
  [[ -d "$main" ]] || continue
  prs="$(prs_for "$main")"
  wt=
  while IFS= read -r line; do
    case "$line" in
      "worktree "*) wt="${line#worktree }"; branch=detached ;;
      "branch "*) branch="${line#branch refs/heads/}" ;;
      "")
        if [[ -z "$wt" || "$wt" == "$main" ]]; then wt=; continue; fi
        listed+="$wt "
        if [[ ! -d "$wt" ]]; then
          printf '%s\tworktree\t%s\t\t\t\t\t\t\t\t\tmissing\n' "${wt#$root/}" "$branch"; wt=; continue
        fi
        st="$(git -C "$wt" status --porcelain)"
        modified="$(grep -vc '^??' <<<"$st")"; [[ -z "$st" ]] && modified=0
        untracked="$(grep -c '^??' <<<"$st")"
        unpushed="$(git -C "$wt" rev-list --count HEAD --not --remotes)"
        git -C "$wt" merge-base --is-ancestor HEAD origin/HEAD 2>/dev/null && in_main=yes || in_main=no
        ignored="$(git -C "$wt" status --ignored --porcelain | sed -n 's/^!! //p' | grep -Ev "$regenerable" | head -5 | paste -sd, -)"
        changed="$(stat -f %Sm -t %Y-%m-%d "$wt")"
        pr="$(awk -F'\t' -v b="$branch" '$1 == b { print $2; exit }' <<<"$prs")"
        is_live "$wt" && live=yes || live=no
        if [[ $live == yes ]]; then tier=live
        elif [[ "$pr" == *OPEN ]]; then tier=open-pr
        elif (( modified > 0 )); then tier=dirty
        elif (( unpushed > 0 || untracked > 0 )); then tier=check
        elif [[ $in_main == no && "$pr" != *MERGED && "$pr" != *CLOSED ]]; then tier=check
        else tier=safe
        fi
        printf '%s\tworktree\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
          "${wt#$root/}" "$branch" "$pr" "$modified" "$untracked" "$unpushed" "$in_main" "$ignored" "$changed" "$live" "$tier"
        wt=
        ;;
    esac
  done < <(git -C "$main" worktree list --porcelain; echo)
done

for d in "$root"/*/; do
  d="${d%/}"; name="${d##*/}"
  [[ " ${keep[*]} " == *" $name "* ]] && continue
  [[ "$listed" == *" $d "* ]] && continue
  if [[ -e "$d/.git" ]]; then kind=unregistered-git; else kind=folder; fi
  is_live "$d" && live=yes || live=no
  [[ $live == yes ]] && tier=live || tier=check
  printf '%s\t%s\t\t\t\t\t\t\t\t%s\t%s\t%s\n' "$name" "$kind" "$(stat -f %Sm -t %Y-%m-%d "$d")" "$live" "$tier"
done

rm -rf "$pr_cache"
