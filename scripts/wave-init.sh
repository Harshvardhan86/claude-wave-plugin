#!/usr/bin/env bash
# scripts/wave-init.sh — starts a wave: writes .wave/state.json (spec section
# 4), creates the .wave/ directory set and lock, appends .wave/ to
# .git/info/exclude (never .gitignore), and installs a repo-local
# .git/hooks/commit-msg guard when one is not already present.
#
# Usage:
#   wave-init.sh --wave <id> (--mode full|demo | --solo) [--ui|--no-ui]
#                [--cr|--no-cr] [--vocabulary|--no-vocabulary]
#                [--behaviour-change|--no-behaviour-change]
#                [--enforce block|warn] --feature <text> [--force]
#
#   <id> is 1-24 characters of [A-Za-z0-9._-]. It is bounded here because it is
#   interpolated into the dispatch tag and twice into the session banner, whose
#   rendered length is held at 400 characters (scripts/hooks/session-start.sh
#   derives its own budget from this bound).
#
# A start also puts a copy of the lesson catalogue below
# .wave/lesson-catalogue/, writes .wave/lessons-brief.md and moves the saved
# blocks of .wave/reports/ into one file of .wave/archive/ (not when reports/
# is a link: they are left there, and the start says so). Something of the
# user's own at the path of the copy is moved to .wave/archive/, never deleted,
# and a linked work tree without .wave/lessons.md gets a copy of the main one.
#
# Approvals, token ledger and state start anew: before the new state is built, the approval files
# (all but scope.md), the token ledger and the state of the earlier wave are
# moved to .wave/archive/. When that cannot be done as a whole, or a later step
# fails before the new state is installed, the start is refused and they are put
# back where they were. A start that was killed between two moves leaves a part
# of the wave in the archive: the next start says so, and completes it under the
# same name when nothing of that name stands in the way.
#
# A start is not stopped part way: from the moment it holds the wave lock to its
# end it ignores TERM, INT and HUP (an interrupt key, a time limit, a terminal
# that closes). Such a signal is lost, and the start goes on to its end, or to
# the refusal it was at. Before that moment a signal ends the start as usual and
# nothing of an earlier wave was touched. The programs it runs in that stretch
# (jq, git, mv, cp and others) inherit the ignored signals, so a signal to the
# whole process group does not end them either, unless a program sets its own
# handling. The price: these signals do not end a start that hangs there; KILL
# does, and after a KILL nothing is put back.
#
# This is a lifecycle script, not a hook: it prints plain human-readable
# lines (never the hook JSON shapes in scripts/hooks/lib.sh), uses `set -u`
# (never `set -e`, Global Constraint 8), and exits non-zero on any rejected
# argument or on a pre-existing active wave without --force — writing
# nothing to disk in either case.
set -u

# A reader of this script's output that goes away must not end a start part way:
# a line that cannot be printed is lost, and the start goes on to its end. A
# handler, not an ignored signal: programs started from here keep the default.
trap ':' PIPE

WV_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/hooks/lib.sh
source "$WV_SCRIPT_DIR/hooks/lib.sh"

wv_die() {
  printf 'wave-init.sh: %s\n' "$*" >&2
  exit 1
}

# ---------------------------------------------------------------------------
# 1. Argument parsing + validation. Nothing is written to disk until every
#    argument has been accepted (Steps 1-2 of the task brief).
# ---------------------------------------------------------------------------

wave_id=""
mode=""
solo=0
ui="unknown"
cr="unknown"
vocabulary="unknown"
behaviour_change="unknown"
enforce="block"
enforce_given=0
feature=""
force=0

while [ $# -gt 0 ]; do
  case "$1" in
    --wave)
      [ $# -ge 2 ] || wv_die "--wave requires a value"
      wave_id="$2"; shift 2 ;;
    --mode)
      [ $# -ge 2 ] || wv_die "--mode requires a value"
      mode="$2"; shift 2 ;;
    --solo)
      solo=1; shift ;;
    --ui)
      ui="true"; shift ;;
    --no-ui)
      ui="false"; shift ;;
    --cr)
      cr="true"; shift ;;
    --no-cr)
      cr="false"; shift ;;
    --vocabulary)
      vocabulary="true"; shift ;;
    --no-vocabulary)
      vocabulary="false"; shift ;;
    --behaviour-change)
      behaviour_change="true"; shift ;;
    --no-behaviour-change)
      behaviour_change="false"; shift ;;
    --enforce)
      [ $# -ge 2 ] || wv_die "--enforce requires a value"
      enforce="$2"; enforce_given=1; shift 2 ;;
    --feature)
      [ $# -ge 2 ] || wv_die "--feature requires a value"
      feature="$2"; shift 2 ;;
    --force)
      force=1; shift ;;
    *)
      wv_die "unknown argument: $1" ;;
  esac
done

if [ "$solo" = "1" ]; then
  mode="solo"
else
  case "$mode" in
    full|demo) : ;;
    "") wv_die "missing --mode (full|demo) or --solo" ;;
    *) wv_die "invalid --mode: '$mode' (want full or demo, or pass --solo)" ;;
  esac
fi

[ -n "$wave_id" ] || wv_die "missing --wave <id>"
# THE WAVE ID IS A BOUNDED FIELD, and this is the one place that can bound it.
#
# It is interpolated into the dispatch tag `[W:<id> P:… R:…]` and TWICE into the
# W-SESSION banner, whose rendered length tests/tools/reason-corpus.sh holds at 400
# characters. Rejecting only a space or a `]` left the length unbounded: a
# 40-character id rendered a 458-character banner, so the bound scripts/hooks/
# session-start.sh states held for the fixtures and not for real input. A render-time
# truncation would have to be repeated at every interpolation and would silently
# rename the wave in a message; a creation-time bound is one check, in front of one
# writer, with a person there to read the refusal.
#
# 24 characters is long enough for a date-stamped (`2026-09-10-hooks`) or
# ticket-shaped (`WAVE-1234.hotfix`) id and short enough that the banner's own
# character budget can be derived from it. The character class is what a value
# carried inside a bracketed tag, a filename glob, a jq string and a shell word can
# all hold without quoting games: no space, no `]`, no `/`, no `*`, no `$`.
case "$wave_id" in
  *[!A-Za-z0-9._-]*)
    wv_die "invalid --wave: '$wave_id' must use only letters, digits, '.', '_' and '-' — the id goes into the dispatch tag [W:<id> …], into a filename glob and into every hook's session banner" ;;
esac
if [ "${#wave_id}" -gt 24 ]; then
  wv_die "invalid --wave: '$wave_id' is ${#wave_id} characters; the limit is 24 because the id is interpolated twice into the session banner, whose rendered length is bounded at 400 characters"
fi

case "$enforce" in
  block|warn) : ;;
  *) wv_die "invalid --enforce: '$enforce' (want block or warn)" ;;
esac
[ "$enforce_given" = "1" ] || enforce="block"

[ -n "$feature" ] || wv_die "missing --feature <text>"

# ---------------------------------------------------------------------------
# 2. Project root. Unlike wv_project_root (scripts/hooks/lib.sh), which only
#    ever looks for an EXISTING .wave/state.json, wave-init.sh has to find a
#    root before any state exists: CLAUDE_PROJECT_DIR; else cwd with a
#    measured .claude/worktrees/<name> suffix stripped; else the git
#    toplevel; else cwd itself (spec section 4, first two clauses — the third
#    clause does not apply because there is nothing to find yet).
# ---------------------------------------------------------------------------

wv_resolve_new_root() {
  if [ -n "${CLAUDE_PROJECT_DIR:-}" ] && [ -d "$CLAUDE_PROJECT_DIR" ]; then
    realpath "$CLAUDE_PROJECT_DIR" 2>/dev/null && return 0
  fi
  local base
  base="$(realpath "$PWD" 2>/dev/null)" || return 1
  if [[ "$base" =~ ^(.+)/\.claude/worktrees/[^/]+$ ]]; then
    local stripped="${BASH_REMATCH[1]}"
    [ -d "$stripped" ] && base="$stripped"
  fi
  local top
  top="$(git -C "$base" rev-parse --show-toplevel 2>/dev/null)"
  if [ -n "$top" ]; then
    realpath "$top" 2>/dev/null && return 0
  fi
  printf '%s' "$base"
}

root="$(wv_resolve_new_root)"
[ -n "$root" ] || wv_die "could not resolve a project root from $PWD"

wave_dir="$root/.wave"
state_file="$wave_dir/state.json"

# ---------------------------------------------------------------------------
# 3. The lock, taken BEFORE the archive-or-refuse decision and held through
#    the final write (step 6). `.wave/lock` is never replaced across a
#    close/init cycle (scripts/hooks/lib.sh's header), so under --force this
#    is the SAME lock file a still-finishing subagent's locked
#    wv_state_update against the OLD wave may be holding; without taking it
#    here, that write can land after ours and clobber the new wave's state.
#    WV_WAVE_DIR / wv_lock_acquire / wv_lock_release are scripts/hooks/lib.sh's
#    (nested-safe); reused rather than re-implemented.
# ---------------------------------------------------------------------------

mkdir -p "$wave_dir"
WV_WAVE_DIR="$wave_dir"
[ -e "$wave_dir/lock" ] || : > "$wave_dir/lock"

wv_lock_acquire || wv_die "could not take the wave lock $wave_dir/lock within 10s; another process is still writing state — retry once it finishes"

# From here to the end a signal does not stop the start (see the head comment).
# Ignored, not handled: the shell can lose a signal it has a handler for,
# together with the command it was in, and the start would go on without it.
trap '' TERM INT HUP

# ---------------------------------------------------------------------------
# 4. A pre-existing state.json: replace a closed one, refuse an active one
#    unless --force. Whatever it was, what belonged to that wave is moved to
#    .wave/archive/ before the new state is built. Held under the lock acquired
#    above, so the read of `.status` and the subsequent archive/write cannot
#    race a concurrent wv_state_update.
# ---------------------------------------------------------------------------

# Agents of an earlier active wave that have not stopped; named after the start.
prior_running=""

# The name under which a start that was stopped left a part of this wave.
part_base=""

wv_archive_taken() {
  # wv_archive_taken <name> -- true when the archive holds a part of a wave there.
  local suffix
  for suffix in approvals ledger.pending ledger.jsonl state.json; do
    { [ ! -e "$1-$suffix" ] && [ ! -L "$1-$suffix" ]; } || return 0
  done
  return 1
}

wv_archive_part() {
  # Sets $part_base. The state is moved last, so a name without one holds a part
  # of the wave whose state is still in place.
  local base="$wave_dir/archive/$prior_started" n=1
  while wv_archive_taken "$base"; do
    [ -e "$base-state.json" ] || [ -L "$base-state.json" ] || part_base="$base"
    n=$((n + 1))
    base="$wave_dir/archive/$prior_started.$n"
  done
}

if [ -e "$state_file" ]; then
  prior_status="$(jq -r '.status // empty' "$state_file" 2>/dev/null)"
  prior_started="$(jq -r '.started // empty' "$state_file" 2>/dev/null)"
  if [ -z "$prior_status" ]; then
    wv_lock_release
    wv_die "$state_file exists and is not valid JSON; remove or repair it by hand before running wave-init.sh"
  fi
  # The start time names files of the archive, so it must be usable in a name.
  case "$prior_started" in
    ''|*[!A-Za-z0-9:._+-]*) prior_started="unknown-$(date -u +%Y%m%dT%H%M%SZ)" ;;
  esac
  [ "${#prior_started}" -le 64 ] || prior_started="unknown-$(date -u +%Y%m%dT%H%M%SZ)"
  wv_archive_part
  if [ "$prior_status" = "active" ] && [ "$force" != "1" ]; then
    wv_lock_release
    wv_die "an active wave already exists at $state_file; run scripts/wave-close.sh first, or pass --force${part_base:+; a start that did not end has already moved a part of that wave to $part_base-*}"
  fi
  if [ "$prior_status" = "active" ]; then
    prior_running="$(jq -r '[(.active // {}) | to_entries[] | select((.value.status? // "") != "stopped") | .key] | join(", ")' "$state_file" 2>/dev/null)"
  fi
fi

# Set when the step below found something of an earlier wave.
wv_had_earlier=0

wv_archive_refuse() {
  wv_lock_release
  wv_die "$*"
}

# What the step below has done, kept here so that a later step can undo it:
# every move made, the name the archived parts share, whether the archive folder
# was made, and the copy a failed move left behind.
moved_from=()
moved_to=()
archive_base=""
archive_made=0
archive_copy=""
# The earlier ledger with its waiting lines, built beside them; it replaces the
# archived ledger only once the new state is installed.
ledger_join=""

wv_start_refuse() {
  # wv_start_refuse <what failed> <what the user can do> -- the one way out once
  # something may have been moved: put back, release the lock, refuse. Nothing
  # that is there again is replaced.
  local msg="$1" todo="$2" i left="" again="" each="the two"
  [ -z "$ledger_join" ] || rm -f -- "$ledger_join"
  for ((i = ${#moved_from[@]} - 1; i >= 0; i--)); do
    if [ -e "${moved_from[i]}" ] || [ -L "${moved_from[i]}" ]; then
      [ -z "$again" ] || each="each pair"
      again="${again:+$again, }${moved_from[i]} (the earlier one is at ${moved_to[i]})"
    else
      mv -- "${moved_to[i]}" "${moved_from[i]}" 2>/dev/null \
        || left="${left:+$left, }${moved_to[i]} to ${moved_from[i]}"
    fi
  done
  if [ -n "$archive_base" ]; then
    rmdir -- "$archive_base-approvals" "$archive_base-ledger.pending" 2>/dev/null
  fi
  [ "$archive_made" = "0" ] || rmdir -- "$wave_dir/archive" 2>/dev/null
  [ -z "$archive_copy" ] || msg="$msg; a copy is at $archive_copy"
  [ -z "$left" ] || msg="$msg; could not put back: $left; move these back by hand"
  if [ -n "$again" ]; then
    msg="$msg; not put back, because there is a file again: $again: compare $each, then start again"
  elif [ -n "$left" ]; then
    msg="$msg, $todo, then start again"
  elif [ -n "$archive_copy" ]; then
    msg="$msg: $todo, then start again"
  elif [ "$wv_had_earlier" = "0" ] && [ ! -e "$state_file" ]; then
    # A first start: there is no earlier wave to speak of.
    msg="$msg: $todo, then start again"
  else
    msg="$msg; the files of the earlier wave are where they were: $todo, then start again"
  fi
  wv_archive_refuse "$msg"
}

wv_archive_move() {
  # wv_archive_move <file> <full target name> -- one move of the step below,
  # noted in moved_from and moved_to so that it can be put back. After a failure,
  # which its `failed` and `failed_in` say, nothing more is moved. A plain file
  # that is still at its place was not moved: what was made of it at the target
  # is removed, so that no later start takes a cut copy for a part. A target
  # that exists after that holds a copy, whole or in part.
  local err
  [ -z "$failed" ] || return 0
  if err="$(mv -- "$1" "$2" 2>&1)"; then
    moved_from+=("$1")
    moved_to+=("$2")
  else
    failed="could not move $1 to $2: ${err%%$'\n'*}"
    failed_in="${1%/*}"
    # The target name was free before the move.
    if [ -f "$1" ] && [ ! -L "$1" ]; then rm -f -- "$2" 2>/dev/null; fi
    if [ -e "$2" ] || [ -L "$2" ]; then archive_copy="$2"; fi
  fi
}

# What belongs to the earlier wave must not count for the new one: an approval
# opens its gate by being there, and the budget gate adds up the whole ledger.
# Its approval files, its ledger and its state go to the archive as a whole, or
# the start is refused and they are put back. Everything that can be checked is
# checked before anything is moved. scope.md stays: it is a dated log
# of answers and no gate reads it.
wv_archive_earlier_wave() {
  local approvals="$wave_dir/approvals" ledger="$wave_dir/ledger.jsonl"
  local spool="$wave_dir/ledger.pending" archive="$wave_dir/archive"
  local entry stamp base n=1 err="" failed="" failed_in="" todo held
  local -a found=() pending=()

  if [ -e "$approvals" ] || [ -L "$approvals" ]; then
    if [ -L "$approvals" ] || [ ! -d "$approvals" ]; then
      wv_archive_refuse "$approvals is a link or is not a folder: put a real folder there or move it away, then start again"
    fi
    if [ ! -r "$approvals" ] || [ ! -x "$approvals" ]; then
      wv_archive_refuse "cannot list $approvals: make it readable and writable, then start again"
    fi
    [ -w "$approvals" ] || wv_archive_refuse "cannot move files out of $approvals: make it writable, then start again"
    # With dotglob set from outside, the first pattern would list hidden files too.
    shopt -u dotglob
    for entry in "$approvals"/* "$approvals"/.[!.]* "$approvals"/..?*; do
      [ -e "$entry" ] || [ -L "$entry" ] || continue
      [ "${entry##*/}" != "scope.md" ] || continue
      # A folder is moved only when it may itself be written.
      if [ -d "$entry" ] && [ ! -L "$entry" ] && [ ! -w "$entry" ]; then
        wv_archive_refuse "cannot move $entry: make it writable, or move it away, then start again"
      fi
      found+=("$entry")
    done
  fi

  # A link would be moved as a link, and what it names would not be archived.
  for entry in "$ledger" "$state_file"; do
    [ ! -L "$entry" ] || wv_archive_refuse "$entry is a link: put a real file there or move it away, then start again"
  done

  if { [ -e "$ledger" ] || [ -L "$ledger" ]; } && [ ! -f "$ledger" ]; then
    wv_archive_refuse "$ledger is not a regular file: move it away, then start again"
  fi

  # Ledger lines that a hook could not write yet belong to the earlier ledger.
  if [ -d "$spool" ]; then
    if [ ! -r "$spool" ] || [ ! -x "$spool" ]; then
      wv_archive_refuse "cannot list $spool: make it readable and writable, then start again"
    fi
    for entry in "$spool"/*.json; do
      [ -f "$entry" ] || continue
      [ ! -L "$entry" ] || wv_archive_refuse "$entry is a link: put a real file there or move it away, then start again"
      [ -r "$entry" ] || wv_archive_refuse "cannot read $entry: make it readable, then start again"
      pending+=("$entry")
    done
  fi
  if [ "${#pending[@]}" -gt 0 ]; then
    [ -w "$spool" ] || wv_archive_refuse "cannot remove files from $spool: make it writable, then start again"
    [ ! -e "$ledger" ] || [ -w "$ledger" ] || wv_archive_refuse "cannot add to $ledger: make it writable, then start again"
  fi

  if [ "${#found[@]}" -eq 0 ] && [ "${#pending[@]}" -eq 0 ] && [ ! -e "$ledger" ] && [ ! -e "$state_file" ]; then
    return 0
  fi
  wv_had_earlier=1

  if [ -e "$archive" ] || [ -L "$archive" ]; then
    [ -d "$archive" ] || wv_archive_refuse "$archive is not a folder: move it away, then start again"
    if [ ! -w "$archive" ] || [ ! -x "$archive" ]; then
      wv_archive_refuse "cannot write into $archive: make it writable, then start again"
    fi
  elif err="$(mkdir -- "$archive" 2>&1)"; then
    archive_made=1
  else
    wv_archive_refuse "cannot make $archive: ${err%%$'\n'*}: make $wave_dir writable, then start again"
  fi

  # One name for the parts of a wave; nothing that is there is replaced. A part
  # that a stopped start left is completed, unless a file of this one is in it.
  base="$part_base"
  if [ -n "$base" ]; then
    for entry in "$base-approvals" "$base-ledger.pending"; do
      { [ ! -e "$entry" ] && [ ! -L "$entry" ]; } || { [ -d "$entry" ] && [ ! -L "$entry" ]; } || base=""
    done
  fi
  if [ -n "$base" ]; then
    for entry in "${found[@]}"; do
      [ ! -e "$part_base-approvals/${entry##*/}" ] && [ ! -L "$part_base-approvals/${entry##*/}" ] || base=""
    done
    for entry in "${pending[@]}"; do
      [ ! -e "$part_base-ledger.pending/${entry##*/}" ] || base=""
    done
    [ ! -e "$ledger" ] || { [ ! -e "$part_base-ledger.jsonl" ] && [ ! -L "$part_base-ledger.jsonl" ]; } || base=""
  fi
  if [ -z "$base" ]; then
    stamp="${prior_started:-unknown-$(date -u +%Y%m%dT%H%M%SZ)}"
    base="$archive/$stamp"
    while wv_archive_taken "$base"; do
      n=$((n + 1))
      base="$archive/$stamp.$n"
    done
  fi

  archive_base="$base"
  if [ "${#found[@]}" -gt 0 ]; then
    if [ ! -d "$base-approvals" ] && ! err="$(mkdir -- "$base-approvals" 2>&1)"; then
      failed="cannot make $base-approvals: ${err%%$'\n'*}"
      failed_in="$approvals"
    fi
    for entry in "${found[@]}"; do
      wv_archive_move "$entry" "$base-approvals/${entry##*/}"
    done
  fi
  # The waiting lines are moved like the other parts, so they can be put back; a
  # line a hook writes from now on makes a new file and is not lost.
  held="$base-ledger.pending"
  if [ "${#pending[@]}" -gt 0 ] && [ -z "$failed" ]; then
    if [ ! -d "$held" ] && ! err="$(mkdir -- "$held" 2>&1)"; then
      failed="cannot make $held: ${err%%$'\n'*}"
      failed_in="$spool"
    fi
    for entry in "${pending[@]}"; do
      wv_archive_move "$entry" "$held/${entry##*/}"
    done
  fi
  [ ! -e "$ledger" ] || wv_archive_move "$ledger" "$base-ledger.jsonl"
  # The state goes last: a start that is stopped before this leaves it in place.
  [ ! -e "$state_file" ] || wv_archive_move "$state_file" "$base-state.json"

  if [ -n "$failed" ]; then
    todo="remove the cause"
    case "$failed" in *'Permission denied'*) todo="make $failed_in and $archive writable" ;; esac
    wv_start_refuse "$failed" "$todo"
  fi

  [ -d "$held" ] || return 0
  ledger_join="$held/.joined"
  err="$({ : > "$ledger_join"; } 2>&1)" \
    || wv_start_refuse "cannot write $ledger_join: ${err%%$'\n'*}" "remove the cause"
  for entry in "$base-ledger.jsonl" "$held"/*.json; do
    [ -f "$entry" ] || continue
    err="$({ cat -- "$entry" >> "$ledger_join" \
      && { [ -z "$(tail -c 1 "$ledger_join")" ] || printf '\n' >> "$ledger_join"; }; } 2>&1)" \
      || wv_start_refuse "could not add the waiting ledger line file $entry to $ledger_join: ${err%%$'\n'*}" "remove the cause"
  done
}

wv_archive_report() {
  # One line for each part that was moved, read from the list of the moves made.
  # Called once the new state is installed: a refused start archived nothing.
  local i said=0 err=""
  [ -z "$part_base" ] \
    || printf 'wave-init.sh: a part of the earlier wave was already in the archive as %s-*, left by a start that did not end\n' "$part_base" >&2
  if [ -n "$ledger_join" ]; then
    if err="$(mv -f -- "$ledger_join" "$archive_base-ledger.jsonl" 2>&1)"; then
      rm -f -- "$archive_base-ledger.pending"/*.json
      rmdir -- "$archive_base-ledger.pending" 2>/dev/null
      case " ${moved_to[*]} " in
        *" $archive_base-ledger.jsonl "*) : ;;
        *) moved_to+=("$archive_base-ledger.jsonl") ;;
      esac
    else
      printf 'wave-init.sh: could not write %s: %s; the earlier ledger lines that were waiting are in %s/\n' \
        "$archive_base-ledger.jsonl" "${err%%$'\n'*}" "$archive_base-ledger.pending" >&2
    fi
  fi
  for ((i = 0; i < ${#moved_to[@]}; i++)); do
    case "${moved_to[i]}" in
      "$archive_base-approvals"/*)
        [ "$said" = "1" ] || printf 'wave-init.sh: archived the earlier approvals to %s/\n' "$archive_base-approvals" >&2
        said=1 ;;
      "$archive_base-ledger.jsonl")
        printf 'wave-init.sh: archived the earlier token ledger to %s\n' "${moved_to[i]}" >&2 ;;
      "$archive_base-state.json")
        printf 'wave-init.sh: archived the prior %s state to %s\n' "$prior_status" "${moved_to[i]}" >&2 ;;
    esac
  done
}
wv_archive_earlier_wave

# ---------------------------------------------------------------------------
# 5. The rest of the directory set (the lock already exists — step 3).
# ---------------------------------------------------------------------------

for d in approvals findings checkpoints screenshots reports archive; do
  mkdir -p "$wave_dir/$d" || wv_start_refuse "could not make $wave_dir/$d (mkdir failed)" "remove the cause"
done

# ---------------------------------------------------------------------------
# .git/info/exclude — never .gitignore. Idempotent: running this twice must
# leave exactly one `.wave/` line.
#
# Every `git rev-parse --git-path` result goes through wv_git_path_abs: git
# prints a path RELATIVE to the directory it ran in from the main worktree
# (`.git/info/exclude`) but an ABSOLUTE one from a linked worktree (the
# repository's common directory), so joining it onto $root unconditionally
# writes into a nested directory git never reads
# (tests/cases/init-linked-worktree.sh).
# ---------------------------------------------------------------------------

wv_git_path_abs() {
  # wv_git_path_abs <root> <git-path output> -> the path, absolute.
  case "$2" in
    /*) printf '%s' "$2" ;;
    *) printf '%s/%s' "$1" "$2" ;;
  esac
}

# A bare repository (no work tree) gets no exclude line either: nothing is
# ever committed there, and init writes nothing under its git directory
# (tests/cases/init-no-worktree.sh). A directory that is no repository at all
# has no --git-path, so it takes neither branch.
exclude_rel=""
if [ "$(git -C "$root" rev-parse --is-inside-work-tree 2>/dev/null)" = "true" ]; then
  exclude_rel="$(git -C "$root" rev-parse --git-path info/exclude 2>/dev/null)"
fi
if [ -n "$exclude_rel" ]; then
  exclude_file="$(wv_git_path_abs "$root" "$exclude_rel")"
  mkdir -p "$(dirname "$exclude_file")"
  [ -e "$exclude_file" ] || : > "$exclude_file"
  if ! command grep -qxF '.wave/' "$exclude_file" 2>/dev/null; then
    if printf '%s\n' '.wave/' >> "$exclude_file"; then
      printf 'wave-init.sh: added .wave/ to %s\n' "$exclude_file" >&2
    else
      printf 'wave-init.sh: could not add .wave/ to %s; add that line by hand\n' "$exclude_file" >&2
    fi
  fi
fi

# ---------------------------------------------------------------------------
# 6. The repo-local commit-msg guard. .git/ is Write-tool-protected, hence a
#    heredoc written by this already-running bash process rather than by an
#    editor. Never overwrites a foreign hook (spec section 10 / AC-314).
#
#    THE TEMPLATE IS VERSIONED. Its second line is the owned marker
#    `# wave-orchestrator-owned commit-msg hook; template <N>`. A hook that
#    carries that exact line was written by this script and is regenerated to
#    the current template (state "upgraded" when its bytes change, "installed"
#    when it was already current), so a repository initialised by an older
#    release receives the current WV_TRAILER_ERE. The hook 0.2.0 and 0.2.1
#    installed predates the marker; it is recognised by its FULL CONTENT
#    (wv_released_commit_msg_hook, compared byte for byte, never by a name
#    mention) and, only while unmodified, upgraded the same way. Those bytes
#    are an inert data file shipped with the plugin,
#    hooks/released/commit-msg-0.2.1.hook (never executed, never sourced),
#    pinned to the release by tests/cases/commitmsg-released-data-pin.sh; a
#    plugin tree without it treats every unmarked hook as foreign. Any other
#    existing hook is foreign and left byte-identical ("skipped-existing"),
#    including that released template with any local change; the notice says
#    how to refresh it (tests/cases/commitmsg-owned-hook-upgrade.sh). A write
#    that fails at any step, or renders bytes that differ from the template,
#    records "install-failed", never "installed"
#    (tests/cases/init-hook-install-failed.sh,
#    tests/cases/init-hook-render-fault.sh). Edits to
#    an owned hook are not kept: delete its marker line to keep a customised
#    hook.
# ---------------------------------------------------------------------------

WV_COMMIT_MSG_TEMPLATE=2
WV_COMMIT_MSG_MARKER_ERE='^# wave-orchestrator-owned commit-msg hook; template [0-9]+$'

WV_RELEASED_COMMIT_MSG_HOOK="$WV_SCRIPT_DIR/../hooks/released/commit-msg-0.2.1.hook"

wv_released_commit_msg_hook() {
  # The exact bytes the 0.2.0 and 0.2.1 wave-init.sh wrote (one unmarked
  # template, identical in both releases), read as data: a hook equal to this
  # is one this script installed and nobody has changed since. The caller
  # checks the file is present first; an absent file matches nothing.
  cat -- "$WV_RELEASED_COMMIT_MSG_HOOK" 2>/dev/null
}

wv_commit_msg_hook_render() {
  # The current owned template on stdout. EVERY COMMAND'S STATUS PROPAGATES:
  # the template is written by several commands, and a function's status is
  # only its last command's, so without `|| return 1` on each an early one
  # that fails is masked by a later one that succeeds and a hook missing its
  # head reads as written (tests/cases/init-hook-render-fault.sh). Callers
  # never trust this status alone: wv_render_checked also compares the bytes
  # against an independently rendered reference.
  printf '#!/usr/bin/env bash\n' || return 1
  printf '# wave-orchestrator-owned commit-msg hook; template %s\n' "$WV_COMMIT_MSG_TEMPLATE" || return 1
  cat <<'WV_COMMIT_MSG_HOOK_HEAD' || return 1
# Installed by wave-init.sh. Refuses a commit message
# that carries an AI-attribution trailer. Uses `command grep`, never a bare
# `grep` (Global Constraint 7): a wrapped searcher can decline the message
# file and print nothing where real grep prints 0, which must never read as
# "no trailer found". wave-init.sh regenerates this file while the line
# above is present; delete that line to keep local edits.
set -u
msg_file="${1:-}"
[ -n "$msg_file" ] && [ -r "$msg_file" ] || exit 0
WV_COMMIT_MSG_HOOK_HEAD
  # The pattern is the shared WV_TRAILER_ERE from lib.sh, baked in verbatim.
  printf "pattern='%s'\n" "$WV_TRAILER_ERE" || return 1
  cat <<'WV_COMMIT_MSG_HOOK_TAIL' || return 1
offending="$(command grep -nE "$pattern" -- "$msg_file" 2>/dev/null)"
if [ -n "$offending" ]; then
  printf 'commit-msg: this message carries an AI-attribution trailer, which is not allowed:\n%s\n' "$offending" >&2
  exit 1
fi
exit 0
WV_COMMIT_MSG_HOOK_TAIL
  return 0
}

wv_render_fail=""
wv_render_ref=""

wv_render_checked() {
  # wv_render_checked <file> — render the template into <file> and VERIFY it:
  # every render command succeeded, the bytes equal a second, independent
  # render into a reference file in .wave/ (cmp), and the result passes
  # `bash -n`. On success the reference stays at $wv_render_ref so the caller
  # can compare the file once more after moving it into place; the caller
  # removes it (wv_render_ref_drop). On failure returns 1 with
  # $wv_render_fail naming the step that failed, and no reference is kept.
  local f="$1"
  wv_render_fail=""
  wv_render_ref_drop
  if ! wv_commit_msg_hook_render > "$f" 2>/dev/null; then
    wv_render_fail="cannot write $f"
    return 1
  fi
  if ! wv_render_ref="$(mktemp "$wave_dir/.commit-msg-ref.XXXXXX" 2>/dev/null)" || [ -z "$wv_render_ref" ]; then
    wv_render_ref=""
    wv_render_fail="cannot create a reference copy of the template in $wave_dir"
    return 1
  fi
  if ! wv_commit_msg_hook_render > "$wv_render_ref" 2>/dev/null; then
    wv_render_fail="cannot write the reference copy of the template $wv_render_ref"
    wv_render_ref_drop
    return 1
  fi
  if ! cmp -s -- "$f" "$wv_render_ref"; then
    wv_render_fail="the template rendered into $f differs from an independently rendered reference copy"
    wv_render_ref_drop
    return 1
  fi
  if ! bash -n "$f" 2>/dev/null; then
    wv_render_fail="the template rendered into $f fails a bash syntax check"
    wv_render_ref_drop
    return 1
  fi
  return 0
}

wv_render_ref_drop() {
  [ -n "$wv_render_ref" ] && rm -f "$wv_render_ref" 2>/dev/null
  wv_render_ref=""
  return 0
}

wv_sh_quote() {
  # One POSIX-shell word for $1, single-quoted (an embedded ' becomes '\''),
  # so a printed command stays one argument in sh and bash alike, whatever
  # the path holds (tests/cases/init-hookspath-remedy.sh).
  printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"
}

wv_render_wave_check() {
  # Render the current check to .wave/hooks/commit-msg for a project hook
  # manager to call, verified the way the hook itself is (wv_render_checked,
  # then chmod, mv and a comparison of the moved file against the reference).
  # Sets wave_check; returns non-zero, with $wave_check_fail naming the step,
  # when it could not be written whole, verified and executable; a check that
  # failed verification after the move is removed, never left in place.
  local tmp=""
  wave_check="$wave_dir/hooks/commit-msg"
  wave_check_fail=""
  if ! mkdir -p "$wave_dir/hooks" 2>/dev/null; then
    wave_check_fail="cannot create $wave_dir/hooks"
  elif ! tmp="$(mktemp "$wave_dir/hooks/.commit-msg.XXXXXX" 2>/dev/null)" || [ -z "$tmp" ]; then
    tmp=""
    wave_check_fail="cannot create a file in $wave_dir/hooks"
  elif ! wv_render_checked "$tmp"; then
    wave_check_fail="$wv_render_fail"
  elif ! chmod +x "$tmp" 2>/dev/null; then
    wave_check_fail="cannot make $tmp executable"
  elif ! mv -f "$tmp" "$wave_check" 2>/dev/null; then
    wave_check_fail="cannot move the check into place at $wave_check"
  else
    tmp=""
    if ! cmp -s -- "$wave_check" "$wv_render_ref"; then
      wave_check_fail="$wave_check differs from the reference copy after the move (removed)"
      rm -f "$wave_check" 2>/dev/null
    fi
  fi
  [ -n "$tmp" ] && rm -f "$tmp" 2>/dev/null
  wv_render_ref_drop
  [ -z "$wave_check_fail" ]
}

wv_wave_check_remedy() {
  # The notice for a guard that is not installed; $1 is the reason, $2 what
  # the remedy asks for before the command (the check path is shell-quoted).
  # Sets commit_msg_check: "written" (verified) or "failed" (recorded in the
  # state, so a failed fallback is not only a line of stderr).
  if wv_render_wave_check; then
    commit_msg_check="written"
    printf 'wave-init.sh: %s, so the commit-msg guard is not installed. The PreToolUse(Bash) commit guard still refuses a trailer line in this session. remedy: %s: bash %s "$1"\n' "$1" "$2" "$(wv_sh_quote "$wave_check")" >&2
  else
    commit_msg_check="failed"
    printf 'wave-init.sh: %s, so the commit-msg guard is not installed, and the fallback check %s could not be written and verified either (%s). The PreToolUse(Bash) commit guard still refuses a trailer line in this session; fix the cause and run scripts/wave-init.sh again\n' "$1" "$wave_check" "$wave_check_fail" >&2
  fi
}

# A project that manages its hooks with core.hooksPath (any scope git reads:
# system, global, local, worktree) keeps that directory to itself: nothing is
# written there, nor into .git/hooks. The current check is rendered into
# .wave/hooks/commit-msg instead so the project's hook manager can call it
# (tests/cases/init-hookspath.sh); the PreToolUse(Bash) commit guard enforces
# regardless. "Configured" is the EXIT STATUS of `git config --get`, never the
# length of its value: an empty core.hooksPath is still read by git (it
# resolves the hook to /commit-msg), so it takes this path too.
#
# A project that is not a git repository, or is a bare one (no work tree, so no
# commit is made there and a hook would never run), gets no hook at all and the
# state records "not-a-repo" (tests/cases/init-no-worktree.sh): a state never
# claims an install that did not happen.
commit_msg_hook="installed"
commit_msg_check="none"
hook_rel=""
hooks_path_cfg="$(git -C "$root" config --get core.hooksPath 2>/dev/null)"
hooks_path_rc=$?
if [ "$(git -C "$root" rev-parse --is-inside-work-tree 2>/dev/null)" != "true" ]; then
  commit_msg_hook="not-a-repo"
  printf 'wave-init.sh: the commit-msg guard was not installed because there is no work-tree repository here. The PreToolUse(Bash) commit guard still refuses a trailer line in this session\n' >&2
elif [ "$hooks_path_rc" = "0" ]; then
  commit_msg_hook="skipped-hookspath"
  wv_wave_check_remedy "the project sets core.hooksPath = $(wv_sh_quote "$hooks_path_cfg"); git runs hooks only from that directory, and it belongs to the project" \
    "call the wave's commit-msg check from the project's own commit-msg hook"
else
  hook_rel="$(git -C "$root" rev-parse --git-path hooks/commit-msg 2>/dev/null)"
fi
if [ -n "$hook_rel" ]; then
  hook_file="$(wv_git_path_abs "$root" "$hook_rel")"
  hook_owned=0
  released_present=0
  [ -f "$WV_RELEASED_COMMIT_MSG_HOOK" ] && [ -s "$WV_RELEASED_COMMIT_MSG_HOOK" ] && released_present=1
  if [ -e "$hook_file" ] && command grep -qE "$WV_COMMIT_MSG_MARKER_ERE" "$hook_file" 2>/dev/null; then
    hook_owned=1
  elif [ -f "$hook_file" ] && [ "$released_present" = "1" ] && wv_released_commit_msg_hook | cmp -s - "$hook_file"; then
    hook_owned=1 # the unmodified released template
  fi
  if [ -e "$hook_file" ] && [ "$hook_owned" = "0" ] && [ "$released_present" = "0" ]; then
    printf 'wave-init.sh: the released-hook data file %s is missing, so an unmarked %s cannot be recognised as an earlier install and is treated as foreign; reinstall the plugin to restore it\n' "$WV_RELEASED_COMMIT_MSG_HOOK" "$hook_file" >&2
  fi
  if [ -e "$hook_file" ] && [ "$hook_owned" = "0" ]; then
    commit_msg_hook="skipped-existing"
    printf 'wave-init.sh: %s already exists and was left untouched; the PreToolUse(Bash) fast path remains the only guard for that hook chain. If it is a hook an earlier wave-init.sh installed (its second line reads "# Installed by wave-init.sh") and later changed by hand, which is why it was not upgraded, remove it and the next scripts/wave-init.sh installs the current guard\n' "$hook_file" >&2
  else
    # EVERY STEP IS CHECKED, AND SO ARE THE BYTES. "installed" / "upgraded" is
    # printed and recorded only when the file now at the hook path is
    # byte-identical to the intended template: rendered into a temp file with
    # every command's status checked, compared with an independently rendered
    # reference and syntax-checked (wv_render_checked), made executable, moved
    # into place, then compared with the reference once more. The first
    # failure records "install-failed", names the failed step and renders the
    # fallback check, itself verified the same way
    # (tests/cases/init-hook-install-failed.sh,
    # tests/cases/init-hook-render-fault.sh). An owned hook that is already
    # current is compared against a verified render kept in .wave/, without a
    # temp file in the hooks directory, so a read-only hooks directory does not
    # turn a current hook into a failure.
    hook_dir="$(dirname "$hook_file")"
    hook_tmp=""
    hook_fail=""
    hook_changed=1
    hook_cur=""
    if [ "$hook_owned" = "1" ]; then
      if ! hook_cur="$(mktemp "$wave_dir/.commit-msg-cur.XXXXXX" 2>/dev/null)" || [ -z "$hook_cur" ]; then
        hook_cur=""
        hook_fail="cannot create a file in $wave_dir to compare the existing hook with"
      elif ! wv_render_checked "$hook_cur"; then
        hook_fail="$wv_render_fail"
      elif cmp -s -- "$hook_cur" "$hook_file"; then
        chmod +x "$hook_file" 2>/dev/null || hook_fail="cannot make $hook_file executable"
        hook_changed=0
      fi
      wv_render_ref_drop
      [ -n "$hook_cur" ] && rm -f "$hook_cur" 2>/dev/null
    fi
    if [ -z "$hook_fail" ] && [ "$hook_changed" = "1" ]; then
      if ! mkdir -p "$hook_dir" 2>/dev/null; then
        hook_fail="cannot create the hooks directory $hook_dir"
      elif ! hook_tmp="$(mktemp "$hook_dir/.commit-msg.XXXXXX" 2>/dev/null)" || [ -z "$hook_tmp" ]; then
        hook_tmp=""
        hook_fail="cannot create a file in the hooks directory $hook_dir"
      elif ! wv_render_checked "$hook_tmp"; then
        hook_fail="$wv_render_fail"
      elif ! chmod +x "$hook_tmp" 2>/dev/null; then
        hook_fail="cannot make $hook_tmp executable"
      elif ! mv -f "$hook_tmp" "$hook_file" 2>/dev/null; then
        hook_fail="cannot move the new hook into place at $hook_file"
      else
        hook_tmp=""
        if ! cmp -s -- "$hook_file" "$wv_render_ref"; then
          hook_fail="$hook_file differs from the reference copy of the template after the move (removed)"
          rm -f "$hook_file" 2>/dev/null
        fi
      fi
      [ -n "$hook_tmp" ] && rm -f "$hook_tmp" 2>/dev/null
      wv_render_ref_drop
    fi
    if [ -n "$hook_fail" ]; then
      commit_msg_hook="install-failed"
      wv_wave_check_remedy "$hook_fail" \
        "fix the cause and run scripts/wave-init.sh again, or call the wave's commit-msg check from a commit-msg hook git runs"
    elif [ "$hook_changed" = "1" ]; then
      if [ "$hook_owned" = "1" ]; then
        commit_msg_hook="upgraded"
        printf 'wave-init.sh: upgraded %s to commit-msg template %s\n' "$hook_file" "$WV_COMMIT_MSG_TEMPLATE" >&2
      else
        printf 'wave-init.sh: installed %s\n' "$hook_file" >&2
      fi
    fi
  fi
fi

# ---------------------------------------------------------------------------
# The lessons of the wave. Agents may not be allowed to read the plugin folder,
# so what they read during a wave is put below .wave/ here: a copy of the
# catalogue, and a brief file with the paths. Saved blocks of the last wave are
# archived. Nothing here ever changes the exit code: a lesson never stops a
# wave. What cannot be done is said on standard error.
# ---------------------------------------------------------------------------

# Where a call failed, the last line of its standard error is shown as the
# cause: a warning that stands before it says nothing about the failure.
wv_lessons_note() {
  printf 'wave-init.sh: %s\n' "$*" >&2
}

wv_lessons_archive_blocks() {
  # wv_lessons_archive_blocks <scratch folder> -- the saved blocks in reports/
  # are joined into one file of the archive, each under its file name. A block
  # leaves reports/ only after that file has been written.
  local block target joined="$1/blocks" cause="" err=""
  local -a blocks=()
  for block in "$wave_dir"/reports/*-lessons.md; do
    if [ -f "$block" ] && [ ! -L "$block" ] && [ -r "$block" ]; then
      blocks+=("$block")
    elif [ -f "$block" ] && [ ! -L "$block" ]; then
      wv_lessons_note "$block cannot be read and was left where it is"
    elif [ -e "$block" ] || [ -L "$block" ]; then
      wv_lessons_note "$block is not a plain file and was left where it is"
    fi
  done
  [ "${#blocks[@]}" -gt 0 ] || return 0
  # Behind a link the files are not this wave folder's to take.
  if [ -L "$wave_dir/reports" ]; then
    wv_lessons_note "$wave_dir/reports is a link, so the saved blocks behind it are left where they are; put a real folder there to have them archived"
    return 0
  fi
  target="$wave_dir/archive/${prior_started:-unknown-$(date -u +%Y%m%dT%H%M%SZ)}-lessons.md"
  if [ -L "$target" ] || { [ -e "$target" ] && [ ! -f "$target" ]; }; then
    cause="$target is not a regular file"
  else
    for block in "${blocks[@]}"; do
      if ! err="$({ printf '## %s\n' "${block##*/}" && cat -- "$block"; } 2>&1 >> "$joined")"; then
        cause="${err##*$'\n'}"
        break
      fi
      # The next heading must start on its own line.
      [ -z "$(tail -c 1 "$joined")" ] || printf '\n' >> "$joined"
    done
    # Appended, so that a file of the same name keeps what it holds.
    if [ -z "$cause" ] && ! err="$({ cat -- "$joined" >> "$target"; } 2>&1)"; then
      cause="${err##*$'\n'}"
    fi
  fi
  if [ -n "$cause" ]; then
    wv_lessons_note "could not archive the saved blocks to $target: $cause; they stay in $wave_dir/reports"
  elif ! err="$(rm -f -- "${blocks[@]}" 2>&1)"; then
    wv_lessons_note "the saved blocks are in $target but could not all be removed from $wave_dir/reports: ${err##*$'\n'}"
  fi
}

wv_lessons_move_aside() {
  # wv_lessons_move_aside <path> -- something that is not this script's own copy
  # goes to the archive under a name nothing has yet. A link is moved as a link.
  # When it cannot be moved it stays, and the caller's $stuck says why.
  local stamp target n=1 err
  stamp="$(date -u +%Y%m%dT%H%M%SZ)"
  target="$wave_dir/archive/${stamp}-lesson-catalogue"
  while [ -e "$target" ] || [ -L "$target" ]; do
    n=$((n + 1))
    target="$wave_dir/archive/${stamp}.${n}-lesson-catalogue"
  done
  if ! err="$(mv -- "$1" "$target" 2>&1)"; then
    stuck="$1 is not a copy made by this script and could not be moved to $wave_dir/archive: ${err##*$'\n'}"
    return 0
  fi
  wv_lessons_note "$1 was not a copy made by this script; moved it to $target"
}

wv_lessons_own_copy() {
  # wv_lessons_own_copy <path> -- a real folder that holds the file COPY.
  [ ! -L "$1" ] && [ -d "$1" ] && [ -f "$1/COPY" ]
}

wv_lessons_unfit() {
  # wv_lessons_unfit <file> -- why it cannot be copied; nothing when it can.
  if [ ! -e "$1" ]; then
    printf '%s is missing' "$1"
  elif [ ! -f "$1" ]; then
    printf '%s is not a regular file' "$1"
  elif [ ! -r "$1" ]; then
    printf '%s cannot be read' "$1"
  fi
}

wv_lessons_check_source() {
  # wv_lessons_check_source <catalogue folder> -- looks at the installed
  # catalogue before anything is copied. Sets the caller's $reason (what the
  # brief file says) and $detail (the path and what is wrong with it).
  local source="$1" file line name rows=0
  local -a topics
  if [ -d "$source/topics" ] && { [ ! -r "$source/topics" ] || [ ! -x "$source/topics" ]; }; then
    reason="the copy failed"
    detail="$source/topics cannot be read"
    return 0
  fi
  topics=("$source"/topics/*.md)
  if [ ! -e "${topics[0]}" ] || [ ! -e "$source/topics.tsv" ]; then
    reason="no catalogue found"
    return 0
  fi
  detail="$(wv_lessons_unfit "$source/topics.tsv")"
  if [ -n "$detail" ]; then
    reason="the copy failed"
    return 0
  fi
  # Every topic the map names has a file with something in it. The header line,
  # the row "-" and comments name no topic.
  while IFS= read -r line || [ -n "$line" ]; do
    name="${line%%$'\t'*}"
    name="${name%$'\r'}"
    case "$name" in ''|-|topic|'#'*) continue ;; esac
    rows=$((rows + 1))
    file="$source/topics/$name.md"
    if [ ! -e "$file" ]; then
      detail="$file is missing"
    elif [ -f "$file" ] && [ ! -s "$file" ]; then
      detail="$file is empty"
    fi
    [ -z "$detail" ] || break
  done < "$source/topics.tsv"
  [ "$rows" -gt 0 ] || detail="$source/topics.tsv names no topic"
  if [ -n "$detail" ]; then
    reason="the installed catalogue is incomplete"
    return 0
  fi
  for file in "${topics[@]}" "$source/retired.tsv" "$source/project-lessons-template.md"; do
    detail="$(wv_lessons_unfit "$file")"
    if [ -n "$detail" ]; then
      reason="the copy failed"
      return 0
    fi
  done
}

wv_lessons_copy() {
  # wv_lessons_copy <scratch folder> -- replaces .wave/lesson-catalogue/ as a
  # whole: the new copy is made in the scratch folder and moved into place, so a
  # stopped or failed copy leaves no half-written folder. Sets lessons_topics
  # and lessons_template for the brief file.
  local source="$WV_SCRIPT_DIR/../framework/lessons" new="$1/new"
  local dest="$wave_dir/lesson-catalogue" reason="" detail="" stuck="" err=""
  wv_lessons_check_source "$source"
  if [ -z "$reason" ] && ! err="$({ mkdir -p "$new/topics" \
      && cp -- "$source"/topics/*.md "$new/topics/" \
      && cp -- "$source/topics.tsv" "$source/retired.tsv" "$source/project-lessons-template.md" "$new/" \
      && printf '%s\n' 'Copied from the plugin by wave-init.sh. This folder is replaced at every wave start. Write your own lessons to the project lessons file, never here.' > "$new/COPY" \
      && chmod -R u+rwX "$new"; } 2>&1)"; then
    reason="the copy failed"
    detail="could not copy $source to $dest: ${err##*$'\n'}"
  fi
  if [ ! -L "$dest" ] && [ -d "$dest" ] && [ ! -x "$dest" ]; then
    # Nobody can tell whose folder it is, so it stays as it is.
    stuck="$dest cannot be entered; make it accessible or remove it"
  elif wv_lessons_own_copy "$dest"; then
    chmod -R u+rwX "$dest" 2>/dev/null
    if ! err="$(mv -- "$dest" "$1/old" 2>&1)"; then
      rm -rf -- "$dest" 2>/dev/null
      [ ! -e "$dest" ] || stuck="could not remove the earlier copy $dest: ${err##*$'\n'}"
    fi
  elif [ -e "$dest" ] || [ -L "$dest" ]; then
    wv_lessons_move_aside "$dest"
  fi
  if [ -n "$stuck" ]; then
    # Nothing is moved onto it: mv would put the new copy inside the folder.
    if [ -z "$reason" ]; then
      reason="the copy failed"
      detail="$stuck"
    else
      wv_lessons_note "$stuck"
    fi
  elif [ -z "$reason" ] && ! err="$(mv -- "$new" "$dest" 2>&1)"; then
    reason="the copy failed"
    detail="could not move the new copy to $dest: ${err##*$'\n'}"
  fi
  if [ -z "$reason" ]; then
    lessons_topics="$dest/topics/"
    lessons_template="$dest/project-lessons-template.md"
    return 0
  fi
  lessons_topics="none ($reason)"
  lessons_template="none"
  if [ -n "$detail" ]; then
    wv_lessons_note "no lesson catalogue for this wave: $reason: $detail"
  else
    wv_lessons_note "no lesson catalogue for this wave: $reason (from $source)"
  fi
}

wv_lessons_seed() {
  # wv_lessons_seed <scratch folder> -- a linked work tree without a project
  # lessons file of its own starts with a copy of the main work tree's file. An
  # empty main file counts as none.
  local main top list from to="$wave_dir/lessons.md" err=""
  local look="could not look for the lessons of the main work tree"
  [ ! -e "$to" ] && [ ! -L "$to" ] || return 0
  if ! top="$(git -C "$root" rev-parse --show-toplevel 2>/dev/null)"; then
    # A .git file marks a linked work tree. Asked once more, for the cause only.
    [ -f "$root/.git" ] || return 0
    err="$(git -C "$root" rev-parse --show-toplevel 2>&1)" && return 0
    case "$err" in *'fatal: '*) err="fatal: ${err#*fatal: }" ;; esac
    wv_lessons_note "$look: ${err%%$'\n'*}"
    return 0
  fi
  [ -n "$top" ] && [ "$(realpath "$top" 2>/dev/null)" = "$root" ] || return 0
  if ! list="$(git -C "$root" worktree list --porcelain 2>/dev/null)"; then
    wv_lessons_note "$look: git worktree list failed in $root"
    return 0
  fi
  main="$(printf '%s\n' "$list" | sed -n '1s/^worktree //p')"
  [ -n "$main" ] && [ "$(realpath "$main" 2>/dev/null)" != "$root" ] || return 0
  if [ -d "$main" ] && [ ! -x "$main" ]; then
    wv_lessons_note "$look: $main/.wave cannot be entered"
    return 0
  fi
  # A bare repository is listed first too, and is no work tree.
  [ "$(git -C "$main" rev-parse --is-inside-work-tree 2>/dev/null)" = "true" ] || return 0
  if [ -d "$main/.wave" ] && [ ! -x "$main/.wave" ]; then
    wv_lessons_note "$look: $main/.wave cannot be entered"
    return 0
  fi
  from="$main/.wave/lessons.md"
  [ -e "$from" ] || [ -L "$from" ] || return 0
  if [ ! -f "$from" ]; then
    err="$from is not a regular file"
  elif [ ! -s "$from" ]; then
    return 0
  elif [ ! -r "$from" ]; then
    err="$from cannot be read"
  elif err="$({ cp -- "$from" "$1/seed" && chmod u+w "$1/seed" && mv -- "$1/seed" "$to"; } 2>&1)"; then
    return 0
  fi
  wv_lessons_note "could not copy $from to $to: ${err##*$'\n'}"
}

# The file that marks a temporary folder of this script. Not COPY: a copy of the
# catalogue that the user kept holds that one.
WV_LESSONS_SCRATCH_MARK="WAVE-INIT-SCRATCH"

wv_lessons_drop() {
  # wv_lessons_drop <temporary folder> -- the mark goes last, so a removal that
  # is stopped or fails leaves a folder the next start still knows.
  local err
  chmod -R u+rwX "$1" 2>/dev/null
  if ! err="$(rm -rf -- "$1/new" "$1/old" "$1/brief" "$1/blocks" "$1/seed" 2>&1 && rm -rf -- "$1" 2>&1)"; then
    wv_lessons_note "could not remove the temporary folder $1: ${err##*$'\n'}"
  fi
}

wv_prepare_lessons() {
  local scratch left err="" first="" shared="$root/docs/wave-lessons.md"
  local project="$wave_dir/lessons.md" brief="$wave_dir/lessons-brief.md"
  local own="$wave_dir/lessons.md" dest="$wave_dir/lesson-catalogue"
  local lessons_topics="none (the copy failed)" lessons_template="none"
  # What a stopped earlier start left behind: folders that hold the mark, never
  # every name that begins like them. A start stopped before the mark leaves an
  # empty folder; rmdir removes nothing that holds anything.
  for left in "$wave_dir"/.lesson-catalogue.*; do
    [ ! -L "$left" ] && [ -d "$left" ] || continue
    if [ -f "$left/$WV_LESSONS_SCRATCH_MARK" ]; then
      wv_lessons_drop "$left"
    else
      case "${left##*/}" in .lesson-catalogue.??????) rmdir -- "$left" 2>/dev/null ;; esac
    fi
  done
  # The path is read from standard output alone: a program may print a warning
  # beside a good result.
  if ! scratch="$(mktemp -d "$wave_dir/.lesson-catalogue.XXXXXX" 2>/dev/null)"; then
    scratch=""
    # Asked once more, for the cause only; a folder made this time is removed.
    if err="$(mktemp -d "$wave_dir/.lesson-catalogue.XXXXXX" 2>&1)"; then
      rmdir -- "${err##*$'\n'}" 2>/dev/null
      err="the first try failed and gave no cause"
    fi
  elif ! err="$({ printf 'temporary folder of wave-init.sh\n' > "$scratch/$WV_LESSONS_SCRATCH_MARK"; } 2>&1)"; then
    rm -rf -- "$scratch"
    scratch=""
  fi
  if [ -z "$scratch" ]; then
    wv_lessons_note "no lessons were prepared: cannot create a folder in $wave_dir: ${err##*$'\n'}"
    # An earlier copy and brief file must not pass for those of this wave.
    if wv_lessons_own_copy "$dest"; then
      chmod -R u+rwX "$dest" 2>/dev/null
      rm -rf -- "$dest"
    fi
    rm -f -- "$brief" 2>/dev/null
    return 0
  fi
  wv_lessons_archive_blocks "$scratch"
  wv_lessons_copy "$scratch"

  # The shared file is used when its first line says what it is. Anything else
  # at its path is the user's, and is said to be passed over.
  if [ -f "$shared" ] && [ -r "$shared" ]; then
    IFS= read -r first < "$shared"
    if [ "${first%$'\r'}" = "# Project lessons" ]; then
      project="$shared"
    else
      wv_lessons_note "$shared is not used: its first line is not \"# Project lessons\"; the project lessons file is $own"
    fi
  elif [ -f "$shared" ] || { [ -d "$root/docs" ] && [ ! -x "$root/docs" ]; }; then
    wv_lessons_note "cannot read $shared; the project lessons file is $own"
  elif [ -e "$shared" ] || [ -L "$shared" ]; then
    wv_lessons_note "$shared is not used: it is not a regular file; the project lessons file is $own"
  fi
  if [ "$project" = "$own" ]; then
    # realpath resolves a link without a target only when a write can make it.
    if [ -L "$own" ] && [ ! -e "$own" ] && left="$(realpath "$own" 2>/dev/null)" \
        && [ -d "${left%/*}/" ] && [ -w "${left%/*}/" ]; then
      wv_lessons_note "$own is a link to a file that does not exist yet; the first lesson written there creates it"
    elif { [ -e "$own" ] || [ -L "$own" ]; } && [ ! -f "$own" ]; then
      wv_lessons_note "$own is not a regular file, so no lesson can be written there; move it away"
    elif [ -f "$own" ] && { [ ! -r "$own" ] || [ ! -w "$own" ]; }; then
      wv_lessons_note "$own cannot be read or written; make it readable and writable"
    else
      wv_lessons_seed "$scratch"
    fi
  fi

  # A brief file of an earlier wave must not stay when the new one fails.
  if [ -e "$brief" ] && [ ! -f "$brief" ]; then
    wv_lessons_note "could not write $brief: it is not a regular file"
  elif ! err="$({ printf 'wave: %s\ntopics: %s\nproject lessons: %s\ntemplate: %s\n' \
        "$wave_id" "$lessons_topics" "$project" "$lessons_template" > "$scratch/brief" \
      && mv -f -- "$scratch/brief" "$brief"; } 2>&1)"; then
    rm -f -- "$brief" 2>/dev/null
    wv_lessons_note "could not write $brief: ${err##*$'\n'}"
  fi
  wv_lessons_drop "$scratch"
  return 0
}

# ---------------------------------------------------------------------------
# 7. Write the whole state.json in one shot (spec section 4), still under the
#    lock taken in step 3.
# ---------------------------------------------------------------------------

started="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
base_sha="$(git -C "$root" rev-parse HEAD 2>/dev/null)"
# The plugin release creating this wave, read as data from the manifest. An
# additive field (schema stays 1): a state without it was created before
# 0.3.0. A later release keys row exemptions on it (lib.sh wv_row_superseded),
# so nothing but this script writes it and scripts/wave-set.sh refuses the key.
created_by="$(jq -r '.version // empty' "$WV_SCRIPT_DIR/../.claude-plugin/plugin.json" 2>/dev/null)"
case "$created_by" in
  [0-9]*.[0-9]*.[0-9]*) case "$created_by" in *[!A-Za-z0-9.+-]*) created_by="unknown" ;; esac ;;
  *) created_by="unknown" ;;
esac

# No way out leaves the temporary state file behind.
state_tmp=""
trap '[ -z "$state_tmp" ] || rm -f -- "$state_tmp"' EXIT
state_tmp="$(mktemp "$wave_dir/.state-init.XXXXXX")" \
  || wv_start_refuse "could not build $state_file (mktemp failed)" "remove the cause"
if ! jq -n \
  --arg wave "$wave_id" \
  --arg mode "$mode" \
  --argjson ui "$([ "$ui" = "unknown" ] && printf '"unknown"' || printf '%s' "$ui")" \
  --argjson cr "$([ "$cr" = "unknown" ] && printf '"unknown"' || printf '%s' "$cr")" \
  --argjson vocabulary "$([ "$vocabulary" = "unknown" ] && printf '"unknown"' || printf '%s' "$vocabulary")" \
  --argjson bc "$([ "$behaviour_change" = "unknown" ] && printf '"unknown"' || printf '%s' "$behaviour_change")" \
  --arg enforce "$enforce" \
  --arg feature "$feature" \
  --arg started "$started" \
  --arg base_sha "$base_sha" \
  --arg commit_msg_hook "$commit_msg_hook" \
  --arg commit_msg_check "$commit_msg_check" \
  --arg created_by "$created_by" \
  '{
    schema: 1,
    wave: $wave,
    mode: $mode,
    status: "active",
    ui: $ui,
    behaviour_change: $bc,
    cr_enabled: $cr,
    vocabulary: $vocabulary,
    enforce: $enforce,
    feature: $feature,
    started: $started,
    ended: null,
    base_sha: $base_sha,
    phases: {},
    active: {},
    pending: {},
    rounds: {},
    commit_msg_hook: $commit_msg_hook,
    commit_msg_check: $commit_msg_check,
    created_by: $created_by
  }' > "$state_tmp"
then
  wv_start_refuse "could not build $state_file (jq failed)" "remove the cause"
fi
mv -f "$state_tmp" "$state_file" \
  || wv_start_refuse "could not install $state_file (mv failed)" "remove the cause"
# The once-per-wave close-time markers (scripts/hooks/lib.sh wv_close_announce,
# scripts/hooks/subagent-stop.sh) live in this project's one .wave/ directory, so
# they belong to the wave being replaced. Removed here, after the new state was
# installed, still under the lock: a refused init (any refusal above) leaves
# them in place, and a new wave starts with none, so its
# verdict, scorecard pointer and leftover warning are announced again
# (tests/cases/init-two-wave-markers.sh).
rm -f "$wave_dir/.undelivered-warned" "$wave_dir/.scorecard-printed" "$wave_dir/.leftover-warned"
wv_archive_report
[ -z "$prior_running" ] \
  || printf 'wave-init.sh: agents of the earlier wave with no stop recorded (still running, stopped by hand, or died): %s; what they report after this start is counted in the new wave\n' "$prior_running" >&2
# Every scope answer given here is recorded the way scripts/wave-set.sh records
# one (`<ts> <key>=<value>`, with wave-set.sh's key), so .wave/approvals/scope.md
# holds the answers /wave-start passes as flags too. "unknown" was not given.
for wv_pair in "ui=$ui" "cr=$cr" "vocabulary=$vocabulary" "behaviour-change=$behaviour_change"; do
  [ "${wv_pair#*=}" = "unknown" ] && continue
  printf '%s %s\n' "$started" "$wv_pair" >> "$wave_dir/approvals/scope.md"
done
wv_prepare_lessons
wv_lock_release

printf 'wave-init.sh: wave %s started in %s mode at %s\n' "$wave_id" "$mode" "$state_file"
exit 0
