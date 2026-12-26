#!/usr/bin/env bash
# scripts/wave-scorecard.sh — renders .wave/ledger.jsonl as a scorecard
# (spec section 9): phase, role, model, output tokens, budget, ratio, rework
# count, plus (for TDE-GREEN) output tokens per changed line from
# `git diff --shortstat <base_sha>` and the passing-test count from
# .wave/green.md, and it ends with the section "## Lessons": for each done row that
# has a lessons topic and a file, whether that file holds a lessons block of this
# wave; the wave's MISSES figures (not counted in a solo wave, which has no
# rows); and the checker's result for the project lessons file. When the topic
# map, the rows of the state or the table of the rows cannot be read, the section
# says so and names the file.
#
# Usage:
#   wave-scorecard.sh [--out <path>]
#
# Default output path is <project>/.wave/scorecard.md (the path
# scripts/hooks/stop.sh's W-SCORECARD pointer names); --out overrides it.
# The table is ALSO printed to stdout, plain text, so a human running this
# by hand sees it immediately without opening the file.
#
# This is a lifecycle script, not a hook: it prints plain human-readable
# text, uses `set -u` (never `set -e`, Global Constraint 8), and exits 0
# with a clear message when there is no project, no wave, or no ledger to
# score -- a scorecard with nothing to show is not an error. A state.json that
# cannot be read or parsed, or that holds no object, is one: the script says so,
# exits 1 and writes nothing, so an earlier scorecard stays as it is.
#
# Design choices this script makes that spec section 9 leaves open (no AC
# in ac-final.md governs the scorecard's exact rendering), recorded here
# rather than only in the task report:
#   - One table row per ledger line (the ledger IS the source the table
#     renders), not one row per phase: a fanned-out phase or a reworked one
#     legitimately has more than one agent, and collapsing them would hide
#     exactly the rework this table exists to surface.
#   - "Budget" and "Ratio" are phase-level (hooks/budgets.tsv has no
#     per-role column): the budget shown on every row of a phase is that
#     phase's EFFECTIVE budget (its budgets.tsv row x its phases.tsv fanout
#     column, spec section 9), and the ratio is that phase's cumulative
#     ledger output divided by the effective budget -- the same figure
#     pre-agent.sh's own W-BUDGET gate would compute, so this table and that
#     gate can never quietly disagree.
#   - "Rework count" is rounds - 1 for that phase/role (state.json's
#     rounds["<phase>/<role>"], read verbatim from lib.sh's own key shape):
#     the first round is the initial attempt, not yet a rework: a phase/role that ran
#     once shows rework 0, one that had to run twice shows rework 1.
set -u

WV_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/hooks/lib.sh
source "$WV_SCRIPT_DIR/hooks/lib.sh"

wv_die() {
  printf 'wave-scorecard.sh: %s\n' "$*" >&2
  exit 1
}

out_path=""
while [ $# -gt 0 ]; do
  case "$1" in
    --out)
      [ $# -ge 2 ] || wv_die "--out requires a value"
      out_path="$2"; shift 2 ;;
    *)
      wv_die "unknown argument: $1" ;;
  esac
done

# ---------------------------------------------------------------------------
# 1. Project root. Reuses lib.sh's wv_project_root (CLAUDE_PROJECT_DIR, else
#    cwd with a worktree suffix stripped, else the nearest ancestor holding
#    .wave/state.json) -- a closed wave still has a state.json, so this
#    keeps working after the wave is closed, which is exactly when a human
#    is most likely to run this by hand.
# ---------------------------------------------------------------------------

if ! wv_project_root; then
  printf 'wave-scorecard.sh: no project with a .wave/state.json was found from %s; nothing to score.\n' "$PWD"
  exit 0
fi

wave_dir="$WV_ROOT/.wave"
ledger="$wave_dir/ledger.jsonl"
state_file="$wave_dir/state.json"

if [ -f "$state_file" ]; then
  [ -r "$state_file" ] \
    || wv_die "$state_file cannot be read; make it readable, then run this again. Nothing was written."
  # -s reads the whole file, so an empty one is not taken for a good one.
  jq -es 'length > 0' "$state_file" >/dev/null 2>&1 \
    || wv_die "$state_file is not valid JSON; repair or restore it, then run this again. Nothing was written."
  jq -es 'all(.[]; type == "object")' "$state_file" >/dev/null 2>&1 \
    || wv_die "$state_file is not a valid wave state; repair or restore it, then run this again. Nothing was written."
fi

wv_sc_delivery="$(jq -r 'if has("delivery") then (.delivery|tostring) else empty end' "$state_file" 2>/dev/null)"
[ "$wv_sc_delivery" = "null" ] && wv_sc_delivery=""

lo_section="$(wv_lo_latest_section "$wave_dir")"
if [ ! -s "$ledger" ] && [ -z "$lo_section" ] && [ -z "$wv_sc_delivery" ]; then
  printf 'wave-scorecard.sh: no ledger at %s; no spend is recorded, so there is nothing to score.\n' "$ledger"
  exit 0
fi

[ -s "$ledger" ] || ledger=/dev/null

[ -n "$out_path" ] || out_path="$wave_dir/scorecard.md"

# ---------------------------------------------------------------------------
# 2. hooks/phases.tsv (fanout per phase) and hooks/budgets.tsv (output-token
#    budget per phase), both read from the PLUGIN directory (WV_PLUGIN_DIR,
#    set by lib.sh), never the project root -- these are the framework's own
#    policy data, not per-project state.
# ---------------------------------------------------------------------------

wv_sc_fanout_for() {
  # Reuses lib.sh's own wv_row_get/WV_COL_FANOUT (section 7b) rather than
  # re-parsing hooks/phases.tsv by hand: tab is IFS WHITESPACE, so a bare
  # `IFS=$'\t' read` collapses the empty "after" cell on the AC/AD rows and
  # silently shifts every column after it (lib.sh's wv_row_line docstring) --
  # exactly the bug a from-scratch parser here would reintroduce.
  local phase="$1" fo
  fo="$(wv_row_get "$phase" "$WV_COL_FANOUT" 2>/dev/null)"
  printf '%s' "${fo:-1}"
}

wv_sc_budget_for() {
  local phase="$1" code tokens
  local budgets_tsv="$WV_PLUGIN_DIR/hooks/budgets.tsv"
  [ -f "$budgets_tsv" ] || { printf ''; return; }
  while IFS=$'\t' read -r code tokens; do
    case "$code" in ''|'#'*|code) continue ;; esac
    if [ "$code" = "$phase" ]; then
      printf '%s' "$tokens"
      return
    fi
  done < "$budgets_tsv"
  printf ''
}

# ---------------------------------------------------------------------------
# 3. Read the ledger: skip lines that do not parse (a torn or interleaved
#    line is a lock defect elsewhere, never a reason for this script to
#    crash -- Global Constraint 8).
# ---------------------------------------------------------------------------

wv_sc_rounds_for() {
  # wv_sc_rounds_for <phase> <role> -> state.rounds["<phase>/<role>"], or
  # empty when state.json is unreadable or the key is absent.
  local phase="$1" role="$2"
  [ -f "$state_file" ] || { printf ''; return; }
  jq -r --arg k "$phase/$role" '.rounds[$k] // empty' "$state_file" 2>/dev/null
}

declare -A wv_sc_phase_total=()

# First pass: per-phase output total (for the ratio column).
while IFS= read -r line; do
  [ -n "$line" ] || continue
  jq -e . >/dev/null 2>&1 <<<"$line" || continue
  phase="$(jq -r '.phase // "unknown"' <<<"$line")"
  output="$(jq -r '.output // 0' <<<"$line")"
  case "$output" in ''|*[!0-9]*) output=0 ;; esac
  wv_sc_phase_total["$phase"]=$(( ${wv_sc_phase_total["$phase"]:-0} + output ))
done < "$ledger"

wv_sc_ratio_for() {
  # wv_sc_ratio_for <phase> -> "<total>/<effective-budget>" or "-" when the
  # phase has no budget row (spec section 9: "a phase with no budget row ...
  # never produces a W-BUDGET deny" -- the scorecard mirrors that: no budget
  # means no ratio, not a divide-by-zero).
  local phase="$1" total budget fanout effective
  total="${wv_sc_phase_total[$phase]:-0}"
  budget="$(wv_sc_budget_for "$phase")"
  if [ -z "$budget" ] || [ "$budget" = "0" ]; then
    printf '-'
    return
  fi
  fanout="$(wv_sc_fanout_for "$phase")"
  case "$fanout" in ''|*[!0-9]*) fanout=1 ;; esac
  effective=$(( budget * fanout ))
  [ "$effective" -gt 0 ] || { printf '-'; return; }
  awk -v t="$total" -v e="$effective" 'BEGIN { printf "%.2fx", t / e }'
}

# ---------------------------------------------------------------------------
# 4. Render the table.
# ---------------------------------------------------------------------------

wv_sc_out=""
wv_sc_append() { wv_sc_out="${wv_sc_out}$*"$'\n'; }

wv_wave_id="$(jq -r '.wave // "unknown"' "$state_file" 2>/dev/null)"
[ -n "$wv_wave_id" ] && [ "$wv_wave_id" != "null" ] || wv_wave_id="unknown"

wv_sc_append "# Wave $wv_wave_id scorecard"
if [ -n "$wv_sc_delivery" ]; then
  wv_sc_append ""
  wv_sc_append "## Delivery"
  wv_sc_append ""
  case "$wv_sc_delivery" in
    undelivered)
      wv_sc_append "- undelivered. Reasons from .wave/ben-close.md:"
      if [ -f "$wave_dir/ben-close.md" ]; then
        wv_sc_reasons="$(awk '
          BEGIN { go=0; n=0 }
          go && n<20 { print "- " $0; n++ }
          /^BENEFIT: (DELIVERED|UNDELIVERED)$/ && !go { go=1 }
        ' "$wave_dir/ben-close.md")"
        # Each quoted line is capped at 200 characters of reason text (an
        # ellipsis marks the cut) as well as the 20-line cap above, so one
        # runaway line cannot swamp the document. awk has already prefixed
        # "- ", which is not counted.
        while IFS= read -r line; do
          [ -n "$line" ] || continue
          if [ "${#line}" -gt 202 ]; then
            line="${line:0:202}…"
          fi
          wv_sc_append "$line"
        done <<<"$wv_sc_reasons"
      fi
      ;;
    unverified)
      wv_sc_append "- unverified: the benefit was never checked at close."
      ;;
    delivered)
      wv_sc_append "- delivered."
      ;;
    not-applicable)
      wv_sc_append "- not-applicable: this wave did not require a benefit contract."
      ;;
    *)
      wv_sc_append "- $wv_sc_delivery"
      ;;
  esac
fi
wv_sc_append ""
wv_sc_append "| Phase | Role | Model | Output Tokens | Budget | Ratio | Rework |"
wv_sc_append "|---|---|---|---|---|---|---|"

n_rows=0
while IFS= read -r line; do
  [ -n "$line" ] || continue
  jq -e . >/dev/null 2>&1 <<<"$line" || continue
  n_rows=$((n_rows + 1))
  phase="$(jq -r '.phase // "unknown"' <<<"$line")"
  role="$(jq -r '.role // "unknown"' <<<"$line")"
  # The resolved id, and where it came from when that was not the launch's
  # tool_response: a foreground dispatch is ledgered at its stop, before the
  # launch record exists, from the model the agent transcript records. A
  # dispatch served below its requested tier (`downgraded: true`, written by
  # whichever hook compared the tiers) is marked with the tier it asked for.
  model="$(jq -r '
    [ (if (.resolved_from // "") == "transcript" then "from the agent transcript" else empty end),
      (if .downgraded == true then "DOWNGRADED from requested \(.requested // "unknown")" else empty end) ] as $notes
    | (.resolved // "unknown") + (if ($notes | length) > 0 then " (" + ($notes | join("; ")) + ")" else "" end)' <<<"$line")"
  output="$(jq -r '.output // 0' <<<"$line")"
  case "$output" in ''|*[!0-9]*) output=0 ;; esac

  budget="$(wv_sc_budget_for "$phase")"
  fanout="$(wv_sc_fanout_for "$phase")"
  case "$fanout" in ''|*[!0-9]*) fanout=1 ;; esac
  if [ -n "$budget" ] && [ "$budget" != "0" ]; then
    effective_budget=$(( budget * fanout ))
  else
    effective_budget="-"
  fi
  ratio="$(wv_sc_ratio_for "$phase")"

  rounds="$(wv_sc_rounds_for "$phase" "$role")"
  case "$rounds" in ''|*[!0-9]*) rework=0 ;; *) rework=$(( rounds > 0 ? rounds - 1 : 0 )) ;; esac

  wv_sc_append "| $phase | $role | $model | $output | $effective_budget | $ratio | $rework |"
done < "$ledger"

wv_sc_append ""

# ---------------------------------------------------------------------------
# 5. TDE-GREEN: output tokens per changed line, and the passing-test count.
# ---------------------------------------------------------------------------

tde_green_output="${wv_sc_phase_total[TDE-GREEN]:-0}"
base_sha="$(jq -r '.base_sha // empty' "$state_file" 2>/dev/null)"

changed_lines=""
if [ -n "$base_sha" ]; then
  shortstat="$(git -C "$WV_ROOT" diff --shortstat "$base_sha" 2>/dev/null)"
  ins="$(printf '%s' "$shortstat" | command grep -oE '[0-9]+ insertion' | command grep -oE '[0-9]+')"
  del="$(printf '%s' "$shortstat" | command grep -oE '[0-9]+ deletion' | command grep -oE '[0-9]+')"
  [ -n "$ins" ] || ins=0
  [ -n "$del" ] || del=0
  changed_lines=$(( ins + del ))
fi

wv_sc_append "## TDE-GREEN"
wv_sc_append ""
if [ "$tde_green_output" -gt 0 ] && [ -n "$changed_lines" ] && [ "$changed_lines" -gt 0 ]; then
  per_line="$(awk -v t="$tde_green_output" -v c="$changed_lines" 'BEGIN { printf "%.2f", t / c }')"
  wv_sc_append "- Output tokens: $tde_green_output"
  wv_sc_append "- Changed lines since $base_sha (\`git diff --shortstat\`): $changed_lines"
  wv_sc_append "- Output tokens per changed line: $per_line"
else
  wv_sc_append "- Output tokens: $tde_green_output"
  wv_sc_append "- Output tokens per changed line: unavailable (no base_sha, no diff, or no TDE-GREEN spend yet)"
fi

wv_sc_append ""
wv_sc_append "## Passing tests"
wv_sc_append ""

green_md="$wave_dir/green.md"
passing=""
if [ -f "$green_md" ]; then
  marker="$(command grep -oE '^GREEN-VERIFIED passing=[1-9][0-9]* failing=0$' "$green_md" 2>/dev/null | head -n1)"
  if [ -n "$marker" ]; then
    passing="$(printf '%s' "$marker" | command grep -oE 'passing=[0-9]+' | command grep -oE '[0-9]+')"
  fi
fi

if [ -n "$passing" ]; then
  wv_sc_append "- Passing tests (from $green_md): $passing"
else
  wv_sc_append "- Passing tests: unknown ($green_md is absent or has no GREEN-VERIFIED marker yet)"
fi

# ---------------------------------------------------------------------------
# 6. Lessons. The rows and their topics come from the map of the wave's own
#    copy of the catalogue, never from the installed one. A block, a MISSES line
#    and .wave/cl.md count only when they name this wave and their file is not
#    older than its start; .wave/cl.md counts only when the row CL is done.
#    Nothing here changes the exit code or writes into the project.
# ---------------------------------------------------------------------------

wv_sc_brief_value() {
  # wv_sc_brief_value <key> -> the rest of the first "<key>: " line of the brief
  # file, without a Windows line end.
  WV_SC_KEY="$1: " awk 'index($0, ENVIRON["WV_SC_KEY"]) == 1 {
      v = substr($0, length(ENVIRON["WV_SC_KEY"]) + 1); sub(/\r$/, "", v); print v; exit
    }' "$wave_dir/lessons-brief.md" 2>/dev/null
}

wv_sc_mtime() {
  # wv_sc_mtime <file> -> the time of its last change in epoch seconds, or
  # nothing. Each system has at least one of the three forms.
  local t
  t="$(date -r "$1" +%s 2>/dev/null)"
  case "$t" in ''|*[!0-9]*) t="$(stat -L -c %Y "$1" 2>/dev/null)" ;; esac
  case "$t" in ''|*[!0-9]*) t="$(stat -L -f %m "$1" 2>/dev/null)" ;; esac
  case "$t" in ''|*[!0-9]*) return 1 ;; esac
  printf '%s' "$t"
}

wv_sc_fresh() {
  # wv_sc_fresh <file> -> 0 when the file is not older than the start of the
  # wave, or when the state holds no start that can be read. A file whose age
  # cannot be told counts, and the section says that ages were not checked.
  [ -n "$wv_sc_start" ] || return 0
  local changed
  if ! changed="$(wv_sc_mtime "$1")"; then
    wv_sc_age_unknown=1
    return 0
  fi
  [ "$changed" -ge "$wv_sc_start" ]
}

wv_sc_has_block() {
  # wv_sc_has_block <file> -> 0 when a line starts with a block of this wave.
  # The id is compared as text and as a whole.
  WV_SC_HEAD="LESSONS: wave=$wv_wave_id " awk '
    index($0, ENVIRON["WV_SC_HEAD"]) == 1 { found = 1; exit }
    END { exit !found }' "$1" 2>/dev/null
}

wv_sc_read_misses() {
  # wv_sc_read_misses <file>: add the file's MISSES lines to the sums, unless
  # the file is from before this wave or its blocks all name another wave.
  local f="$1" shown="${1#"$WV_ROOT"/}" line bad_sum=0 unreadable=0
  local form='^MISSES: total=([0-9]{1,9}) new=([0-9]{1,9}) known=([0-9]{1,9}) covered=([0-9]{1,9}) single=([0-9]{1,9})$'
  local template='MISSES: total=<n> new=<n> known=<n> covered=<n> single=<n>'
  local total new known covered single
  [ -f "$f" ] || return 0
  wv_sc_fresh "$f" || return 0
  if [ ! -r "$f" ]; then
    wv_sc_miss_faults+=("- misses not readable: $shown")
    return 0
  fi
  if command grep -q '^LESSONS: wave=[^<]' "$f" 2>/dev/null && ! wv_sc_has_block "$f"; then
    return 0
  fi
  # The loop sees only the MISSES lines: a shell loop over every line of every
  # report is slow. With -a, a stray byte in a report does not hide its lines.
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%"${line##*[![:space:]]}"}"
    [ "$line" != "$template" ] || continue
    if ! [[ "$line" =~ $form ]]; then
      unreadable=1
      continue
    fi
    total=$((10#${BASH_REMATCH[1]}))
    new=$((10#${BASH_REMATCH[2]}))
    known=$((10#${BASH_REMATCH[3]}))
    covered=$((10#${BASH_REMATCH[4]}))
    single=$((10#${BASH_REMATCH[5]}))
    if [ $((new + known + covered + single)) -ne "$total" ]; then
      bad_sum=1
      continue
    fi
    wv_sc_miss_lines=$((wv_sc_miss_lines + 1))
    wv_sc_total=$((wv_sc_total + total))
    wv_sc_new=$((wv_sc_new + new))
    wv_sc_known=$((wv_sc_known + known))
    wv_sc_covered=$((wv_sc_covered + covered))
    wv_sc_single=$((wv_sc_single + single))
  done < <(command grep -a '^MISSES: ' "$f" 2>/dev/null)
  [ "$bad_sum" = 0 ] || wv_sc_miss_faults+=("- misses do not add up: $shown")
  [ "$unreadable" = 0 ] || wv_sc_miss_faults+=("- misses not readable: $shown")
}

wv_sc_project_lessons() {
  # The line on the project lessons file: the checker's RESULT line (with the
  # command that lists the faults), or why the file was not checked.
  local file result out status=0 errfile cause reason="" list=""
  local checker="$WV_PLUGIN_DIR/framework/lessons/check.py"
  file="$(wv_sc_brief_value 'project lessons')"
  if [ -z "$file" ]; then
    reason="the brief file names no project lessons file"
  elif { [ -e "$file" ] || [ -L "$file" ]; } && [ ! -f "$file" ]; then
    reason="not a regular file: $file"
  elif [ ! -f "$file" ]; then
    reason="there is no project lessons file"
  elif ! command -v python3 >/dev/null 2>&1; then
    reason="Python 3 is not available"
  elif [ ! -f "$checker" ]; then
    reason="the plugin folder has no check.py"
  else
    errfile="$(mktemp 2>/dev/null)" || errfile=/dev/null
    out="$(python3 -I "$checker" project "$file" 2>"$errfile")" || status=$?
    cause="$(tail -n 1 "$errfile" 2>/dev/null)"
    cause="${cause%$'\r'}"
    [ "$errfile" = /dev/null ] || rm -f "$errfile"
    result="${out##*$'\n'}"
    # The checker ends 0 or 1; any other code is no result, whatever it printed.
    [ "$status" -le 1 ] || result=""
    case "$result" in
      'RESULT project faults='*' files=0 '*)
        # It read no file, so the figures say nothing about this one.
        reason="$(printf '%s\n' "$out" | sed -n 's/^FAULT [^ ]* \(.*\):[0-9][0-9]*: /\1: /p' | head -n 1)"
        [ -n "$reason" ] || reason="the checker read no file" ;;
      'RESULT project faults='*)
        case "$result" in
          *' faults=0 '*) : ;;
          *) printf -v list '; to list them: python3 -I %q project %q' "$checker" "$file" ;;
        esac
        wv_sc_append "- project lessons: $result$list"
        return 0 ;;
      *)
        reason="the checker gave no result${cause:+: $cause}" ;;
    esac
  fi
  wv_sc_append "- project lessons: not checked ($reason)"
}

wv_sc_cleanup_file() {
  # For a done row CL: sets wv_sc_cl to the verdict on .wave/cl.md, and adds its
  # MISSES lines when its first line names this wave.
  local f="$wave_dir/cl.md" line
  if [ ! -e "$f" ] && [ ! -L "$f" ]; then
    wv_sc_cl="no file"
  elif [ ! -f "$f" ] || [ ! -r "$f" ]; then
    wv_sc_cl="file not readable"
    wv_sc_miss_faults+=("- misses not readable: ${f#"$WV_ROOT"/}")
  elif [ ! -s "$f" ]; then
    wv_sc_cl="empty file"
  else
    line="$(head -n 1 "$f" 2>/dev/null)"
    if [ "${line%$'\r'}" != "CLEANUP wave=$wv_wave_id" ]; then
      wv_sc_cl="no CLEANUP wave=$wv_wave_id first line"
      return 0
    fi
    wv_sc_cl="no block"
    if wv_sc_fresh "$f" && wv_sc_has_block "$f"; then wv_sc_cl="block"; fi
    wv_sc_read_misses "$f"
  fi
}

wv_scorecard_lessons() {
  local copy="$wave_dir/lesson-catalogue" brief="$wave_dir/lessons-brief.md"
  local topics rows="" done_codes code artifact f files found verdict started findings line reason=""

  wv_sc_append ""
  wv_sc_append "## Lessons"
  wv_sc_append ""

  topics="$(wv_sc_brief_value topics)"
  # A failed preparation leaves no copy, so its reason is read before the copy
  # is looked for.
  if [ -f "$brief" ] && [ -r "$brief" ] && [[ "$topics" == 'none ('* ]] \
      && [ "$(wv_sc_brief_value wave)" = "$wv_wave_id" ]; then
    reason="${topics#none }"
  elif [ ! -d "$copy" ]; then
    reason="(there is no copy of the catalogue)"
  elif [ ! -f "$brief" ]; then
    reason="(there is no brief file)"
  elif [ ! -r "$brief" ]; then
    reason="(the brief file cannot be read: $brief)"
  elif [ "$(wv_sc_brief_value wave)" != "$wv_wave_id" ]; then
    reason="(the brief file is of another wave)"
  elif [ -n "$topics" ] && [ ! -d "$topics" ]; then
    reason="(the brief file names a folder that does not exist: $topics)"
  fi
  if [ -n "$reason" ]; then
    wv_sc_append "- lessons: not prepared for this wave $reason"
    return 0
  fi

  # The codes of every row that has a topic.
  if [ -f "$copy/topics.tsv" ] && [ ! -r "$copy/topics.tsv" ]; then
    wv_sc_append "- lessons: the topic map cannot be read: $copy/topics.tsv"
    return 0
  fi
  # Only a regular file is read: a pipe at this path would never end.
  [ ! -f "$copy/topics.tsv" ] || rows="$(awk -F'\t' '
    { sub(/\r$/, "") }
    NR > 1 && $1 != "-" && $1 !~ /^#/ && $3 != "-" && $3 != "" {
      n = split($3, code, ",")
      for (i = 1; i <= n; i++) print code[i]
    }' "$copy/topics.tsv" 2>/dev/null)"
  if [ -z "$rows" ]; then
    wv_sc_append "- lessons: no topic map found"
    return 0
  fi

  # Rows of a wrong shape, or a table of the rows that cannot be read, would
  # look like a wave with no done row. No file of a row is read then, so nothing
  # is said about misses.
  local table="$WV_PLUGIN_DIR/hooks/phases.tsv" rows_bad=""
  if [ -f "$state_file" ] && ! jq -e '.phases == null or (.phases | type == "object" and all(.[]; type == "object"))' \
      "$state_file" >/dev/null 2>&1; then
    rows_bad="$state_file"
  elif [ ! -f "$table" ] || [ ! -r "$table" ] || [ ! -s "$table" ]; then
    rows_bad="$table"
  fi
  if [ -n "$rows_bad" ]; then
    wv_sc_append "- lessons: rows not readable: $rows_bad"
    wv_sc_project_lessons
    return 0
  fi

  # The start is read by jq: not every date can parse a time it is given.
  wv_sc_start="" wv_sc_age_unknown=0
  started="$(jq -r '.started // empty' "$state_file" 2>/dev/null)"
  if [ -n "$started" ]; then
    wv_sc_start="$(jq -r '.started | fromdateiso8601 | floor' "$state_file" 2>/dev/null)"
    case "$wv_sc_start" in *[!0-9]*) wv_sc_start="" ;; esac
    # A time in another form than the start script writes is said, not dropped.
    if [ -z "$wv_sc_start" ] && [[ "$started" == [0-9][0-9][0-9][0-9]-* ]]; then
      wv_sc_age_unknown=1
    fi
  fi
  done_codes="$(jq -r '.phases // {} | to_entries[] | select(.value.status? == "done") | .key' "$state_file" 2>/dev/null)"

  wv_sc_miss_lines=0 wv_sc_total=0 wv_sc_new=0 wv_sc_known=0 wv_sc_covered=0 wv_sc_single=0
  wv_sc_miss_faults=()

  # One line per row that is done, has a topic and has a file. The file is the
  # row's artifact in hooks/phases.tsv; CL has none there and writes cl.md.
  while IFS=$'\037' read -r code artifact; do
    command grep -qxF -- "$code" <<<"$done_codes" || continue
    if [ "$code" = CL ]; then
      wv_sc_cleanup_file
      ! command grep -qxF -- "$code" <<<"$rows" || wv_sc_append "- $code: $wv_sc_cl"
      continue
    fi
    case "$artifact" in ''|-) continue ;; esac
    files=()
    # The last part of an artifact may be a pattern (the checkpoint files).
    for f in "$WV_ROOT/${artifact%/*}"/${artifact##*/}; do
      [ -f "$f" ] || continue
      files+=("$f")
    done

    for f in ${files[@]+"${files[@]}"}; do wv_sc_read_misses "$f"; done

    command grep -qxF -- "$code" <<<"$rows" || continue
    verdict="no file"
    if [ "${#files[@]}" -gt 0 ]; then
      verdict="no block"
      found=0
      for f in ${files[@]+"${files[@]}"}; do
        if wv_sc_fresh "$f" && wv_sc_has_block "$f"; then found=1; break; fi
      done
      [ "$found" = 0 ] || verdict="block"
    fi
    wv_sc_append "- $code: $verdict"
  done < <(awk -F'\t' '$1 !~ /^#/ && $1 != "code" && $1 != "" { printf "%s\037%s\n", $1, $10 }' \
    "$WV_PLUGIN_DIR/hooks/phases.tsv" 2>/dev/null)

  if [ "$wv_sc_miss_lines" -gt 0 ]; then
    wv_sc_append "- misses: total=$wv_sc_total new=$wv_sc_new known=$wv_sc_known covered=$wv_sc_covered single=$wv_sc_single"
  elif [ "${#wv_sc_miss_faults[@]}" -eq 0 ] && [ "$(jq -r '.mode // empty' "$state_file" 2>/dev/null)" = solo ]; then
    # A solo wave has no rows, so no file of it is read for MISSES lines.
    wv_sc_append "- misses: not counted in solo mode"
  elif [ "${#wv_sc_miss_faults[@]}" -eq 0 ]; then
    findings="$(jq -r '[.phases // {} | .[] | .findings? | numbers] | if length == 0 then "unknown" else add end' "$state_file" 2>/dev/null)"
    wv_sc_append "- misses: not recorded (findings: ${findings:-unknown})"
  fi
  for line in ${wv_sc_miss_faults[@]+"${wv_sc_miss_faults[@]}"}; do wv_sc_append "$line"; done
  [ "$wv_sc_age_unknown" = 0 ] || wv_sc_append "- lessons: age of the files not checked"

  wv_sc_project_lessons
}

# ---------------------------------------------------------------------------
# 7. Write + print.
# ---------------------------------------------------------------------------

if [ -n "$lo_section" ]; then
  wv_sc_append ""
  wv_sc_append "$lo_section"
fi
orphans="$(jq -Rrn '[inputs | fromjson? | select(type=="object") | select((.bg_orphaned // [] | length)>0) | (.agent+": "+(.bg_orphaned|join(", ")))] | join("; ")' < "$ledger" 2>/dev/null)"
if [ -n "$orphans" ]; then
  wv_sc_append "- Orphaned background tasks (ledger \`bg_orphaned\`): $orphans"
fi
wv_scorecard_lessons

mkdir -p "$(dirname "$out_path")" 2>/dev/null
if ! printf '%s' "$wv_sc_out" > "$out_path" 2>/dev/null; then
  printf 'wave-scorecard.sh: could not write %s; printing to stdout only.\n' "$out_path" >&2
fi

printf '%s' "$wv_sc_out"
exit 0
