#!/usr/bin/env bash
# tests/cases/docs-031-misc.sh -- the 0.3.1 repairs that are not one wording
# contract of the table in docs-031-contracts.sh.
#
#   a. skill descriptions stay within the 200 characters CONTRIBUTING.md allows
#   b. 0.4.0 is stated in exactly: plugin.json, the README, the CHANGELOG and
#      docs/releases/v0.4.0.md; the earlier notes and the design document that
#      promised a different 0.4.0 no longer do. 0.3.1 is history: it stays in
#      the README, the CHANGELOG and its own notes
#   c. the W-STATE message tells the truth: wave-init.sh refuses a damaged
#      state file, and its reason does not claim a rewrite
#   d. no private folder name, machine user name or machine user number sits in
#      the tracked tree (the patterns are proven on planted lines first)
#   e. guards that must stay true: the three pinned data states, no remedy that
#      deletes work, the checkpoint command's tools, the commit rule, the
#      verbatim invariant lines, the e2e scope prompt
#   f. the README front page: its structure tree names every entry directly
#      under hooks/, and it announces no writing that does not exist yet
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"

name="${WV_CASE_NAME:-$(basename "$0" .sh)}"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }
root="$WV_REPO_ROOT"

# ---- a. description length ------------------------------------------------
for f in "$root"/skills/*/SKILL.md; do
  d="$(awk '/^---$/ {n++; next} n==1 && /^description:/ {sub(/^description:[ ]*/, ""); print; exit}' "$f")"
  [ -n "$d" ] || { fail "$f has no description line"; continue; }
  if [ "${#d}" -gt 200 ]; then
    fail "skill description is ${#d} characters, over the 200 CONTRIBUTING.md allows: ${f#$root/}"
  fi
done

# ---- b. where the current and the previous version are stated ---------------
# stated_in <version> <files, one per line>: outside tests/, exactly these files
stated_in() {
  local v="$1" allowed="$2" f
  while IFS= read -r f; do
    case "$f" in tests/*) continue ;; esac
    if ! printf '%s\n' "$allowed" | command grep -qxF "$f"; then
      fail "$f states $v, which is stated in exactly: $(printf '%s' "$allowed" | tr '\n' ' ')"
    fi
  done < <(cd "$root" && git ls-files -co --exclude-standard | while IFS= read -r p; do [ -f "$p" ] && command grep -lF "$v" "$p" 2>/dev/null; done)
  for f in $allowed; do
    [ -f "$root/$f" ] || { fail "$f does not exist"; continue; }
    command grep -qF "$v" "$root/$f" || fail "$f does not state $v"
  done
}
stated_in 0.4.0 $'.claude-plugin/plugin.json\nREADME.md\nCHANGELOG.md\ndocs/releases/v0.4.0.md'
stated_in 0.3.1 $'README.md\nCHANGELOG.md\ndocs/releases/v0.3.1.md'

# ---- c. W-STATE tells the truth -------------------------------------------
wd="$(mktemp -d "$WV_RUN_TMP/$name.init.XXXXXX")"
( cd "$wd" && git init -q . && mkdir -p .wave && printf '{' > .wave/state.json )
init_out="$(cd "$wd" && bash "$root/scripts/wave-init.sh" --wave 1 --mode full --enforce block --no-vocabulary --no-behaviour-change --feature x 2>&1)"
init_rc=$?
[ "$init_rc" -ne 0 ] || fail "wave-init.sh accepted a damaged .wave/state.json (it is the refusal the W-STATE message must describe)"
case "$init_out" in
  *'not valid JSON'*'repair it by hand'*) : ;;
  *) fail "wave-init.sh no longer refuses a damaged state file with a repair-by-hand message: $init_out" ;;
esac
reason="$(command grep -m1 '^W-STATE' "$root/hooks/reasons.tsv")"
case "$reason" in
  *'rewrites a damaged'*) fail "the W-STATE reason still says wave-init.sh rewrites a damaged state file, which it refuses to do" ;;
esac
# a remedy never tells the reader to delete or revert work
destructive='rm -r|rm -f|git reset|git revert|git clean|git checkout --|delete the|discard'
if command grep -v '^#' "$root/hooks/reasons.tsv" | command grep -E "remedy:[^;]*($destructive)" >/dev/null; then
  fail "a hooks/reasons.tsv remedy tells the reader to delete or revert work: $(command grep -v '^#' "$root/hooks/reasons.tsv" | command grep -E "remedy:[^;]*($destructive)" | head -1 | cut -c1-160)"
fi

# ---- d. no private folder name, machine user name or number ---------------
pat_home='/home/[a-z][a-z0-9]*/'
pat_encoded='-home-[a-z][a-z0-9]*-'
pat_tilde='~/[^./[:space:]`)"'"'"'<>$*{][^/[:space:]]*/?'
pat_number='/tmp/[a-z]+-[0-9]{3,}'
hits() { command grep -E -e "$pat_home" -e "$pat_encoded" -e "$pat_tilde" -e "$pat_number"; }
# planted lines the patterns must catch, and neutral lines they must pass
planted_bad="$(printf '%s\n' "see ~/some-folder/file.txt" "/tmp/user-12345/out" "/home/someone/work" "x-home-someone-y")"
[ "$(printf '%s\n' "$planted_bad" | hits | wc -l | tr -d ' ')" = "4" ] || fail "the private-name patterns miss a planted line"
planted_ok="$(printf '%s\n' '/tmp/example/output.txt' 'a recorded host payload' 'see ~/.config/example' 'the home directory (~) holds it')"
[ -z "$(printf '%s\n' "$planted_ok" | hits)" ] || fail "the private-name patterns flag a neutral line"
while IFS= read -r p; do
  [ -f "$root/$p" ] || continue
  case "$p" in tests/cases/docs-031-misc.sh) continue ;; esac
  h="$(command grep -nIE -e "$pat_home" -e "$pat_encoded" -e "$pat_tilde" -e "$pat_number" "$root/$p" 2>/dev/null | head -2)"
  [ -z "$h" ] || fail "$p names a private folder or machine user: $(printf '%s' "$h" | head -1 | cut -c1-140)"
done < <(cd "$root" && git ls-files -co --exclude-standard)

# ---- e. guards that must stay true ----------------------------------------
command grep -qF 'Every criterion that asserts on a user-visible surface must hold in three pinned data states:' "$root/skills/ac-writer/SKILL.md" \
  || fail "ac-writer: the sentence naming the three pinned data states is missing or changed; the two situational states sit next to it, not in its place"
command grep -qxF "allowed-tools: 'Bash(\"\${CLAUDE_PLUGIN_ROOT}\"/scripts/wave-checkpoint.sh:*), Bash(\${CLAUDE_PLUGIN_ROOT}/scripts/wave-checkpoint.sh:*), Bash(bash \"\${CLAUDE_PLUGIN_ROOT}\"/scripts/wave-checkpoint.sh:*), Bash(bash \${CLAUDE_PLUGIN_ROOT}/scripts/wave-checkpoint.sh:*), Edit(//**/.wave/checkpoints/**)'" "$root/commands/wave-checkpoint.md" \
  || fail "commands/wave-checkpoint.md: its allowed tools changed; the command needs no more than these"
command grep -qF '**No commit yet.**' "$root/skills/green-impl/SKILL.md" \
  || fail "green-impl lost its 'No commit yet' rule"
command grep -qF 'every video the run recorded' "$root/skills/green-impl/SKILL.md" \
  && fail "green-impl carries the TEET evidence rule; GREEN has its own screenshot rule"
for t in 'A wave is not closed while a background waiter sleeps' 'a commit per item the moment it is green'; do
  if ( cd "$root" && git ls-files -co --exclude-standard -- skills framework commands README.md | while IFS= read -r p; do command grep -lF "$t" "$p" 2>/dev/null; done ) | command grep -q .; then
    fail "the text promises something the plugin does not do: $t"
  fi
done
command grep -qF '9. No hanging the system — teams must not deadlock or block indefinitely.' "$root/framework/SKILL.md" \
  || fail "framework/SKILL.md: the verbatim invariant 9 line changed; the enforcement wording lives in the orchestrator skill and the reference"
command grep -qF '9. No hanging the system — teams must not deadlock or block indefinitely.' "$root/README.md" \
  || fail "README.md: the verbatim invariant 9 line changed"
command grep -qF 'does not answer a list of reported defects' "$root/tests/e2e.sh" \
  || fail "tests/e2e.sh scenario f: the scope prompt does not also say that the wave answers no list of reported defects"

# ---- f. the README front page ----------------------------------------------
tree="$(awk '/^## Repository structure/ {on=1; next} on && /^## / {exit} on' "$root/README.md")"
[ -n "$tree" ] || fail "README.md: no section 'Repository structure'"
while IFS= read -r e; do
  [ -n "$e" ] || continue
  printf '%s\n' "$tree" | command grep -qE "── ${e//./\\.}(/| |\$)" \
    || fail "README.md: the structure tree does not name hooks/$e"
done < <( cd "$root" && git ls-files -co --exclude-standard -- hooks | cut -d/ -f2 | sort -u )
# proven on a planted entry: the check must miss a name the tree lacks
printf '%s\n' "$tree" | command grep -qE "── no-such-entry(/| |\$)" \
  && fail "the structure-tree check matches a name the tree does not hold"
command grep -qiE 'coming soon' "$root/README.md" \
  && fail "README.md announces writing that does not exist yet (a 'coming soon' line)"

printf 'RAN docs-031 %s decision=%s\n' "$name" "$([ "$rc" = 0 ] && echo allow || echo deny)" >> "$log"
exit $rc
