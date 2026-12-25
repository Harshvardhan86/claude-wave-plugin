#!/usr/bin/env bash
# tests/cases/checkpoint-command.sh -- the manual checkpoint saves its file
# without asking for a permission: scripts/wave-checkpoint.sh writes it, the
# command runs that script, and the session only fills in what it alone knows.
#
# What is held, each leg with its control:
#   a. no wave folder, an active wave, a closed wave, a damaged state file
#   b. where the file goes: the project root from a subfolder, a folder that is
#      not version controlled, a linked work tree
#   c. the exclude entry: written once, on a line of its own
#   d. nothing is overwritten: the same second, six calls at once, a link
#      planted under the file name
#   e. refusals: a folder that cannot be written, a link that leads the file
#      elsewhere, a missing tool; each says what to do
#   f. free text from the wave arrives unchanged and is not evaluated
#   g. the command text: its calls run, are covered by the pre-approved list,
#      and name the same six parts as the script
#   h. an entry of the active list is reported as no more than is known: no stop
#      recorded, never "running"; an entry without a phase is left out
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"

name="${WV_CASE_NAME:-$(basename "$0" .sh)}"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
leg=""
fail() { printf 'ASSERT FAIL: %s: %s\n' "$leg" "$*" >&2; rc=1; }

# the caller's own project and plugin folder must not decide where a file goes
unset CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT WV_CWD

script="$WV_REPO_ROOT/scripts/wave-checkpoint.sh"
cmdmd="$WV_REPO_ROOT/commands/wave-checkpoint.md"
tmp="$(mktemp -d "$WV_RUN_TMP/$name.XXXXXX")"

# ck <folder> [args] -- runs the script there: OUT, ERR, EC, LAST (last line that
# is not empty) and FILE (the path after "CHECKPOINT: ", else empty).
ck() {
  local dir="$1"; shift
  OUT="$(cd "$dir" && bash "$script" "$@" </dev/null 2>"$tmp/err")"
  EC=$?
  ERR="$(cat "$tmp/err")"
  LAST="$(printf '%s\n' "$OUT" | command grep -v '^$' | tail -n 1)"
  FILE=""
  case "$LAST" in 'CHECKPOINT: '*) FILE="${LAST#CHECKPOINT: }" ;; esac
  printf 'RAN scripts/wave-checkpoint.sh %s exit=%s\n' "$name" "$EC" >> "$log"
}
said() { printf 'exit=%s last=%q stderr=%q' "$EC" "$LAST" "$ERR"; }

# saved <project root> -- the last call wrote one checkpoint under that root.
saved() {
  local root; root="$(realpath "$1")"
  [ "$EC" = 0 ] || fail "not saved: $(said)"
  [ -n "$FILE" ] || { fail "the last line names no file: $(said)"; return 1; }
  case "$FILE" in
    "$root/.wave/checkpoints/"*) : ;;
    *) fail "the file is not under $root/.wave/checkpoints: $FILE" ;;
  esac
  [[ "${FILE##*/}" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z(-[0-9]+)?\.md$ ]] \
    || fail "the file name is not the time in the form the hook uses: ${FILE##*/}"
  [ -s "$FILE" ] || { fail "the file named on the last line is not there or is empty: $FILE"; return 1; }
  local heads
  heads="$(command grep -E '^## [1-6]\. ' "$FILE" | sed -E 's/^## //' | tr '\n' '|')"
  case "$heads" in
    '1. Wave goal|2. Phase reached|3. Last verified evidence|4. Open questions|5. Lessons|6. Resume instructions|'*) : ;;
    *) fail "the file does not carry the six parts in order: $heads" ;;
  esac
  case "$OUT" in
    *"$(cat "$FILE")"*) : ;;
    *) fail "what was printed is not what the file holds" ;;
  esac
}
# refused <word the reason must carry> <words the remedy must carry>
refused() {
  [ "$EC" = 1 ] || fail "want exit 1: $(said)"
  case "$LAST" in
    'NOT SAVED: '*"$1"*';'*"$2"*) : ;;
    *) fail "the last line is not 'NOT SAVED: <reason with $1>; <remedy with $2>': $(said)" ;;
  esac
}
# render_refused <folder> -- the same refusal with --render ends with 0, because
# any other code would stop the command before its text reaches the session.
render_refused() {
  ck "$1" --render
  [ "$EC" = 0 ] || fail "--render must exit 0 on a refusal: $(said)"
  case "$LAST" in 'NOT SAVED: '*) : ;; *) fail "--render lost the reason: $(said)" ;; esac
}
has() { command grep -qF -- "$1" "$FILE" 2>/dev/null || fail "the file does not say: $1"; }
hasnt() { if command grep -qF -- "$1" "$FILE" 2>/dev/null; then fail "the file says: $1"; fi; }
open_line() { printf '(not filled in by the session: %s)' "$1"; }
nfiles() { find "$1" -type f 2>/dev/null | wc -l | tr -d ' '; }
excluded() { command grep -cxF '.wave/' "$1" 2>/dev/null; }
proj() {
  local d; d="$(mkproj)"
  git -C "$d" commit -q --allow-empty -m init
  printf '%s' "$d"
}
with_state() {
  # with_state <folder> <fixture>
  WV_PROJECT="$1"
  seed_state "$2"
}

# ---- a. the states ----------------------------------------------------------
leg="no wave folder"
p="$(proj)"
ck "$p"
if saved "$p"; then
  has 'No wave is recorded here'
  has "$(open_line goal)"
  has '- git: branch '
  [ "$(excluded "$p/.git/info/exclude")" = 1 ] || fail ".wave/ is not once in the exclude file"
  [ -z "$(git -C "$p" status --porcelain)" ] || fail "the checkpoint shows as a change: $(git -C "$p" status --porcelain)"
fi

leg="active wave (control of: no wave folder)"
p="$(proj)"; with_state "$p" state/full-red-done.json
mkdir -p "$p/.wave/reports" "$p/.wave/lesson-catalogue" "$p/.wave/archive"
: > "$p/.wave/reports/TDE-RED-report.md"
: > "$p/.wave/lesson-catalogue/planted-topic.md"
: > "$p/.wave/archive/planted-old.md"
ck "$p"
if saved "$p"; then
  has 'hook enforcement layer'
  has 'mode full'
  has '- last phase done: TDE-RED'
  has '- TDE-RED: done'
  has 'reports/TDE-RED-report.md'
  hasnt 'planted-topic.md'
  hasnt 'planted-old.md'
  hasnt 'No wave is recorded here'
  hasnt 'No active wave'
  hasnt "$(open_line goal)"
  for part in phase evidence questions lessons resume; do has "$(open_line "$part")"; done
  has '.wave/lessons.md'
fi

leg="closed wave"
p="$(proj)"; with_state "$p" state/closed.json
jq '.feature = "the closed feature"' "$p/.wave/state.json" > "$tmp/s" && cp "$tmp/s" "$p/.wave/state.json"
ck "$p"
if saved "$p"; then
  has 'the closed feature'
  has 'No active wave'
  hasnt 'No wave is recorded here'
fi

leg="damaged state file"
p="$(proj)"; mkdir -p "$p/.wave"; printf '{' > "$p/.wave/state.json"
ck "$p"
if saved "$p"; then
  has 'state.json'
  has 'cannot be read'
  hasnt 'No wave is recorded here'
  hasnt 'No active wave'   # not known: the state could not be read
  has "$(open_line goal)"
fi
[ "$(cat "$p/.wave/state.json")" = "{" ] || fail "the damaged state file was changed"

leg="lessons of the wave"
p="$(proj)"; with_state "$p" state/full-red-done.json
mkdir -p "$p/docs"
printf '# Project lessons\n' > "$p/docs/wave-lessons.md"
printf 'catalogue: here\ntopics: here\nproject lessons: %s\ntemplate: none\nfifth line\n' \
  "$p/docs/wave-lessons.md" > "$p/.wave/lessons-brief.md"
ck "$p"
if saved "$p"; then
  has 'catalogue: here'
  has 'template: none'
  has 'docs/wave-lessons.md is shared and has uncommitted entries'
  hasnt '- fifth line'
fi
git -C "$p" add docs/wave-lessons.md && git -C "$p" commit -q -m lessons
ck "$p"
if saved "$p"; then
  hasnt 'uncommitted entries'   # control: the same file, committed
fi

# A new session knows neither: what the wave folder records must be in the file.
leg="subjects and defects that the wave folder records"
p="$(proj)"; with_state "$p" state/full-red-done.json
mkdir -p "$p/.wave/findings"
printf 'FINDINGS: 2\n' > "$p/.wave/findings/earlier.md"
touch -d '2 hours ago' "$p/.wave/findings/earlier.md"
printf 'catalogue: here\ntopics: here\nproject lessons: %s\ntemplate: none\n' \
  "$p/.wave/lessons.md" > "$p/.wave/lessons-brief.md"
touch -d '1 hour ago' "$p/.wave/lessons-brief.md"
printf 'Subjects: first-choice\ntext\nSubjects: real-data, packaging\n' > "$p/.wave/ac.md"
printf 'FINDINGS: 1\nBC-1 confirmed\n' > "$p/.wave/findings/bugs.md"
printf 'FINDINGS: 0\n' > "$p/.wave/findings/DS.md"
printf 'no count here\n' > "$p/.wave/findings/ES.md"
ck "$p"
if saved "$p"; then
  has '- subjects: real-data, packaging'
  hasnt 'first-choice'
  has 'findings/bugs.md (FINDINGS: 1)'
  has 'findings/ES.md (no FINDINGS line)'
  hasnt 'findings/DS.md ('       # control: a scan that found nothing
  hasnt 'findings/earlier.md ('  # control: written before this wave started
fi
touch -d '2 hours ago' "$p/.wave/ac.md"
ck "$p"
if saved "$p"; then
  hasnt 'real-data, packaging'   # control: left over from an earlier wave
  has '- subjects: no Subjects: line of this wave in .wave/ac.md'
fi

# ---- b. where the file goes -------------------------------------------------
leg="session in a subfolder"
p="$(proj)"; with_state "$p" state/full-red-done.json
mkdir -p "$p/src/deep"
ck "$p/src/deep"
if saved "$p"; then has 'hook enforcement layer'; fi
[ ! -e "$p/src/deep/.wave" ] || fail "a .wave folder was made in the subfolder"

leg="subfolder, no wave"
p="$(proj)"; mkdir -p "$p/src"
ck "$p/src"
saved "$p"
[ ! -e "$p/src/.wave" ] || fail "a .wave folder was made in the subfolder"

leg="project folder named by the client"
p="$(proj)"; other="$(proj)"
export CLAUDE_PROJECT_DIR="$p"
ck "$other"
unset CLAUDE_PROJECT_DIR
saved "$p"
[ ! -e "$other/.wave" ] || fail "the current folder got a .wave folder although the client named the project"

leg="not version controlled"
d="$tmp/plain folder"; mkdir -p "$d"
export GIT_CEILING_DIRECTORIES="$tmp"
ck "$d"
unset GIT_CEILING_DIRECTORIES
if saved "$d"; then
  hasnt '- git:'
  has "project folder: $(realpath "$d")"
fi
[ ! -e "$d/.git" ] || fail "a .git folder was made in a folder that had none"

leg="linked work tree"
p="$(proj)"
git -C "$p" worktree add -q "$tmp/linked" -b linked 2>/dev/null || fail "could not make the work tree"
ck "$tmp/linked"
saved "$tmp/linked"
[ "$(excluded "$p/.git/info/exclude")" = 1 ] || fail ".wave/ is not in the exclude file the work tree reads"
[ -z "$(git -C "$tmp/linked" status --porcelain)" ] || fail "the checkpoint shows as a change in the work tree"

# ---- c. the exclude entry ---------------------------------------------------
leg="exclude entry, last line without a line end"
p="$(proj)"; mkdir -p "$p/.git/info"
printf 'first\nkept-pattern' > "$p/.git/info/exclude"
ck "$p"
saved "$p"
command grep -qxF 'kept-pattern' "$p/.git/info/exclude" || fail "the last line of the exclude file was changed: $(tr '\n' '|' < "$p/.git/info/exclude")"
[ "$(excluded "$p/.git/info/exclude")" = 1 ] || fail ".wave/ does not stand on a line of its own: $(tr '\n' '|' < "$p/.git/info/exclude")"
ck "$p"
saved "$p"
[ "$(excluded "$p/.git/info/exclude")" = 1 ] || fail "a second call wrote the entry again"

leg="exclude file that cannot be written"
p="$(proj)"; mkdir -p "$p/.git/info"
printf 'kept\n' > "$p/.git/info/exclude"; chmod 0444 "$p/.git/info/exclude"
ck "$p"
saved "$p"
case "$OUT" in
  *'add that line by hand'*) : ;;
  *) fail "nothing says that .wave/ has to be added by hand: $(said)" ;;
esac
chmod 0644 "$p/.git/info/exclude"

# ---- d. nothing is overwritten ----------------------------------------------
# a clock that stands still: every call falls in the same second
clock="$tmp/clock"; mkdir -p "$clock"
realdate="$(command -v date)"
cat > "$clock/date" <<EOF
#!/usr/bin/env bash
for a in "\$@"; do
  case "\$a" in +%Y-%m-%dT%H:%M:%SZ) printf '2026-01-02T03:04:05Z\n'; exit 0 ;; esac
done
exec "$realdate" "\$@"
EOF
chmod +x "$clock/date"
oldpath="$PATH"

leg="same second"
p="$(proj)"; with_state "$p" state/full-red-done.json
mkdir -p "$p/.wave/checkpoints"
printf 'from a compaction\n' > "$p/.wave/checkpoints/2026-01-02T03:04:05Z-precompact.md"
PATH="$clock:$oldpath"
ck "$p"
saved "$p"
[ "${FILE##*/}" = '2026-01-02T03:04:05Z.md' ] || fail "first file of the second: ${FILE##*/}"
first="$FILE"
[ -z "$first" ] || printf 'the session filled this in\n' >> "$first"
sum="$(cat "$p"/.wave/checkpoints/* 2>/dev/null | sha256sum)"
ck "$p"
saved "$p"
[ "${FILE##*/}" = '2026-01-02T03:04:05Z-2.md' ] || fail "second file of the second: ${FILE##*/}"
second="$FILE"
ck "$p"
saved "$p"
[ "${FILE##*/}" = '2026-01-02T03:04:05Z-3.md' ] || fail "third file of the second: ${FILE##*/}"
PATH="$oldpath"
[ -z "$first" ] || { rm -f -- "$second" "$FILE"; [ "$(cat "$p"/.wave/checkpoints/* | sha256sum)" = "$sum" ] \
  || fail "an earlier checkpoint was changed"; }

leg="six calls at once"
p="$(proj)"
pids=()
for i in 1 2 3 4 5 6; do
  ( cd "$p" && PATH="$clock:$oldpath" timeout 60 bash "$script" </dev/null >"$tmp/par.$i" 2>&1 ) &
  pids+=("$!")
done
for pid in "${pids[@]}"; do wait "$pid" || fail "one of the calls failed"; done
[ "$(nfiles "$p/.wave/checkpoints")" = 6 ] || fail "want 6 files, got $(nfiles "$p/.wave/checkpoints")"
[ "$(tail -qn 1 "$tmp"/par.* 2>/dev/null | command grep '^CHECKPOINT: ' | sort -u | wc -l | tr -d ' ')" = 6 ] \
  || fail "the six calls do not name six different files"

leg="links planted under the file name"
p="$(proj)"; mkdir -p "$p/.wave/checkpoints"
printf 'outside\n' > "$tmp/outside-file"
ln -s "$tmp/outside-file" "$p/.wave/checkpoints/2026-01-02T03:04:05Z.md"
ln -s "$tmp/outside-new" "$p/.wave/checkpoints/2026-01-02T03:04:05Z-2.md"
PATH="$clock:$oldpath"
ck "$p"
PATH="$oldpath"
saved "$p"
[ "${FILE##*/}" = '2026-01-02T03:04:05Z-3.md' ] || fail "want the third name, got ${FILE##*/}"
[ "$(cat "$tmp/outside-file")" = outside ] || fail "the script wrote through a link"
[ ! -e "$tmp/outside-new" ] || fail "the script made a file outside the project through a link"

# ---- e. refusals ------------------------------------------------------------
[ "$(id -u)" != 0 ] || { leg="setup"; fail "run as a user who is not root: the folders below must refuse a write"; }

leg="checkpoints folder that cannot be written"
p="$(proj)"; with_state "$p" state/full-red-done.json
mkdir -p "$p/.wave/checkpoints"; chmod 0555 "$p/.wave/checkpoints"
ck "$p"
refused 'write' 'writable'
case "$OUT" in
  *'hook enforcement layer'*) : ;;
  *) fail "the facts are not printed when nothing could be saved" ;;
esac
[ "$(nfiles "$p/.wave/checkpoints")" = 0 ] || fail "a file was made"
render_refused "$p"
chmod 0755 "$p/.wave/checkpoints"
ck "$p"; saved "$p"            # control: the same project, writable again

leg="project folder that cannot be written"
p="$(proj)"; chmod 0555 "$p"
ck "$p"
refused 'cannot make' 'writable'
render_refused "$p"
chmod 0755 "$p"
[ ! -e "$p/.wave" ] || fail ".wave exists in a folder that cannot be written"

leg="the .wave folder leads outside the project"
p="$(proj)"; out="$tmp/out-wave"; mkdir -p "$out"
ln -s "$out" "$p/.wave"
ck "$p"
refused 'outside the project' 'real folder'
render_refused "$p"
[ -z "$(ls -A "$out")" ] || fail "something was made outside the project: $(ls -A "$out")"

leg="the checkpoints folder is a link"
p="$(proj)"; out="$tmp/out-checkpoints"; mkdir -p "$out" "$p/.wave"
ln -s "$out" "$p/.wave/checkpoints"
ck "$p"
refused 'link' 'real folder'
render_refused "$p"
[ -z "$(ls -A "$out")" ] || fail "something was made through the link: $(ls -A "$out")"

leg="the checkpoints folder is a link inside the project"
p="$(proj)"; mkdir -p "$p/elsewhere" "$p/.wave"
ln -s "$p/elsewhere" "$p/.wave/checkpoints"
ck "$p"
refused 'link' 'real folder'
[ -z "$(ls -A "$p/elsewhere")" ] || fail "something was written through the link"
rm "$p/.wave/checkpoints"
ck "$p"; saved "$p"            # control: a real folder in its place

for tool in jq flock; do
  leg="$tool is missing"
  shim="$tmp/shim-$tool"; mkdir -p "$shim"
  ln -s /usr/bin/* "$shim/" 2>/dev/null
  ln -s /bin/* "$shim/" 2>/dev/null
  rm -f "$shim/$tool"
  p="$(proj)"
  PATH="$shim"
  ck "$p"
  refused "$tool" 'install'
  [ ! -e "$p/.wave" ] || fail "something was made although $tool is missing"
  render_refused "$p"
  PATH="$oldpath"
  ck "$p"; saved "$p"          # control: the same project with the tool
done

# ---- f. free text arrives unchanged and is not evaluated --------------------
leg="free text in the goal"
p="$tmp/pro ject's \$(touch $tmp/ran-path) dir"
mkdir -p "$tmp" && mkdir "$p" 2>/dev/null || p="$tmp/pro ject's dir"
mkdir -p "$p"; git -C "$p" init -q
WV_PROJECT="$p"; seed_state state/full-red-done.json
feature="say \"hello\" and 'bye' \$(touch $tmp/ran-dollar) \`touch $tmp/ran-backtick\`
# a line that starts with a hash
npm test; make sure && sleep 900 | cat > $tmp/ran-redirect
100% of %s and a \\n that stays two characters
CHECKPOINT: /nowhere"
jq --arg f "$feature" '.feature = $f' "$p/.wave/state.json" > "$tmp/s" && cp "$tmp/s" "$p/.wave/state.json"
ck "$p" "\$(touch $tmp/ran-argument)" "; touch $tmp/ran-argument2"
if saved "$p"; then
  case "$(cat "$FILE")" in
    *"goal: $feature"*) : ;;
    *) fail "the goal did not arrive unchanged: $(sed -n '/^## 1/,/^## 2/p' "$FILE")" ;;
  esac
  [ -z "$(find "$tmp" -maxdepth 1 -name 'ran-*')" ] || fail "text was evaluated: $(find "$tmp" -maxdepth 1 -name 'ran-*')"
fi
chmod 0555 "$p/.wave/checkpoints" 2>/dev/null
ck "$p"
case "$LAST" in
  'NOT SAVED: '*) : ;;
  *) fail "a goal line that looks like a result must not be the last line: $(said)" ;;
esac
chmod 0755 "$p/.wave/checkpoints" 2>/dev/null

# ---- g. the command text ----------------------------------------------------
# The plugin stands in a folder with a space in its path, as it may for a user.
leg="command: its calls run"
plug="$tmp/plug in"; mkdir -p "$plug"
cp -R "$WV_REPO_ROOT/scripts" "$WV_REPO_ROOT/hooks" "$plug/"
# the client puts the plugin folder in place of the variable, as text
var='${CLAUDE_PLUGIN_ROOT}'
render_line="$(command grep -m1 '^!`.*wave-checkpoint\.sh' "$cmdmd")"
render_line="${render_line#'!`'}"; render_line="${render_line%'`'}"
fallback="$(awk '/^```/ {f = !f; next} f && /wave-checkpoint\.sh/ {print; exit}' "$cmdmd")"
entries="$(command grep -m1 '^allowed-tools:' "$cmdmd" | sed -E "s/^allowed-tools: *['\"]?//; s/['\"]? *\$//; s/\), */)\n/g")"
covered() {
  # covered <call as it stands in the command text>
  local e prefix
  while IFS= read -r e; do
    case "$e" in 'Bash('*':*)') : ;; *) continue ;; esac
    prefix="${e#'Bash('}"; prefix="${prefix%':*)'}"
    case "$1" in "$prefix"|"$prefix "*) return 0 ;; esac
  done <<< "$entries"
  return 1
}
for kind in render fallback; do
  call="$fallback"; [ "$kind" = fallback ] || call="$render_line"
  if [ -z "$call" ]; then fail "the command text holds no $kind call of wave-checkpoint.sh"; continue; fi
  covered "$call" || fail "the $kind call is not covered by the pre-approved list: $call"
  p="$(proj)"
  out="$(cd "$p" && timeout 60 bash -c "${call//"$var"/"$plug"}" </dev/null 2>&1)"
  ec=$?
  case "$ec:$(printf '%s\n' "$out" | tail -n 1)" in
    "0:CHECKPOINT: $(realpath "$p")/.wave/checkpoints/"*) : ;;
    *) fail "the $kind call did not save a checkpoint (exit $ec): $(printf '%s\n' "$out" | tail -n 1)" ;;
  esac
done

leg="command and script name the same six parts"
p="$(proj)"
ck "$p"
printed="$(printf '%s\n' "$OUT" | sed -n 's/^(not filled in by the session: \(.*\))$/\1/p' | sort | tr '\n' ' ')"
[ "$printed" = 'evidence goal lessons phase questions resume ' ] \
  || fail "the parts left to the session in a project without a wave are: '$printed'"
command grep -qF '(not filled in by the session:' "$cmdmd" || fail "the command does not say which lines to replace"
items="$(sed -n -E 's/^([1-6])\. (\*\*)?([A-Z][A-Za-z ]*[a-z])(\*\*)?.*/\1. \3/p' "$cmdmd" | tr '\n' '|')"
heads="$(printf '%s\n' "$OUT" | sed -n -E 's/^## ([1-6]\. )/\1/p' | tr '\n' '|')"
[ -n "$heads" ] && [ "$items" = "$heads" ] \
  || fail "the command's list and the file's headings differ: command '$items' file '$heads'"

# ---- h. agents without a recorded stop ---------------------------------------
# Only the stop event ends an entry, so an entry without it may belong to an
# agent that was stopped by hand: the file must not call it running.
with_agents() {
  # with_agents <folder> <JSON of the active list>
  with_state "$1" state/full-red-done.json
  jq --argjson a "$2" '.active = $a' "$1/.wave/state.json" > "$tmp/s" && cp "$tmp/s" "$1/.wave/state.json"
}
running_line() { if command grep -q '^- running:' "$FILE" 2>/dev/null; then fail "a line says running: $(command grep -m1 '^- running:' "$FILE")"; fi; }
no_stop='- no stop recorded: AC reviewer agent-a1 (still running, stopped by hand, or died)'

leg="launched agent, no stop recorded"
p="$(proj)"; with_agents "$p" '{"agent-a1":{"phase":"AC","role":"reviewer","status":"launched"}}'
ck "$p"
if saved "$p"; then
  command grep -qxF -- "$no_stop" "$FILE" || fail "the file does not hold the line: $no_stop"
  running_line
fi

leg="stopped agent (control of: launched agent)"
p="$(proj)"; with_agents "$p" '{"agent-a1":{"phase":"AC","role":"reviewer","status":"stopped"}}'
ck "$p"
if saved "$p"; then
  hasnt 'no stop recorded'
  hasnt 'agent-a1'
  running_line
fi

leg="entry without a phase"
p="$(proj)"; with_agents "$p" '{"agent-a2":{"long_return":true,"blocked":["W-LONG-RETURN"]}}'
ck "$p"
if saved "$p"; then
  has '- TDE-RED: done'   # control: the part is there
  hasnt 'agent-a2'
  hasnt 'null null'
  hasnt 'no stop recorded'
  running_line
fi

printf 'RAN scripts/wave-checkpoint.sh %s decision=%s\n' "$name" "$([ "$rc" = 0 ] && echo allow || echo deny)" >> "$log"
exit $rc
