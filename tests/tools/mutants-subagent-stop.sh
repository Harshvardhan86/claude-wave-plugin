#!/usr/bin/env bash
# tests/tools/mutants-subagent-stop.sh [--keep] [--mutant <label>]
#
# The mutation control for `scripts/hooks/subagent-stop.sh`: proves the
# stop/marker/taint/ledger/lock/lean suite is not vacuous by breaking one
# property of the hook at a time and requiring at least one case to go red for
# each. Same construction as tests/tools/mutants-pre-agent.sh and
# tests/tools/mutants-post-agent.sh (read either header first) — a mutant is
# applied to a COPY of the tree in a temp directory, never the working tree, with
# logs OUTSIDE the copied tree so the measurement cannot write into its own
# subject, and a `real` verdict strips pure rule-coverage FAIL lines
# (`no positive case` / `no negative control`) before deciding SURVIVED vs
# killed, because those fire on every narrow --filter regardless of the mutant
# and would otherwise manufacture a false `killed`.
#
# Forty mutants. The twenty listed here: the eight properties the task
# brief names, the seven the round-1 review added (its items 1-7 — the last two
# land in lib.sh, which is why a mutant now names its own target file), and the
# ones added with the bounded transcript settle and the enforce=warn
# conversion. The other twenty (background tasks, the sidecar recovery, the
# foreground-dispatch ledger and the count per reply) are described next to their
# bodies below.
#   1. closingrole    the artifact check is applied to EVERY role's stop, not
#                     only the closing role's
#   2. lastoneout     the last-one-out predicate always says "last", so the
#                     first agent of a fan-out is judged on its siblings' work
#   3. blocktwice     the stop_hook_active guard is dropped, so the hook blocks
#                     again on the stop that follows its own block
#   4. markerloose    the marker regex is stripped of its ^ and $ anchors
#   5. taintinverted  the tier comparison is inverted
#   6. roundskey      the round counter is keyed on the role alone, not
#                     "<PHASE>/<role>"
#   7. drainremoved   the ledger spool is never drained on a stop that
#                     appends nothing of its own
#   8. terminalskip   the wave-complete close is never called
#   9. blockoncekey   the block-once key is the stop_hook_active FLAG again
#                     rather than the `active[<id>].blocked` record
#  10. leanoneshot    the lean-return block stops being a one-shot
#  11. modesignored   the row's `modes` cell is ignored, so a demo wave judges a
#                     full-mode-only phase
#  12. stallquiet     a check skipped because a sibling is still running says
#                     nothing about it
#  13. warnedgrows    the phase's warn list is appended to on every replay
#  14. libtabcollapse lib.sh's hoisted row reader stops re-delimiting tabs to US
#  15. blockswallows  lib.sh's wv_block discards the queued warnings again
#  16. settleremoved  the bounded transcript settle is gone, so a SubagentStop
#                     that beats the transcript flush scores the agent as
#                     unverifiable
#  17. settlenoflag   reaching the settle cap is not recorded, so an
#                     unconfirmed read is indistinguishable from a verified one
#  18. warnviablock   enforce=warn falls back to lib.sh's wv_block warn path,
#                     which leaves the phase artifact-missing and appends a
#                     second, differently-shaped ledger line
#  19. settlewaitsmissing  a transcript path that names no file is waited on for
#                     the whole cap again
#  20. settlefastloose    the mtime fast path settles without checking that an
#                     reply turn is actually readable
#
# Exit status: 0 only when every mutant was applied, every mutant was killed,
# and the final restore matches the pristine hash.
#
#   bash tests/tools/mutants-subagent-stop.sh
#   bash tests/tools/mutants-subagent-stop.sh --keep   # keep the temp root
#   bash tests/tools/mutants-subagent-stop.sh --mutant terminalskip   # one row only
#
# Deliberately `set -u`, never `set -e`: a mutant whose run fails must reach the
# table rather than abort the sweep.

set -u

WV_TOOLS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WV_REPO_ROOT="$(cd "$WV_TOOLS_DIR/../.." && pwd)"
WV_KEEP=0
WV_ONLY_MUTANT=""
while [ $# -gt 0 ]; do
  case "$1" in
    --keep) WV_KEEP=1; shift ;;
    --mutant)
      [ $# -ge 2 ] || {
        printf 'mutants-subagent-stop.sh: --mutant needs a label\n' >&2
        exit 1
      }
      WV_ONLY_MUTANT="$2"; shift 2 ;;
    *)
      printf 'mutants-subagent-stop.sh: unknown argument: %s\n' "$1" >&2
      printf 'usage: bash tests/tools/mutants-subagent-stop.sh [--keep] [--mutant <label>]\n' >&2
      exit 1
      ;;
  esac
done

for tool in jq git python3; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    printf 'mutants-subagent-stop.sh: required tool not found on PATH: %s\n' "$tool" >&2
    exit 1
  fi
done

WV_TMP="$(mktemp -d "${TMPDIR:-/tmp}/wave-mutants-stop.XXXXXX")" || exit 1
# The harness keeps the scratch directory of every RED run, and every killed
# mutant is a red run: each run gets TMPDIR inside this temp root, removed
# after the run (kept with --keep) and with the root on exit
# (tests/cases/_selfcheck/data-mutant-scratch.sh).
WV_SCRATCH="$WV_TMP/scratch"
WV_TREE="$WV_TMP/tree"
WV_LOGS="$WV_TMP/logs"
mkdir -p "$WV_TREE" "$WV_LOGS" || exit 1

cleanup() {
  if [ "$WV_KEEP" = "1" ]; then
    printf 'temp root kept at %s\n' "$WV_TMP"
  else
    chmod -R u+rwX "$WV_TMP" 2>/dev/null
    rm -rf "$WV_TMP"
  fi
}
trap cleanup EXIT

for d in scripts hooks tests; do
  cp -a "$WV_REPO_ROOT/$d" "$WV_TREE/" || exit 1
done
git -C "$WV_TREE" init -q 2>/dev/null

# Two files can be mutated: this task's own hook, and the library it shares with
# every other hook. The phase-table readers and the block emitter live there
# since the round-1 review hoisted them, and a property that MOVED into lib.sh
# must be mutation-covered where it now lives, not where it used to — so a mutant
# names its own target file.
WV_HOOK_REL="scripts/hooks/subagent-stop.sh"
WV_LIB_REL="scripts/hooks/lib.sh"
WV_TARGET=""
WV_PRISTINE=""
WV_BASE_SHA=""

declare -A WV_PRISTINE_OF=()
declare -A WV_SHA_OF=()
for rel in "$WV_HOOK_REL" "$WV_LIB_REL" scripts/hooks/post-bash.sh scripts/hooks/post-agent.sh; do
  cp "$WV_TREE/$rel" "$WV_TMP/$(basename "$rel").pristine" || exit 1
  WV_PRISTINE_OF["$rel"]="$WV_TMP/$(basename "$rel").pristine"
  WV_SHA_OF["$rel"]="$(sha256sum < "$WV_TMP/$(basename "$rel").pristine" | cut -d' ' -f1)"
done

wv_select_target() {
  WV_TARGET="$WV_TREE/$1"
  WV_PRISTINE="${WV_PRISTINE_OF[$1]}"
  WV_BASE_SHA="${WV_SHA_OF[$1]}"
}

wv_restore() {
  cp "$WV_PRISTINE" "$WV_TARGET"
  # `cp` without -p, so the mutant's mtime cannot outlive it: a
  # timestamp-preserving restore is how a harness ends up testing the PREVIOUS
  # mutant's file.
  touch "$WV_TARGET"
  local now
  now="$(sha256sum < "$WV_TARGET" | cut -d' ' -f1)"
  if [ "$now" != "$WV_BASE_SHA" ]; then
    printf 'FATAL: restore failed (%s != %s)\n' "$now" "$WV_BASE_SHA" >&2
    exit 1
  fi
}

wv_build_patch() {
  local label="$1" body="$2"
  local f="$WV_LOGS/$label.py"
  {
    printf '%s\n' 'import sys' 'p = sys.argv[1]' 's = open(p).read()'
    "$body"
    printf '%s\n' 'open(p, "w").write(s)'
  } > "$f"
  printf '%s' "$f"
}

wv_total=0
wv_survived=0
declare -a wv_rows=()

declare -A WV_EXPECT=()   # mutant label -> the case name that must go red

wv_reds_include() {
  # wv_reds_include <case name or glob> <space-separated red case names>
  local want="$1" cn
  for cn in $2; do
    # shellcheck disable=SC2053  # a glob is intended when one is given
    [[ "$cn" == $want ]] && return 0
  done
  return 1
}

wv_run_mutant() {
  # wv_run_mutant <label> <body-function> <target-relative-path> <filter>...
  local label="$1" body="$2" target="$3"
  shift 3
  if [ -n "$WV_ONLY_MUTANT" ] && [ "$label" != "$WV_ONLY_MUTANT" ]; then
    return
  fi
  wv_select_target "$target"
  wv_total=$((wv_total + 1))

  local patch
  patch="$(wv_build_patch "$label" "$body")"
  if ! python3 "$patch" "$WV_TARGET" 2>"$WV_LOGS/$label.patch.err"; then
    wv_rows+=("$label|NOT-APPLIED|$(tr '\n' ' ' < "$WV_LOGS/$label.patch.err" | tail -c 40)|-")
    wv_survived=$((wv_survived + 1))
    wv_restore
    return
  fi
  local mut_sha
  mut_sha="$(sha256sum < "$WV_TARGET" | cut -d' ' -f1)"
  if [ "$mut_sha" = "$WV_BASE_SHA" ]; then
    wv_rows+=("$label|NOT-APPLIED|patch changed nothing (hash unchanged)|-")
    wv_survived=$((wv_survived + 1))
    wv_restore
    return
  fi

  local -a args=()
  local f
  for f in "$@"; do args+=(--filter "$f"); done
  local log="$WV_LOGS/$label.log"
  mkdir -p "$WV_SCRATCH"
  ( cd "$WV_TREE" && TMPDIR="$WV_SCRATCH" bash tests/run.sh "${args[@]}" ) > "$log" 2>&1
  if [ "$WV_KEEP" != "1" ]; then chmod -R u+rwX "$WV_SCRATCH" 2>/dev/null; rm -rf "$WV_SCRATCH"; fi

  local summary total
  summary="$(command grep -m1 '^total=' "$log")"
  total="${summary#total=}"; total="${total%% *}"

  local real=0 artefact=0 first="" reds="" fl stripped cn
  while IFS= read -r fl; do
    [ -n "$fl" ] || continue
    stripped="$(printf '%s' "$fl" | sed -E \
      's/rule W-[A-Z0-9-]+: (no positive case|no negative control)(,(no positive case|no negative control))*;?[[:space:]]*//g')"
    case "$stripped" in
      'FAIL '*': '|'FAIL '*':')
        artefact=$((artefact + 1))
        ;;
      *)
        real=$((real + 1))
        cn="$(printf '%s' "$fl" | cut -d' ' -f2 | tr -d ':')"
        reds="$reds $cn"
        [ -n "$first" ] || first="$cn"
        ;;
    esac
  done < <(command grep '^FAIL ' "$log")

  local note=""
  [ "$artefact" -gt 0 ] && note=" (+$artefact coverage artefact(s) ignored)"

  # THE KILL CRITERION IS A NAMED CASE, not "something in this filtered run went
  # red" (progress ledger 103). A filter-level criterion credits the mutant to
  # whatever happened to fail: a neighbouring case that shares the filter, or a
  # coverage complaint the stripper did not recognise. The mutant is then recorded
  # as covered without anything having been shown to cover THAT property, which is
  # the exact failure a mutation sweep exists to rule out. WV_EXPECT names the case
  # that must be among the reds; MEMBERSHIP, not first place, so adding a case that
  # sorts earlier does not turn a real kill into a failure.
  local want="${WV_EXPECT[$label]:-}"
  if [ "$real" -eq 0 ]; then
    wv_rows+=("$label|SURVIVED|${total:-?} cases ran, none red$note|-")
    wv_survived=$((wv_survived + 1))
  elif [ -n "$want" ] && ! wv_reds_include "$want" "$reds"; then
    wv_rows+=("$label|WRONG-CASE|$real red, but not $want$note|${first:-?}")
    wv_survived=$((wv_survived + 1))
  elif [ -z "$want" ]; then
    wv_rows+=("$label|UNPINNED|$real of ${total:-?} red, no expected case declared$note|${first:-?}")
    wv_survived=$((wv_survived + 1))
  else
    wv_rows+=("$label|killed|$real of ${total:-?} red$note|${first:-?}")
  fi
  wv_restore
}

# --- 1. the artifact check runs at every role's stop ------------------------
wv_body_closingrole() { cat <<'PY'
old = '  if [ "$have_lock" = "1" ] && [ "$is_closing" = "1" ]; then'
new = '  if [ "$have_lock" = "1" ] && [ "$is_closing" != "zzz-never" ]; then'
assert old in s, "anchor missing: the closing-role guard"
s = s.replace(old, new)
PY
}

# --- 2. the last-one-out predicate always says "last" -----------------------
wv_body_lastoneout() { cat <<'PY'
old = '    if [ -z "$siblings" ]; then'
new = '    if [ -z "" ]; then'
assert old in s, "anchor missing: the last-one-out predicate"
s = s.replace(old, new)
PY
}

# --- 3. the stop_hook_active guard on the block path is dropped -------------
wv_body_blocktwice() { cat <<'PY'
old = '  if [ -n "$verdict_rule" ] && [ "$stop_active" = "false" ] \\\n    && [ "$verdict_blocked_before" = "0" ]; then'
new = '  if [ -n "$verdict_rule" ] && [ "0" = "0" ] \\\n    && [ "$verdict_blocked_before" = "0" ]; then'
assert old in s, "anchor missing: the stop_hook_active guard"
s = s.replace(old, new)
PY
}

# --- 4. the marker regex loses its anchors ---------------------------------
wv_body_markerloose() { cat <<'PY'
old = '          if wv_scan "$path" "$marker"; then'
new = '          if wv_scan "$path" "$(printf \'%s\' "$marker" | tr -d \'^$\')"; then'
assert old in s, "anchor missing: the marker scan"
s = s.replace(old, new)
PY
}

# --- 5. the tier comparison is inverted ------------------------------------
wv_body_taintinverted() { cat <<'PY'
old = '''        if [ "$WV_TS_TIER" -ge "$req_rank" ]; then'''
new = '''        if [ "$WV_TS_TIER" -lt "$req_rank" ]; then'''
assert old in s, "anchor missing: the tier comparison"
s = s.replace(old, new)
PY
}

# --- 6. the round counter is keyed on the role alone -----------------------
wv_body_roundskey() { cat <<'PY'
old = '''      key_lit="$(wv_jq_str "$WV_STOP_PHASE/$WV_STOP_ROLE")"'''
new = '''      key_lit="$(wv_jq_str "$WV_STOP_ROLE")"'''
assert old in s, "anchor missing: the rounds key"
s = s.replace(old, new)
PY
}

# --- 7. the ledger spool is never drained ---------------------------------
wv_body_drainremoved() { cat <<'PY'
old = '''    wv_ledger_drain_locked
'''
assert old in s, "anchor missing: the drain call"
s = s.replace(old, "", 1)
PY
}

# --- 8. the wave-complete close is never called -----------------------------
# Re-anchored deliberately: the closer helper
# was renamed wv_close_if_terminal -> wv_close_if_complete and lost its unused
# phase argument, so the call is now the bare `    wv_close_if_complete`
# line inside `if [ "$status_new" = "done" ] && wv_wave_complete; then`.
# Same intent: skip the closer so a complete wave stays active. The label is
# kept so earlier logs still line up. Killer: stop-227-dash-artifact (the last
# of VB/COMMIT/CL/CCP must close the wave); run it alone with
# `--mutant terminalskip`.
wv_body_terminalskip() { cat <<'PY'
old = '    wv_close_if_complete\n'
assert old in s, "anchor missing: the wave-complete close"
s = s.replace(old, '    :\n', 1)
PY
}

# --- 9. the block-once key is the FLAG again, not the record ----------------
wv_body_blockoncekey() { cat <<'PY'
old = '    && [ "$verdict_blocked_before" = "0" ]; then'
new = '    && [ "0" = "0" ]; then'
assert old in s, "anchor missing: the block-once record check"
s = s.replace(old, new)
PY
}

# --- 10. the lean-return block is not a one-shot ----------------------------
wv_body_leanoneshot() { cat <<'PY'
old = '        && [ "$WV_STOP_SEEN" = "0" ] && [ "$have_lock" = "1" ] \\\n        && [ "$lean_blocked_before" = "0" ]; then'
new = '        && [ "$WV_STOP_SEEN" = "0" ] && [ "$have_lock" = "1" ]; then'
assert old in s, "anchor missing: the lean one-shot condition"
s = s.replace(old, new)
PY
}

# --- 11. the row's `modes` cell is ignored ---------------------------------
wv_body_modesignored() { cat <<'PY'
old = '        case ",$row_modes," in\n          *",$WV_MODE,"*)'
new = '        case ",$row_modes,$WV_MODE" in\n          *)'
assert old in s, "anchor missing: the modes gate"
s = s.replace(old, new)
PY
}

# --- 12. a stalled sibling is skipped in silence ---------------------------
wv_body_stallquiet() { cat <<'PY'
old = '      wv_warn W-STATE "$WV_STOP_PHASE\'s closing role'
new = '      : "$WV_STOP_PHASE\'s closing role'
assert old in s, "anchor missing: the stalled-sibling warning"
s = s.replace(old, new)
PY
}

# --- 13. the warn list is appended to, not treated as a set ----------------
wv_body_warnedgrows() { cat <<'PY'
old = '      && [ "$warns_new" = "0" ]; then'
new = '      && [ "[]" = "[]" ]; then'
assert old in s, "anchor missing: the already-recorded-warning check"
s = s.replace(old, new)
old2 = ' | .warned = (((.warned // []) + %s) | unique) |'
new2 = ' | .warned = ((.warned // []) + %s) |'
assert old2 in s, "anchor missing: the unique warn merge"
s = s.replace(old2, new2)
PY
}

# --- 14. lib.sh: the hoisted row reader stops re-delimiting tabs to US -----
wv_body_libtabcollapse() { cat <<'PY'
old = '    rec="${line//$\'\\t\'/$\'\\x1f\'}"\n    code="${rec%%$\'\\x1f\'*}"'
new = '    rec="$line"\n    code="${rec%%$\'\\t\'*}"'
assert old in s, "anchor missing: lib.sh row reader"
s = s.replace(old, new)
PY
}

# --- 16. the bounded transcript settle is gone -----------------------------
wv_body_settleremoved() { cat <<'PY'
old = '''  wv_transcript_settle "$transcript"
'''
assert old in s, "anchor missing: the transcript settle call"
s = s.replace(old, "", 1)
PY
}

# --- 17. reaching the settle cap is not recorded ---------------------------
wv_body_settlenoflag() { cat <<'PY'
old = '  WV_TS_INCOMPLETE=1\n  wv_warn W-STATE'
new = '  WV_TS_INCOMPLETE=0\n  wv_warn W-STATE'
assert old in s, "anchor missing: the settle cap flag"
s = s.replace(old, new)
PY
}

# --- 19. a path that names no file is waited on again ----------------------
wv_body_settlewaitsmissing() { cat <<'PY'
old = '  [ -e "$path" ] || return 0\n'
assert old in s, "anchor missing: the missing-file shortcut"
s = s.replace(old, "", 1)
PY
}

# --- 20. the mtime fast path stops checking for a reply turn ----------
wv_body_settlefastloose() { cat <<'PY'
old = '''      if [ -n "$size" ] && [ "$size" != "0" ] && wv_ts_quiet_for_one_interval "$path"; then
        assistants="$(command grep -acE '"type"[[:space:]]*:[[:space:]]*"assistant"' "$path" 2>/dev/null)"
        case "$assistants" in
          ''|*[!0-9]*) : ;;
          0) : ;;
          *) return 0 ;;
        esac
      fi'''
new = '''      if [ -n "$size" ] && [ "$size" != "0" ] && wv_ts_quiet_for_one_interval "$path"; then
        return 0
      fi'''
assert old in s, "anchor missing: the mtime fast path"
s = s.replace(old, new)
PY
}

# --- 18. enforce=warn falls back to lib.sh's wv_block warn path ------------
wv_body_warnviablock() { cat <<'PY'
old = '      elif [ "$WV_ENFORCE" = "warn" ]; then'
new = '      elif [ "zzz-never" = "warn" ]; then'
assert old in s, "anchor missing: the enforce=warn artifact conversion"
s = s.replace(old, new)
PY
}

# --- 15. lib.sh: a block discards the warnings it cannot carry -------------
wv_body_blockswallows() { cat <<'PY'
old = '  if [ -n "$WV_WARNINGS" ]; then\n    printf \'%s\\n\' "$WV_WARNINGS" >&2\n    WV_WARNINGS=""\n  fi\n  jq -nc'
new = '  WV_WARNINGS=""\n  jq -nc'
assert old in s, "anchor missing: the block warning flush"
s = s.replace(old, new)
PY
}

# Background-wait controls use a payload with both non-shell and stopped ids
# in the recorded set; a pruned id alone cannot kill a removed status filter.
wv_body_bgtyperemoved() { cat <<'PYBODY'
old = '.status == "running" and .type == "shell"'
assert old in s
s = s.replace(old, '.status == "running"')
PYBODY
}
wv_body_bgrunningremoved() { cat <<'PYBODY'
old = '.status == "running" and .type == "shell"'
assert old in s
s = s.replace(old, '.type == "shell"')
PYBODY
}
wv_body_bglatchremoved() { cat <<'PYBODY'
old = 'if wv_state_update ".bg_blocked[$(wv_jq_str "$WV_STOP_AGENT")] = true"; then'
assert old in s
s = s.replace(old, 'if true; then')
PYBODY
}
wv_body_bgorphanledgeromitted() { cat <<'PYBODY'
old = '+ (if ($bg | length) > 0 then {bg_orphaned: $bg} else {} end)'
assert old in s
s = s.replace(old, '+ {}')
PYBODY
}
wv_body_bgflagonlyorphan() { cat <<'PYBODY'
old = '[ "$bg_latched" = "true" ]'
assert old in s
s = s.replace(old, '[ "$stop_active" = "true" ]')
PYBODY
}

wv_body_bgrecordanyagent() { cat <<'PYBODY'
old = '  [ -n "$WV_AGENT_ID" ] || return 0\n'
assert old in s
s = s.replace(old, '', 1)
PYBODY
}

H="$WV_HOOK_REL"
L="$WV_LIB_REL"

# THE EXPECTED KILLER, one per mutant. Each names the case that must be among the
# reds — measured from a real run, not chosen — so a mutant credited to some other
# case in the same filter is reported WRONG-CASE rather than killed. Membership,
# not first place: a case added later that also reds does not disturb these.
WV_EXPECT[closingrole]=stop-228-fanout-last-one-out
WV_EXPECT[lastoneout]=stop-228b-bc-scanner-last-one-out
WV_EXPECT[blocktwice]=stop-231-stop-hook-active-no-block
WV_EXPECT[markerloose]=marker-205-midword-block
WV_EXPECT[taintinverted]=taint-238-all-opus-ok
WV_EXPECT[roundskey]=stop-168-fanout-rounds
WV_EXPECT[drainremoved]=lock-254b-drain-only
WV_EXPECT[terminalskip]=stop-227-dash-artifact
WV_EXPECT[blockoncekey]=stop-blockonce-three-stops
WV_EXPECT[leanoneshot]=lean-oneshot-second-stop
WV_EXPECT[modesignored]=stop-modes-demo-bc
WV_EXPECT[stallquiet]=stop-stalled-sibling-warn
WV_EXPECT[warnedgrows]=taint-warned-idempotent
WV_EXPECT[libtabcollapse]=stop-220-sea-ds-bsea
WV_EXPECT[blockswallows]=stop-warn-flush-on-block
WV_EXPECT[settleremoved]=stop-181-transcript-settle
WV_EXPECT[settlenoflag]=stop-181-transcript-settle
WV_EXPECT[warnviablock]=warn-mode-393-per-script
WV_EXPECT[settlewaitsmissing]=taint-242-no-transcript
WV_EXPECT[settlefastloose]=taint-243-zero-assistant

wv_run_mutant closingrole    wv_body_closingrole    "$H" 'stop-229*' 'stop-228*'
wv_run_mutant lastoneout     wv_body_lastoneout     "$H" 'stop-228*'
wv_run_mutant blocktwice     wv_body_blocktwice     "$H" 'stop-231*'
wv_run_mutant markerloose    wv_body_markerloose    "$H" 'marker-*' 'stop-223*' 'stop-214*'
wv_run_mutant taintinverted  wv_body_taintinverted  "$H" 'taint-23*' 'taint-24*'
wv_run_mutant roundskey      wv_body_roundskey      "$H" 'stop-168*' 'stop-228*'
wv_run_mutant drainremoved   wv_body_drainremoved   "$H" 'lock-254*'
wv_run_mutant terminalskip   wv_body_terminalskip   "$H" 'stop-227*'
wv_run_mutant blockoncekey   wv_body_blockoncekey   "$H" 'stop-blockonce*' 'stop-231*'
wv_run_mutant leanoneshot    wv_body_leanoneshot    "$H" 'lean-oneshot*' 'lean-25*'
wv_run_mutant modesignored   wv_body_modesignored   "$H" 'stop-modes-demo*'
wv_run_mutant stallquiet     wv_body_stallquiet     "$H" 'stop-stalled*' 'stop-228*'
wv_run_mutant warnedgrows    wv_body_warnedgrows    "$H" 'taint-warned*' 'taint-240*'
wv_run_mutant libtabcollapse wv_body_libtabcollapse "$L" 'stop-220*' 'stop-227*'
wv_run_mutant blockswallows  wv_body_blockswallows  "$L" 'stop-warn-flush*' 'marker-204*' 'stop-214*'
wv_run_mutant settleremoved  wv_body_settleremoved  "$H" 'stop-181-*'
wv_run_mutant settlenoflag   wv_body_settlenoflag   "$H" 'stop-181-*' 'taint-243*'
wv_run_mutant warnviablock   wv_body_warnviablock   "$H" 'warn-mode-*'
wv_run_mutant settlewaitsmissing wv_body_settlewaitsmissing "$H" 'taint-242*'
wv_run_mutant settlefastloose    wv_body_settlefastloose    "$H" 'taint-243*' 'stop-181-*'

WV_EXPECT[bgtyperemoved]=bgwait-407-partial-intersection
WV_EXPECT[bgrunningremoved]=bgwait-407-partial-intersection
WV_EXPECT[bglatchremoved]=bgwait-408-second-stop-orphans
WV_EXPECT[bgorphanledgeromitted]=bgwait-408-second-stop-orphans
WV_EXPECT[bgflagonlyorphan]=bgwait-409-consumed-first-stop
wv_run_mutant bgtyperemoved wv_body_bgtyperemoved "$H" 'bgwait-407*'
wv_run_mutant bgrunningremoved wv_body_bgrunningremoved "$H" 'bgwait-407*'
wv_run_mutant bglatchremoved wv_body_bglatchremoved "$H" 'bgwait-408*'
wv_run_mutant bgorphanledgeromitted wv_body_bgorphanledgeromitted "$H" 'bgwait-408*'
wv_run_mutant bgflagonlyorphan wv_body_bgflagonlyorphan "$H" 'bgwait-409*'

WV_EXPECT[bgrecordanyagent]=bgwait-411-no-agentid-no-record
wv_run_mutant bgrecordanyagent wv_body_bgrecordanyagent scripts/hooks/post-bash.sh 'bgwait-411*'

wv_body_sidecartagdropped() { cat <<'PYBODY'
old = '  [[ "$desc" =~ $WV_STOP_TAG_RE ]] || return 1'
assert old in s
s = s.replace(old, '  return 1', 1)
PYBODY
}
wv_body_activemergeremoved() { cat <<'PYBODY'
old = '.active[%s] = ({phase: %s, role: %s, requested_model: %s, resolved_model: %s, tool_use_id: %s, status: %s} + ((.active[%s] // {}) | with_entries(select(.key == "status" or .key == "stopped"))))'
assert old in s
s = s.replace(old, '.active[%s] = {phase: %s, role: %s, requested_model: %s, resolved_model: %s, tool_use_id: %s, status: %s}', 1)
PYBODY
}
wv_body_waveidignored() { cat <<'PYBODY'
old = '  [ "${BASH_REMATCH[1]}" = "$WV_WAVE" ] || return 1'
assert old in s
s = s.replace(old, '  true', 1)
PYBODY
}
wv_body_recoveredguard() { cat <<'PYBODY'
old = '    && { [ "$WV_STOP_JOINED" = "1" ] || [ "$WV_STOP_RECOVERED" = "1" ]; } \\'
assert old in s
s = s.replace(old, '    && [ "$WV_STOP_JOINED" = "1" ] \\', 1)
PYBODY
}
wv_body_recoveredseed() { cat <<'PYBODY'
old = '''    upd="$(printf '.active[%s] = ((.active[%s] // {phase: %s, role: %s, requested_model: %s, resolved_model: "unknown"}) + {status: "stopped", stopped: %s})' \\
      "$id_lit" "$id_lit" "$(wv_jq_str "$WV_STOP_PHASE")" "$(wv_jq_str "$WV_STOP_ROLE")" \\
      "$(wv_jq_str "$WV_STOP_REQ")" "$ts_lit")"'''
new = '''    upd="$(printf '.active[%s] = ((.active[%s] // {}) + {status: "stopped", stopped: %s})' \\
      "$id_lit" "$id_lit" "$ts_lit")"'''
assert old in s
s = s.replace(old, new, 1)
PYBODY
}
WV_EXPECT[sidecartagdropped]=bgwait-434-foreground-unjoined
WV_EXPECT[activemergeremoved]=bgwait-434-foreground-unjoined
WV_EXPECT[waveidignored]=bgwait-434-foreground-unjoined
WV_EXPECT[recoveredguard]=bgwait-434-foreground-unjoined
WV_EXPECT[recoveredseed]=bgwait-434-foreground-unjoined
wv_run_mutant sidecartagdropped wv_body_sidecartagdropped "$H" 'bgwait-434*'
wv_run_mutant activemergeremoved wv_body_activemergeremoved scripts/hooks/post-agent.sh 'bgwait-434*'
wv_run_mutant waveidignored wv_body_waveidignored "$H" 'bgwait-434*'
wv_run_mutant recoveredguard wv_body_recoveredguard "$H" 'bgwait-434*'
wv_run_mutant recoveredseed wv_body_recoveredseed "$H" 'bgwait-434*'

# The foreground-dispatch ledger (the stop runs before post-agent.sh and the
# ledger is append-only): the stop fills `resolved` from the agent transcript,
# and `downgraded` is durable on the ledger line and on state.active.
#   stopfillremoved       the transcript fill is gone: `resolved` is "unknown"
#   stopclearsdowngraded  the `stopped` bookkeeping resets downgraded to false
#   stopdowngradedropped  the ledger line never carries downgraded: true
wv_body_stopfillremoved() { cat <<'PYBODY'
old = '      WV_STOP_RES="$WV_TS_MODEL"\n'
assert old in s, "anchor missing: the transcript fill"
s = s.replace(old, '', 1)
PYBODY
}
wv_body_stopclearsdowngraded() { cat <<'PYBODY'
old = '+ {status: "stopped", stopped: %s})\' \\'
assert s.count(old) == 1, "anchor missing: the stopped bookkeeping"
s = s.replace(old, '+ {status: "stopped", stopped: %s, downgraded: false})\' \\', 1)
PYBODY
}
wv_body_stopdowngradedropped() { cat <<'PYBODY'
old = '+ (if $downgraded == "true" then {downgraded: true}'
assert old in s, "anchor missing: the ledger downgraded extra"
s = s.replace(old, '+ (if false then {downgraded: true}', 1)
PYBODY
}
WV_EXPECT[stopfillremoved]=stop-foreground-ledger-resolved
WV_EXPECT[stopclearsdowngraded]=stop-foreground-ledger-resolved
WV_EXPECT[stopdowngradedropped]=stop-foreground-ledger-resolved
wv_run_mutant stopfillremoved wv_body_stopfillremoved "$H" 'stop-foreground*' 'bgwait-434*'
wv_run_mutant stopclearsdowngraded wv_body_stopclearsdowngraded "$H" 'stop-foreground*'
wv_run_mutant stopdowngradedropped wv_body_stopdowngradedropped "$H" 'stop-foreground*'

# --- the reply is the unit of the count (WV_TS_JQ) ---------------------------
# One reply is several transcript lines with one message.id, each repeating the
# whole usage.
#   replyperline            the id is ignored and every line is a reply
#   replyadjacentonly       only neighbouring lines of one id are merged
#   replylastwins           the last line's usage is taken, not the largest
#   replyidlesscollapsed    all lines without an id become one reply
#   replyvoteperline        usage is merged but every line still votes
#   replyexcludedfirstline  the first line of a reply decides whether it votes
wv_body_replyperline() { cat <<'PY'
old = 'if ($msg.id | type) == "string" and $msg.id != ""'
assert s.count(old) == 1, "anchor missing: the reply id test"
s = s.replace(old, 'if false')
PY
}
wv_body_replyadjacentonly() { cat <<'PY'
old = '    .replies[$x.k] |= (\n'
new = '    (if .last != $x.k then .run += 1 | .last = $x.k else . end)\n    | .replies[$x.k + " " + (.run | tostring)] |= (\n'
assert s.count(old) == 1, "anchor missing: the reply table update"
s = s.replace(old, new)
PY
}
wv_body_replylastwins() { cat <<'PY'
for kind in ("input", "output", "cread", "ccreate"):
    old = '%s: ([.%s, $x.%s] | max)' % (kind, kind, kind)
    assert s.count(old) == 1, "anchor missing: the largest " + kind
    s = s.replace(old, '%s: $x.%s' % (kind, kind))
PY
}
wv_body_replyidlesscollapsed() { cat <<'PY'
old = 'else "line " + ($n | tostring) end'
assert s.count(old) == 1, "anchor missing: the key of a line without an id"
s = s.replace(old, 'else "line" end')
PY
}
wv_body_replyvoteperline() { cat <<'PY'
for old, new in (
    ('    .replies[$x.k] |= (\n',
     '    (if $x.m != "" and $x.output > 0 then .pv[$x.m] += 1 else .px += 1 end)\n    | .replies[$x.k] |= (\n'),
    ('| .skipped as $skipped\n',
     '| .skipped as $skipped\n| (.pv // {}) as $pv\n| (.px // 0) as $px\n'),
    ('([$all[] | select(.model == null)] | length)', '$px'),
    (r'''(reduce ($all[].model | strings) as $m ({}; .[$m] += 1)
   | to_entries[]''', '($pv\n   | to_entries[]'),
):
    assert s.count(old) == 1, "anchor missing: the vote per reply: " + old
    s = s.replace(old, new)
PY
}
wv_body_replyexcludedfirstline() { cat <<'PY'
for old, new in (
    ('($x.m != "" and $x.output > (.voted // 0)) as $votes_here',
     '(if . == null then ($x.m != "" and $x.output > 0 | not) else .shut end) as $shut\n      | (($shut | not) and $x.m != "" and $x.output > (.voted // 0)) as $votes_here'),
    ('voted: (if $votes_here then $x.output else .voted end)',
     'voted: (if $votes_here then $x.output else .voted end),\n         shut: $shut'),
):
    assert s.count(old) == 1, "anchor missing: the reply's vote: " + old
    s = s.replace(old, new)
PY
}
WV_EXPECT[replyperline]=replyonce-501-real-shape-totals
WV_EXPECT[replyadjacentonly]=replyonce-502-interleaved
WV_EXPECT[replylastwins]=replyonce-503-largest-usage
WV_EXPECT[replyidlesscollapsed]=replyonce-504-idless-beside-ids
WV_EXPECT[replyvoteperline]=replyonce-505-tier-vote
WV_EXPECT[replyexcludedfirstline]=replyonce-506-excluded-replies
wv_run_mutant replyperline wv_body_replyperline "$H" 'replyonce-*'
wv_run_mutant replyadjacentonly wv_body_replyadjacentonly "$H" 'replyonce-*'
wv_run_mutant replylastwins wv_body_replylastwins "$H" 'replyonce-*'
wv_run_mutant replyidlesscollapsed wv_body_replyidlesscollapsed "$H" 'replyonce-*'
wv_run_mutant replyvoteperline wv_body_replyvoteperline "$H" 'replyonce-*'
wv_run_mutant replyexcludedfirstline wv_body_replyexcludedfirstline "$H" 'replyonce-*'

# --- the table --------------------------------------------------------------

printf '\n%-15s %-11s %-33s %s\n' MUTANT VERDICT EFFECT 'FIRST CASE THAT CAUGHT IT'
printf '%s\n' '-----------------------------------------------------------------------------------------'
wv_row=""
for wv_row in "${wv_rows[@]:-}"; do
  [ -z "$wv_row" ] && continue
  IFS='|' read -r wv_label wv_verdict wv_effect wv_first <<<"$wv_row"
  printf '%-15s %-11s %-33s %s\n' "$wv_label" "$wv_verdict" "$wv_effect" "$wv_first"
done
printf '%s\n' '-----------------------------------------------------------------------------------------'

wv_restored=yes
for rel in "$WV_HOOK_REL" "$WV_LIB_REL" scripts/hooks/post-bash.sh scripts/hooks/post-agent.sh; do
  if [ "$(sha256sum < "$WV_TREE/$rel" | cut -d' ' -f1)" != "${WV_SHA_OF[$rel]}" ]; then
    printf 'NOT RESTORED: %s\n' "$rel" >&2
    wv_restored=NO
  fi
done
printf 'mutants=%s survived=%s restored=%s\n' "$wv_total" "$wv_survived" "$wv_restored"

if [ -n "$WV_ONLY_MUTANT" ] && [ "$wv_total" -eq 0 ]; then
  printf 'mutants-subagent-stop.sh: no mutant named %s\n' "$WV_ONLY_MUTANT" >&2
  exit 1
fi

[ "$wv_survived" -eq 0 ] && [ "$wv_restored" = "yes" ]
