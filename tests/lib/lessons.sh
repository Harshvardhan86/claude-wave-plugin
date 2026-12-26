#!/usr/bin/env bash
# tests/lib/lessons.sh -- the helper every catalogue case shares: one way to make
# a scratch copy, to plant a fault, to run framework/lessons/check.py and to
# assert what it said. Source it after tests/lib/assert.sh:
#
#   source "$(dirname "$0")/../lib/assert.sh"
#   source "$(dirname "$0")/../lib/lessons.sh"      (../../lib from _selfcheck)
#
# Sourcing needs neither the checker nor the catalogue. It makes one private
# folder below the runner's temporary folder and registers its removal with
# wv_on_exit (kept when WV_KEEP_TMP=1). Every scratch copy lies in that folder.
#
# HOW A FAILURE IS REPORTED. A function that fails prints a line starting with
# "ASSERT FAIL: lessons:" on standard error, returns 1 and records the failure.
# lessons_done, the last line of a case, turns any recorded failure into exit 1,
# so a forgotten "|| fail" cannot make a case pass.
#
# WHERE THE OUTPUT OF A RUN IS. lessons_run and its two siblings write standard
# output to the file $LESSONS_OUT, standard error to $LESSONS_ERR and the exit
# code to $LESSONS_RC_FILE. They return 0 whatever the checker returned. The
# expect functions read those three files, so they judge the latest run.
#
# A PLANTED FAULT, START TO FINISH
#
#   lessons_real_clean format            || { lessons_done 1; }
#   root="$(lessons_scratch)"            || { lessons_done 1; }
#   lessons_copy_clean "$root" format    || { lessons_done 1; }
#   topic="$(lessons_first_topic_with_entries "$root")" || { lessons_done 1; }
#   file="$(lessons_topic_path "$root" "$topic")"
#   line="$(lessons_line "$file" '### ')"
#   lessons_plant "$file" <<'PY'
#   import re, sys
#   path = sys.argv[1]
#   text = open(path, "rb").read()
#   new, count = re.subn(rb"(?m)^(### L-\d{4}) (?:must|should) ", rb"\1 may ", text, count=1)
#   assert count == 1
#   open(path, "wb").write(new)
#   PY
#   lessons_run "$root" format
#   lessons_expect_fault format fmt-weight "$(lessons_topic_rel "$topic")" "$line"
#   lessons_expect_names may
#   lessons_done
#
# The case still writes its own RAN line to $WV_CASE_LOG, as every shell case does.
#
# NEVER call lessons_done inside $( ) -- it ends the shell it runs in.
#
# VARIABLES
#   LESSONS_CHECK      <repository>/framework/lessons/check.py
#   LESSONS_DEFAULT    what lessons_scratch copies without arguments
#   LESSONS_GUIDANCE   the guidance paths; the modes ids, pointers, block and all
#                      need them:
#                      lessons_scratch "${LESSONS_DEFAULT[@]}" "${LESSONS_GUIDANCE[@]}"
#   LESSONS_TMP        the private folder; a case may keep its own files there
#
# PLACES (print, return 0)
#   lessons_repo                        the repository root
#   lessons_topic_rel <topic>           framework/lessons/topics/<topic>.md
#   lessons_topic_path <root> <topic>   the same below <root>
#
# COPIES AND PLANTS
#   lessons_require_catalogue [root]    1 unless <root> (default: repository) has
#                                       framework/lessons/topics with a .md file
#   lessons_scratch [relative path...]  prints the path of a new copy of the
#                                       named files and folders, same layout;
#                                       1 and no output when the catalogue or a
#                                       named path is missing
#   lessons_plant <file> <<'PY'         runs the Python program from standard
#                                       input with <file> as its first argument;
#                                       1 with "not planted" when the program
#                                       fails or <file> is unchanged. Adding,
#                                       deleting, renaming <file>, or putting a
#                                       folder in its place, all count as a
#                                       change. A file inside the repository is
#                                       refused. In a program that makes several
#                                       edits, assert each one.
#                                       Refused too, with "not planted", when
#                                       <file> lies in a copy of lessons_scratch
#                                       that lessons_copy_clean has not shown
#                                       clean. The entry functions below that
#                                       write (append, delete, set next, retire)
#                                       are refused the same way.
#   lessons_copy_unchecked <root>       lets that one copy be planted without
#                                       having been shown clean, for building an
#                                       invented catalogue before
#                                       lessons_copy_clean. A lessons_copy_clean
#                                       that fails takes the permission back.
#   lessons_tree_state <path>           prints one hash over names and contents
#                                       (not times) of a file or folder
#
# RUNS
#   lessons_run <root> <mode and arguments...>     with --root <root>; options
#                                       such as --serves stand before the mode
#   lessons_run_raw <arguments...>      without --root
#   lessons_run_at <script> <arguments...>   another copy of check.py, as given
#   lessons_stdout / lessons_stderr     print what the latest run wrote
#   lessons_exit_code                   prints its exit code
#   lessons_result_field <faults|files|entries>   from its RESULT line
#
# ASSERTIONS (print nothing when they hold; on failure the leg and the output)
#   lessons_expect_clean <mode>         exit 0, last line RESULT <mode> faults=0,
#                                       no FAULT line, empty standard error; for
#                                       format ids topics size words hygiene
#                                       near all also files and entries above 0
#   lessons_expect_fault <mode> <code> [<file>] [<line>]
#                                       exit 1, faults=1, exactly one FAULT line
#                                       with that code, file and line, empty
#                                       standard error
#   lessons_expect_faults <mode> <n> <code>   the same for n lines of one code
#   lessons_expect_has_fault <code> [<file>] [<line>]   one FAULT line matches;
#                                       use after lessons_expect_faults
#   lessons_expect_names <text>...      each text stands, as a whole word, in the
#                                       message of one FAULT line
#   lessons_real_clean <mode> [args...] the catalogue exists, the run on the
#                                       real files is clean (first step of a case)
#   lessons_copy_clean <root> <mode and arguments...>   the copy is clean before
#                                       the plant; else 1 with "copy not clean".
#                                       The mode is the last argument without
#                                       arguments of its own; for project and
#                                       near use lessons_run and
#                                       lessons_expect_clean
#   lessons_done [rc]                   exits 1 when rc is not 0, a failure was
#                                       recorded or no expect function passed;
#                                       else exits 0
#
# ENTRIES AND READERS (1 when the file or the thing asked for is not there)
#   lessons_entry <id> <weight> <trigger> [<check>] [<why>]   prints three lines
#   lessons_append_entry <root> <topic> <id> <weight> <trigger> [<check>] [<why>]
#   lessons_delete_entry <root> <id>    removes that one entry, form kept
#   lessons_next_id <root>              the next free id of retired.tsv
#   lessons_set_next <root> <id>        sets it; the value must differ
#   lessons_retire <root> <id> <became> [<release>]   adds a line to retired.tsv
#   lessons_first_topic_with_entries <root> [<at least>]   first by file name
#   lessons_entry_count <root> <topic>
#   lessons_must_count <root> <topic>
#   lessons_id_at <root> <topic> <n|last>   id of the n-th entry, from 1
#   lessons_highest_id <root>           the highest live id of the catalogue
#   lessons_line <file> <start of line> [<n|last>]   line number of the n-th
#                                       line that starts with that text
#
# The default check and reason of lessons_entry may hold words that the word
# list of a copy does not have; a case for the mode words gives its own texts.
set -u

if ! declare -F wv_on_exit >/dev/null 2>&1; then
  # shellcheck source=tests/lib/assert.sh
  source "$(dirname "${BASH_SOURCE[0]}")/assert.sh"
fi

LESSONS_REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LESSONS_CHECK="$LESSONS_REPO/framework/lessons/check.py"
LESSONS_TMP="$(mktemp -d "$WV_RUN_TMP/lessons.XXXXXX")"
LESSONS_OUT="$LESSONS_TMP/stdout"
LESSONS_ERR="$LESSONS_TMP/stderr"
LESSONS_RC_FILE="$LESSONS_TMP/rc"
LESSONS_TOOL="$LESSONS_TMP/tool.py"

declare -a LESSONS_DEFAULT=(framework/lessons hooks/phases.tsv hooks/reasons.tsv tests/generated/lesson-words.txt)
declare -a LESSONS_GUIDANCE=(skills commands framework/SKILL.md framework/references README.md CONTRIBUTING.md)

lessons_cleanup() {
  [ "${WV_KEEP_TMP:-}" = "1" ] && return 0
  [ -n "${LESSONS_TMP:-}" ] || return 0
  chmod -R u+rwX "$LESSONS_TMP" 2>/dev/null
  rm -rf "$LESSONS_TMP" 2>/dev/null
  return 0
}
wv_on_exit 'lessons_cleanup'

cat > "$LESSONS_TOOL" <<'PY'
"""The file work of tests/lib/lessons.sh. A failure prints one line and exits 1."""
import hashlib
import os
import re
import sys

TOPICS = "framework/lessons/topics"
RETIRED = "framework/lessons/retired.tsv"
NONE_YET = b"No entries yet."


def die(text):
    sys.stderr.write(text + "\n")
    sys.exit(1)


def read(path):
    if not os.path.isfile(path):
        die("no such file: " + path)
    with open(path, "rb") as handle:
        return handle.read()


def write(path, data):
    with open(path, "wb") as handle:
        handle.write(data)


def topic_names(root):
    folder = os.path.join(root, TOPICS)
    if not os.path.isdir(folder):
        die(TOPICS + " is missing below " + root)
    names = sorted(n[:-3] for n in os.listdir(folder)
                   if n.endswith(".md") and os.path.isfile(os.path.join(folder, n)))
    if not names:
        die(TOPICS + " holds no .md file below " + root)
    return names


def topic_path(root, topic):
    return os.path.join(root, TOPICS, topic + ".md")


def headings(data):
    return [l for l in data.split(b"\n") if l.startswith(b"### ")]


def entry_id(heading):
    found = re.match(rb"### (L-[0-9]{4})(?![^ \r])", heading)
    return found.group(1).decode() if found else None


def state(path):
    digest = hashlib.sha256()

    def add(one, name):
        if os.path.islink(one):
            kind, body = b"link", os.fsencode(os.readlink(one))
        elif os.path.isdir(one):
            kind, body = b"dir", b""
        elif os.path.isfile(one):
            kind, body = b"file", read(one)
        else:
            kind, body = b"absent", b""
        for part in (os.fsencode(name), kind, body):
            digest.update(str(len(part)).encode() + b":" + part)

    add(path, "")
    if os.path.isdir(path) and not os.path.islink(path):
        for folder, folders, files in os.walk(path):
            folders.sort()
            for name in sorted(folders + files):
                one = os.path.join(folder, name)
                add(one, os.path.relpath(one, path))
    return digest.hexdigest()


def nth(items, which, what):
    if not items:
        die("no " + what)
    if which == "last":
        return items[-1]
    if not re.match(r"[1-9][0-9]*\Z", which) or int(which) > len(items):
        die("no %s number %s, there are %d" % (what, which, len(items)))
    return items[int(which) - 1]


def cmd_state(path):
    print(state(path))


def cmd_inside(path, folder):
    real = os.path.realpath(path)
    base = os.path.realpath(folder)
    print("yes" if real == base or real.startswith(base + os.sep) else "no")


def cmd_copyof(path, folder):
    """The name of the scratch copy below <folder> that holds <path>, or -."""
    rel = os.path.relpath(os.path.realpath(path), os.path.realpath(folder))
    first = rel.split(os.sep)[0]
    print(first if first.startswith("copy.") else "-")


def cmd_topics(root):
    topic_names(root)


def cmd_first(root, least):
    for topic in topic_names(root):
        if len(headings(read(topic_path(root, topic)))) >= int(least):
            print(topic)
            return
    die("no topic with at least %s entries below %s" % (least, root))


def cmd_count(root, topic, weight):
    found = headings(read(topic_path(root, topic)))
    if weight:
        found = [h for h in found if h.split(b" ")[2:3] == [weight.encode()]]
    print(len(found))


def cmd_idat(root, topic, which):
    heading = nth(headings(read(topic_path(root, topic))), which, "entry in " + topic)
    found = entry_id(heading)
    if not found:
        die("that entry has no id")
    print(found)


def cmd_highest(root):
    ids = [entry_id(h) for t in topic_names(root) for h in headings(read(topic_path(root, t)))]
    ids = sorted(i for i in ids if i)
    print(nth(ids, "last", "entry with an id"))


def cmd_line(path, start, which):
    lines = read(path).split(b"\n")
    want = os.fsencode(start)
    if not want:
        die("lessons_line needs a start of line")
    found = [i for i, l in enumerate(lines, 1) if l.startswith(want)]
    print(nth(found, which, "line starting with " + start))


def cmd_append(path, entry):
    data = read(path)
    block = os.fsencode(entry) + b"\n"
    lines = data.split(b"\n")
    if NONE_YET in lines:
        at = lines.index(NONE_YET)
        lines[at:at + 1] = block[:-1].split(b"\n")
        write(path, b"\n".join(lines))
    else:
        write(path, data.rstrip(b"\n") + b"\n\n" + block)


def cmd_delete(root, wanted):
    hits = []
    for topic in topic_names(root):
        for heading in headings(read(topic_path(root, topic))):
            if entry_id(heading) == wanted:
                hits.append(topic)
    if len(hits) != 1:
        die("want exactly one entry %s, found %d" % (wanted, len(hits)))
    path = topic_path(root, hits[0])
    parts = re.split(rb"(?m)^(?=###)", read(path))
    head, regions = parts[0], parts[1:]
    kept = [r.rstrip(b"\n") for r in regions if entry_id(r.split(b"\n")[0]) != wanted]
    body = b"\n\n".join(kept) if kept else NONE_YET
    write(path, head + body + b"\n")


def next_line(root):
    lines = read(os.path.join(root, RETIRED)).split(b"\n")
    found = re.match(rb"next\t(L-[0-9]{4})\r?\Z", lines[0])
    if not found:
        die("line 1 of " + RETIRED + " is not next, a tab and an id")
    return lines, found.group(1).decode()


def cmd_nextid(root):
    print(next_line(root)[1])


def cmd_setnext(root, wanted):
    lines = next_line(root)[0]
    lines[0] = b"next\t" + os.fsencode(wanted)
    write(os.path.join(root, RETIRED), b"\n".join(lines))


def cmd_retire(root, ident, became, release):
    path = os.path.join(root, RETIRED)
    data = read(path)
    if data and not data.endswith(b"\n"):
        data += b"\n"
    row = b"\t".join(os.fsencode(x) for x in (ident, release, became))
    write(path, data + row + b"\n")


def cmd_named(line_file, text):
    with open(line_file, "rb") as handle:
        lines = handle.read().split(b"\n")
    if not text:
        die("lessons_expect_names needs a text")
    word = rb"(?<![A-Za-z0-9_])" + re.escape(os.fsencode(text)) + rb"(?![A-Za-z0-9_])"
    for line in lines:
        found = re.match(rb"FAULT [^ ]+ .*?:[0-9]+: (.*)\Z", line)
        if found and re.search(word, found.group(1)):
            return
    die("no FAULT message names: " + text)


globals()["cmd_" + sys.argv[1]](*sys.argv[2:])
PY

_lessons_fail() {
  printf 'ASSERT FAIL: lessons: %s\n' "$*" >&2
  printf '%s\n' "$*" >> "$LESSONS_TMP/failures"
  return 1
}

_lessons_tool() {
  # _lessons_tool <command> [args...] -- a failing command records one failure.
  local out rc
  out="$(python3 -I "$LESSONS_TOOL" "$@" 2>&1)"
  rc=$?
  if [ "$rc" != "0" ]; then
    _lessons_fail "$out"
    return 1
  fi
  [ -z "$out" ] || printf '%s\n' "$out"
  return 0
}

lessons_repo() { printf '%s\n' "$LESSONS_REPO"; }
lessons_topic_rel() { printf 'framework/lessons/topics/%s.md\n' "$1"; }
lessons_topic_path() { printf '%s/framework/lessons/topics/%s.md\n' "$1" "$2"; }

lessons_require_catalogue() { _lessons_tool topics "${1:-$LESSONS_REPO}"; }

lessons_scratch() {
  local dest p
  local -a paths=()
  lessons_require_catalogue || return 1
  if [ "$#" -gt 0 ]; then paths=("$@"); else paths=("${LESSONS_DEFAULT[@]}"); fi
  for p in "${paths[@]}"; do
    case "/$p/" in
      //*|*/../*) _lessons_fail "lessons_scratch wants a path inside the repository, got: $p"; return 1 ;;
    esac
    [ -e "$LESSONS_REPO/$p" ] || { _lessons_fail "lessons_scratch: no such path in the repository: $p"; return 1; }
  done
  dest="$(mktemp -d "$LESSONS_TMP/copy.XXXXXX")" || { _lessons_fail "lessons_scratch: mktemp failed"; return 1; }
  for p in "${paths[@]}"; do
    p="${p%/}"
    if [ -d "$LESSONS_REPO/$p" ]; then
      mkdir -p "$dest/$p" && cp -R "$LESSONS_REPO/$p/." "$dest/$p/"
    else
      mkdir -p "$dest/$(dirname "$p")" && cp "$LESSONS_REPO/$p" "$dest/$p"
    fi || { _lessons_fail "lessons_scratch: could not copy $p"; return 1; }
  done
  chmod -R u+rwX "$dest"
  printf '%s\n' "$dest"
}

lessons_tree_state() { _lessons_tool state "$1"; }

_lessons_may_plant() {
  # _lessons_may_plant <file> -- 1 when <file> lies in a scratch copy that was
  # neither shown clean nor opted out. A marker stands beside the copies, never
  # inside one, so it changes nothing the checker reads.
  local copy
  copy="$(_lessons_tool copyof "$1" "$LESSONS_TMP")" || return 1
  [ "$copy" != "-" ] || return 0
  [ ! -e "$LESSONS_TMP/clean.$copy" ] || return 0
  [ ! -e "$LESSONS_TMP/unchecked.$copy" ] || return 0
  _lessons_fail "not planted: the copy $LESSONS_TMP/$copy was never shown clean; call lessons_copy_clean on it first, or lessons_copy_unchecked"
}

lessons_copy_unchecked() {
  local root="${1:-}" copy
  [ -n "$root" ] && [ -d "$root" ] || { _lessons_fail "lessons_copy_unchecked needs a scratch copy"; return 1; }
  copy="$(_lessons_tool copyof "$root" "$LESSONS_TMP")" || return 1
  [ "$copy" != "-" ] || { _lessons_fail "lessons_copy_unchecked: not a copy of lessons_scratch: $root"; return 1; }
  : > "$LESSONS_TMP/unchecked.$copy"
}

lessons_plant() {
  local file="${1:-}"
  [ -n "$file" ] || { _lessons_fail "not planted: lessons_plant needs a file"; return 1; }
  [ ! -t 0 ] || { _lessons_fail "not planted: lessons_plant reads a program from standard input"; return 1; }
  inside="$(_lessons_tool inside "$file" "$LESSONS_REPO")" || return 1
  [ "$inside" = "no" ] || { _lessons_fail "not planted: $file is inside the repository; plant only in a scratch copy"; return 1; }
  _lessons_proven "$file" python3 -I - "$file"
}

_lessons_proven() {
  # _lessons_proven <file> <command...> -- runs the command and fails unless it
  # ends with 0 and leaves <file> changed. Plants only outside the repository.
  local file="$1" before after inside rc
  shift
  inside="$(_lessons_tool inside "$file" "$LESSONS_REPO")" || return 1
  [ "$inside" = "no" ] || { _lessons_fail "not planted: $file is inside the repository; plant only in a scratch copy"; return 1; }
  _lessons_may_plant "$file" || return 1
  before="$(_lessons_tool state "$file")" || return 1
  "$@"
  rc=$?
  [ "$rc" = "0" ] || { _lessons_fail "not planted: the program for $file exited $rc"; return 1; }
  after="$(_lessons_tool state "$file")" || return 1
  [ "$before" != "$after" ] || { _lessons_fail "not planted: $file is unchanged"; return 1; }
  return 0
}

_lessons_exec() {
  # _lessons_exec <script> [args...]
  local script="$1" rc
  shift
  python3 -I "$script" "$@" > "$LESSONS_OUT" 2> "$LESSONS_ERR" < /dev/null
  rc=$?
  printf '%s\n' "$rc" > "$LESSONS_RC_FILE"
  return 0
}

lessons_run() {
  local root="$1"
  shift
  _lessons_exec "$LESSONS_CHECK" --root "$root" "$@"
}
lessons_run_raw() { _lessons_exec "$LESSONS_CHECK" "$@"; }
lessons_run_at() { _lessons_exec "$@"; }

lessons_stdout() { cat "$LESSONS_OUT"; }
lessons_stderr() { cat "$LESSONS_ERR"; }
lessons_exit_code() { cat "$LESSONS_RC_FILE"; }

_lessons_last_line() { tail -n 1 "$LESSONS_OUT" 2>/dev/null; }

lessons_result_field() {
  local last re
  last="$(_lessons_last_line)"
  re="^RESULT [^ ]+ faults=([0-9]+) files=([0-9]+) entries=([0-9]+)$"
  [[ "$last" =~ $re ]] || { _lessons_fail "the last line is not a RESULT line: $last"; return 1; }
  case "$1" in
    faults) printf '%s\n' "${BASH_REMATCH[1]}" ;;
    files) printf '%s\n' "${BASH_REMATCH[2]}" ;;
    entries) printf '%s\n' "${BASH_REMATCH[3]}" ;;
    *) _lessons_fail "lessons_result_field: unknown field $1"; return 1 ;;
  esac
}

_lessons_dump() {
  # _lessons_dump <leg> <message> -- record the failure and show the latest run.
  _lessons_fail "leg $1: $2"
  {
    printf -- '--- exit code: %s\n' "$(cat "$LESSONS_RC_FILE" 2>/dev/null)"
    printf -- '--- standard output (first 40 lines and the last)\n'
    head -n 40 "$LESSONS_OUT" 2>/dev/null
    _lessons_last_line
    printf -- '--- standard error (first 20 lines)\n'
    head -n 20 "$LESSONS_ERR" 2>/dev/null
    [ -f "$LESSONS_CHECK" ] || printf -- '--- the checker does not exist: %s\n' "$LESSONS_CHECK"
  } >&2
  return 1
}

_lessons_expect_run() {
  # _lessons_expect_run <mode> <exit> <faults> -- the legs shared by the expects.
  local mode="$1" want_rc="$2" want_faults="$3" rc last re lines
  [ -f "$LESSONS_RC_FILE" ] || { _lessons_fail "leg run: nothing was run before this assertion"; return 1; }
  rc="$(cat "$LESSONS_RC_FILE")"
  [ "$rc" = "$want_rc" ] || { _lessons_dump exit "want exit $want_rc, got $rc"; return 1; }
  last="$(_lessons_last_line)"
  re="^RESULT $mode faults=$want_faults files=[0-9]+ entries=[0-9]+$"
  [[ "$last" =~ $re ]] || { _lessons_dump result "want a last line RESULT $mode faults=$want_faults, got: $last"; return 1; }
  lines="$(command grep -c '^FAULT ' "$LESSONS_OUT")"
  [ "$lines" = "$want_faults" ] || { _lessons_dump fault "want $want_faults FAULT line(s), got ${lines:-none counted}"; return 1; }
  [ ! -s "$LESSONS_ERR" ] || { _lessons_dump stderr "standard error is not empty"; return 1; }
  return 0
}

_lessons_passed() { printf 'x\n' >> "$LESSONS_TMP/passed"; }

lessons_expect_clean() {
  local mode="${1:-}" files entries
  [ -n "$mode" ] || { _lessons_fail "lessons_expect_clean needs a mode"; return 1; }
  _lessons_expect_run "$mode" 0 0 || return 1
  case "$mode" in
    format|ids|topics|size|words|hygiene|near|all)
      files="$(lessons_result_field files)"
      entries="$(lessons_result_field entries)"
      if [ "$files" = "0" ] || [ "$entries" = "0" ]; then
        _lessons_dump counts "mode $mode read files=$files entries=$entries"
        return 1
      fi ;;
  esac
  _lessons_passed
}

_lessons_has_fault() {
  # _lessons_has_fault <code> [file] [line]
  local code="$1" file="${2:-}" line="${3:-}" got rest
  local tail_re="^[0-9]+: "
  while IFS= read -r got; do
    case "$got" in "FAULT $code "*) : ;; *) continue ;; esac
    rest="${got#"FAULT $code "}"
    if [ -n "$file" ]; then
      case "$rest" in "$file:"*) : ;; *) continue ;; esac
      rest="${rest#"$file:"}"
      if [ -n "$line" ]; then
        case "$rest" in "$line: "*) return 0 ;; *) continue ;; esac
      fi
      [[ "$rest" =~ $tail_re ]] && return 0
    elif [ -n "$line" ]; then
      case "$rest" in *":$line: "*) return 0 ;; esac
    else
      return 0
    fi
  done < "$LESSONS_OUT"
  return 1
}

_lessons_code_ok() {
  local re="^[a-z]+(-[a-z]+)+$"
  [[ "$1" =~ $re ]] || { _lessons_fail "not a fault code: $1"; return 1; }
}

lessons_expect_has_fault() {
  _lessons_code_ok "${1:-}" || return 1
  _lessons_has_fault "$@" || { _lessons_dump fault "no FAULT line for $1 ${2:-} ${3:-}"; return 1; }
  _lessons_passed
}

lessons_expect_fault() {
  local mode="${1:-}" code="${2:-}"
  [ -n "$mode" ] || { _lessons_fail "lessons_expect_fault needs a mode"; return 1; }
  _lessons_code_ok "$code" || return 1
  _lessons_expect_run "$mode" 1 1 || return 1
  _lessons_has_fault "$code" "${3:-}" "${4:-}" || { _lessons_dump fault "the FAULT line is not $code ${3:-} ${4:-}"; return 1; }
  _lessons_passed
}

lessons_expect_faults() {
  local mode="${1:-}" n="${2:-}" code="${3:-}" of_code
  local re="^[1-9][0-9]*$"
  [ -n "$mode" ] || { _lessons_fail "lessons_expect_faults needs a mode"; return 1; }
  [[ "$n" =~ $re ]] || { _lessons_fail "lessons_expect_faults needs a count of 1 or more, got: $n"; return 1; }
  _lessons_code_ok "$code" || return 1
  _lessons_expect_run "$mode" 1 "$n" || return 1
  of_code="$(command grep -c "^FAULT $code " "$LESSONS_OUT")"
  [ "$of_code" = "$n" ] || { _lessons_dump fault "want $n lines of $code, got ${of_code:-none counted}"; return 1; }
  _lessons_passed
}

lessons_expect_names() {
  local text
  [ "$#" -gt 0 ] || { _lessons_fail "lessons_expect_names needs a text"; return 1; }
  for text in "$@"; do
    _lessons_tool named "$LESSONS_OUT" "$text" || { _lessons_dump names "missing: $text"; return 1; }
  done
  _lessons_passed
}

lessons_real_clean() {
  local mode="${1:-}"
  [ -n "$mode" ] || { _lessons_fail "lessons_real_clean needs a mode"; return 1; }
  lessons_require_catalogue || return 1
  lessons_run "$LESSONS_REPO" "$@"
  lessons_expect_clean "$mode" || { _lessons_fail "the real files are not clean for mode $mode"; return 1; }
}

lessons_copy_clean() {
  local root="${1:-}" mode copy
  [ "$#" -ge 2 ] || { _lessons_fail "lessons_copy_clean needs a root and a mode"; return 1; }
  shift
  mode="${*: -1}"
  copy="$(_lessons_tool copyof "$root" "$LESSONS_TMP")" || return 1
  lessons_run "$root" "$@"
  if ! lessons_expect_clean "$mode"; then
    [ "$copy" = "-" ] || rm -f "$LESSONS_TMP/clean.$copy" "$LESSONS_TMP/unchecked.$copy"
    _lessons_fail "copy not clean: $root, mode $mode"
    return 1
  fi
  [ "$copy" = "-" ] || : > "$LESSONS_TMP/clean.$copy"
}

lessons_done() {
  local rc="${1:-0}"
  if [ -s "$LESSONS_TMP/failures" ]; then
    printf 'lessons: %s failure(s) recorded\n' "$(wc -l < "$LESSONS_TMP/failures")" >&2
    exit 1
  fi
  [ "$rc" = "0" ] || exit 1
  [ -s "$LESSONS_TMP/passed" ] || { printf 'ASSERT FAIL: lessons: no assertion passed, so nothing was tested\n' >&2; exit 1; }
  exit 0
}

lessons_entry() {
  [ "$#" -ge 3 ] || { _lessons_fail "lessons_entry needs an id, a weight and a trigger"; return 1; }
  printf '### %s %s %s\n- Check: %s\n- Why: %s\n' "$1" "$2" "$3" \
    "${4-Read the result before the next step.}" \
    "${5-An unread result can hide a failure.}"
}

lessons_append_entry() {
  local file entry
  [ "$#" -ge 5 ] || { _lessons_fail "lessons_append_entry needs root, topic, id, weight and trigger"; return 1; }
  file="$(lessons_topic_path "$1" "$2")"
  entry="$(lessons_entry "${@:3}")" || return 1
  [ -f "$file" ] || { _lessons_fail "not planted: no topic file $file"; return 1; }
  _lessons_proven "$file" python3 -I "$LESSONS_TOOL" append "$file" "$entry"
}

lessons_delete_entry() {
  # the folder is watched, since the entry may stand in any topic file
  _lessons_proven "$1/framework/lessons/topics" python3 -I "$LESSONS_TOOL" delete "$1" "$2"
}
lessons_next_id() { _lessons_tool nextid "$1"; }
lessons_set_next() { _lessons_proven "$1/framework/lessons/retired.tsv" python3 -I "$LESSONS_TOOL" setnext "$1" "$2"; }
lessons_retire() { _lessons_proven "$1/framework/lessons/retired.tsv" python3 -I "$LESSONS_TOOL" retire "$1" "$2" "$3" "${4:-r1}"; }

lessons_first_topic_with_entries() { _lessons_tool first "$1" "${2:-1}"; }
lessons_entry_count() { _lessons_tool count "$1" "$2" ""; }
lessons_must_count() { _lessons_tool count "$1" "$2" must; }
lessons_id_at() { _lessons_tool idat "$1" "$2" "$3"; }
lessons_highest_id() { _lessons_tool highest "$1"; }
lessons_line() { _lessons_tool line "$1" "$2" "${3:-1}"; }
