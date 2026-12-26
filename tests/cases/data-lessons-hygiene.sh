#!/usr/bin/env bash
# tests/cases/data-lessons-hygiene.sh -- the mode hygiene of
# framework/lessons/check.py: no trigger, check, reason or question holds any of
# the fourteen refused kinds of text, and ordinary technical text passes.
#
# Every planted value is invented. The ones that another sweep of this repository
# would take for a real one are put together at run time from parts.

set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"
# shellcheck source=tests/lib/lessons.sh
source "$(dirname "$0")/../lib/lessons.sh"

name="${WV_CASE_NAME:-$(basename "$0" .sh)}"
if [ -n "${WV_CASE_LOG:-}" ]; then
  printf 'RAN %s %s decision=silent\n' "${BASH_SOURCE[0]}" "$name" >> "$WV_CASE_LOG"
fi

rc=0
fail() { printf 'ASSERT FAIL: hygiene: %s\n' "$*" >&2; rc=1; }

# ---- step 1: the real files ------------------------------------------------
lessons_real_clean hygiene || { fail 'step 1: the run on the real files is not clean'; lessons_done 1; }

# ---- the planted values -----------------------------------------------------

slashes='//'
at='@'
link="https:${slashes}example.com/page"
mail="someone${at}example.com"
ip="192.0"".2.10"
host_name="build.example"".com"
home_path="/ho""me/someone/work"
tilde_path="~""/work"
temp_path="/tm""p/run-""4821"
commit="3f9a""2c1"

www="www"".example.org"
mac="00:00:5e:""00:53:01"
ip6="2001:db8"":0:1"
port_host="queue"":8080"
users_path="/Us""ers/someone"
root_path="/ro""ot/"
drive_path='C:''\work'
root_bare="/ro""ot"
drive_bare='C'':'
var_temp="/var/tm""p/run-7"
commit_two="abc""1234"

# ---- planting ---------------------------------------------------------------

set_field() {
  # set_field <file> <line> <heading|check|why|question> <text>
  LP_LINE="$2" LP_FIELD="$3" LP_TEXT="$4" lessons_plant "$1" <<'PY'
import os, re, sys
path = sys.argv[1]
lines = open(path, "rb").read().split(b"\n")
at = int(os.environ["LP_LINE"]) - 1
start = {"heading": rb"### L-\d{4} (?:must|should) ", "check": rb"- Check: ",
         "why": rb"- Why: ", "question": rb"Question: "}[os.environ["LP_FIELD"]]
found = re.match(start, lines[at])
assert found
lines[at] = found.group(0) + os.environ["LP_TEXT"].encode()
open(path, "wb").write(b"\n".join(lines))
PY
}

FRESH=""
TOPIC=""
FILE=""
REL=""
LINE=""

fresh_real() {
  # a clean copy of the real files and a topic picked by position
  FRESH="$(lessons_scratch)" || return 1
  lessons_copy_clean "$FRESH" hygiene || return 1
  TOPIC="$(lessons_first_topic_with_entries "$FRESH")" || return 1
  FILE="$(lessons_topic_path "$FRESH" "$TOPIC")"
  REL="$(lessons_topic_rel "$TOPIC")"
  LINE="$(lessons_line "$FILE" '- Check: ')" || return 1
}

plant_check() {
  # plant_check <number> <code> <text of the check> <text the message names, or nothing>
  if fresh_real && set_field "$FILE" "$LINE" check "$3"; then
    lessons_run "$FRESH" hygiene
    lessons_expect_fault hygiene "$2" "$REL" "$LINE" || fail "fault $1: not exactly one $2 at the planted line: $3"
    if [ -n "$4" ]; then
      lessons_expect_names "$4" || fail "fault $1: the message does not name the matched text: $4"
    fi
  else
    fail "fault $1: could not be planted: $3"
  fi
}

# ---- one planted line per kind, as the interface writes it ------------------

plant_check 42 hyg-link "Read $link before the change." "$link"
plant_check 43a hyg-address "Write to $mail about it." "$mail"
plant_check 43b hyg-address "Connect to $ip first." "$ip"
plant_check 44 hyg-host "Ask $host_name for the file." "$host_name"
plant_check 45a hyg-path "Look in $home_path for it." "/ho""me/someone"
plant_check 45b hyg-path "Look in $tilde_path for it." "$tilde_path"
plant_check 46 hyg-path "Look in $temp_path/out for it." "$temp_path"
plant_check 47 hyg-handle 'Ask @someone to look.' '@someone'
plant_check 48 hyg-date 'It broke on 2024-05-01 at last.' '2024-05-01'
plant_check 49 hyg-year 'It has been so since 2024 at least.' '2024'
plant_check 50 hyg-money 'A run costs $250 in all.' '$250'
plant_check 51a hyg-version 'Use version 2 of it.' 'version 2'
plant_check 51b hyg-version 'Use 1.4.2 of it.' '1.4.2'
plant_check 52 hyg-long-number 'Look for order 48213 in it.' '48213'
plant_check 53 hyg-commit "See $commit for it." "$commit"
plant_check 54 hyg-ticket 'See ABC-123 for it.' 'ABC-123'
plant_check 55 hyg-quotation 'They said "The build was never green" and left.' 'The build was never green'
plant_check 56 hyg-first-person 'Then we lost the result.' 'we'

# ---- N47: another branch of each pattern ------------------------------------

plant_check N47-link-www hyg-link "Open $www now." "$www"
plant_check N47-link-mark hyg-link 'See [the note](notes.md) for it.' 'notes.md'
plant_check N47-address-mac hyg-address "Ping $mac again." "$mac"
plant_check N47-address-six hyg-address "Ping $ip6 again." "$ip6"
plant_check N47-host-local hyg-host 'Ask localhost for it.' 'localhost'
plant_check N47-host-port hyg-host "Send it to $port_host now." "$port_host"
plant_check N47-path-users hyg-path "Look in $users_path for it." "$users_path"
plant_check N47-path-root hyg-path "Look in ${root_path}work for it." "$root_bare"
plant_check N47-path-drive hyg-path "Look in $drive_path for it." "$drive_bare"
plant_check N47-path-vartemp hyg-path "Look in $var_temp now." "$var_temp"
plant_check N47-handle hyg-handle 'Tell @some-team about it.' '@some-team'
plant_check N47-date-slash hyg-date 'It broke on 3/5/2024 at last.' '3/5/2024'
plant_check N47-date-month hyg-date 'It broke in May at last.' 'in May'
plant_check N47-date-short hyg-date 'It broke on 12 Jan at last.' '12 Jan'
plant_check N47-date-may hyg-date 'It broke on 3 May at last.' '3 May'
plant_check N47-date-day hyg-date 'It broke on Monday at last.' 'Monday'
plant_check N47-year hyg-year 'The code is as old as 1999 there.' '1999'
plant_check N47-money-code hyg-money 'A run costs EUR 40 in all.' 'EUR 40'
plant_check N47-money-word hyg-money 'A run costs 40 dollars in all.' '40 dollars'
plant_check N47-version-v hyg-version 'Use v2 here.' 'v2'
plant_check N47-version-word hyg-version 'Use release 3 here.' 'release 3'
plant_check N47-version-name hyg-version 'Use Quillon 2.5 here.' 'Quillon 2.5'
plant_check N47-long-grouped hyg-long-number 'Look for 1,250,000 rows in it.' '1,250,000'
plant_check N47-commit hyg-commit "See $commit_two for it." "$commit_two"
plant_check N47-ticket hyg-ticket 'See #123 for it.' '#123'
plant_check N47-quotation-single hyg-quotation "Say 'Stop the line' to them." 'Stop the line'
plant_check N47-quotation-long hyg-quotation 'Say "one two three four five six seven eight nine ten eleven twelve" to them.' 'one two three'
plant_check N47-person-lets hyg-first-person "Then let's stop." "let's"
plant_check N47-person-i hyg-first-person 'Then I stopped.' 'I'
plant_check N47-date-month-long hyg-date 'It broke in January at last.' 'January'
plant_check N47-date-month-number hyg-date 'It broke on Jan 12 at last.' 'Jan 12'
plant_check N47-money-million hyg-money 'A run costs $5 million in all.' '$5'
plant_check N47-person-us hyg-first-person 'Then it told us so.' 'us'
plant_check N47-person-our hyg-first-person 'Then our result was lost.' 'our'
plant_check N47-person-ourselves hyg-first-person 'They did it ourselves.' 'ourselves'
plant_check N47-person-my hyg-first-person 'Then my result was lost.' 'my'
plant_check N47-person-mine hyg-first-person 'The result was mine.' 'mine'
plant_check N47-person-me hyg-first-person 'Then it told me so.' 'me'
plant_check N47-person-myself hyg-first-person 'Do it myself.' 'myself'

# ---- every kind in every field, in an only entry and in a last entry --------
#
# A small invented catalogue: a topic with one entry, a full topic of 60 entries
# and a topic without entries that has a question.

HAND=""
ONLY=framework/lessons/topics/only.md
FULL=framework/lessons/topics/full.md
EMPTY=framework/lessons/topics/empty.md

topic_head() {
  # topic_head <topic> <line 2>
  printf '# %s\n%s\n' "$1" "$2"
  printf 'Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.\n\n'
}

hand_new() {
  local i
  HAND="$(mktemp -d "$LESSONS_TMP/hand.XXXXXX")" || return 1
  mkdir -p "$HAND/framework/lessons/topics" || return 1
  {
    topic_head only 'Question: none; phase topic of TDE-RED'
    printf '### L-0001 should When a result is read\n- Check: Read it first.\n- Why: An unread result can hide a failure.\n'
  } > "$HAND/$ONLY"
  {
    topic_head full 'Question: none; phase topic of TDE-GREEN'
    for i in $(seq 1 60); do
      [ "$i" = 1 ] || printf '\n'
      printf '### L-%04d should When step %d is read\n- Check: Read it first.\n- Why: An unread result can hide a failure.\n' "$((i + 1))" "$i"
    done
  } > "$HAND/$FULL"
  {
    topic_head empty 'Question: Is a result read later?'
    printf 'No entries yet.\n'
  } > "$HAND/$EMPTY"
}

in_field() {
  # in_field <label> <code> <file> <line> <field> <text>
  if hand_new && lessons_copy_clean "$HAND" hygiene && set_field "$HAND/$3" "$4" "$5" "$6"; then
    lessons_run "$HAND" hygiene
    lessons_expect_fault hygiene "$2" "$3" "$4" || fail "fault $1: not exactly one $2 in $3 line $4: $6"
  else
    fail "fault $1: could not be planted in $3: $6"
  fi
}

everywhere() {
  # everywhere <number> <code> <text>
  local last
  in_field "$1-trigger" "$2" "$ONLY" 5 heading "When $3"
  in_field "$1-only-check" "$2" "$ONLY" 6 check "$3"
  in_field "$1-reason" "$2" "$ONLY" 7 why "$3"
  in_field "$1-question" "$2" "$EMPTY" 2 question "$3"
  if hand_new && last="$(lessons_line "$HAND/$FULL" '- Check: ' last)"; then
    in_field "$1-last-check" "$2" "$FULL" "$last" check "$3"
  else
    fail "fault $1-last-check: the full topic could not be built"
  fi
}

everywhere 42 hyg-link "Read $link before the change."
everywhere 43 hyg-address "Write to $mail about it."
everywhere 44 hyg-host "Ask $host_name for the file."
everywhere 45 hyg-path "Look in $home_path for it."
everywhere 46 hyg-path "Look in $temp_path/out for it."
everywhere 47 hyg-handle 'Ask @someone to look.'
everywhere 48 hyg-date 'It broke on 2024-05-01 at last.'
everywhere 49 hyg-year 'It has been so since 2024 at least.'
everywhere 50 hyg-money 'A run costs $250 in all.'
everywhere 51 hyg-version 'Use version 2 of it.'
everywhere 52 hyg-long-number 'Look for order 48213 in it.'
everywhere 53 hyg-commit "See $commit for it."
everywhere 54 hyg-ticket 'See ABC-123 for it.'
everywhere 55 hyg-quotation 'They said "The build was never green" and left.'
everywhere 56 hyg-first-person 'Then we lost the result.'

# ---- must pass: the 24 ordinary texts of the interface ----------------------

declare -a PASSES=(
  'Keep it under 75 % of the limit.'
  'Wait 300 seconds.'
  'Wait 2.5 seconds.'
  'Test at 1920 pixels.'
  '`W-POLL` refuses it.'
  'Send it to `/dev/null`.'
  'Use `--dry-run` first.'
  'Run `git status --short` first.'
  'Follow L-0231 here.'
  'The row TDE-RED needs it.'
  'The row BF-BC needs it.'
  'Write AC-1 to it.'
  'Read `.wave/red.md` first.'
  'Look at check.py and lib.sh.'
  'Use UTF-8 and SHA-256.'
  'Use HTTP 404 and 500.'
  'Answer "yes" or "no".'
  'Look for "not found" in it.'
  'Look for "we think" in it.'
  'It may fail.'
  'Use /tmp/example for it.'
  'Test an on/off switch.'
  'Run it at 10:30 local time.'
  'Use `2>&1` last.'
)
[ "${#PASSES[@]}" = 24 ] || fail "must-pass: want 24 texts, the list holds ${#PASSES[@]}"

# the letter I before a slash is no first person
declare -a ALSO_PASSES=('Measure the I/O load.')

if fresh_real; then
  n=0
  for text in "${PASSES[@]}" "${ALSO_PASSES[@]}"; do
    n=$((n + 1))
    if set_field "$FILE" "$LINE" check "$text"; then
      lessons_run "$FRESH" hygiene
      lessons_expect_clean hygiene || fail "must-pass $n: ordinary text is refused: $text"
    else
      fail "must-pass $n: could not be written: $text"
    fi
  done
else
  fail 'must-pass: no clean copy'
fi

lessons_done "$rc"
