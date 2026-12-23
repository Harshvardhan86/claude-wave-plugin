#!/usr/bin/env bash
# tests/cases/agent-paste-lessons-copy.sh -- the paste gate of
# scripts/hooks/pre-agent.sh does not search .wave/lesson-catalogue/, and still
# searches everything else below .wave/.
#
#   1. a brief that holds 4,200 bytes of a copied topic file is not refused
#   2. the same bytes in any other file below .wave/ are refused (W-PASTE), also
#      when the copy holds them too and also in folders with a similar name
#   3. both hold in a project whose path holds a square bracket or a space
#   4. a changed copy of the hook without the exception refuses brief 1 (N72)
#   5. a changed copy that leaves out every path with "lesson" in it lets a
#      block of another file pass (N80), and one that compares the whole path
#      refuses brief 1 in a project whose path holds a square bracket (N86)
#   6. only the copy directly below .wave/ is left out: the same bytes in a
#      folder of that name deeper below .wave/ are refused, while a file directly
#      in the copy and one in its topics/ pass, also in a project whose path
#      holds a square bracket and a space
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"

name="${WV_CASE_NAME:-$(basename "$0" .sh)}"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }
printf 'RAN pre-agent.sh %s decision=deny\n' "$name" >> "$log"

unset CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT

HOOK="$WV_REPO_ROOT/scripts/hooks/pre-agent.sh"
[ -f "$HOOK" ] || { fail "scripts/hooks/pre-agent.sh is missing"; exit 1; }

WORK="$(mktemp -d "$WV_RUN_TMP/$name.XXXXXX")"
wv_on_exit '[ "${WV_KEEP_TMP:-}" = "1" ] || rm -rf "$WORK"'

# An invented topic file, well above 4,000 bytes.
TOPIC="$WORK/topic.md"
{
  printf '# sample\nQuestion: Does the wave draw a sample shape?\n\n'
  i=1
  while [ "$i" -le 40 ]; do
    printf '### L-%04d should When sample shape number %d is drawn on the sample page\n' "$i" "$i"
    printf -- '- Check: Draw shape %d once more and compare both drawings side by side.\n' "$i"
    printf -- '- Why: One drawing alone does not show that shape %d stays the same.\n\n' "$i"
    i=$((i + 1))
  done
} > "$TOPIC"
[ "$(wc -c < "$TOPIC")" -ge 4200 ] || { fail "test error: the sample topic is under 4,200 bytes"; exit 1; }
BLOCK="$(head -c 4200 "$TOPIC")"
PROMPT="Context follows.
$BLOCK
End of the context. Write the criteria."

stdin_for() { # stdin_for <prompt> <file>
  jq -n --arg p "$1" '{
    session_id: "sample-session", transcript_path: "transcript.jsonl", cwd: ".",
    hook_event_name: "PreToolUse", tool_name: "Agent", tool_use_id: "toolu_sample",
    permission_mode: "default",
    tool_input: {description: "[W:1 P:AC R:lead] write the ACs", prompt: $p,
                 subagent_type: "general-purpose", model: "opus"}
  }' > "$2"
}
stdin_for "$PROMPT" "$WORK/stdin.json"
# A brief with its lessons line filled in and nothing pasted, long enough for the
# gate to run.
LINES="Lessons, first reader: search .wave/lesson-catalogue/topics/sample.md and .wave/lessons.md for lines that start with \"### \".
$(i=1; while [ "$i" -le 90 ]; do printf 'Context line %d of the brief, written for this dispatch only.\n' "$i"; i=$((i + 1)); done)"
[ "${#LINES}" -ge 4000 ] || fail "test error: the filled-in brief is under 4,000 bytes"
stdin_for "$LINES" "$WORK/lines.json"
STDIN="$WORK/stdin.json"

P=""
newproj() { # newproj <folder name> -> a project with an active wave in P
  P="$WORK/$1"
  WV_PROJECT="$(mkproj)"
  mv "$WV_PROJECT" "$P" || { fail "could not make the project $1"; return 1; }
  WV_PROJECT="$P"
  seed_state state/valid-full.json || { fail "could not seed the state"; return 1; }
}
put() { # put <path below the project>
  mkdir -p "$P/$(dirname "$1")"
  cp "$TOPIC" "$P/$1"
}

OUT=""; RC=0; ERR=""
run() { # run <hook script>
  OUT="$(cd "$P" && env "WV_NOW=$WV_PINNED_NOW" bash "$1" < "$STDIN" 2>"$WORK/err")"
  RC=$?
  ERR="$(cat "$WORK/err")"
}
denied() { printf '%s' "$OUT" | jq -e '.hookSpecificOutput.permissionDecision == "deny"' >/dev/null 2>&1; }
reason() { printf '%s' "$OUT" | jq -r '.hookSpecificOutput.permissionDecisionReason // empty' 2>/dev/null; }

expect_allowed() { # expect_allowed <hook> <label>
  run "$1"
  [ "$RC" = 0 ] || { fail "$2: the hook ended with $RC: $ERR"; return 1; }
  if denied; then fail "$2: refused, want not refused: $(reason)"; return 1; fi
  return 0
}
expect_refused() { # expect_refused <hook> <label> <file the reason must name>
  run "$1"
  [ "$RC" = 0 ] || { fail "$2: the hook ended with $RC: $ERR"; return 1; }
  denied || { fail "$2: not refused, want W-PASTE naming $3; output: '$OUT' $ERR"; return 1; }
  case "$(reason)" in
    '[W-PASTE] '*"4200-character block"*"$3"*) return 0 ;;
    *) fail "$2: want W-PASTE for a 4200-character block of $3, got: $(reason)"; return 1 ;;
  esac
}

COPY_FILE=.wave/lesson-catalogue/topics/sample.md

for folder in plain 'square [1] bracket' 'with a space'; do
  # Without any file the brief passes: the refusals below come from the file.
  newproj "$folder" || continue
  expect_allowed "$HOOK" "$folder: no file holds the block"
  put "$COPY_FILE"
  put .wave/lesson-catalogue/project-lessons-template.md
  : > "$P/.wave/lesson-catalogue/COPY"
  expect_allowed "$HOOK" "$folder: a brief with 4,200 bytes of a copied topic file"
  STDIN="$WORK/lines.json"
  expect_allowed "$HOOK" "$folder: a brief with its lessons line filled in"
  STDIN="$WORK/stdin.json"
  # Sorted after the copy, so the walk must go on past the folder it leaves out.
  put .wave/zz-notes.md
  expect_refused "$HOOK" "$folder: the same bytes in another file while the copy holds them too" .wave/zz-notes.md
done

# Every other place below .wave/ is still searched, similar names included.
n=0
for other in .wave/ac.md .wave/lessons.md .wave/reports/AC-lessons.md .wave/topics/sample.md \
  .wave/lesson-catalogue-notes/sample.md .wave/lesson-catalogue-notes.md \
  .wave/archive/1-lesson-catalogue/sample.md .wave/old-lesson-catalogue/sample.md; do
  n=$((n + 1))
  newproj "other-$n" || continue
  put "$other"
  expect_refused "$HOOK" "the block in $other" "$other"
done

# ---- the exception itself, and a copy of the hook without it ---------------

ANCHOR='-name lesson-catalogue -prune'
gate="$(awk '/^wv_paste_gate\(\) \{/ {on=1} on {print} on && /^}/ {exit}' "$HOOK")"
[ -n "$gate" ] || fail "scripts/hooks/pre-agent.sh has no function wv_paste_gate"

# The plugin folder of the changed copy: the real scripts and hooks.
PLUG="$WORK/plugin"
mkdir -p "$PLUG"
cp -a "$WV_REPO_ROOT/scripts" "$WV_REPO_ROOT/hooks" "$PLUG/"
CHANGED="$PLUG/scripts/hooks/pre-agent.sh"

newproj changed
# Unedited, the scratch plugin folder runs the gate as the real one does.
put .wave/ac.md
expect_refused "$CHANGED" "the scratch plugin folder runs the gate" .wave/ac.md
rm -f "$P/.wave/ac.md"
put "$COPY_FILE"

# spoil <new words>: the scratch hook with the anchor replaced, proven changed.
spoil() {
  cp "$HOOK" "$CHANGED"
  sed -i "s|$ANCHOR|$1|" "$CHANGED"
  if cmp -s "$HOOK" "$CHANGED"; then fail "not planted: the changed copy of the hook equals the real one ($1)"; return 1; fi
  bash -n "$CHANGED" || { fail "test error: the changed copy does not parse ($1)"; return 1; }
}

case "$gate" in
  *"$ANCHOR"*)
    # N72: only the name is replaced, so the walk stays a valid command and
    # leaves out nothing.
    if spoil '-name no-folder-has-this-name -prune' && expect_allowed "$HOOK" 'the real hook, beside the changed copy'; then
      expect_refused "$CHANGED" 'N72: the hook without the exception must refuse a brief from the copy' "$COPY_FILE"
    fi
    # N80 and N86 must behave unlike the real hook, or the legs above could not
    # tell them from it.
    # The pattern is held below .wave/: the scratch folder of this case has
    # "lesson" in its own name, and a hook that searches nothing would prove
    # nothing.
    if spoil '-path "*/.wave/*lesson*" -prune' && newproj n80; then
      put .wave/ac.md
      if expect_refused "$CHANGED" 'N80: the changed copy still searches a path without lesson in it' .wave/ac.md; then
        rm -f "$P/.wave/ac.md"
        put .wave/lessons.md
        expect_refused "$HOOK" 'N80: the real hook refuses the project lessons file' .wave/lessons.md \
          && expect_allowed "$CHANGED" 'N80: a hook that leaves out every path with lesson in it must let the project lessons file pass, unlike the real one'
      fi
    fi
    if spoil '-path "$WV_WAVE_DIR/lesson-catalogue" -prune' && newproj 'n86 [1]'; then
      put "$COPY_FILE"
      if expect_allowed "$HOOK" 'N86: the real hook, path with a square bracket'; then
        run "$CHANGED"
        denied || fail 'N86: a hook that compares the whole path behaves like the real one with a square bracket in the path'
      fi
    fi
    ;;
  *) fail "scripts/hooks/pre-agent.sh: wv_paste_gate does not hold the words '$ANCHOR'" ;;
esac

# ---- only the copy directly below the wave folder is left out ---------------

# A folder of the same name deeper below .wave/ is not the copy.
for folder in deep 'deep [2] with space'; do
  newproj "$folder" || continue
  expect_allowed "$HOOK" "$folder: no file holds the block"
  for copy in .wave/lesson-catalogue/sample.md "$COPY_FILE"; do
    put "$copy"
    expect_allowed "$HOOK" "$folder: the block in $copy of the copy"
    rm -f "$P/$copy"
  done
  # The copy keeps the block while the deeper folders are tried.
  put .wave/lesson-catalogue/sample.md
  put "$COPY_FILE"
  for other in .wave/reports/lesson-catalogue/sample.md .wave/findings/lesson-catalogue/sample.md; do
    put "$other"
    expect_refused "$HOOK" "$folder: the block in $other, a folder of that name deeper below the wave folder" "$other"
    rm -f "$P/$other"
  done
  expect_allowed "$HOOK" "$folder: the deeper files removed again, only the copy holds the block"
done

exit $rc
