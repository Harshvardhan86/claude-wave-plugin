#!/usr/bin/env bash
# tests/cases/init-project-lessons-kept.sh -- what survives the end of a wave
# and the start of the next.
#
#   Closing a wave and starting the next leaves the project lessons file byte
#   for byte unchanged (.wave/lessons.md and docs/wave-lessons.md), and a
#   refused start changes nothing in it. Closing a wave leaves the copy of the
#   catalogue, the brief file, the saved blocks and .wave/cl.md as they are,
#   and the next start leaves .wave/cl.md alone.
#
# The real scripts run from a small stand-in plugin tree. Every planted fault
# is a wrapper with the same command line that calls the real script and then
# spoils one thing; it must change the outcome and must be caught.
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"
# shellcheck source=tests/lib/lessons.sh
source "$(dirname "$0")/../lib/lessons.sh"

name="$(basename "$0" .sh)"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }

work="$(mktemp -d "$WV_RUN_TMP/$name.XXXXXX")" || { fail "no scratch folder"; exit 1; }
wv_on_exit '[ "${WV_KEEP_TMP:-}" = "1" ] || rm -rf "$work"'

# No git setting and no variable of the user or of the machine reaches a start.
GIT_CONFIG_GLOBAL="$work/gitconfig"
: > "$GIT_CONFIG_GLOBAL"
GIT_CONFIG_NOSYSTEM=1
export GIT_CONFIG_GLOBAL GIT_CONFIG_NOSYSTEM
unset GIT_DIR GIT_WORK_TREE CLAUDE_PROJECT_DIR WV_LOCK_TIMEOUT_OVERRIDE

fixture="$WV_TESTS_DIR/fixtures/state/full-all-done.json"

# ---- the stand-in plugin ------------------------------------------------
stand="$work/plugin"
mkdir -p "$stand/scripts" "$stand/hooks" "$stand/.claude-plugin" "$stand/framework/lessons/topics"
cp -R "$WV_REPO_ROOT/scripts/." "$stand/scripts/" || fail "could not copy scripts/"
cp -R "$WV_REPO_ROOT/hooks/." "$stand/hooks/" || fail "could not copy hooks/"
cp "$WV_REPO_ROOT/.claude-plugin/plugin.json" "$stand/.claude-plugin/" || fail "could not copy the manifest"
cat="$stand/framework/lessons"
printf '# shell\n\n### L-0001 Quote every expansion\n' > "$cat/topics/shell.md"
printf 'shell\tDoes the task edit a script?\n' > "$cat/topics.tsv"
printf 'L-0003\tmerged into L-0001\n' > "$cat/retired.tsv"
printf '# Project lessons\nNext id: P-0001\n' > "$cat/project-lessons-template.md"

# ---- helpers --------------------------------------------------------------
TREE="$stand"
PROB="$work/problems"
OUT="$work/outcome"
P=""
START_RC=0
START_ERR=""

bad() { printf '%s %s\n' "$1" "$2" >> "$PROB"; }

newproj() {
  P="$(mktemp -d "$work/proj.XXXXXX")"
  git -C "$P" init -q
  git -C "$P" config user.email "wave-test@example.invalid"
  git -C "$P" config user.name "Wave Test Harness"
  : > "$P/README.md"
  git -C "$P" add README.md
  git -C "$P" commit -q -m init || bad SETUP "could not make the first commit of a new project"
}

start() {
  # start <wave id> <extra arguments...> in $P with the scripts of $TREE.
  local id="$1"; shift
  local errf="$work/start.err"
  ( cd "$P" && env -u CLAUDE_PROJECT_DIR bash "$TREE/scripts/wave-init.sh" --wave "$id" --feature sample "$@" \
      > /dev/null 2> "$errf" )
  START_RC=$?
  START_ERR="$(cat "$errf")"
  printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$START_RC" >> "$log"
}

ok_start() {
  start "$@"
  [ "$START_RC" = "0" ] || bad SETUP "start of wave $1 ended $START_RC: $START_ERR"
  [ "$(jq -r '.wave + " " + .status' "$P/.wave/state.json" 2>/dev/null)" = "$1 active" ] \
    || bad SETUP "wave $1 is not active after its start"
}

close_wave() {
  # close_wave <hand|last-phase>
  if [ "$1" = "hand" ]; then
    ( cd "$P" && env -u CLAUDE_PROJECT_DIR bash "$TREE/scripts/wave-close.sh" > /dev/null 2>&1 )
  else
    jq --slurpfile f "$fixture" '.phases = $f[0].phases | .ui = $f[0].ui | .behaviour_change = $f[0].behaviour_change | .cr_enabled = $f[0].cr_enabled | .vocabulary = $f[0].vocabulary' \
      "$P/.wave/state.json" > "$work/state.tmp" && mv "$work/state.tmp" "$P/.wave/state.json"
    ( cd "$P" && env -u CLAUDE_PROJECT_DIR bash "$TREE/scripts/wave-close.sh" --if-complete > /dev/null 2>&1 )
  fi
  [ "$(jq -r .status "$P/.wave/state.json" 2>/dev/null)" = "closed" ] || bad SETUP "the wave did not close ($1)"
}

mark() {
  # mark <file> -- "absent", or a checksum of its bytes.
  if [ -f "$1" ]; then sha256sum < "$1" | cut -c1-16; else printf 'absent'; fi
}

lessons_marks() {
  # lessons_marks <project folder>
  printf 'own=%s shared=%s' "$(mark "$1/.wave/lessons.md")" "$(mark "$1/docs/wave-lessons.md")"
}

write_lessons() {
  # write_lessons <absent|untouched|filled|both>
  mkdir -p "$P/.wave" "$P/docs"
  case "$1" in
    absent) : ;;
    untouched) cp "$TREE/framework/lessons/project-lessons-template.md" "$P/.wave/lessons.md" ;;
    filled) printf '# Project lessons\nNext id: P-0002\n\n### P-0001 A miss of this project, no final newline' > "$P/.wave/lessons.md" ;;
    both)
      printf '# Project lessons\nNext id: P-0002\n\n### P-0001 Private entry\n' > "$P/.wave/lessons.md"
      printf '# Project lessons\nNext id: P-0003\n\n### P-0002 Shared entry\n' > "$P/docs/wave-lessons.md" ;;
  esac
}

same_lessons() {
  # same_lessons <label> <before> <folder>
  local now; now="$(lessons_marks "$3")"
  [ "$2" = "$now" ] || bad KEPT "$1: the project lessons file changed ($2 -> $now)"
  printf '%s %s\n' "$1" "$now" >> "$OUT"
}

# ---- the project lessons file ----------------------------------------------
sc_kept() {
  local spec state how before
  for spec in absent:hand untouched:last-phase filled:force both:hand both:last-phase; do
    state="${spec%%:*}"; how="${spec#*:}"
    newproj
    ok_start 1 --mode full
    write_lessons "$state"
    before="$(lessons_marks "$P")"
    if [ "$how" = "force" ]; then
      ok_start 2 --mode full --force
    else
      close_wave "$how"
      same_lessons "$state, closed by $how" "$before" "$P"
      ok_start 2 --mode full
    fi
    same_lessons "$state, next wave after $how" "$before" "$P"
  done
}

sc_linked() {
  # a linked work tree: neither its own file nor the one of the main tree changes.
  local main wt before_main before_wt
  newproj
  main="$P"
  wt="$main-tree"
  git -C "$main" worktree add -q --detach "$wt" > /dev/null 2>&1 || { bad SETUP "could not add a linked work tree"; return; }
  mkdir -p "$main/.wave"
  printf '# Project lessons\nNext id: P-0002\n\n### P-0001 Entry of the main tree\n' > "$main/.wave/lessons.md"
  P="$wt"
  ok_start 1 --mode full
  printf '# Project lessons\nNext id: P-0005\n\n### P-0004 Entry of the linked tree\n' > "$wt/.wave/lessons.md"
  before_main="$(lessons_marks "$main")"
  before_wt="$(lessons_marks "$wt")"
  close_wave hand
  ok_start 2 --mode full
  same_lessons "linked work tree, own file" "$before_wt" "$wt"
  same_lessons "linked work tree, main file" "$before_main" "$main"
}

sc_refused() {
  local before label state
  for state in both untouched; do
    newproj
    ok_start 1 --mode full
    write_lessons "$state"
    before="$(lessons_marks "$P")"
    for label in active argument long-id broken-state; do
      case "$label" in
        active) start 2 --mode full ;;
        argument) start 2 --mode full --no-such-flag ;;
        long-id) start abcdefghijklmnopqrstuvwxy --mode full --force ;;
        broken-state) printf 'no json\n' > "$P/.wave/state.json"; start 2 --mode full --force ;;
      esac
      [ "$START_RC" != "0" ] || bad SETUP "refusal ($state, $label): the start was not refused"
      [ "$before" = "$(lessons_marks "$P")" ] \
        || bad REFUSED "$state, $label: a refused start changed the project lessons file"
      printf 'refused %s %s %s %s\n' "$state" "$label" "$START_RC" "$(lessons_marks "$P")" >> "$OUT"
    done
  done
}

# ---- what a close leaves in place -------------------------------------------
copy_mark() {
  local d="$P/.wave/lesson-catalogue" f
  if [ ! -d "$d" ]; then printf 'absent'; return; fi
  while IFS= read -r f; do
    printf '%s:%s;' "${f#"$d"/}" "$(mark "$f")"
  done < <(find "$d" -type f | LC_ALL=C sort)
}

blocks_mark() {
  printf '%s/%s' "$(mark "$P/.wave/reports/AC-lessons.md")" "$(mark "$P/.wave/reports/BC-lessons.md")"
}

require_prepared() {
  # The start of this wave has to have made the copy and the brief file.
  [ -f "$P/.wave/lesson-catalogue/topics/shell.md" ] \
    || bad MISSING-COPY "$1: missing .wave/lesson-catalogue/ (topics/shell.md) after the start"
  [ -f "$P/.wave/lessons-brief.md" ] \
    || bad MISSING-BRIEF "$1: missing file .wave/lessons-brief.md after the start"
}

leg() {
  # leg <label> <hand|last-phase> <with|none> <next wave id>
  local label="$1" how="$2" with="$3" next="$4" copy brief blocks cl v
  require_prepared "$label"
  rm -f "$P/.wave/reports/AC-lessons.md" "$P/.wave/reports/BC-lessons.md" "$P/.wave/cl.md"
  if [ "$with" = "with" ]; then
    printf 'LESSONS: %s first block\n' "$label" > "$P/.wave/reports/AC-lessons.md"
    printf 'LESSONS: %s second block\n' "$label" > "$P/.wave/reports/BC-lessons.md"
    printf 'CLEANUP %s\nMISSES: total=0 new=0 known=0 covered=0 single=0\n' "$label" > "$P/.wave/cl.md"
  fi
  copy="$(copy_mark)"; brief="$(mark "$P/.wave/lessons-brief.md")"
  blocks="$(blocks_mark)"; cl="$(mark "$P/.wave/cl.md")"
  close_wave "$how"
  v="$(copy_mark)";                       [ "$v" = "$copy" ]   || bad CLOSE-COPY "$label: closing changed .wave/lesson-catalogue/"
  printf '%s copy %s\n' "$label" "$v" >> "$OUT"
  v="$(mark "$P/.wave/lessons-brief.md")"; [ "$v" = "$brief" ]  || bad CLOSE-BRIEF "$label: closing changed .wave/lessons-brief.md"
  [ "$v" = "absent" ] || v="present"  # its bytes hold the path of the project
  printf '%s brief %s\n' "$label" "$v" >> "$OUT"
  v="$(blocks_mark)";                     [ "$v" = "$blocks" ] || bad CLOSE-BLOCKS "$label: closing changed the saved blocks in .wave/reports/"
  printf '%s blocks %s\n' "$label" "$v" >> "$OUT"
  v="$(mark "$P/.wave/cl.md")";           [ "$v" = "$cl" ]     || bad CLOSE-CL "$label: closing changed .wave/cl.md"
  printf '%s cl %s\n' "$label" "$v" >> "$OUT"
  ok_start "$next" --mode full
  v="$(mark "$P/.wave/cl.md")";           [ "$v" = "$cl" ]     || bad START-CL "$label: the next start changed .wave/cl.md"
  printf '%s cl-after-start %s\n' "$label" "$v" >> "$OUT"
}

sc_left() {
  newproj
  ok_start 1 --mode full
  leg "first wave" hand with 2
  leg "later wave with all of them" last-phase with 3
  leg "later wave with none" hand none 4
}

# ---- folders of the user that only look like temporary ones -------------------
sc_users() {
  local far f i
  local -a paths=() was=()
  newproj
  ok_start 1 --mode full
  far="$(mktemp -d "$work/far.XXXXXX")"
  printf 'kept elsewhere\n' > "$far/notes.md"
  # The second name has the very form of the script's own temporary folders.
  for f in mine a1B2c3; do
    mkdir -p "$P/.wave/.lesson-catalogue.$f"
    printf 'my own notes\n' > "$P/.wave/.lesson-catalogue.$f/notes.md"
  done
  # A copy of the catalogue that the user kept: it holds the file COPY.
  cp -R "$P/.wave/lesson-catalogue" "$P/.wave/.lesson-catalogue.bak" || bad SETUP "there is no copy to keep"
  printf 'a file of mine\n' > "$P/.wave/.lesson-catalogue.txt"
  ln -s "$far" "$P/.wave/.lesson-catalogue.link"
  for f in mine a1B2c3 bak txt link; do
    paths+=("$P/.wave/.lesson-catalogue.$f")
    was+=("$(lessons_tree_state "$P/.wave/.lesson-catalogue.$f")")
  done
  ok_start 2 --mode full --force
  for i in "${!paths[@]}"; do
    f="${paths[$i]##*/}"
    if [ "$(lessons_tree_state "${paths[$i]}")" = "${was[$i]}" ]; then
      printf '%s kept\n' "$f" >> "$OUT"
    else
      bad USERS "$f of the user is gone or changed after a start"
      printf '%s gone\n' "$f" >> "$OUT"
    fi
  done
  [ "$(cat "$far/notes.md" 2>/dev/null)" = "kept elsewhere" ] || bad USERS "the folder behind the link changed"
}

# ---- an empty file of the main work tree --------------------------------------
sc_empty() {
  local main wt said
  newproj
  main="$P"
  wt="$main-tree"
  git -C "$main" worktree add -q --detach "$wt" > /dev/null 2>&1 || { bad SETUP "could not add a linked work tree"; return; }
  mkdir -p "$main/.wave"
  : > "$main/.wave/lessons.md"
  P="$wt"
  ok_start 1 --mode full
  if [ -e "$wt/.wave/lessons.md" ]; then
    bad EMPTY "the empty file of the main work tree was copied: $(wc -c < "$wt/.wave/lessons.md" | tr -d ' ') bytes"
    printf 'copied\n' >> "$OUT"
  else
    printf 'not copied\n' >> "$OUT"
  fi
  # An empty file counts as none, so nothing went wrong and nothing is said.
  said="$(printf '%s\n' "$START_ERR" | command grep -F 'lessons.md')"
  [ -z "$said" ] || bad EMPTY "a line about the empty file: $said"
  if [ ! -f "$main/.wave/lessons.md" ] || [ -s "$main/.wave/lessons.md" ]; then
    bad EMPTY "the file of the main work tree changed"
  fi
}

# ---- saved blocks that cannot be archived -------------------------------------
fixed_date="$work/fixed-date"
mkdir -p "$fixed_date"
printf '#!/usr/bin/env bash\nexec %s "$@" -d @1000000000\n' "$(command -v date)" > "$fixed_date/date"
chmod +x "$fixed_date/date"

sc_blocks() {
  local what root target cause="" a b said want saved_path="$PATH"
  for what in unreadable-block target-is-a-folder; do
    newproj
    root="$(realpath "$P")"
    mkdir -p "$root/.wave/reports" "$root/.wave/archive"
    printf 'LESSONS: first block\n' > "$root/.wave/reports/AC-lessons.md"
    printf 'LESSONS: second block\n' > "$root/.wave/reports/BC-lessons.md"
    a="$(mark "$root/.wave/reports/AC-lessons.md")"
    b="$(mark "$root/.wave/reports/BC-lessons.md")"
    target="$root/.wave/archive/unknown-20010909T014640Z-lessons.md"
    if [ "$what" = "unreadable-block" ]; then
      chmod 000 "$root/.wave/reports/BC-lessons.md"
      if { : < "$root/.wave/reports/BC-lessons.md"; } 2>/dev/null; then
        bad SETUP "not judged: this user may read a file without permission"
        continue
      fi
    else
      mkdir "$target"
      cause="$target is not a regular file"
    fi
    PATH="$fixed_date:$PATH"
    ok_start 1 --mode full
    PATH="$saved_path"
    [ "$what" = "unreadable-block" ] && chmod u+rw "$root/.wave/reports/BC-lessons.md"
    if [ "$what" = "unreadable-block" ]; then
      # The block that cannot be read stays; the other one does not wait for it.
      [ "$(mark "$root/.wave/reports/BC-lessons.md")" = "$b" ] \
        || bad SAID "$what: a saved block that was not archived is gone or changed"
      command grep -q -F 'LESSONS: first block' "$target" 2>/dev/null && [ ! -e "$root/.wave/reports/AC-lessons.md" ] \
        || bad SAID "$what: the block that can be read was not archived"
      want="wave-init.sh: $root/.wave/reports/BC-lessons.md cannot be read and was left where it is"
    else
      [ "$(mark "$root/.wave/reports/AC-lessons.md") $(mark "$root/.wave/reports/BC-lessons.md")" = "$a $b" ] \
        || bad SAID "$what: a saved block that was not archived is gone or changed"
      want="wave-init.sh: could not archive the saved blocks to $target: $cause; they stay in $root/.wave/reports"
    fi
    said="$(printf '%s\n' "$START_ERR" | command grep -E 'saved blocks|-lessons[.]md cannot be read')"
    [ "$said" = "$want" ] || bad SAID "$what: the line about the saved blocks reads '$said', want '$want'"
    printf '%s %s\n' "$what" "${said//"$root"/@P}" >> "$OUT"
  done
}

# ---- the real scripts ------------------------------------------------------
declare -A CLEAN=()
for sc in sc_kept sc_linked sc_refused sc_left sc_users sc_empty sc_blocks; do
  : > "$PROB"; : > "$OUT"
  "$sc"
  cp "$OUT" "$work/real-$sc.out"
  [ -s "$PROB" ] || CLEAN[$sc]=1
  while IFS= read -r line; do
    fail "real scripts: $line"
  done < "$PROB"
done

# ---- planted faults --------------------------------------------------------
plant_tree() {
  # plant_tree <id> <script name> ; the wrapper body on standard input.
  local d="$work/plant-$1" s="$2"
  rm -rf "$d"; cp -R "$stand" "$d" || return 1
  cp "$d/scripts/$s.sh" "$d/scripts/$s.real.sh" || return 1
  BODY="$(cat)" REAL="$s" lessons_plant "$d/scripts/$s.sh" <<'PY' || { fail "plant $1: not planted"; return 1; }
import os
import sys
head = '#!/usr/bin/env bash\nset -u\nreal="$(dirname "$0")/%s.real.sh"\n' % os.environ["REAL"]
with open(sys.argv[1], "w") as handle:
    handle.write(head + os.environ["BODY"] + "\n")
PY
  bash -n "$d/scripts/$s.sh" || { fail "plant $1: the wrapper does not parse"; return 1; }
}

judge() {
  # judge <id> <scenario> <tag>
  local id="$1" sc="$2" tag="$3"
  : > "$PROB"; : > "$OUT"; TREE="$work/plant-$id"; "$sc"
  TREE="$stand"
  if command grep -q '^SETUP ' "$PROB"; then
    fail "plant $id: the changed copy did not start and close a wave: $(command grep -m1 '^SETUP ' "$PROB")"
  elif cmp -s "$work/real-$sc.out" "$OUT"; then
    fail "plant $id: not planted -- the changed copy behaves like the real script (there is nothing for it to spoil)"
  elif ! command grep -q "^$tag " "$PROB"; then
    fail "plant $id: not caught by the $tag check"
  fi
}

plant_close() {
  # plant_close <id> <command run in the project after a successful close>
  plant_tree "$1" wave-close <<EOF
bash "\$real" "\$@"; rc=\$?
[ "\$rc" = "0" ] && $2
exit \$rc
EOF
}

plant_close K1 'rm -f .wave/lessons.md'
judge K1 sc_kept KEPT

plant_tree K2 wave-init <<'EOF'
bash "$real" "$@"; rc=$?
[ "$rc" = "0" ] && rm -f .wave/lessons.md
exit $rc
EOF
judge K2 sc_kept KEPT

plant_tree K3 wave-init <<'EOF'
bash "$real" "$@"; rc=$?
[ "$rc" != "0" ] && printf 'changed by a refused start\n' >> .wave/lessons.md
exit $rc
EOF
judge K3 sc_refused REFUSED

# only a file that is still the untouched template is lost on a refused start
plant_tree refused-untouched wave-init <<'EOF'
bash "$real" "$@"; rc=$?
[ "$rc" != "0" ] && cmp -s "$(dirname "$0")/../framework/lessons/project-lessons-template.md" .wave/lessons.md \
  && rm -f .wave/lessons.md
exit $rc
EOF
judge refused-untouched sc_refused REFUSED

plant_close N15 'rm -rf .wave/reports && mkdir .wave/reports'
judge N15 sc_left CLOSE-BLOCKS

plant_close N71 'rm -rf .wave/lesson-catalogue'
judge N71 sc_left CLOSE-COPY

plant_close brief-removed 'rm -f .wave/lessons-brief.md'
judge brief-removed sc_left CLOSE-BRIEF

plant_close cl-removed 'rm -f .wave/cl.md'
judge cl-removed sc_left CLOSE-CL

plant_tree cl-at-start wave-init <<'EOF'
bash "$real" "$@"; rc=$?
[ "$rc" = "0" ] && rm -f .wave/cl.md
exit $rc
EOF
judge cl-at-start sc_left START-CL

# The faults of the three later scenarios are judged only when the scenario is
# clean on the real scripts: before that, its tag shows up whatever is planted.
judge_clean() {
  if [ "${CLEAN[$2]:-0}" != "1" ]; then
    fail "plant $1: not judged, because $2 fails on the real scripts"
    return
  fi
  judge "$@"
}

plant_tree users-removed wave-init <<'EOF'
rm -rf .wave/.lesson-catalogue.*
exec bash "$real" "$@"
EOF
judge_clean users-removed sc_users USERS

plant_tree empty-copied wave-init <<'EOF'
bash "$real" "$@"; rc=$?
m="$(git worktree list --porcelain | sed -n '1s/^worktree //p')"
[ "$rc" = "0" ] && [ ! -e .wave/lessons.md ] && [ -f "$m/.wave/lessons.md" ] && cp "$m/.wave/lessons.md" .wave/lessons.md
exit $rc
EOF
judge_clean empty-copied sc_empty EMPTY

plant_tree blocks-silent wave-init <<'EOF'
exec bash "$real" "$@" 2>/dev/null
EOF
judge_clean blocks-silent sc_blocks SAID

printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$rc" >> "$log"
exit $rc
