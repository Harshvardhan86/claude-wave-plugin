#!/usr/bin/env bash
# tests/cases/init-374-wave-start-md.sh — AC-374.
#
# commands/wave-start.md is a slash-command prompt, not executable code, so
# this is a static content check: it parses --demo and --solo, its
# allowed-tools front-matter covers the wave-init.sh and wave-set.sh
# invocations, step 0 asks four scope questions (vocabulary and
# behaviour-change before wave-init.sh, as flags; ui and cr through
# wave-set.sh), and it states a one-line refusal when .wave/state.json is
# absent. Since 0.3.1 it also pins the behaviour-change question, which the
# command and framework/references/04-meta-orchestration.md (section 4.3) must
# word identically: a wave that answers a list of reported defects is a
# behaviour-changing wave.
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"

name="$(basename "$0" .sh)"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"

rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }

md="$WV_REPO_ROOT/commands/wave-start.md"
[ -f "$md" ] || { fail "$md does not exist"; printf 'RAN commands/wave-start.md %s exit=1\n' "$name" >> "$log"; exit 1; }

content="$(cat "$md")"

printf 'RAN commands/wave-start.md %s exit=0\n' "$name" >> "$log"

case "$content" in
  *'--demo'*) : ;;
  *) fail "wave-start.md does not mention --demo" ;;
esac
case "$content" in
  *'--solo'*) : ;;
  *) fail "wave-start.md does not mention --solo" ;;
esac

allowed_line="$(command grep -m1 '^allowed-tools:' "$md")"
case "$allowed_line" in
  *'wave-init.sh'*) : ;;
  *) fail "allowed-tools does not cover wave-init.sh: '$allowed_line'" ;;
esac
case "$allowed_line" in
  *'wave-set.sh'*) : ;;
  *) fail "allowed-tools does not cover wave-set.sh: '$allowed_line'" ;;
esac

case "$content" in
  *'Step 0'*) : ;;
  *) fail "wave-start.md has no Step 0 section" ;;
esac
for key in ui behaviour-change cr vocabulary; do
  case "$content" in
    *"wave-set.sh $key"*) : ;;
    *) fail "wave-start.md does not route the '$key' answer through wave-set.sh" ;;
  esac
done

# The two early flags are wave-init pairs (the leading -- is what distinguishes
# them from the wave-set.sh behaviour-change / vocabulary strings above).
for flag in --vocabulary --no-vocabulary --behaviour-change --no-behaviour-change; do
  case "$content" in
    *"$flag"*) : ;;
    *) fail "wave-start.md does not mention the wave-init flag '$flag'" ;;
  esac
done

vocab_q='Does this wave introduce a new kind of record, or a new value of an existing classification (a status, a category, a role), that a user will see?'
case "$content" in
  *"$vocab_q"*) : ;;
  *) fail "wave-start.md is missing the vocabulary question wording" ;;
esac

vocab_line="$(command grep -nF "$vocab_q" "$md" | head -1 | cut -d: -f1)"
init_line="$(command grep -nF 'wave-init.sh --wave' "$md" | head -1 | cut -d: -f1)"
if [ -z "$vocab_line" ]; then
  fail "could not find the vocabulary question line"
elif [ -z "$init_line" ]; then
  fail "could not find the wave-init.sh --wave invocation"
elif [ "$vocab_line" -ge "$init_line" ]; then
  fail "vocabulary question is on line $vocab_line, which is not before wave-init.sh on line $init_line"
fi

# 0.3.1: the behaviour-change question also covers a list of reported defects,
# in the command AND in the scope table of 04-meta-orchestration.md, and the two
# wordings are equal (one assertion compares them).
beh_q='Does this wave change existing system behaviour, or answer a list of reported defects?'
beh_note='(A list of defects is always yes: its Benefit AC says in the reporters'"'"' words what works again.)'
case "$content" in
  *"$beh_q"*) : ;;
  *) fail "wave-start.md is missing the behaviour-change question wording: $beh_q" ;;
esac
case "$content" in
  *"$beh_note"*) : ;;
  *) fail "wave-start.md is missing the defect-list note: $beh_note" ;;
esac
r04="$WV_REPO_ROOT/framework/references/04-meta-orchestration.md"
if [ ! -f "$r04" ]; then
  fail "$r04 does not exist"
else
  r04_cell="$(command grep -m1 -F '| `behaviour-change` |' "$r04" | awk -F'|' '{print $3}' | sed -E 's/^ +//; s/ +$//')"
  cmd_line="$(command grep -m1 -E '^- \*\*behaviour-change\*\*' "$md" | sed -E 's/^- \*\*behaviour-change\*\* *[—-] *//; s/ +$//')"
  [ -n "$r04_cell" ] || fail "04-meta-orchestration.md has no behaviour-change row in its scope table"
  [ -n "$cmd_line" ] || fail "wave-start.md has no '- **behaviour-change** — <question>' bullet"
  # The command bullet is written in lower case at its start; compare ignoring
  # the case of the first letter.
  a="$(printf '%s' "$r04_cell" | sed -E 's/^(.)/\L\1/')"
  b="$(printf '%s' "$cmd_line" | sed -E 's/^(.)/\L\1/')"
  if [ "$a" != "$b" ]; then
    fail "the behaviour-change question differs between the table and the command: table='$r04_cell' command='$cmd_line'"
  fi
  case "$r04_cell" in
    *"$beh_q"*) : ;;
    *) fail "04-meta-orchestration.md behaviour-change row does not carry the new wording" ;;
  esac
  case "$r04_cell" in
    *"$beh_note"*) : ;;
    *) fail "04-meta-orchestration.md behaviour-change row does not carry the defect-list note" ;;
  esac
fi
case "$content" in
  *'does this wave change existing system behaviour?'*) fail "wave-start.md still carries the old behaviour-change wording" ;;
esac

case "$content" in
  *'state.json'*'not present'*|*'not present'*'state.json'*|*'.wave/state.json'*absent*|*absent*'.wave/state.json'*) : ;;
  *) fail "wave-start.md does not state a refusal keyed on .wave/state.json being absent" ;;
esac
case "$content" in
  *'stop'*|*'Stop'*) : ;;
  *) fail "wave-start.md does not tell the orchestrator to stop on that refusal" ;;
esac

# The wave-init.sh block is copied and run as one command: every line but the
# last must end in a line continuation, and no line may carry a trailing
# comment (a `#` after the arguments swallows the continuation).
block="$(awk '/^```/ {if (inb) {if (hit) exit; inb = 0; buf = ""; next} inb = 1; next}
              inb {buf = buf $0 "\n"; if ($0 ~ /wave-init\.sh --wave/) hit = 1}
              END {}
              inb && hit {last = buf} END {printf "%s", last}' "$md")"
[ -n "$block" ] || fail "could not find the fenced wave-init.sh block"
nlines="$(printf '%s' "$block" | awk 'NF' | wc -l)"
bad="$(printf '%s' "$block" | awk -v n="$nlines" 'NF { i++; if (i < n && $0 !~ / \\$/) print i": "$0; if ($0 ~ /[^\\] +#/) print i": comment: "$0 }')"
[ -z "$bad" ] || fail "the wave-init.sh block is not one copyable command: $bad"

# The cr question asks about the gate cr_enabled controls: the [CR] Code Review
# row (hooks/phases.tsv), not a change request.
cr_line="$(command grep -m1 -E '^- \*\*cr\*\*' "$md")"
case "$cr_line" in
  *'Code Review'*) : ;;
  *) fail "the cr question must ask about the Code Review gate: '$cr_line'" ;;
esac
case "$cr_line" in
  *'Change Request'*) fail "the cr question still asks about a Change Request: '$cr_line'" ;;
esac

# The start of a wave needs no permission decision. The pre-approved list covers
# both scripts with and without "bash " in front, and holds nothing else.
entries="$(printf '%s\n' "$allowed_line" | sed -E 's/^allowed-tools: *"?//; s/"? *$//; s/\), */)\n/g')"
for script in wave-init.sh wave-set.sh; do
  plain='Bash(${CLAUDE_PLUGIN_ROOT}/scripts/'"$script"':*)'
  with_bash='Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/'"$script"':*)'
  printf '%s\n' "$entries" | command grep -qxF -- "$plain" \
    || fail "allowed-tools lost the plain form '$plain'"
  printf '%s\n' "$entries" | command grep -qxF -- "$with_bash" \
    || fail "allowed-tools does not pre-approve the form with bash in front: '$with_bash'"
done
for general in 'Bash(ls' 'Bash(cat' 'Bash(echo'; do
  case "$allowed_line" in
    *"$general"*) fail "allowed-tools must not hold a general entry beginning '$general'" ;;
  esac
done
while IFS= read -r entry; do
  case "$entry" in
    'Bash(git:*)'|'Bash(npm:*)'|'Bash(pnpm:*)'|'Bash(yarn:*)'|'Bash(npx:*)'|'Bash(curl:*)') : ;;
    'Bash(${CLAUDE_PLUGIN_ROOT}/scripts/wave-init.sh:*)'|'Bash(${CLAUDE_PLUGIN_ROOT}/scripts/wave-set.sh:*)') : ;;
    'Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/wave-init.sh:*)'|'Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/wave-set.sh:*)') : ;;
    *) fail "allowed-tools holds an entry that is not on the ruled list: '$entry'" ;;
  esac
done <<< "$entries"

# Step 0 as one line, so that a wrapped sentence is still one sentence.
step0="$(awk '/^### / {on = ($0 ~ /^### Step 0/); next} on' "$md" | tr '\n' ' ' | tr -s ' ')"
no_chain='Put nothing in front of it and chain nothing after it (no `;`, `&&`, `|` and no redirect).'
case "$step0" in
  *"$no_chain"*) : ;;
  *) fail "Step 0 does not forbid chaining after the start script: $no_chain" ;;
esac
no_list='Do not list or read the plugin folder: the scripts are at the paths given here.'
case "$step0" in
  *"$no_list"*) : ;;
  *) fail "Step 0 does not forbid listing or reading the plugin folder: $no_list" ;;
esac

# The plain-call sentences start the first paragraph after the wave-init.sh block.
after_block="$(awk '/wave-init\.sh --wave/ {seen = 1; next}
                    seen == 1 && /^```/ {seen = 2; next}
                    seen == 2 && NF {print; exit}' "$md")"
case "$after_block" in
  'Run it as the whole command'*) : ;;
  *) fail "the text directly after the wave-init.sh block is not the plain-call rule: '$after_block'" ;;
esac

# The sentence on the plugin folder stands in the paragraph on <next-wave-id>.
id_para="$(awk -v RS= '/Pick `<next-wave-id>`/' "$md" | tr '\n' ' ' | tr -s ' ')"
case "$id_para" in
  *'Pick `<next-wave-id>`'*"$no_list"*) : ;;
  *) fail "the paragraph on <next-wave-id> does not go on to forbid listing the plugin folder" ;;
esac

exit $rc
