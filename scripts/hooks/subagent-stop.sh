#!/usr/bin/env bash
# scripts/hooks/subagent-stop.sh — the SubagentStop hook.
#
# This is where a dispatch is closed out. `post-agent.sh` recorded the launch
# under `state.active[<agentId>]` (phase, VERBATIM tag role, requested and
# resolved model, tool_use_id); this script joins the stopping agent to that
# record and then does five separate things with it:
#
#   1. checks the phase's hand-off artifact and marker ON DISK, but only at the
#      stop of the phase's CLOSING role and only when no other agent of that
#      phase is still running (spec section 6);
#   2. reads the agent's own transcript and compares the MODAL tier of its
#      model replies with what the phase table required (spec section 7) —
#      a warning and a recorded taint, never a block;
#   3. appends one ledger line per agent with the token usage (spec section 9);
#   4. increments `state.rounds["<PHASE>/<role>"]` once per concurrent group
#      (spec section 8.7), which is the counter pre-agent.sh's round ceiling
#      reads and never writes;
#   5. blocks ONCE for a return message over 2,000 characters (spec section
#      8.5), and hands over to `scripts/wave-close.sh --if-complete` when
#      every when=phase row of the active mode is settled. anytime rows
#      never count, so an AD stop never closes a wave.
#
# Evaluation order, at most one JSON object on stdout (the library's WV_EMITTED
# guard), and every state write completed BEFORE that object is emitted:
#
#   event guard        (silent: wired to SubagentStop only)
#   -> state           (silent when there is no active wave)
#   -> join state.active[agent_id]      (unknown agent: ledgered, never blocked)
#   -> transcript stats + modal tier    (W-TAINT warning at most; the expensive
#                                        read, deliberately before the lock)
#   -> take .wave/lock ONCE for the whole write phase, and inside it:
#        drain the ledger spool  (so the W-BUDGET gate sees a spooled line)
#        the stop record and the round counter
#        artifact + marker, closing role, last one out  (W-ARTIFACT / W-MARKER)
#        the phase record, then the ledger line
#   -> release, then the leftover inventory (at a final row's closing-role
#      stop whatever its status, once every other when=phase row is settled,
#      or at the stop that completes the wave)
#   -> the wave-complete close (a separate process, same lock) when this stop
#      made every when=phase row settled; the close-time warnings only once
#      state.json reads closed, else a W-STATE naming scripts/wave-close.sh
#   -> the one block: W-ARTIFACT / W-MARKER, else W-LONG-RETURN
#
# THE THREE RULES THAT DECIDE WHEN THIS SCRIPT BLOCKS, and why each is written
# the way it is:
#
#   * ONE BLOCK PER AGENT PER RULE, and the key is a RECORD
#     (`active[<id>].blocked`), never `stop_hook_active`. Measured (probe2): a
#     block IS honoured — the agent keeps working, obeys the reason, and stops
#     again with the flag set — and it then stops a THIRD time with the flag
#     FALSE again. A hook keyed on the flag blocks that third stop, and the one
#     after it, up to the harness's block cap. A record survives every stop; a
#     flag on one payload does not. `stop_hook_active: true` additionally
#     disarms the artifact block on its own, and the failure is recorded in the
#     state either way for the next dependent dispatch to deny on.
#   * The artifact and marker checks run ONLY at the closing role's stop
#     (`reviewer`, else `lead`, else `executor`) and only when this agent is the
#     last of its phase still running. A PDT fan-out launches three writers
#     before any of them stops; blocking the first one out on an artifact its
#     siblings are still writing — or on one the reviewer has not been
#     dispatched to write yet — is a false NO-GO on a correct wave.
#   * The ledger line, the round increment and the `stopped` record are each
#     keyed so that the stop which follows a block repeats none of them — and the
#     ledger line a lean-return block DEFERS is written by that following stop,
#     carrying `long_return: true`, so no spend is lost.
#
# WHAT THIS FILE READS FROM THE LIBRARY, and why it is not read from
# pre-agent.sh: the phase-table readers (`wv_row_line`, `wv_row_get`, the
# `WV_COL_*` constants) live in lib.sh section 7b, because three scripts read
# that table and the column numbers are the table's contract rather than any one
# script's. `source`-ing pre-agent.sh instead would run its whole PreToolUse rule
# chain against this event and then `exit 0` before this file ran a line — the
# same mechanical reason post-agent.sh gives for not sourcing it either.
#
# `set -u`, never `set -e`: a hook must not fail closed on its own bug.

set -u

WV_HOOK_DIR="$(cd "${BASH_SOURCE[0]%/*}" 2>/dev/null && pwd)"
# shellcheck source=scripts/hooks/lib.sh
source "$WV_HOOK_DIR/lib.sh"

# ---------------------------------------------------------------------------
# 1. Caps this file states in the code that enforces them.
#
# The phase table is read through lib.sh's `wv_row_line` / `wv_row_get` and the
# `WV_COL_*` constants (library section 7b). This file used to carry its own copy
# of both readers; a review ruled the duplication out.
# ---------------------------------------------------------------------------

# Transcripts above this many bytes are not summed (spec section 9: "above a
# stated transcript byte cap the sum is skipped"). 8 MiB is far above every
# subagent transcript measured while building this layer, and it is stated here,
# in the code that enforces it, rather than in prose — tests/cases/
# taint-245-over-cap.sh reads this line and fails loudly if it cannot.
WV_TRANSCRIPT_CAP=8388608

# Spec section 8.5. "Longer than 2,000 characters" — 2,000 exactly passes.
WV_LONG_RETURN_CAP=2000

# The bounded settle before the transcript is read (progress ledger line 181).
# One sample every WV_TRANSCRIPT_SETTLE_MS milliseconds, at most
# WV_TRANSCRIPT_SETTLE_TRIES of them: 12 x 200 ms = 2.4 s worst case, well inside
# this hook's 60 s timeout, and paid ONLY by a transcript that never settles.
WV_TRANSCRIPT_SETTLE_MS=200
WV_TRANSCRIPT_SETTLE_TRIES="${WV_TRANSCRIPT_SETTLE_TRIES:-12}"

# THIS SCRIPT OWNS ITS LEDGER LINE. It appends exactly one line per agent, with the
# closed key set of spec section 9, and lib.sh's wv_block warn path must therefore
# not append a second one of its own shape beside it — two lines for one agent break
# the one-per-agent dedupe key that wave-scorecard.sh and the budget gate both read.
# The warning still reaches the state (`phases[<phase>].warned`) and this script's
# own line (`warn:[…]`), which is the warn channel AC-395 names for an event with no
# additionalContext channel. See lib.sh's WV_LEDGER_OWNED.
WV_LEDGER_OWNED=1

wv_tier_name() {
  # wv_tier_name <rank> -> the tier token with that rank, from hooks/models.tsv.
  # The inverse of lib.sh's wv_tier_rank, and it reads the same file so the two
  # cannot disagree about what tier 3 is called.
  local want="$1" name rank
  if [ -f "$WV_MODELS_TSV" ]; then
    while IFS=$'\t' read -r name rank; do
      case "$name" in ''|'#'*|token) continue ;; esac
      if [ "$rank" = "$want" ]; then
        printf '%s' "$name"
        return 0
      fi
    done < "$WV_MODELS_TSV"
  fi
  case "$want" in
    1) printf 'haiku' ;;
    2) printf 'sonnet' ;;
    3) printf 'opus' ;;
    4) printf 'fable' ;;
    *) printf 'unknown' ;;
  esac
  return 0
}

# ---------------------------------------------------------------------------
# 2. Roles: which column a tag role reads, and which role closes a phase.
# ---------------------------------------------------------------------------

wv_role_column() {
  # wv_role_column <tag role> -> lead | executor | reviewer. `scanner` and
  # `writer` both resolve to the executor column (spec section 5).
  case "${1:-}" in
    lead) printf 'lead' ;;
    executor|scanner|writer) printf 'executor' ;;
    reviewer) printf 'reviewer' ;;
    *) return 1 ;;
  esac
  return 0
}

wv_closing_role() {
  # wv_closing_role <code> -> the highest-ranked role column the row DEFINES:
  # `reviewer`, else `lead`, else `executor`. Returns 1 (printing nothing) when
  # the row defines no role at all, which no shipped row does but a hand-edited
  # table could.
  #
  # This is the whole of the "who closes the phase" question, and it is answered
  # from the table rather than from a list of phase codes: BC defines only an
  # executor, so its scanner closes it (AC-230), while TEET-TC defines all three
  # and its three parallel writers close nothing (AC-228, AC-229).
  local rec
  rec="$(wv_row_line "$1")" || return 1
  local -a cells=()
  IFS=$'\x1f' read -r -a cells <<<"$rec"
  local lead="${cells[$((WV_COL_LEAD - 1))]:-}"
  local exe="${cells[$((WV_COL_EXECUTOR - 1))]:-}"
  local rev="${cells[$((WV_COL_REVIEWER - 1))]:-}"
  if [ -n "$rev" ] && [ "$rev" != "-" ]; then printf 'reviewer'; return 0; fi
  if [ -n "$lead" ] && [ "$lead" != "-" ]; then printf 'lead'; return 0; fi
  if [ -n "$exe" ] && [ "$exe" != "-" ]; then printf 'executor'; return 0; fi
  return 1
}

wv_running_siblings() {
  # wv_running_siblings <code> -> the ids of the OTHER agents of that phase that
  # state.active still reports as not stopped, space separated. Empty output is
  # "this agent is the last one out".
  #
  # The IDS, not a count, because the one place this answer is negative is a
  # place the operator has to be told about: the phase's closing role has stopped
  # and the check was skipped because somebody else is still running. If that
  # somebody was killed or rate-limited, its stop will never arrive and the wave
  # waits forever — so the warning has to name who it is waiting for.
  printf '%s' "$(printf '%s' "$WV_STATE" | jq -r --arg id "$WV_STOP_AGENT" --arg p "$1" '
        [ ((.active // {}) | to_entries[])
          | select(.key != $id)
          | select(((.value.phase // "") == $p))
          | select(((.value.status // "") != "stopped"))
          | .key ] | join(" ")' 2>/dev/null)"
  return 0
}

# ---------------------------------------------------------------------------
# 3. The transcript. Streamed line by line under a byte cap; a line that does
#    not parse is SKIPPED and counted, never fatal — the last line of a live
#    transcript is routinely a mid-write fragment.
# ---------------------------------------------------------------------------

WV_TS_TURNS=0
WV_TS_INPUT=0
WV_TS_OUTPUT=0
WV_TS_CACHE_READ=0
WV_TS_CACHE_CREATE=0
WV_TS_SKIPPED=0
WV_TS_EXCLUDED=0      # model replies with no tier vote
WV_TS_VOTES=0         # model replies that DID carry a mappable tier
WV_TS_TIER=""         # the modal tier's rank, or "" when unverifiable
WV_TS_MODEL=""        # a model string representing that tier
WV_TS_NOTE=""         # "" | "no transcript" | "transcript too large" | …

# A transcript carries one line per content block of a reply, and every such line
# repeats the message.id and the usage of the whole reply. So the unit here is
# the reply: all the lines of one message.id, wherever they stand, give one turn,
# the largest value of each token kind, and one tier vote (the model of the line
# with the largest output, the first one on a tie). A line with no usable id is
# a reply of its own.
WV_TS_JQ='
def num($v): if ($v|type) == "number" then $v else 0 end;
# One transcript line -> nothing, {bad:true}, or what it says about its reply.
def rec($n):
  . as $l
  | ([fromjson?]) as $p
  | if ($p | length) == 0 then
      (if ($l | test("^\\s*$")) then empty else {bad: true} end)
    else
      ($p[0]) as $o
      | if ($o | type) != "object" then {bad: true}
        elif (($o.type // "") != "assistant") then empty
        else
          ((if (($o.message? | type) == "object") then $o.message else {} end)) as $msg
          | ((if (($msg.usage? | type) == "object") then $msg.usage else {} end)) as $u
          | {k: (if ($msg.id | type) == "string" and $msg.id != ""
                 then "id " + $msg.id else "line " + ($n | tostring) end),
             m: (($msg.model // "") | tostring),
             input: num($u.input_tokens),
             output: num($u.output_tokens),
             cread: num($u.cache_read_input_tokens),
             ccreate: num($u.cache_creation_input_tokens)}
        end
    end;
# The table of replies is changed with |= only, and nothing is bound from it
# outside that: a second reference makes jq copy the whole table on every line,
# and a long transcript then takes minutes.
reduce (foreach inputs as $l (0; . + 1; . as $n | $l | rec($n))) as $x (
  {skipped:0, replies:{}};
  if $x.bad then .skipped += 1
  else
    .replies[$x.k] |= (
      ($x.m != "" and $x.output > (.voted // 0)) as $votes_here
      | {input: ([.input, $x.input] | max),
         output: ([.output, $x.output] | max),
         cread: ([.cread, $x.cread] | max),
         ccreate: ([.ccreate, $x.ccreate] | max),
         model: (if $votes_here then $x.m else .model end),
         voted: (if $votes_here then $x.output else .voted end)})
  end
)
| .skipped as $skipped
| [.replies[]] as $all
| ([($all | length), ([$all[].input] | add // 0), ([$all[].output] | add // 0),
    ([$all[].cread] | add // 0), ([$all[].ccreate] | add // 0), $skipped,
    ([$all[] | select(.model == null)] | length)] | map(tostring) | join("\u001f")),
  (reduce ($all[].model | strings) as $m ({}; .[$m] += 1)
   | to_entries[] | ((.value | tostring) + "\u001f" + .key))
'

WV_TS_INCOMPLETE=0    # 1 when the settle below capped out without confirming

wv_transcript_settle() {
  # wv_transcript_settle <path> — waits, bounded, for the client to finish
  # writing the subagent's transcript, then returns 0. Returns 1 (and sets
  # WV_TS_INCOMPLETE=1 plus a W-STATE warning naming the path) when the cap was
  # reached without a confirmation.
  #
  # WHY this exists. SubagentStop is delivered before the client has necessarily
  # flushed the stopping agent's own transcript, measured at roughly one live run
  # in five while building tests/e2e.sh scenario (c). `jq` over an
  # empty-but-existing file returns a perfectly well-formed ZERO header, so the
  # hook has no way to tell "this agent produced nothing" from "this file is not
  # written yet": it records turns:0 / tier_ok:null / tier_verified:false for an
  # agent that ran correctly on the right model, and — because `tainted` keys on
  # tier_ok == false, never null — does it silently. The wave's own evidence is
  # the thing being lost, which is why a bounded wait is worth 2.4 s of worst-case
  # stop latency.
  #
  # CONFIRMATION is the conjunction of two independent signals, because either
  # alone is satisfied by a half-written file: the byte size is unchanged across
  # two consecutive samples (nothing is still being appended) AND at least one
  # complete model-reply line is readable (the turn we need for the tier vote is
  # actually there). A file that is absent, zero bytes, still growing, or holds no
  # model-reply line yet is not a transcript this hook can measure.
  #
  # It never denies, never blocks, and never turns an unconfirmed read into a
  # violation: on the cap it proceeds with exactly the numbers it would have
  # recorded anyway, and marks the ledger line so a reader can tell an
  # unverifiable stop from a verified one. An absent scan count is treated as a
  # FAILED scan (Global Constraint 7) — it keeps waiting rather than accepting the
  # file as complete.
  local path="${1:-}"
  WV_TS_INCOMPLETE=0
  # No path at all is not an unsettled transcript: there is nothing to wait for
  # and nothing to claim. wv_transcript_stats records "no transcript" for it.
  [ -n "$path" ] || return 0

  # A PATH THAT NAMES NO FILE IS NOT WAITED ON EITHER. The agent transcript lives
  # under the account's projects directory, outside the project, so a stale or
  # moved path is an ordinary occurrence — and burning the whole cap on every one
  # of them would add 2.4s to a stop that has already told us everything it can.
  # wv_transcript_stats records note:"no transcript", which is both true and
  # complete; marking it transcript_incomplete as well would say the file was
  # unreadable when the finding is that there is no file. The trade is stated
  # plainly: a transcript whose FILE has not been created yet at the instant this
  # hook runs is read as absent rather than waited for. The race that was measured
  # presents differently — the file exists and is empty or short — and that is the
  # one the loop below catches.
  [ -e "$path" ] || return 0

  local i=0 prev="" size assistants
  while [ "$i" -lt "$WV_TRANSCRIPT_SETTLE_TRIES" ]; do
    if [ -f "$path" ]; then
      size="$(wc -c < "$path" 2>/dev/null | tr -d ' ')"
      case "$size" in ''|*[!0-9]*) size="" ;; esac
      # Past the byte cap the sum is skipped whatever we do, so there is nothing
      # for a settle to add and no reason to make this stop wait for it.
      if [ -n "$size" ] && [ "$size" -gt "$WV_TRANSCRIPT_CAP" ]; then
        return 0
      fi
      # THE COMMON CASE COSTS NOTHING. Two equal size samples need two samples,
      # so the loop as first written slept 200ms on EVERY stop — including the
      # overwhelming majority, where the client finished writing the transcript
      # long before SubagentStop arrived (measured: 462ms mean per stop, of which
      # the sleep was the largest single component). The file's own mtime already
      # answers "is anything still being appended": if nothing has touched it for
      # a full sample interval, a second sample cannot tell us more than the
      # filesystem already has. Combined with the reply-line check it is the
      # same conjunction the loop enforces, obtained without waiting for it.
      if [ -n "$size" ] && [ "$size" != "0" ] && wv_ts_quiet_for_one_interval "$path"; then
        assistants="$(command grep -acE '"type"[[:space:]]*:[[:space:]]*"assistant"' "$path" 2>/dev/null)"
        case "$assistants" in
          ''|*[!0-9]*) : ;;
          0) : ;;
          *) return 0 ;;
        esac
      fi
      if [ -n "$size" ] && [ "$size" = "$prev" ] && [ "$size" != "0" ]; then
        # `command grep`, never a bare grep: a wrapped searcher can decline a
        # file and print nothing where real grep prints 0. `-a` so a transcript
        # padded with NUL bytes is still counted rather than reported as binary.
        assistants="$(command grep -acE '"type"[[:space:]]*:[[:space:]]*"assistant"' "$path" 2>/dev/null)"
        case "$assistants" in
          ''|*[!0-9]*) : ;;                       # failed scan: keep waiting
          0) : ;;                                  # stable, but no turn yet
          *) return 0 ;;                           # confirmed
        esac
      fi
      prev="$size"
    fi
    sleep "$(printf '0.%03d' "$WV_TRANSCRIPT_SETTLE_MS")"
    i=$((i + 1))
  done

  WV_TS_INCOMPLETE=1
  wv_warn W-STATE "transcript $(wv_rel "$path") held no complete model-reply turn after $(( WV_TRANSCRIPT_SETTLE_TRIES * WV_TRANSCRIPT_SETTLE_MS ))ms, so its token sum and tier are unconfirmed and the ledger line is marked transcript_incomplete"
  return 1
}

wv_ts_quiet_for_one_interval() {
  # wv_ts_quiet_for_one_interval <path> -> 0 when nothing has written to <path>
  # for at least one sample interval, i.e. its mtime is that far in the past.
  #
  # Returns 1 whenever the answer cannot be MEASURED — no fractional mtime, an
  # unreadable clock, arithmetic that does not parse — because the caller's
  # fallback for "cannot tell" is to sample twice and wait, which is correct, and
  # a fast path that guessed would defeat the whole settle.
  local path="$1" mtime now
  mtime="$(stat -c '%.Y' -- "$path" 2>/dev/null)"
  case "$mtime" in ''|*[!0-9.]*) return 1 ;; esac
  now="$(date +%s.%N 2>/dev/null)"
  case "$now" in ''|*[!0-9.]*) return 1 ;; esac
  # Milliseconds, in integer arithmetic: `awk` would be a second spawn on a path
  # whose whole purpose is to be cheap, and bash has no floats.
  local m_ms n_ms
  m_ms="$(wv_ts_ms "$mtime")" || return 1
  n_ms="$(wv_ts_ms "$now")" || return 1
  [ $(( n_ms - m_ms )) -ge "$WV_TRANSCRIPT_SETTLE_MS" ]
}

wv_ts_ms() {
  # wv_ts_ms <seconds.fraction> -> that instant in whole milliseconds.
  local v="$1" sec frac
  sec="${v%%.*}"
  frac="${v#*.}"
  [ "$frac" != "$v" ] || frac=0
  # Pad or trim the fraction to exactly three digits.
  frac="${frac}000"
  frac="${frac:0:3}"
  case "$sec" in ''|*[!0-9]*) return 1 ;; esac
  case "$frac" in ''|*[!0-9]*) return 1 ;; esac
  printf '%s' $(( sec * 1000 + 10#$frac ))
}

wv_transcript_stats() {
  # wv_transcript_stats <path> — sets every WV_TS_* above.
  #
  # The path is used EXACTLY as the client sent it and is never constructed: a
  # subagent transcript lives under the account's projects directory, not under
  # the project, so a guess would be wrong in a way that reads as "the agent
  # produced nothing". An absent field, a path that does not exist, or a file
  # over the byte cap all record a note and leave the tier unverified — which is
  # not the same thing as, and must never be reported as, a downgrade.
  local path="${1:-}"
  WV_TS_TURNS=0
  WV_TS_INPUT=0
  WV_TS_OUTPUT=0
  WV_TS_CACHE_READ=0
  WV_TS_CACHE_CREATE=0
  WV_TS_SKIPPED=0
  WV_TS_EXCLUDED=0
  WV_TS_VOTES=0
  WV_TS_TIER=""
  WV_TS_MODEL=""
  WV_TS_NOTE=""

  if [ -z "$path" ] || [ ! -f "$path" ]; then
    WV_TS_NOTE="no transcript"
    return 1
  fi

  local size
  size="$(stat -c %s "$path" 2>/dev/null)"
  case "$size" in ''|*[!0-9]*) size="$(wc -c < "$path" 2>/dev/null | tr -d ' ')" ;; esac
  case "$size" in ''|*[!0-9]*) size="" ;; esac
  if [ -z "$size" ]; then
    WV_TS_NOTE="no transcript"
    return 1
  fi
  if [ "$size" -gt "$WV_TRANSCRIPT_CAP" ]; then
    WV_TS_NOTE="transcript too large"
    return 1
  fi

  # -R: every line arrives as a raw STRING, so a line that is not JSON is data to
  # be counted rather than a fatal parse error. -r: the US separators are written
  # as bytes; without it jq re-escapes them as `` inside a quoted string and
  # the split below silently reads the whole header as one field.
  local out
  out="$(jq -Rrn "$WV_TS_JQ" "$path" 2>/dev/null)"
  if [ -z "$out" ]; then
    WV_TS_NOTE="transcript unreadable"
    return 1
  fi

  local header=""
  local -a votes=()
  local line first=1
  while IFS= read -r line; do
    if [ "$first" = "1" ]; then
      header="$line"
      first=0
    else
      [ -n "$line" ] && votes+=("$line")
    fi
  done <<<"$out"

  IFS=$'\x1f' read -r WV_TS_TURNS WV_TS_INPUT WV_TS_OUTPUT WV_TS_CACHE_READ \
    WV_TS_CACHE_CREATE WV_TS_SKIPPED WV_TS_EXCLUDED <<<"$header"
  local f
  for f in WV_TS_TURNS WV_TS_INPUT WV_TS_OUTPUT WV_TS_CACHE_READ WV_TS_CACHE_CREATE \
           WV_TS_SKIPPED WV_TS_EXCLUDED; do
    case "${!f}" in ''|*[!0-9]*) eval "$f=0" ;; esac
  done

  # The modal TIER, not the modal model: two different opus ids are the same
  # tier, and the requirement is expressed in tiers. A model the map cannot read
  # is excluded from the vote rather than counted as a downgrade (spec section 7:
  # unreadable is a gap in our table, never a violation).
  local -a tally=(0 0 0 0 0)
  local -a rep=("" "" "" "" "")
  local v count model rank
  for v in "${votes[@]:-}"; do
    [ -n "$v" ] || continue
    count="${v%%$'\x1f'*}"
    model="${v#*$'\x1f'}"
    case "$count" in ''|*[!0-9]*) continue ;; esac
    rank="$(wv_tier "$model")"
    case "$rank" in
      1|2|3|4) : ;;
      *) WV_TS_EXCLUDED=$((WV_TS_EXCLUDED + count)); continue ;;
    esac
    tally[$rank]=$(( ${tally[$rank]} + count ))
    WV_TS_VOTES=$((WV_TS_VOTES + count))
    [ -n "${rep[$rank]}" ] || rep[$rank]="$model"
  done

  # Ascending, with a strict `>`: on a tie the LOWEST tier wins. Half the turns
  # having run on a smaller model is worth recording, and recording it costs a
  # warning while hiding it costs the wave's evidence.
  local best=0 best_rank=""
  for rank in 1 2 3 4; do
    if [ "${tally[$rank]}" -gt "$best" ]; then
      best="${tally[$rank]}"
      best_rank="$rank"
    fi
  done
  if [ -n "$best_rank" ]; then
    WV_TS_TIER="$best_rank"
    WV_TS_MODEL="${rep[$best_rank]}"
  fi
  return 0
}

# ---------------------------------------------------------------------------
# 4. The artifact and its marker, entirely from the row.
# ---------------------------------------------------------------------------

WV_AC_RULE=""              # "" | W-ARTIFACT | W-MARKER
declare -a WV_AC_ARGS=()   # that rule's template arguments
WV_AC_FINDINGS=""          # the findings count to record, when there is one
WV_AC_FINDINGS_N=""        # wv_findings_count's answer, readable without a subshell
WV_AC_OPEN=""              # the OPEN: count to record, when there is one

wv_artifact_rel() {
  # wv_artifact_rel <cell> -> the on-disk path for a `.wave/`-relative cell.
  # `.wave/` is resolved through WV_WAVE_DIR (already realpath'd and proved to
  # be inside the project root), so a symlinked `.wave` still lands where the
  # library decided it lands.
  local cell="$1"
  case "$cell" in
    .wave/*) printf '%s/%s' "$WV_WAVE_DIR" "${cell#.wave/}" ;;
    /*) printf '%s' "$cell" ;;
    *) printf '%s/%s' "$WV_ROOT" "$cell" ;;
  esac
}

wv_first_line() {
  # wv_first_line <file> -> its first line, for quoting inside a W-MARKER
  # reason. An unreadable file gives the empty string, never an error.
  local l=""
  IFS= read -r l < "$1" 2>/dev/null
  printf '%s' "$l"
  return 0
}

wv_findings_count() {
  # wv_findings_count <file> -> the count on the FIRST `^FINDINGS: [0-9]+$`
  # line, base 10 (so `FINDINGS: 08` is 8, not an octal error). Returns 1 when
  # the gating scan did not run (it has already warned W-STATE) and 2 when the
  # file carries no such line.
  local file="$1" line
  wv_scan "$file" '^FINDINGS: [0-9]+$' || return 1
  [ "$WV_SCAN_COUNT" != "0" ] || return 2
  line="$(command grep -m1 -E '^FINDINGS: [0-9]+$' "$file" 2>/dev/null)"
  line="${line#FINDINGS: }"
  case "$line" in ''|*[!0-9]*) return 2 ;; esac
  WV_AC_FINDINGS_N="$((10#$line))"
  printf '%s' "$WV_AC_FINDINGS_N"
  return 0
}

wv_screenshot_check() {
  # wv_screenshot_check -> 0 when `.wave/screenshots/` holds at least one file
  # matching `^green-.+\.png$` with a size above zero; otherwise it prints the
  # detail for the W-ARTIFACT reason and returns 1.
  #
  # This one requirement is prose in spec section 6's table rather than a column
  # of phases.tsv (the table has no screenshot column), so it is keyed here on
  # the phase code and on `ui`, and the reason names the required FORM — "add a
  # screenshot" is not an instruction anything can follow deterministically.
  local dir="$WV_WAVE_DIR/screenshots"
  local f base empty_stem=0 zero=""
  if [ ! -d "$dir" ]; then
    printf 'no .wave/screenshots/ directory at all (the wave needs one file matching ^green-.+\\.png$ with size > 0)'
    return 1
  fi
  for f in "$dir"/green-*.png; do
    [ -f "$f" ] || continue
    base="${f##*/}"
    base="${base#green-}"
    base="${base%.png}"
    if [ -z "$base" ]; then
      empty_stem=1
      continue
    fi
    if [ ! -s "$f" ]; then
      zero="${f##*/}"
      continue
    fi
    return 0
  done
  if [ -n "$zero" ]; then
    printf '%s is 0 bytes (the wave needs one file matching ^green-.+\\.png$ with size > 0)' "$zero"
  elif [ "$empty_stem" = "1" ]; then
    printf 'green-.png has an empty stem (the wave needs one file matching ^green-.+\\.png$ with size > 0)'
  else
    printf 'no file in .wave/screenshots/ matches ^green-.+\\.png$ with size > 0'
  fi
  return 1
}

wv_artifact_check() {
  # wv_artifact_check <code> — judges the phase's hand-off artifact on disk and
  # sets WV_AC_RULE / WV_AC_ARGS (the block to emit, if any) plus WV_AC_FINDINGS
  # and WV_AC_OPEN (informational records). Returns 0 when the phase passes.
  #
  # Every shape comes out of the row: a plain path, a path plus a marker regex,
  # a GLOB with the marker `exists` (CCP), or `-` for a phase that hands nothing
  # over. Nothing here is keyed on a phase code except the `ui`-conditional
  # screenshot requirement, which spec section 6 states in prose because the
  # table has no column for it.
  local code="$1"
  WV_AC_RULE=""
  WV_AC_ARGS=()
  WV_AC_FINDINGS=""
  WV_AC_OPEN=""

  local artifact marker
  artifact="$(wv_row_get "$code" "$WV_COL_ARTIFACT")" || return 0
  marker="$(wv_row_get "$code" "$WV_COL_MARKER")"

  local path=""
  if [ -n "$artifact" ] && [ "$artifact" != "-" ]; then
    path="$(wv_artifact_rel "$artifact")"
    case "$artifact" in
      *'*'*)
        # A glob cell (CCP). At least one match must be a non-empty regular
        # file. A `*-precompact.md` in the same directory is named explicitly,
        # because an auto-compact writes one on its own and a reader who cannot
        # see why their checkpoint "does not count" will delete the guard.
        local g found=0
        for g in $path; do
          [ -f "$g" ] && [ -s "$g" ] && { found=1; break; }
        done
        if [ "$found" != "1" ]; then
          local dir="${path%/*}" detail="" pre=""
          for pre in "$dir"/*-precompact.md; do
            [ -f "$pre" ] && { detail="${pre##*/}"; break; }
          done
          if [ -n "$detail" ]; then
            WV_AC_ARGS=("$artifact (the directory holds $detail, and a PreCompact checkpoint does not satisfy $code)" \
                        "$code" "$artifact")
          else
            WV_AC_ARGS=("$artifact (no file matches)" "$code" "$artifact")
          fi
          WV_AC_RULE=W-ARTIFACT
          return 1
        fi
        ;;
      *)
        if [ ! -e "$path" ]; then
          WV_AC_ARGS=("$artifact" "$code" "$artifact")
          WV_AC_RULE=W-ARTIFACT
          return 1
        fi
        if [ ! -f "$path" ]; then
          WV_AC_ARGS=("$artifact (the path exists but is not a regular file)" "$code" "$artifact")
          WV_AC_RULE=W-ARTIFACT
          return 1
        fi
        if [ ! -s "$path" ]; then
          # An empty artifact is a MARKER failure, not a missing one: the phase
          # did create its file, and "it is empty" is the actionable sentence.
          WV_AC_ARGS=("${marker:--}" "$artifact (the file exists and is 0 bytes)")
          WV_AC_RULE=W-MARKER
          return 1
        fi
        if [ -n "$marker" ] && [ "$marker" != "-" ] && [ "$marker" != "exists" ]; then
          # wv_scan, not wv_scan_count: the count matters, and so does the
          # W-STATE the library queues when the scan did NOT run. Read through a
          # command substitution that warning would be queued in a subshell and
          # lost, and this hook would report a clean scan of a file it never
          # managed to read (Global Constraint 7).
          if wv_scan "$path" "$marker"; then
            if [ "$WV_SCAN_COUNT" = "0" ]; then
              WV_AC_ARGS=("$marker" "$artifact (first line: \"$(wv_first_line "$path")\")")
              WV_AC_RULE=W-MARKER
              return 1
            fi
          fi
          # An ABSENT count is a FAILED scan, never a clean zero: the warning is
          # queued, and a hook that measured nothing allows (Global Constraint 4).
        fi
        # Informational, for any row: the OPEN: items a review artifact carries.
        # Recorded, never gated on — the TDE-RED gate re-reads dr.md at dispatch
        # time so that there is one source of truth (AC-147, AC-215).
        if wv_scan "$path" '^OPEN:'; then
          [ "$WV_SCAN_COUNT" = "0" ] || WV_AC_OPEN="$WV_SCAN_COUNT"
        fi
        ;;
    esac
  fi

  # The ui-conditional screenshot requirement (spec section 6's table, prose).
  if [ "$code" = "TDE-GREEN" ] && [ "$WV_UI" = "true" ]; then
    local sdetail
    if ! sdetail="$(wv_screenshot_check)"; then
      WV_AC_ARGS=(".wave/screenshots/green-<name>.png ($sdetail)" "$code" \
                  ".wave/screenshots/green-<name>.png")
      WV_AC_RULE=W-ARTIFACT
      return 1
    fi
  fi

  # The findings count, from the row's `findings` column. Its ABSENCE is not
  # judged here: the dependent `BF-<X>` dispatch judges that (AC-92, AC-225), so
  # one place decides instead of two that can disagree.
  local fcode
  fcode="$(wv_row_get "$code" "$WV_COL_FINDINGS")"
  if [ -n "$fcode" ] && [ "$fcode" != "-" ]; then
    local ffile="$WV_WAVE_DIR/findings/$fcode.md"
    if [ -f "$ffile" ]; then
      # Not a command substitution, for the same reason as the scans above: this
      # runs wv_scan, and its W-STATE has to survive.
      if wv_findings_count "$ffile" >/dev/null; then
        WV_AC_FINDINGS="$WV_AC_FINDINGS_N"
      fi
    fi
  fi
  return 0
}

# ---------------------------------------------------------------------------
# 5. State writes. Each one is its own locked read-modify-write through the
#    library, so a failure warns W-STATE and leaves the file untouched.
# ---------------------------------------------------------------------------

wv_jq_str() {
  # wv_jq_str <value> -> that value as a properly escaped JSON string literal,
  # for splicing into a jq filter built as text (post-agent.sh's own idiom).
  jq -Rn --arg v "${1:-}" '$v'
}

wv_stale_successors() {
  # wv_stale_successors <code> -> the phases, transitively AFTER <code>, that
  # state.json currently records as `done`. A failed re-run of <code> invalidates
  # every one of them, and a successor left reading `done` is how a failed re-run
  # gets masked by the earlier success.
  local code="$1"
  local frontier="$code" next seen="" line rec c after
  local -a codes=()
  # One pass per generation over the table; the DAG is small and this keeps
  # the walk obviously terminating. The cap is the row count so a longer chain
  # cannot be truncated by a leftover literal.
  local guard=0 n_rows=0
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in ''|'#'*|"code"$'\t'*) continue ;; esac
    n_rows=$((n_rows + 1))
  done < "$WV_PHASES_TSV"
  [ "$n_rows" -gt 0 ] || n_rows=1
  while [ -n "$frontier" ] && [ "$guard" -lt "$n_rows" ]; do
    guard=$((guard + 1))
    next=""
    while IFS= read -r line || [ -n "$line" ]; do
      case "$line" in ''|'#'*|"code"$'\t'*) continue ;; esac
      rec="${line//$'\t'/$'\x1f'}"
      local -a cells=()
      IFS=$'\x1f' read -r -a cells <<<"$rec"
      c="${cells[0]:-}"
      after="${cells[4]:-}"
      [ -n "$c" ] || continue
      case " $seen $frontier " in *" $c "*) continue ;; esac
      local p
      for p in ${frontier//,/ }; do
        case ",$after," in
          *",$p,"*) next="${next:+$next }$c"; break ;;
        esac
      done
    done < "$WV_PHASES_TSV"
    seen="${seen:+$seen }$frontier"
    frontier="${next// /,}"
    for c in $next; do codes+=("$c"); done
  done
  local out=""
  for c in "${codes[@]:-}"; do
    [ -n "$c" ] || continue
    if [ "$(printf '%s' "$WV_STATE" | jq -r --arg c "$c" '((.phases // {})[$c].status // "")' 2>/dev/null)" = "done" ]; then
      out="${out:+$out }$c"
    fi
  done
  printf '%s' "$out"
  return 0
}

# ---------------------------------------------------------------------------
# 6. Main.
# ---------------------------------------------------------------------------

WV_STOP_AGENT=""
WV_STOP_PHASE="unknown"
WV_STOP_ROLE="unknown"
WV_STOP_REQ="unknown"
WV_STOP_RES="unknown"
# Where WV_STOP_RES came from. "" is the launch's tool_response, as post-agent.sh
# recorded it on the joined record (or "unknown" when nothing did); "transcript"
# is the model the agent's own transcript records, filled at this stop because
# the launch record had none (see wv_resolve_from_transcript).
WV_STOP_RES_FROM=""
# true | false when a requested and a resolved TIER were both readable and
# compared; "" when no comparison was made. Never re-derived by the `stopped`
# bookkeeping, which only ever adds status/stopped to the record.
WV_STOP_DOWNGRADED=""
# 1 when this stop may fill an unknown resolved model from the transcript: the
# launch was recovered from the sidecar here, or the joined record was written
# by such an earlier stop (it has no tool_use_id, which post-agent.sh always
# writes) and still holds no resolved model.
WV_STOP_FILL=0
WV_STOP_JOINED=0
WV_STOP_SEEN=0        # this agent has already been ledgered (a replay/second stop)
WV_STOP_GATED=0       # the phase table applies to this stop
declare -a WV_STOP_WARN=()   # rendered rule warnings for the ledger + state

wv_neutralise() {
  # wv_neutralise <text> -> the same text with `W-` rewritten to `W_`.
  #
  # Every argument that reaches a reason is neutralised, because the arguments
  # carry text this hook did not write: a model id out of the transcript, the
  # first line of an artifact a subagent authored. A reason must contain exactly
  # ONE `W-` token — its own rule id — or the harness (and a reader) cannot tell
  # which rule fired. Same construction, and the same reason, as pre-agent.sh's
  # wv_rule_deny; the template is never touched, only the arguments.
  printf '%s' "${1//W-/W_}"
}

wv_stop_warn() {
  # wv_stop_warn <rule> [args…] — SubagentStop has no additionalContext channel,
  # so its warn channel is `state.phases[<phase>].warned` plus `warn:[…]` on the
  # ledger line (the corpus convention behind AC-395). Queued here, written by
  # the phase record and the ledger line below.
  local rule="$1"
  shift
  local -a args=()
  local arg
  for arg in "$@"; do args+=("${arg//W-/W_}"); done
  WV_STOP_WARN+=("$(wv_render "$rule" "${args[@]:-}")")
  return 0
}

wv_stop_block() {
  # wv_stop_block <rule> [args…] — wv_block with every argument neutralised.
  local rule="$1"
  shift
  if [ "$#" -eq 0 ]; then
    wv_block "$rule"
    return
  fi
  local -a args=()
  local arg
  for arg in "$@"; do args+=("${arg//W-/W_}"); done
  wv_block "$rule" "${args[@]}"
}

wv_was_blocked_for() {
  # wv_was_blocked_for <rule> — true when `active[<id>].blocked` already records
  # that rule for this agent. Reads `blocked_rules`, which wv_main fills once.
  case ",${blocked_rules:-}," in
    *",$1,"*) return 0 ;;
  esac
  return 1
}

wv_ledger_has_agent() {
  # wv_ledger_has_agent <id> — true when the ledger already holds a line for that
  # agent. This is the dedupe question in its most durable form — the ledger is
  # the record that must hold one line per agent — and it is read together with
  # the spool, because a line waiting there is a line the next drain appends.
  local ledger="$WV_WAVE_DIR/ledger.jsonl" id="$1"
  [ -f "$ledger" ] || return 1
  jq -Rr --arg id "$id" 'fromjson? // empty | select((.agent // "") == $id) | "hit"' \
    "$ledger" 2>/dev/null | command grep -q '^hit$'
}

wv_bg_running() {
  # Recorded ids intersect only measured running shell rows. Missing or
  # malformed payload arrays are unmeasured, never evidence of an orphan.
  jq -cne --argjson state "$WV_STATE" --argjson input "$WV_JSON" --arg id "$WV_STOP_AGENT" '
    ($state.bg_tasks // {}) as $map
    | if ($map | type) != "object" then error("invalid task map") else
      ($map[$id] // []) as $ids
      | if ($ids | type) != "array" then error("invalid task ids")
        elif any($ids[]; type != "string") then error("invalid task id")
        elif ($input.background_tasks | type) != "array" then []
        else [$input.background_tasks[] | select(type == "object")
          | select(.status == "running" and .type == "shell")
          | .id | select(type == "string") | select(. as $task | $ids | index($task))] | unique
        end
      end' 2>/dev/null
}

wv_bg_stop_metadata() {
  # Missing maps are optional; corrupt maps or per-agent values are unmeasured.
  jq -cne --argjson state "$WV_STATE" --arg id "$WV_STOP_AGENT" '
    ($state.bg_blocked | if . == null then {} else . end) as $blocked
    | ($state.bg_orphaned | if . == null then {} else . end) as $orphaned
    | if ($blocked | type) != "object" or ($orphaned | type) != "object"
      then error("invalid background stop maps") else
        ($blocked[$id] // false) as $latch
        | ($orphaned[$id] | if . == null then {ids: []} else . end) as $row
        | if ($latch | type) != "boolean" or ($row | type) != "object"
          then error("invalid background stop record")
          elif ($row.ids | type) != "array" then error("invalid orphan ids")
          elif any($row.ids[]; type != "string") then error("invalid orphan id")
          else {latched: $latch, orphans: $row.ids} end
      end' 2>/dev/null
}

WV_STOP_RECOVERED=0
# Copied byte-for-byte from post-agent.sh's WV_TAG_RE (which is itself a copy of
# pre-agent.sh's grammar, for the reason stated in post-agent.sh's header).
WV_STOP_TAG_RE='^\[W:([^] ]+) P:([A-Z0-9-]+) R:(lead|executor|reviewer|scanner|writer)\]'

wv_recover_launch() {
  # wv_recover_launch <agent transcript path> — recovers phase, role and the
  # requested model when `state.active` holds no record for this agent YET.
  #
  # post-agent.sh is wired to PostToolUse(Agent) and is the only writer of
  # state.active for a background dispatch. For a FOREGROUND Agent dispatch
  # the client delivers PostToolUse only when the Task returns — after every
  # SubagentStop of that agent — so the join would otherwise fall to
  # "unknown" and no phase would be judged. The client writes
  # <agent transcript>.meta.json beside the transcript at launch.
  #
  # Fails closed: no sidecar, no description, a description with no tag, or a
  # tag whose wave field is not this wave leaves every WV_STOP_* default in
  # place and the caller warns as today. Reads `.description` only (the
  # sidecar has no prompt field).
  local path="${1:-}" meta desc model
  WV_STOP_RECOVERED=0
  [ -n "$path" ] || return 1
  meta="${path%.jsonl}.meta.json"
  [ -f "$meta" ] || return 1
  desc="$(jq -r 'if (.description | type) == "string" then .description else "" end' "$meta" 2>/dev/null)"
  [ -n "$desc" ] || return 1
  [[ "$desc" =~ $WV_STOP_TAG_RE ]] || return 1
  [ "${BASH_REMATCH[1]}" = "$WV_WAVE" ] || return 1
  WV_STOP_PHASE="${BASH_REMATCH[2]}"
  WV_STOP_ROLE="${BASH_REMATCH[3]}"
  model="$(jq -r 'if (.model | type) == "string" then .model else "" end' "$meta" 2>/dev/null)"
  [ -n "$model" ] && WV_STOP_REQ="$model"
  WV_STOP_RECOVERED=1
  return 0
}

wv_sidecar_wave_mismatch() {
  # True when the launch sidecar carries a well-formed tag for a DIFFERENT
  # wave. post-agent.sh's warn path still records that dispatch (AC-200) as
  # phase untagged / role unknown; the block path refuses it.
  local path="${1:-}" meta desc
  [ -n "$path" ] || return 1
  meta="${path%.jsonl}.meta.json"
  [ -f "$meta" ] || return 1
  desc="$(jq -r 'if (.description | type) == "string" then .description else "" end' "$meta" 2>/dev/null)"
  [ -n "$desc" ] || return 1
  [[ "$desc" =~ $WV_STOP_TAG_RE ]] || return 1
  [ "${BASH_REMATCH[1]}" != "$WV_WAVE" ]
}

wv_brief() {
  # wv_brief <text> <max> -> the text, cut to <max> characters plus an ellipsis.
  jq -nr --arg t "${1:-}" --argjson n "${2:-40}" \
    'if ($t | length) > $n then $t[0:$n] + "…" else $t end'
}

wv_resolve_from_transcript() {
  # wv_resolve_from_transcript <agent transcript path> — fills WV_STOP_RES from
  # the model the agent transcript records, when this stop may (WV_STOP_FILL)
  # and the launch record has none. Reuses wv_transcript_stats' modal model
  # (read as data, never executed), so the id is one whose tier the same vote
  # already counted. A transcript that is missing, incomplete, or names no model
  # hooks/models.tsv maps leaves "unknown" and says so with W-RESOLVE-UNKNOWN,
  # naming the transcript. Then, for a transcript id, the tier check post-agent.sh
  # would have made: W-DOWNGRADE when it is below the requested tier.
  local path="${1:-}"
  if [ "$WV_STOP_FILL" = "1" ] && [ "$WV_STOP_RES" = "unknown" ]; then
    if [ "$WV_TS_INCOMPLETE" = "0" ] && [ -n "$WV_TS_MODEL" ]; then
      WV_STOP_RES="$WV_TS_MODEL"
      WV_STOP_RES_FROM="transcript"
    else
      local where why
      where="$(wv_rel "$path")"
      [ -n "$where" ] || where="(no path in the payload)"
      if [ "${#where}" -gt 80 ]; then where="…${where: -80}"; fi
      if [ "$WV_TS_INCOMPLETE" = "1" ]; then
        why="held no complete model-reply turn"
      else
        case "$WV_TS_NOTE" in
          "no transcript") why="is absent" ;;
          "transcript too large") why="is over the size cap" ;;
          "transcript unreadable") why="is unreadable" ;;
          *) why="names no model hooks/models.tsv maps" ;;
        esac
      fi
      wv_stop_warn W-RESOLVE-UNKNOWN "resolved model" \
        "the sidecar records none and transcript $where $why"
    fi
  fi
  if [ "$WV_STOP_RES_FROM" = "transcript" ]; then
    local req_t res_t
    req_t="$(wv_tier "$WV_STOP_REQ")"
    res_t="$(wv_tier "$WV_STOP_RES")"
    WV_STOP_DOWNGRADED=""
    case "$req_t$res_t" in
      [1-4][1-4])
        if [ "$res_t" -lt "$req_t" ]; then
          WV_STOP_DOWNGRADED="true"
          wv_stop_warn W-DOWNGRADE "$(wv_brief "$WV_STOP_REQ" 40)" "$(wv_brief "$WV_STOP_RES" 60)"
        else
          WV_STOP_DOWNGRADED="false"
        fi
        ;;
    esac
  fi
  return 0
}

wv_main() {
  wv_parse_stdin || return 0
  # Wired to SubagentStop only. Any other event has not been measured by this
  # script and says nothing (Global Constraint 3).
  [ "$WV_EVENT" = "SubagentStop" ] || return 0
  wv_project_root || return 0
  wv_state_read || return 0

  WV_STOP_AGENT="$WV_AGENT_ID"
  if [ -z "$WV_STOP_AGENT" ]; then
    # Every measured SubagentStop payload carries agent_id. Without it there is
    # nothing to join on and nothing to dedupe against, so a ledger line would
    # collide with every other such stop: report and stop.
    wv_warn W-STATE "a SubagentStop payload arrived with no agent_id, so it could not be joined to a launch record or ledgered; nothing was recorded for it"
    return 0
  fi

  local stop_active last_len transcript
  stop_active="$(wv_json 'if (.stop_hook_active // false) == true then "true" else "false" end')"
  [ "$stop_active" = "true" ] || stop_active="false"
  # jq counts Unicode scalar values, which is what "characters" means for the
  # 2,000-character cap (spec section 9's own definition).
  last_len="$(wv_json '(.last_assistant_message // "") | tostring | length')"
  case "$last_len" in ''|*[!0-9]*) last_len=0 ;; esac
  transcript="$(wv_json 'if has("agent_transcript_path") then ((.agent_transcript_path // "") | tostring) else "" end')"

  # ---- the join ----------------------------------------------------------
  local rec
  rec="$(printf '%s' "$WV_STATE" | jq -r --arg id "$WV_STOP_AGENT" '
      ((.active // {})[$id]) as $a
      | if ($a | type) == "object"
        then [ "1", ($a.phase // ""), ($a.role // ""), ($a.requested_model // ""),
               ($a.resolved_model // ""), ($a.status // ""),
               (if ($a.resolved_from // "") == "transcript" then "transcript" else "" end),
               (if ($a.downgraded | type) == "boolean" then ($a.downgraded | tostring) else "" end),
               (if ($a | has("tool_use_id")) then "1" else "0" end),
               "end" ] | join("\u001f")
        else "0" end' 2>/dev/null)"
  local joined_status="" joined_tuid="" rec_end=""
  if [ "${rec%%$'\x1f'*}" = "1" ]; then
    IFS=$'\x1f' read -r WV_STOP_JOINED WV_STOP_PHASE WV_STOP_ROLE WV_STOP_REQ \
      WV_STOP_RES joined_status WV_STOP_RES_FROM WV_STOP_DOWNGRADED joined_tuid rec_end <<<"$rec"
    [ -n "$WV_STOP_PHASE" ] || WV_STOP_PHASE="unknown"
    [ -n "$WV_STOP_ROLE" ] || WV_STOP_ROLE="unknown"
    [ -n "$WV_STOP_REQ" ] || WV_STOP_REQ="unknown"
    [ -n "$WV_STOP_RES" ] || WV_STOP_RES="unknown"
    # A record written by a recovering stop (no tool_use_id) whose transcript
    # could not name the model then may still be filled now.
    if [ "$joined_tuid" = "0" ] && [ "$WV_STOP_RES" = "unknown" ]; then
      WV_STOP_FILL=1
    fi
  else
    WV_STOP_JOINED=0
    case "$WV_MODE" in
      solo)
        # Solo mode ledgers an untagged dispatch under phase SOLO (spec
        # section 6), and post-agent.sh normally records exactly that; an
        # unjoined stop in solo mode is the same thing one event earlier.
        WV_STOP_PHASE="SOLO"
        ;;
      *)
        if wv_recover_launch "$transcript"; then
          local req_brief
          req_brief="$(jq -n --arg m "$WV_STOP_REQ" \
            'if ($m | length) > 40 then $m[0:40] + "…" else $m end')"
          wv_warn W-STATE "SubagentStop for agent $WV_STOP_AGENT recovered phase $WV_STOP_PHASE, role $WV_STOP_ROLE and requested model $req_brief from the launch sidecar beside the agent transcript; the resolved model is read from the agent transcript"
          WV_STOP_FILL=1
        elif [ "$WV_ENFORCE" = "warn" ] && wv_sidecar_wave_mismatch "$transcript"; then
          # Mirror post-agent.sh: under enforce:warn a tag for another wave is
          # still spent, so it is recorded as untagged / unknown (AC-200),
          # never the stale tag's phase.
          WV_STOP_PHASE="untagged"
          WV_STOP_ROLE="unknown"
          WV_STOP_RECOVERED=1
          wv_warn W-STATE "SubagentStop for agent $WV_STOP_AGENT recovered a dispatch tag for another wave; under enforce=warn it is ledgered as phase untagged"
        else
          wv_warn W-STATE "SubagentStop for agent $WV_STOP_AGENT found no state.active record to join, so post-agent.sh did not run for its launch (or the dispatch predates this wave); its spend is ledgered under phase \"unknown\" and no phase was judged"
        fi
        ;;
    esac
  fi
  # The library records a warning against a phase; from here we know it.
  WV_PHASE="$WV_STOP_PHASE"

  # The phase table applies only to a full/demo wave, only to a phase that IS a
  # row, and only when that row RUNS IN THIS MODE (spec section 6: `modes` is
  # `full`, `demo` or `full,demo`, and phases.tsv is not consulted at all in solo
  # mode). Without the mode clause a demo wave judged a full-only phase: it wrote
  # `phases.BC` and `rounds["BC/scanner"]` for a row that has no place in a demo
  # wave at all, which then unblocks a later `after: BC` for free.
  local row_ok=0 row_modes=""
  if wv_row_line "$WV_STOP_PHASE" >/dev/null; then
    row_ok=1
    row_modes="$(wv_row_get "$WV_STOP_PHASE" "$WV_COL_MODES")"
  fi
  case "$WV_MODE" in
    full|demo)
      if [ "$row_ok" = "1" ]; then
        case ",$row_modes," in
          *",$WV_MODE,"*)
            WV_STOP_GATED=1
            ;;
          *)
            wv_warn W-STATE "hooks/phases.tsv gives $WV_STOP_PHASE the modes \"$row_modes\", which do not include this wave's mode \"$WV_MODE\", so the phase was not judged at this stop and no round was counted; the dispatch should not have been tagged P:$WV_STOP_PHASE in a $WV_MODE wave"
            ;;
        esac
      fi
      ;;
  esac

  # ---- the transcript and the tier --------------------------------------
  # The settle runs FIRST and outside the lock (like the read it guards), so a
  # fan-out of agents stopping at once never queues behind each other's waits.
  wv_transcript_settle "$transcript"
  wv_transcript_stats "$transcript"
  wv_resolve_from_transcript "$transcript"

  local tier_ok="null" tier_verified="false" req_name="-" req_rank=""
  if [ "$WV_STOP_GATED" = "1" ]; then
    local rolecol
    if rolecol="$(wv_role_column "$WV_STOP_ROLE")"; then
      case "$rolecol" in
        lead) req_name="$(wv_row_get "$WV_STOP_PHASE" "$WV_COL_LEAD")" ;;
        executor) req_name="$(wv_row_get "$WV_STOP_PHASE" "$WV_COL_EXECUTOR")" ;;
        reviewer) req_name="$(wv_row_get "$WV_STOP_PHASE" "$WV_COL_REVIEWER")" ;;
      esac
      [ -n "$req_name" ] || req_name="-"
    fi
  fi
  if [ "$req_name" != "-" ] && [ -n "$WV_TS_TIER" ]; then
    req_rank="$(wv_tier_rank "$req_name")" || req_rank=""
    case "$req_rank" in
      1|2|3|4)
        tier_verified="true"
        if [ "$WV_TS_TIER" -ge "$req_rank" ]; then
          tier_ok="true"
        else
          tier_ok="false"
          wv_stop_warn W-TAINT "$(wv_tier_name "$WV_TS_TIER")" "$req_name" \
            "$WV_TS_MODEL (phase $WV_STOP_PHASE)"
        fi
        ;;
    esac
  fi

  # ---- the write phase, under ONE lock acquisition -----------------------
  #
  # Everything below writes, and it all takes the same `.wave/lock`. Taken once,
  # here, for three reasons: the whole of this stop's record lands atomically;
  # nested acquisitions cost nothing (the library counts depth); and — the
  # binding one — a hook that took the lock separately for the drain, the state
  # write and the ledger append would wait out `flock -w 10` up to three times
  # over, and a SubagentStop hook has to be back inside the timeout it
  # advertises (AC-254: exit 0 within timeout + 1s).
  #
  # The expensive reads (the transcript, above) are deliberately OUTSIDE it, so
  # twenty agents stopping at once do not queue behind each other's file reads.
  #
  # When it cannot be taken at all, this hook has measured nothing it can record:
  # no phase is judged, no round moves, and the ledger line goes straight to the
  # spool — without waiting a second time — for the next acquisition to drain.
  local have_lock=0
  if wv_lock_acquire; then
    have_lock=1
    # Re-read after waiting: background launch writes may have won this lock.
    if ! wv_state_read; then wv_lock_release; return 0; fi
    # A line an earlier hook could not write reaches the ledger before this one
    # reads it for the dedupe, and before the W-BUDGET gate sums it.
    wv_ledger_drain_locked
  else
    wv_warn W-STATE "$(wv_lock_detail), so no phase was judged and no round was counted for agent $WV_STOP_AGENT; its ledger line is spooled instead"
  fi

  # Which rules has this agent already been blocked for? THE block-once key.
  #
  # `stop_hook_active` is not that key and cannot be: the measured log
  # (probe2-worktree-stopblock.log) records three stops for one agent, and the
  # flag is FALSE on the third — a hook keyed on the flag alone blocks the same
  # agent for the same reason again, and again, up to the harness's block cap.
  # A record survives every stop; a flag on one payload does not.
  local blocked_rules
  blocked_rules="$(printf '%s' "$WV_STATE" | jq -r --arg id "$WV_STOP_AGENT" \
    'try ((((.active // {})[$id].blocked) // []) | join(",")) catch ""' 2>/dev/null)"

  # Has this agent already been LEDGERED? That, and not "has it stopped before",
  # is the dedupe question: a stop that blocked for a lean return deliberately
  # leaves the ledger line to the stop that follows it, so keying the dedupe on
  # the stop record would lose that line for good. The spool counts as ledgered —
  # a line waiting there is a line the next drain will append.
  if wv_ledger_has_agent "$WV_STOP_AGENT" \
    || [ -f "$WV_WAVE_DIR/ledger.pending/$WV_STOP_AGENT.json" ]; then
    WV_STOP_SEEN=1
  fi

  # ---- the lean-return facts, before anything is recorded ----------------
  #
  # Length only: whether it BLOCKS also depends on stop_hook_active, and whether
  # the ledger line waits for the next stop also depends on the artifact verdict
  # below.
  local lean_blocked_before=0
  wv_was_blocked_for W-LONG-RETURN && lean_blocked_before=1

  local long_return="false"
  if [ "$last_len" -gt "$WV_LONG_RETURN_CAP" ]; then long_return="true"; fi
  if [ "$lean_blocked_before" = "1" ]; then
    # This agent was already blocked once for a long return. Whatever length the
    # summary it has come back with is, the FACT stays on its ledger line (spec
    # section 8.5) — including on the deferred line this stop is about to write.
    long_return="true"
  fi
  local block_lean=0
  case "$WV_MODE" in
    full|demo)
      # The one-shot key is `lean_blocked_before`, read from the record — not
      # `stop_hook_active`. Keyed on the flag, a second stop carrying a SHORT
      # return was blocked again ("has 1999") and, because a lean-return block
      # defers the ledger line, that line was then never written at all: the
      # agent's whole spend vanished.
      #
      # `have_lock` is part of the condition too, because the block is only safe
      # as a one-shot: what stops the next stop from blocking again is the record
      # it leaves, and a hook that cannot write cannot leave one.
      if [ "$long_return" = "true" ] && [ "$stop_active" = "false" ] \
        && [ "$WV_STOP_SEEN" = "0" ] && [ "$have_lock" = "1" ] \
        && [ "$lean_blocked_before" = "0" ]; then
        block_lean=1
      fi
      ;;
    *)
      # Section 8 is not enforced in solo mode (spec section 6), so a long return
      # is neither blocked nor recorded there.
      long_return="false"
      ;;
  esac

  # ENFORCE=WARN turns the lean-return block into a recorded warning, HERE —
  # before the one-shot `long_return` marker below reads `block_lean`, because that
  # marker exists to stop a SECOND block and under warn mode there was no first
  # one. Clearing block_lean also un-defers the ledger line: it is deferred only so
  # a blocked agent's following stop can carry the final totals, and warn mode has
  # no following stop to wait for, so deferring would lose the spend entirely.
  #
  # The channel is wv_stop_warn, not lib.sh's wv_block warn path: that path
  # appends a SECOND, differently-shaped ledger line ({event, agent_id, phase,
  # warn}) beside this script's own closed-key-set line, and two lines for one
  # agent break the dedupe key the scorecard and the budget gate both read.
  if [ "$WV_ENFORCE" = "warn" ] && [ "$block_lean" = "1" ]; then
    wv_stop_warn W-LONG-RETURN "$last_len" "$WV_STOP_PHASE" "$WV_STOP_ROLE" "$WV_STOP_AGENT"
    block_lean=0
  fi

  local ts
  ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

  # ---- 1. the stop record, and the round counter with it ------------------
  #
  # First, because everything below reads "is any other agent of this phase still
  # running" and that answer is only true once this agent's own stop is on the
  # record. Written once: a second stop by the same agent must leave state.json
  # byte-identical (AC-237), so an already-`stopped` record is left alone.
  #
  # The round predicate is evaluated INSIDE the filter, under the lock, on the
  # state as it is on disk — not on the copy this process read at startup. Twenty
  # agents stopping at once each read a state in which nineteen siblings were
  # still running, so a predicate evaluated out here would leave the counter at
  # zero for the whole group. A round is one concurrent GROUP of the same phase
  # and role (spec section 8.7): that is why a fanout of three PDT writers is one
  # round and never three.
  # Only for an agent there IS a launch record for: writing `active[<id>]` for an
  # agent nothing launched would invent the phantom entry post-agent.sh refuses to
  # invent (AC-199), and it would be a record of a phase and role nobody knows.
  # A RECOVERED launch is not a phantom: the phase and role come from the client's
  # own launch record on disk, so it writes the same stop record a joined one does
  # (post-agent.sh, which runs after it in this ordering, merges rather than
  # overwrites — see its wv_write_active).
  if [ "$have_lock" = "1" ] \
    && { [ "$WV_STOP_JOINED" = "1" ] || [ "$WV_STOP_RECOVERED" = "1" ]; } \
    && [ "$joined_status" != "stopped" ]; then
    local id_lit ts_lit upd
    id_lit="$(wv_jq_str "$WV_STOP_AGENT")"
    ts_lit="$(wv_jq_str "$ts")"
    upd="$(printf '.active[%s] = ((.active[%s] // {phase: %s, role: %s, requested_model: %s, resolved_model: "unknown"}) + {status: "stopped", stopped: %s})' \
      "$id_lit" "$id_lit" "$(wv_jq_str "$WV_STOP_PHASE")" "$(wv_jq_str "$WV_STOP_ROLE")" \
      "$(wv_jq_str "$WV_STOP_REQ")" "$ts_lit")"
    if [ "$WV_STOP_GATED" = "1" ]; then
      local key_lit phase_lit role_lit
      key_lit="$(wv_jq_str "$WV_STOP_PHASE/$WV_STOP_ROLE")"
      phase_lit="$(wv_jq_str "$WV_STOP_PHASE")"
      role_lit="$(wv_jq_str "$WV_STOP_ROLE")"
      upd="$upd | (if (([ ((.active // {}) | to_entries[])"
      upd="$upd | select(.key != $id_lit)"
      upd="$upd | select(((.value.phase // \"\") == $phase_lit))"
      upd="$upd | select(((.value.role // \"\") == $role_lit))"
      upd="$upd | select(((.value.status // \"\") != \"stopped\")) ] | length) == 0)"
      upd="$upd then .rounds[$key_lit] = (((.rounds[$key_lit] // 0) | if type == \"number\" then . else 0 end) + 1) else . end)"
    fi
    wv_state_update "$upd"
  fi
  # The transcript-resolved model on the record, filled once: only while the
  # record still says "unknown", so a replayed stop leaves state.json
  # byte-identical (AC-237) and a tool_response id post-agent.sh wrote is never
  # replaced. `downgraded` rides with it; nothing later overwrites either key.
  if [ "$have_lock" = "1" ] && [ "$WV_STOP_RES_FROM" = "transcript" ] \
    && { [ "$WV_STOP_JOINED" = "1" ] || [ "$WV_STOP_RECOVERED" = "1" ]; }; then
    local fill_lit
    fill_lit="$(jq -nc --arg m "$WV_STOP_RES" --arg d "$WV_STOP_DOWNGRADED" \
      '{resolved_model: $m, resolved_from: "transcript"}
       + (if $d == "true" then {downgraded: true} elif $d == "false" then {downgraded: false} else {} end)')"
    if [ -n "$fill_lit" ]; then
      wv_state_update "$(printf '.active[%s] |= (if (type == "object") and ((.resolved_model // "unknown") == "unknown") then . + %s else . end)' \
        "$(wv_jq_str "$WV_STOP_AGENT")" "$fill_lit")"
    fi
  fi

  # The one-shot marker for the lean-return block, written beside the stop record
  # and inside the same held lock: the stop that follows the block reads it and
  # still records long_return on the ledger line, whatever length the summary it
  # comes back with is (spec section 8.5).
  if [ "$have_lock" = "1" ] && [ "$block_lean" = "1" ]; then
    wv_state_update "$(printf '.active[%s] = ((.active[%s] // {}) + {long_return: true})' \
      "$(wv_jq_str "$WV_STOP_AGENT")" "$(wv_jq_str "$WV_STOP_AGENT")")"
  fi

  local bg_running="[]" bg_orphans="[]" bg_latched="false" bg_detail=""
  if [ "$have_lock" = "1" ]; then
    case "$WV_MODE" in
      full|demo)
        if ! bg_running="$(wv_bg_running)"; then
          wv_warn W-STATE 'background task state could not be measured; no background verdict was recorded'
          bg_running="[]"
        fi
        local bg_metadata
        if bg_metadata="$(wv_bg_stop_metadata)"; then
          bg_latched="$(printf '%s' "$bg_metadata" | jq -r '.latched')"
          bg_orphans="$(printf '%s' "$bg_metadata" | jq -c '.orphans')"
        else
          wv_warn W-STATE 'background latch or orphan state could not be measured; no background verdict was recorded'
          bg_running="[]"
        fi
        ;;
    esac
  fi

  # ---- 2. the artifact, at the closing role's stop, last one out ----------
  local status_new="" prev_status="" existing_agent="" verdict_rule=""
  local -a verdict_args=()
  prev_status="$(printf '%s' "$WV_STATE" | jq -r --arg c "$WV_STOP_PHASE" '((.phases // {})[$c].status // "")' 2>/dev/null)"
  existing_agent="$(printf '%s' "$WV_STATE" | jq -r --arg c "$WV_STOP_PHASE" '((.phases // {})[$c].agent // "")' 2>/dev/null)"

  local closing=""
  if [ "$WV_STOP_GATED" = "1" ]; then
    closing="$(wv_closing_role "$WV_STOP_PHASE")" || closing=""
  fi
  local is_closing=0 rolecol2=""
  if [ -n "$closing" ] && rolecol2="$(wv_role_column "$WV_STOP_ROLE")"; then
    [ "$rolecol2" = "$closing" ] && is_closing=1
  fi

  local verdict_blocked_before=0
  if [ "$have_lock" = "1" ] && [ "$is_closing" = "1" ]; then
    local siblings
    siblings="$(wv_running_siblings "$WV_STOP_PHASE")"
    if [ -z "$siblings" ]; then
      if wv_artifact_check "$WV_STOP_PHASE"; then
        status_new="done"
      elif [ "$WV_ENFORCE" = "warn" ]; then
        # ENFORCE=WARN, and the conversion happens HERE rather than at the block
        # at the bottom of this function, for two reasons.
        #
        # The phase status. AC-395 requires the phase `done` with
        # `warned:["W-ARTIFACT"]`: warn mode allows the hand-off and leaves a
        # record of what it allowed. Converting later, after `status_new` had
        # already been set to artifact-missing / failed / redo, would allow the
        # stop and still record the phase as not settled — the wave would stall on
        # a phase nothing was ever going to block.
        #
        # The ledger line's SHAPE. lib.sh's wv_block has a warn path of its own,
        # and it appends a SECOND, differently-shaped line ({event, agent_id,
        # phase, warn}) beside this script's own closed-key-set line. Two lines
        # for one agent breaks the dedupe key the scorecard and the budget gate
        # both read, and a reader cannot tell which is the record. Routing through
        # wv_stop_warn puts the same rendered text on THIS stop's own single
        # ledger line (`warn:[…]`) and on the phase's `warned` list, which is the
        # warn channel AC-395 actually names for an event with no
        # additionalContext.
        status_new="done"
        wv_stop_warn "$WV_AC_RULE" "${WV_AC_ARGS[@]}"
      else
        verdict_rule="$WV_AC_RULE"
        verdict_args=("${WV_AC_ARGS[@]}")
        wv_was_blocked_for "$verdict_rule" && verdict_blocked_before=1
        # Three outcomes, and the difference between them is what the next
        # dispatch reads:
        #   failed            this agent was ALREADY blocked for exactly this
        #                     rule, came back, and still has not produced the
        #                     artifact. There is nothing further this hook can do
        #                     — it must not block a third time — so the phase is
        #                     recorded as settled-failed and the wave stops on it.
        #   redo              a phase the state recorded as done now fails, so a
        #                     failed re-run can never be masked by the earlier
        #                     success (and its successors go stale).
        #   artifact-missing  the ordinary first failure. The RULE id on the block
        #                     (W-ARTIFACT vs W-MARKER) says which way the hand-off
        #                     was unacceptable.
        if [ "$verdict_blocked_before" = "1" ]; then
          status_new="failed"
        elif [ "$prev_status" = "done" ]; then
          status_new="redo"
        else
          status_new="artifact-missing"
        fi
      fi
    else
      # The closing role has stopped and the check was SKIPPED because a sibling
      # of the same phase is still open. For a live fan-out that is correct and
      # temporary. For a sibling that was killed, rate-limited, or whose own
      # SubagentStop never arrived, it is a wave that waits for an event that will
      # not come — silently, because the skip writes nothing at all. So the skip
      # is reported, and the report names WHO it is waiting for.
      wv_warn W-STATE "$WV_STOP_PHASE's closing role ($WV_STOP_ROLE, agent $WV_STOP_AGENT) stopped while state.active still shows these agents of the same phase running: $siblings — so the artifact check was skipped and the phase was not judged; if those agents are gone (killed, rate-limited, or their SubagentStop was lost), remove their entries from state.active in $WV_STATE_FILE and re-dispatch $WV_STOP_PHASE's closing role"
    fi
  fi

  local emit_rule=""
  if [ -n "$verdict_rule" ] && [ "$stop_active" = "false" ] \
    && [ "$verdict_blocked_before" = "0" ]; then
    emit_rule="$verdict_rule"
  elif [ "$block_lean" = "1" ]; then
    emit_rule=W-LONG-RETURN
  fi

  # Background waiting is below artifact and long-return precedence. Only a
  # durable prior latch arms failure; the payload flag merely disarms a block.
  if [ "$bg_running" != "[]" ] && [ "$WV_STOP_SEEN" = "0" ]; then
    # Join JSON strings without splitting embedded newlines. The sentinel
    # preserves a trailing newline through command substitution; wv_block
    # JSON-escapes the rendered reason with jq --arg at the emission site.
    bg_detail="$(printf '%s' "$bg_running" | jq -r '
      . as $ids | (.[0:5] | join(", "))
      | if ($ids | length) > 5 then . + ", …" else . end
      | if length > 120 then .[0:119] + "…" else . end
      | . + "\u001f"')"
    bg_detail="${bg_detail%$'\x1f'}"
    if [ "$WV_ENFORCE" = "warn" ] || [ "$bg_latched" = "true" ]; then
      local bg_filter
      bg_filter=".bg_orphaned[$(wv_jq_str "$WV_STOP_AGENT")] = {phase: $(wv_jq_str "$WV_STOP_PHASE"), ids: $bg_running}"
      if wv_state_update "$bg_filter"; then
        bg_orphans="$bg_running"
      fi
      # Warning delivery is independent of whether the orphan write succeeds.
      if [ "$WV_ENFORCE" = "warn" ]; then
        wv_stop_warn W-BGWAIT "$bg_detail"
      fi
    elif [ -z "$emit_rule" ] && [ "$stop_active" = "false" ]; then
      # Never emit without a persisted latch, including on a failed write.
      if wv_state_update ".bg_blocked[$(wv_jq_str "$WV_STOP_AGENT")] = true"; then
        emit_rule=W-BGWAIT
        status_new=""
      fi
    fi
  fi
  # A replay retains its orphan verdict even after the payload prunes the ids.
  if [ "$bg_orphans" != "[]" ] && [ "$WV_ENFORCE" != "warn" ] \
    && [ "$WV_STOP_GATED" = "1" ]; then
    status_new="failed"
  fi

  local warnjson="[]" warns_new=0
  if [ "${#WV_STOP_WARN[@]}" -gt 0 ]; then
    warnjson="$(jq -nc --args '$ARGS.positional' "${WV_STOP_WARN[@]}")"
    # How many of them are not ALREADY on the phase's record. A replayed stop
    # renders the same warning text again, and appending it again is how
    # `phases[X].warned` grew 1 -> 2 -> 3 across three identical stops and made
    # `state.json` differ every time. The list is a SET.
    warns_new="$(printf '%s' "$WV_STATE" | jq -r --arg c "$WV_STOP_PHASE" --argjson w "$warnjson" \
      'try ((((.phases // {})[$c].warned) // []) as $have
            | [ $w[] | select(([$have[]] | index(.)) == null) ] | length) catch ($w | length)' 2>/dev/null)"
    case "$warns_new" in ''|*[!0-9]*) warns_new=1 ;; esac
  fi

  # ---- 3. the phase record -----------------------------------------------
  #
  # Skipped entirely when the SAME agent stops again with the same verdict, which
  # is what keeps a second stop byte-identical (AC-236, AC-237) while still
  # letting a LATER stop record a real change — the agent that was blocked for a
  # missing artifact and has now written it marks its phase done on its second
  # stop, which is the whole point of blocking it.
  if [ -n "$status_new" ]; then
    local same=0
    if [ "$status_new" = "$prev_status" ] && [ "$existing_agent" = "$WV_STOP_AGENT" ] \
      && [ "$warns_new" = "0" ]; then
      same=1
    fi
    if [ "$same" = "0" ]; then
      local newrec
      newrec="$(jq -nc --arg s "$status_new" --arg at "$ts" --arg agent "$WV_STOP_AGENT" \
        --arg prev "$prev_status" --arg findings "$WV_AC_FINDINGS" --arg open "$WV_AC_OPEN" \
        --argjson tainted "$([ "$tier_ok" = "false" ] && printf 'true' || printf 'false')" '
          {status: $s, at: $at, agent: $agent}
          + (if $prev == "" then {} else {prev: $prev} end)
          + (if $findings == "" then {} else {findings: ($findings | tonumber)} end)
          + (if $open == "" then {} else {open: ($open | tonumber)} end)
          + (if $tainted then {tainted: true} else {} end)')"
      local tainted_extra="{}"
      if [ "$tier_ok" = "false" ]; then
        tainted_extra="$(jq -nc --arg m "$WV_TS_MODEL" --arg used "$(wv_tier_name "$WV_TS_TIER")" \
          --arg req "$req_name" '{tainted_model: $m, tainted_used: $used, tainted_required: $req}')"
      fi
      local code_lit
      code_lit="$(wv_jq_str "$WV_STOP_PHASE")"
      local filter
      filter="$(printf '.phases[%s] = ((.phases[%s] // {} | with_entries(select(.key == "warned"))) + %s + %s | .warned = (((.warned // []) + %s) | unique) | if ((.warned | length) == 0) then del(.warned) else . end)' \
        "$code_lit" "$code_lit" "$newrec" "$tainted_extra" "$warnjson")"
      # A failed re-run invalidates every successor the state still calls done.
      if [ "$status_new" = "redo" ]; then
        local s
        for s in $(wv_stale_successors "$WV_STOP_PHASE"); do
          filter="$filter | .phases[$(wv_jq_str "$s")].stale = true"
        done
      fi
      wv_state_update "$filter"
    fi
  fi

  # ---- 4. the ledger line ------------------------------------------------
  #
  # One per agent_id, with the closed key set of spec section 9 plus only the
  # optional keys that section names (its v0.3.0 list includes the two below,
  # transcript_incomplete and bg_orphaned). Two of them describe `resolved`:
  #   resolved_from  "transcript" when `resolved` is the model the agent's own
  #                  transcript records (a foreground dispatch: this stop ran
  #                  before post-agent.sh, and the ledger is append-only, so no
  #                  later hook can correct the line). ABSENT means the id is the
  #                  launch's tool_response.resolvedModel as post-agent.sh
  #                  recorded it, or "unknown" when nothing could name it.
  #   downgraded     true | false when a requested and a resolved tier were both
  #                  readable and compared (by this hook for a transcript id, by
  #                  post-agent.sh for a tool_response id); absent when not
  #                  compared; sticky once true.
  # The line is appended even when the phase failed its artifact check — the
  # tokens were spent either way, and a wave that hides failed spend cannot be
  # scored.
  #
  # The one stop that does NOT write it is the one that blocks for a lean return
  # and nothing else: that agent is about to keep working (it has a report to
  # write), so its totals are not final, and a line written now would dedupe the
  # real one away.
  # WHICH rule this stop will emit, decided once, here, because three later
  # things read it: whether the ledger line waits for the next stop, what goes on
  # `active[<id>].blocked`, and what reaches stdout.
  #
  # An artifact verdict outranks a long return (the precedence pinned in
  # hooks/reasons.tsv), `stop_hook_active` disarms the artifact block, and the
  # RECORD disarms both — a rule already blocked for this agent is never blocked
  # for it again.

  local defer_ledger=0
  if [ "$emit_rule" = "W-LONG-RETURN" ] || [ "$emit_rule" = "W-BGWAIT" ]; then
    defer_ledger=1
  fi
  # Orphan settlement owns this stop's ledger line even if a different rule
  # blocks the return. Never postpone that durable orphan evidence again.
  [ "$bg_orphans" = "[]" ] || defer_ledger=0

  if [ "$WV_STOP_SEEN" = "0" ] && [ "$defer_ledger" = "0" ]; then
    local extras
    extras="$(jq -nc --arg note "$WV_TS_NOTE" --arg skipped "$WV_TS_SKIPPED" \
      --arg excluded "$WV_TS_EXCLUDED" --arg turns "$WV_TS_TURNS" \
      --argjson incomplete "$([ "$WV_TS_INCOMPLETE" = "1" ] && printf 'true' || printf 'false')" \
      --argjson bg "$bg_orphans" --argjson long "$long_return" --argjson warn "$warnjson" \
      --arg resfrom "$WV_STOP_RES_FROM" --arg downgraded "$WV_STOP_DOWNGRADED" '
        {}
        + (if $resfrom == "transcript" then {resolved_from: "transcript"} else {} end)
        + (if $downgraded == "true" then {downgraded: true}
           elif $downgraded == "false" then {downgraded: false} else {} end)
        + (if $incomplete then {transcript_incomplete: true} else {} end)
        + (if $note != "" then {note: $note}
           elif ($excluded | tonumber) > 0 then
             {note: ("\($excluded) of \($turns) model replies were excluded from the tier vote (no message.model, a model with no known tier, or output_tokens 0)")}
           else {} end)
        + (if ($skipped | tonumber) > 0 then {skipped_lines: ($skipped | tonumber)} else {} end)
        + (if ($bg | length) > 0 then {bg_orphaned: $bg} else {} end)
        + (if $long then {long_return: true} else {} end)
        + (if ($warn | length) > 0 then {warn: $warn} else {} end)')"
    local line
    line="$(jq -nc --arg agent "$WV_STOP_AGENT" --arg phase "$WV_STOP_PHASE" \
      --arg role "$WV_STOP_ROLE" --arg requested "$WV_STOP_REQ" --arg resolved "$WV_STOP_RES" \
      --argjson tier_ok "$tier_ok" --argjson tier_verified "$tier_verified" \
      --argjson input "$WV_TS_INPUT" --argjson output "$WV_TS_OUTPUT" \
      --argjson cache_read "$WV_TS_CACHE_READ" --argjson cache_create "$WV_TS_CACHE_CREATE" \
      --argjson turns "$WV_TS_TURNS" --arg stopped "$ts" --argjson extras "$extras" '
        {agent: $agent, phase: $phase, role: $role, requested: $requested, resolved: $resolved,
         tier_ok: $tier_ok, tier_verified: $tier_verified, input: $input, output: $output,
         cache_read: $cache_read, cache_create: $cache_create, turns: $turns, stopped: $stopped}
        + $extras')"
    if [ -n "$line" ]; then
      if [ "$have_lock" = "1" ]; then
        wv_ledger_append "$line"
      else
        wv_ledger_spool "$line"
      fi
    else
      wv_warn W-STATE "the ledger line for agent $WV_STOP_AGENT could not be rendered, so this step is missing from the token ledger"
    fi
  fi

  # ---- 5. the block-once record -------------------------------------------
  #
  # Written under the SAME held lock as everything else, before the object
  # reaches stdout: the record is what makes the block a one-shot, and a block
  # emitted without it would be repeated on the agent's next stop (the measured
  # log shows a third stop with stop_hook_active FALSE, so the flag cannot carry
  # this).
  if [ "$have_lock" = "1" ] && [ -n "$emit_rule" ] && [ "$emit_rule" != "W-BGWAIT" ]; then
    local id_lit2 rule_lit
    id_lit2="$(wv_jq_str "$WV_STOP_AGENT")"
    rule_lit="$(wv_jq_str "$emit_rule")"
    wv_state_update "$(printf '.active[%s] = ((.active[%s] // {}) + {blocked: (((.active[%s].blocked // []) + [%s]) | unique)})' \
      "$id_lit2" "$id_lit2" "$id_lit2" "$rule_lit")"
  fi

  if [ "$have_lock" = "1" ]; then
    wv_lock_release
  fi

  # ---- does THIS call close the wave? -------------------------------------
  #
  # Decided once, here, from the same facts the close below acts on: no block
  # (the four block rules return before the close), no failed check, a phase
  # recorded done, and the wave now complete. The leftover warning of a call
  # that will attempt the close is DEFERRED to the close report: it names the
  # scorecard, i.e. it is the close's pointer, so it and its marker wait until
  # state.json says the wave is actually closed. A failed close then marks
  # nothing and the next closing stop retries the whole composition.
  #
  # Only a when=phase row triggers the close. An anytime row (AD) is outside
  # the completeness walk, so its stop on a wave that is already complete but
  # still active (a failed closer, a scope change that skipped the remaining
  # rows) must not close it either (tests/cases/complete-ad-no-close.sh).
  local will_close=0 trig_when
  trig_when="$(wv_row_get "$WV_STOP_PHASE" "$WV_COL_WHEN" 2>/dev/null)"
  case "$emit_rule" in
    W-BGWAIT|W-ARTIFACT|W-MARKER|W-LONG-RETURN) : ;;
    *)
      if [ -z "$verdict_rule" ] && [ "$status_new" = "done" ] && [ "$trig_when" = "phase" ] && wv_wave_complete; then
        will_close=1
      fi
      ;;
  esac

  # ---- leftover inventory -------------------------------------------------
  #
  # Taken at the closing role's stop of a FINAL row (a when=phase row of the
  # mode that no other when=phase row of the mode names in `after`; full:
  # VB, COMMIT, CL, CCP; demo: TEET — wv_final_row derives it) WHATEVER that
  # stop's resulting status is, as long as every OTHER when=phase row of the
  # mode is settled; and at the stop that completes the wave. A wave that
  # ends on a failed or artifact-missing final row never completes (the
  # completeness check is strict, and a person closes such a wave with bare
  # scripts/wave-close.sh), and it is exactly the wave most likely to leave
  # runaway work behind, so its inventory must not depend on completing.
  #
  # Before the block below, so a blocked final row is still inventoried. The
  # warning is informational; the phase outcome and the block are unchanged.
  # The flock is already released.
  #
  # Only a call that does NOT close the wave warns here (with its once-per-
  # wave marker); a closing call's warning is composed by wv_close_announce
  # once the close is confirmed (see will_close above).
  local lo_due=0
  case "$status_new" in
    done|failed|artifact-missing|redo)
      if wv_final_row "$WV_STOP_PHASE" && wv_wave_complete "$WV_STOP_PHASE"; then
        lo_due=1
      elif [ "$status_new" = "done" ] && wv_wave_complete; then
        lo_due=1
      fi
      if [ "$lo_due" = "1" ]; then
        wv_lo_collect "$WV_STOP_AGENT"
        wv_lo_write_checkpoint
        # EMIT FIRST, MARK SECOND — the marker silences every later Stop and
        # SubagentStop in the wave, so it is written only once the warning
        # has actually been queued. A failed emit leaves the wave unmarked
        # and the next eligible stop retries
        # (tests/cases/leftover-433-warn-before-mark.sh).
        if [ "$will_close" = "0" ] && [ "$WV_LO_WARN" = "1" ] && [ ! -f "$WV_WAVE_DIR/.leftover-warned" ]; then
          # `then` is on its own line deliberately: reason-corpus.sh's arity
          # gate reads a call site to the end of its line, so a trailing
          # `; then` counts as a second argument to this one-specifier
          # template. Collapsing these two lines re-trips that gate.
          if wv_rule_warn W-LEFTOVER "$WV_LO_SUMMARY"
          then
            mkdir -p "$WV_WAVE_DIR" 2>/dev/null
            : > "$WV_WAVE_DIR/.leftover-warned" 2>/dev/null
          fi
        fi
      fi
      ;;
  esac

  # ---- the one block, and the wave-complete close -------------------------
  #
  # Both are last, so every record above is already on disk whichever way this
  # goes, and `stop_hook_active` disarms every block path without disarming any
  # of the recording.
  case "$emit_rule" in
    W-BGWAIT)
      wv_stop_block W-BGWAIT "$bg_detail"
      return 0
      ;;
    W-ARTIFACT|W-MARKER)
      wv_stop_block "$emit_rule" "${verdict_args[@]}"
      return 0
      ;;
    W-LONG-RETURN)
      wv_stop_block W-LONG-RETURN "$last_len" "$WV_STOP_PHASE" "$WV_STOP_ROLE" "$WV_STOP_AGENT"
      return 0
      ;;
  esac

  # No block. A phase that failed its check is still not closed out, so the
  # wave-complete close is reached only by a phase that is genuinely done.
  if [ -n "$verdict_rule" ]; then
    return 0
  fi

  if [ "$will_close" = "1" ]; then
    wv_close_if_complete
    wv_close_report
  fi
  return 0
}

WV_CLOSE_RC=0
WV_CLOSE_ERR=""

wv_close_if_complete() {
  # Hands the close to scripts/wave-close.sh --if-complete. Its stdout is
  # captured and asserted EMPTY: that script's --if-complete contract says it
  # prints only to stderr, and this hook's stdout may carry nothing but its
  # own single JSON object. Its exit status and the first line of its stderr
  # are kept (WV_CLOSE_RC / WV_CLOSE_ERR) for wv_close_report, which decides
  # from state.json — not from this status — whether the wave closed.
  local closer="$WV_PLUGIN_DIR/scripts/wave-close.sh"
  WV_CLOSE_RC=0
  WV_CLOSE_ERR=""
  if [ ! -f "$closer" ]; then
    WV_CLOSE_RC=127
    WV_CLOSE_ERR="scripts/wave-close.sh is missing from the plugin"
    return 1
  fi
  local out errf
  errf="$(mktemp "${TMPDIR:-/tmp}/wave-close-err.XXXXXX" 2>/dev/null)" || errf=""
  if [ -n "$errf" ]; then
    out="$(CLAUDE_PROJECT_DIR="$WV_ROOT" bash "$closer" --if-complete 2>"$errf")"
    WV_CLOSE_RC=$?
    WV_CLOSE_ERR="$(head -n 1 "$errf" 2>/dev/null)"
    rm -f "$errf"
  else
    out="$(CLAUDE_PROJECT_DIR="$WV_ROOT" bash "$closer" --if-complete 2>/dev/null)"
    WV_CLOSE_RC=$?
  fi
  if [ -n "$out" ]; then
    wv_warn W-STATE "scripts/wave-close.sh --if-complete wrote to stdout ($out), which would corrupt this hook's JSON channel; the output was discarded and the wave may not be closed"
  fi
  return "$WV_CLOSE_RC"
}

wv_close_report() {
  # The close-time warnings, emitted only once state.json says the wave is
  # ACTUALLY closed. A close that did not happen (a lock race, an unwritable
  # .wave/, a missing closer) gets a W-STATE saying so and naming the remedy,
  # and nothing else: no W-SCORECARD and no W-LEFTOVER (both are the pointer
  # of a closed wave), no W-UNDELIVERED (there is no recorded verdict), and
  # no marker — not even .leftover-warned when the inventory found leftovers.
  # The next closing stop retries the close and, once it succeeds, announces
  # all of it; a Stop meanwhile says "complete but not closed" (stop.sh).
  #
  # When it did close: wv_close_announce, the composition stop.sh uses in
  # solo mode (SubagentStop's warnings go to stderr, one after another;
  # stdout stays empty). delivery is read back from the state file with jq
  # directly: wv_state_read refuses a closed wave.
  local closed delivery excerpt
  closed="$(jq -r '.status // empty' "$WV_STATE_FILE" 2>/dev/null)"
  if [ "$closed" != "closed" ]; then
    excerpt="$(wv_list_cap 1 40 '' "${WV_CLOSE_ERR:-no message}")"
    wv_rule_warn W-STATE "wave $WV_WAVE is complete but could not be closed (wave-close.sh exit $WV_CLOSE_RC: $excerpt); nothing announced or marked, the next closing stop retries; close it with \`scripts/wave-close.sh\`"
    return 0
  fi
  delivery="$(jq -r '.delivery // empty' "$WV_STATE_FILE" 2>/dev/null)"
  [ "$delivery" = "null" ] && delivery=""
  wv_close_announce "$delivery"
  return 0
}

wv_main
# SubagentStop has no additionalContext channel, so queued library warnings go
# to stderr; a block has already written the event's one JSON object.
wv_emit_flush
exit 0
