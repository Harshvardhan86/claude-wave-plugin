#!/usr/bin/env bash
# scripts/wave-checkpoint.sh -- writes a new checkpoint file with everything the
# wave's folder and the repository can tell. Takes no text: what only the session
# knows stands in the file as a line that the session replaces.
#
# The last line on standard output is "CHECKPOINT: <absolute path>" when the file
# was written and read back, else "NOT SAVED: <reason>; <what to do>".
# Exit code 0 or 1; with --render always 0, because the caller that puts the
# output into a command text stops the whole command on any other code.
set -u

render=0
[ "${1:-}" != "--render" ] || render=1

text=""
not_saved() { [ -z "$text" ] || printf '%s\n\n' "$text"; printf 'NOT SAVED: %s\n' "$*"; [ "$render" = 1 ] && exit 0; exit 1; }

for tool in jq flock; do
  command -v "$tool" >/dev/null 2>&1 || not_saved "$tool was not found on PATH; install it, then run the command again"
done

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/hooks/lib.sh
source "$here/hooks/lib.sh"

if ! wv_project_root; then
  base="$(realpath "$PWD" 2>/dev/null)" || not_saved "cannot read the current folder; change into the project and run the command again"
  WV_ROOT="$(git -C "$base" rev-parse --show-toplevel 2>/dev/null)"
  [ -n "$WV_ROOT" ] || WV_ROOT="$base"
fi
root="$WV_ROOT"
wave="$root/.wave" dir="$root/.wave/checkpoints"
active=0
wv_state_read 2>/dev/null && active=1
WV_WARNINGS=""

open_part() { printf '(not filled in by the session: %s)\n' "$1"; }

# What the wave folder records and a new session cannot know. A file older than
# the lessons brief, which is written at wave start, is left from an earlier wave.
this_wave() { [ -f "$1" ] && ! [ "$1" -ot "$wave/lessons-brief.md" ]; }
wave_records() {
  local f line found=""
  if this_wave "$wave/ac.md"; then
    line="$(sed -n 's/^Subjects: *//p' "$wave/ac.md" 2>/dev/null | tail -n 1)"
  else
    line=""
  fi
  if [ -n "$line" ]; then
    printf -- '- subjects: %s (from .wave/ac.md)\n' "$line"
  else
    printf -- '- subjects: no Subjects: line of this wave in .wave/ac.md\n'
  fi
  for f in "$wave"/findings/*.md; do
    this_wave "$f" || continue
    line="$(command grep -m1 -E '^FINDINGS: [0-9]+$' "$f" 2>/dev/null)"
    [[ "$line" =~ ^FINDINGS:\ 0+$ ]] && continue
    found="$found${found:+, }findings/${f##*/} (${line:-no FINDINGS line})"
  done
  [ -z "$found" ] || printf -- '- defects on file, their lesson answers not checked: %s\n' "$found"
}

body() {
  local f st branch head changed project="$wave/lessons.md" rel last
  printf '# Wave checkpoint %s\n\n' "$ts"
  printf '## 1. Wave goal\n\n'
  st=""
  [ ! -f "$wave/state.json" ] || st="$(jq -r '"- wave: \(.wave) (mode \(.mode), \(.status))\n- goal: \(.feature)"' "$wave/state.json" 2>/dev/null)"
  if [ -n "$st" ]; then
    printf '%s\n\n' "$st"
  else
    if [ -f "$wave/state.json" ]; then
      printf '%s cannot be read as a wave state; repair it, or run scripts/wave-init.sh to write it again.\n' "$wave/state.json"
    else
      printf 'No wave is recorded here.\n'
    fi
    open_part "goal"
    printf '\n'
  fi
  printf '## 2. Phase reached\n\n'
  if [ "$active" = 1 ]; then
    last=none
    case "$WV_MODE" in full|demo) last="$(wv_last_done_phase)" ;; esac
    printf -- '- last phase done: %s\n' "$last"
    printf '%s' "$WV_STATE" | jq -r '
      ((.phases // {}) | to_entries[] | "- \(.key): \(.value.status // "unknown")\(if .value.tainted then " (tainted)" else "" end)"),
      ((.active // {}) | to_entries[] | select((.value.status // "") != "stopped" and .value.phase != null) | "- no stop recorded: \(.value.phase) \(.value.role) \(.key) (still running, stopped by hand, or died)")' 2>/dev/null
  elif [ -f "$wave/state.json" ] && ! jq -e '.status' "$wave/state.json" >/dev/null 2>&1; then
    printf 'Not known: the wave state cannot be read.\n'
  else
    printf 'No active wave.\n'
  fi
  open_part "phase"
  printf '\n## 3. Last verified evidence\n\n'
  open_part "evidence"
  if [ -d "$wave" ]; then
    find "$wave" -type f \( -path "$wave/screenshots/*" -o -path "$wave/reports/*" -o -path "$wave/findings/*" -o -path "$wave/*.md" \) \
      ! -path "$wave/lesson-catalogue/*" ! -path "$wave/archive/*" ! -path "$wave/checkpoints/*" -exec ls -td {} + 2>/dev/null \
      | head -5 | while IFS= read -r f; do
          printf -- '- newest file, not checked: %s %s\n' "$(date -u -r "$f" +%Y-%m-%dT%H:%M 2>/dev/null)" "${f#"$wave"/}"
        done
  fi
  printf '\n## 4. Open questions\n\n'
  open_part "questions"
  printf '\n## 5. Lessons\n\n'
  if [ -f "$wave/lessons-brief.md" ]; then
    head -4 -- "$wave/lessons-brief.md" | sed 's/^/- /'
    f="$(sed -n '3s/^project lessons: //p' "$wave/lessons-brief.md")"
    [ -z "$f" ] || project="$f"
  else
    printf -- '- project lessons: %s\n' "$project"
  fi
  rel="${project#"$root"/}"
  if [ "$rel" = "docs/wave-lessons.md" ] && [ -n "$(git -C "$root" status --porcelain -- "$rel" 2>/dev/null)" ]; then
    printf -- '- %s is shared and has uncommitted entries\n' "$rel"
  fi
  wave_records
  open_part "lessons"
  printf '\n## 6. Resume instructions\n\n'
  if head="$(git -C "$root" rev-parse --short HEAD 2>/dev/null)"; then
    branch="$(git -C "$root" branch --show-current 2>/dev/null)"
    changed="$(git -C "$root" status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
    printf -- '- git: branch %s, head %s, %s changed file(s)\n' "${branch:-none}" "$head" "$changed"
  fi
  printf -- '- project folder: %s\n' "$root"
  printf -- '- in a fresh terminal: read %s and go on from there\n' ".wave/checkpoints/$name"
  open_part "resume"
}

ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
name="$ts.md"
text="$(body)"

# Checked before anything is made: a link must not lead the file out of the project.
case "$(realpath -m -- "$wave" 2>/dev/null)/" in
  "$root"/*) : ;;
  *) not_saved "$wave leads outside the project; put a real folder there or move it away, then run the command again" ;;
esac
[ ! -L "$dir" ] || not_saved "$dir is a link; put a real folder there or move it away, then run the command again"
err="$(mkdir -p -- "$dir" 2>&1)" || not_saved "cannot make $dir: ${err%%$'\n'*}; make $root writable, then run the command again"
# .wave/ is local state: keep it out of version control the way wave-init.sh does.
if [ "$(git -C "$root" rev-parse --is-inside-work-tree 2>/dev/null)" = "true" ]; then
  exclude="$(git -C "$root" rev-parse --git-path info/exclude 2>/dev/null)"
  case "$exclude" in /*) : ;; *) exclude="$root/$exclude" ;; esac
  if ! command grep -qxF '.wave/' "$exclude" 2>/dev/null; then
    sep=""
    [ -z "$(tail -c 1 -- "$exclude" 2>/dev/null)" ] || sep=$'\n'
    { mkdir -p -- "${exclude%/*}" && printf '%s.wave/\n' "$sep" >> "$exclude"; } 2>/dev/null \
      || printf 'WARNING: could not add .wave/ to %s; add that line by hand\n' "$exclude"
  fi
fi

n=1
while :; do
  ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  name="$ts.md"; [ "$n" = 1 ] || name="$ts-$n.md"
  file="$dir/$name"
  if (set -C; : > "$file") 2>/dev/null; then break; fi
  { [ -e "$file" ] || [ -L "$file" ]; } || not_saved "cannot write into $dir; make it writable, then run the command again"
  n=$((n + 1)); [ "$n" -le 99 ] || not_saved "99 checkpoints carry the time $ts; run the command again"
done
text="$(body)"
printf '%s\n' "$text" > "$file" 2>/dev/null
if [ "$(cat -- "$file" 2>/dev/null)" != "$text" ]; then
  rm -f -- "$file"
  not_saved "could not write $file whole; free some space, then run the command again"
fi
printf '%s\n\nCHECKPOINT: %s\n' "$text" "$file"
exit 0
