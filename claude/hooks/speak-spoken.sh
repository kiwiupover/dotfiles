#!/usr/bin/env bash
# Claude Code Stop hook: read the reply's <spoken>...</spoken> block aloud.
# Replies without a block stay silent, so only skills that write one
# (planning-council) are spoken, in the system voice set under System Settings >
# Accessibility > Read & Speak. Set CLAUDE_SPOKEN_VOICE to override it.
# Speed: CLAUDE_SPOKEN_RATE in words per minute, default 250.
#
# While it speaks, Spotify or Music, if playing, fades out quickly and pauses.
# When the speech ends it fades back up to its old volume.

set -uo pipefail

VOICE_ARGS=(-r "${CLAUDE_SPOKEN_RATE:-250}")
[[ -n "${CLAUDE_SPOKEN_VOICE:-}" ]] && VOICE_ARGS+=(-v "$CLAUDE_SPOKEN_VOICE")
# Holds "<app> <volume>" for each app we paused. If it exists, an earlier
# reply already paused the music and this one inherits the job of resuming it.
PAUSE_STATE="${TMPDIR:-/tmp}/claude-spoken-paused"
FADE_IN_SECONDS=1
FADE_OUT_SECONDS=0.25

pause_music() {
  local app vol
  if [[ -e "$PAUSE_STATE" ]]; then
    # Already ours. Pause again in case an earlier reply is fading it back in.
    while read -r app vol <&3; do
      pgrep -xq "$app" && osascript -e "tell application \"$app\" to pause" >/dev/null 2>&1
    done 3<"$PAUSE_STATE"
    return
  fi
  : >"$PAUSE_STATE"
  for app in Spotify Music; do
    pgrep -xq "$app" || continue
    # One call per app: check it's playing, note its volume, fade out, pause.
    vol=$(osascript <<OSA 2>/dev/null
tell application "$app"
  if (player state as string) is not "playing" then return ""
  set v to sound volume
  repeat with i from 1 to 5
    set sound volume to round (v * (5 - i) / 5)
    delay ($FADE_OUT_SECONDS / 5)
  end repeat
  pause
  return v
end tell
OSA
)
    [[ -n $vol ]] && echo "$app $vol" >>"$PAUSE_STATE"
  done
}

# Start each paused app at zero and fade it up to its old volume. A new reply
# that pauses it mid-fade stops the fade and keeps the state for itself.
resume_music() {
  local app vol result finished=1
  while read -r app vol <&3; do
    pgrep -xq "$app" || continue
    result=$(osascript <<OSA 2>/dev/null
tell application "$app"
  set sound volume to 0
  play
  -- Wait for playback to start, so a slow start isn't read as a new pause.
  repeat 20 times
    if (player state as string) is "playing" then exit repeat
    delay 0.05
  end repeat
  repeat with i from 1 to 10
    delay ($FADE_IN_SECONDS / 10)
    if (player state as string) is not "playing" then return "interrupted"
    set sound volume to round ($vol * i / 10)
  end repeat
end tell
return "done"
OSA
)
    case $result in
      done) ;;
      interrupted) finished=0 ;;
      # The fade failed outright: don't leave the music silent.
      *) osascript -e "tell application \"$app\" to set sound volume to $vol" >/dev/null 2>&1 ;;
    esac
  done 3<"$PAUSE_STATE"
  (( finished )) && rm -f "$PAUSE_STATE"
}

text=$(python3 -I -c '
import json, re, sys

data = json.load(sys.stdin)
msg = data.get("last_assistant_message") or ""

if not msg and data.get("transcript_path"):
    try:
        with open(data["transcript_path"]) as f:
            lines = f.readlines()
    except OSError:
        lines = []
    for line in reversed(lines):
        try:
            entry = json.loads(line)
        except ValueError:
            continue
        if entry.get("type") != "assistant":
            continue
        content = entry.get("message", {}).get("content", [])
        if isinstance(content, str):
            msg = content
        else:
            msg = "".join(b.get("text", "") for b in content if b.get("type") == "text")
        if msg:
            break

blocks = re.findall(r"<spoken>(.*?)</spoken>", msg, re.S)
if blocks:
    print(" ".join(blocks[-1].split()))
')

[[ -z "$text" ]] && exit 0

# Cut off the previous reply rather than queue behind it. Its speaker exits
# non-zero and leaves the music paused; this one resumes it when done.
pkill -x say 2>/dev/null

(
  pause_music
  say "${VOICE_ARGS[@]}" -- "$text" && resume_music
) </dev/null >/dev/null 2>&1 &
disown
exit 0
