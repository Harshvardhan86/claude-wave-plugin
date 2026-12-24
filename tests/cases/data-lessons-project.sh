#!/usr/bin/env bash
# tests/cases/data-lessons-project.sh
#
# The mode "project" of framework/lessons/check.py and the shipped file
# framework/lessons/project-lessons-template.md. First the template as it is,
# then a filled file built here and everything that must pass, then one planted
# fault for every property, each in a fresh file that was clean before the
# plant, with the words the message must hold. The table of first lines says which
# file is a project lessons file; it is the table of init-lessons-brief.sh, read
# from there, so that the start script and the checker are held to one list.
# One stand-in checker proves that the table can turn red.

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
fail() { printf 'ASSERT FAIL: project: %s\n' "$*" >&2; rc=1; }

repo="$(lessons_repo)"
TEMPLATE="$repo/framework/lessons/project-lessons-template.md"

[ -f "$TEMPLATE" ] || fail 'framework/lessons/project-lessons-template.md is missing'
[ -f "$LESSONS_CHECK" ] || fail 'framework/lessons/check.py is missing'
lessons_require_catalogue || fail 'the catalogue framework/lessons/topics is missing'
[ "$rc" = 0 ] || lessons_done 1

first_topic="$(lessons_first_topic_with_entries "$repo" 2)" || lessons_done 1
CAT="$(lessons_id_at "$repo" "$first_topic" 1)" || lessons_done 1
CAT2="$(lessons_id_at "$repo" "$first_topic" 2)" || lessons_done 1

# ---- files of this case ------------------------------------------------------
entry() {
  # entry <number> [catalogue id] -- one whole project entry
  printf '### P-%04d must When a list gains state %d and an older screen filters by it\n' "$1" "$1"
  printf -- '- Check: Open every screen that filters on the state, with one record in it.\n'
  printf -- '- Why: The record is saved but appears on no screen.\n'
  printf -- '- Siblings: exports; planned reports; counters on the start page\n'
  printf -- '- Seen: wave 12 SEA; wave 15 TEET\n'
  printf -- '- Guard: test new-state-is-visible\n'
}
covered() { printf '## Covered by the catalogue\n- %s: wave 9 BC\n' "$CAT"; }
head_lines() { printf '# Project lessons\nNext id: P-%04d\n\n' "$1"; }
write_example() { { head_lines 8; entry 7; printf '\n'; covered; } > "$1"; }
write_many() {
  # write_many <path> <count>
  local n
  {
    head_lines "$(($2 + 1))"
    for ((n = 1; n <= $2; n++)); do entry "$n"; printf '\n'; done
  } > "$1"
}

file=""
dir=""
label=""

new_dir() { dir="$(mktemp -d "$LESSONS_TMP/p.XXXXXX")"; }

passes() {
  # passes <entries> [file] -- the checker takes the file and counts its entries
  lessons_run "$repo" project "${2:-$file}"
  lessons_expect_clean project || fail "$label: not clean"
  [ "$(lessons_result_field files)" = 1 ] || fail "$label: files is not 1"
  [ "$(lessons_result_field entries)" = "$1" ] || fail "$label: entries is not $1"
}

begin() {
  # begin <label> -- a fresh filled file, shown clean
  label="$1"
  new_dir
  file="$dir/project.md"
  write_example "$file"
  passes 1
}

edit() {
  # edit <python statements over the list L of lines> -- changes $file and proves it
  export EDIT="$1"
  lessons_plant "$file" <<'PY' || { fail "$label: not planted"; return 1; }
import os, sys
path = sys.argv[1]
with open(path, "rb") as handle:
    lines = handle.read().decode("utf-8").split("\n")


def at(start):
    found = [i for i, line in enumerate(lines) if line.startswith(start)]
    assert found, "no line starts with " + start
    return found[0]


exec(os.environ["EDIT"], {"L": lines, "at": at, "E": os.environ.get})
with open(path, "wb") as handle:
    handle.write("\n".join(lines).encode("utf-8"))
PY
}

verdict() {
  # verdict <code> <line> [text...] -- exactly that one fault in $file, and its
  # message names each text
  local code="$1" line="$2"
  shift 2
  lessons_run "$repo" project "$file"
  lessons_expect_fault project "$code" "$file" "$line" || { fail "$label: want one $code at line $line"; return 1; }
  [ "$#" = 0 ] || lessons_expect_names "$@" || fail "$label: the message of $code does not name: $*"
}

line_of() { lessons_line "$file" "$1" "${2:-1}"; }

# ---- the shipped template -----------------------------------------------------
search() {
  # search <file> <start> -- the number of lines that start with that text
  command grep -c "^$2" "$1"
}
template_has_no_entry_lines() {
  # template_has_no_entry_lines <file> -- both searches find nothing
  [ "$(search "$1" '### ')" = 0 ] && [ "$(search "$1" '## ')" = 0 ]
}

label='shipped template'
passes 0 "$TEMPLATE"
[ "$(sed -n '1s/\r$//;1p' "$TEMPLATE")" = '# Project lessons' ] || fail "$label: line 1 is not # Project lessons"
next_re='^Next id: P-([0-9]{4})$'
second="$(sed -n '2s/\r$//;2p' "$TEMPLATE")"
if [[ "$second" =~ $next_re ]]; then
  next=$((10#${BASH_REMATCH[1]}))
else
  fail "$label: line 2 is not a next id: $second"
  next=1
fi
template_has_no_entry_lines "$TEMPLATE" || fail "$label: a search for ### or ## lines finds something"

template_copy() {
  label="$1"
  new_dir
  file="$dir/project.md"
  cp "$TEMPLATE" "$file" || fail "$label: could not copy the template"
  passes 0
}

template_copy 'template with one entry added'
ADDED="$(entry "$next")"
export ADDED
export NEXT_AFTER="Next id: P-$(printf '%04d' $((next + 1)))"
if edit 'L[1] = E("NEXT_AFTER"); L.extend([""] + E("ADDED").split("\n") + [""])'; then
  passes 1
  [ "$(search "$file" '### ')" = 1 ] || fail "$label: the search for ### does not find exactly one line"
  [ "$(command grep '^### ' "$file")" = "$(printf '%s\n' "$ADDED" | head -n 1)" ] || fail "$label: the search finds another line than the added entry"
  [ "$(search "$file" '## ')" = 0 ] || fail "$label: a ## line appeared"
fi

template_copy 'C24 second line of the template is not a next id'
if edit 'L[1] = "Next: none"'; then verdict prj-next-form 2; fi

# N68: the sample of the header moved to the first column, all its lines right.
# The checker alone passes such a file, so the search has to see it.
template_copy 'N68 sample entry at the first column'
if edit 'import re
first = [i for i, line in enumerate(L) if re.match(r"[ \t]+### ", line)]
assert first, "the template has no indented sample entry"
start = first[0]
stop = start + 1
while stop < len(L) and L[stop][:1] in (" ", "\t"):
    stop += 1
del L[start:stop]
L[1] = E("NEXT_AFTER")
L.extend([""] + E("ADDED").split("\n") + [""])'; then
  passes 1
  if template_has_no_entry_lines "$file"; then
    fail "$label: the search did not see the entry that the checker passes"
  fi
fi

# The other search: the indented heading of the sample section moved to the
# first column. There is no ### line then, so only the search for ## sees it.
template_copy 'N68 sample section at the first column'
if edit 'found = [i for i, line in enumerate(L) if line != line.lstrip() and line.strip() == "## Covered by the catalogue"]
assert len(found) == 1, "the template has no indented sample section"
L[found[0]] = L[found[0]].lstrip()'; then
  [ "$(search "$file" '### ')" = 0 ] || fail "$label: a ### line appeared"
  if template_has_no_entry_lines "$file"; then
    fail "$label: the search did not see the ## line"
  fi
fi

# ---- everything that passes ---------------------------------------------------
begin 'filled example with Windows line ends'
if edit 'L[:] = [line + "\r" for line in L[:-1]] + L[-1:]'; then passes 1; fi

begin 'template with Windows line ends'
cp "$TEMPLATE" "$file"
if edit 'L[:] = [line.rstrip("\r") + "\r" for line in L[:-1]] + L[-1:]'; then passes 0; fi

begin 'next id higher than needed'
if edit 'L[1] = "Next id: P-0042"'; then passes 1; fi

begin 'no section Covered by the catalogue'
if edit 'i = at("## Covered"); del L[i:i + 2]'; then passes 1; fi

label='section before, between and after the entries'
new_dir
file="$dir/project.md"
{ head_lines 9; covered; printf '\n'; entry 7; printf '\n'; entry 8; } > "$file"
passes 2
{ head_lines 9; entry 7; printf '\n'; covered; printf '\n'; entry 8; } > "$file"
passes 2
{ head_lines 9; entry 7; printf '\n'; entry 8; printf '\n'; covered; } > "$file"
passes 2

for n in 199 200; do
  for field in Siblings Guard; do
    begin "$field of $n characters"
    export WIDE="- $field: $(printf '%*s' "$n" '' | tr ' ' x)"
    export FIELD="- $field:"
    if edit 'L[at(E("FIELD"))] = E("WIDE")'; then passes 1; fi
  done
done

begin 'one sighting and no guard'
if edit 'L[at("- Seen:")] = "- Seen: wave 12 SEA"; L[at("- Guard:")] = "- Guard: none"'; then passes 1; fi
begin 'two sightings with a guard'
passes 1
begin 'five sightings with a guard'
if edit 'L[at("- Seen:")] = "- Seen: wave 1 SEA; wave 2 SEA; wave 3 BC; wave 4 BC; wave 5 TEET"'; then passes 1; fi
begin 'five sightings and a closing semicolon'
if edit 'L[at("- Seen:")] = "- Seen: wave 1 SEA; wave 2 SEA; wave 3 BC; wave 4 BC; wave 5 TEET;"'; then passes 1; fi

for n in 49 50; do
  label="$n entries"
  new_dir
  file="$dir/project.md"
  write_many "$file" "$n"
  passes "$n"
done

label='a catalogue id that is retired'
retired_root="$(lessons_scratch "${LESSONS_DEFAULT[@]:-}" "${LESSONS_GUIDANCE[@]:-}")" || lessons_done 1
if lessons_copy_clean "$retired_root" ids && lessons_delete_entry "$retired_root" "$CAT2" && lessons_retire "$retired_root" "$CAT2" dropped; then
  new_dir
  file="$dir/project.md"
  write_example "$file"
  printf -- '- %s: wave 10 BC\n' "$CAT2" >> "$file"
  lessons_run "$retired_root" project "$file"
  lessons_expect_clean project || fail "$label: not clean"
else
  fail "$label: could not be set up"
fi

# ---- planted faults ------------------------------------------------------------
begin 'F78 another first line'
if edit 'L[0] = "# Team notes"'; then verdict prj-first-line 1 '# Project lessons'; fi

begin 'N69 first line with one more word'
if edit 'L[0] = "# Project lessons learned"'; then verdict prj-first-line 1 '# Project lessons'; fi

begin 'prj-next-form second line of a filled file'
if edit 'L[1] = "Next id: P-8"'; then verdict prj-next-form 2; fi

for field in Check Why Siblings Seen Guard; do
  begin "F79 no $field line"
  export FIELD="- $field:"
  if edit 'del L[at(E("FIELD"))]'; then verdict prj-line-missing "$(line_of '### ')" P-0007 "$field"; fi
done

begin 'F80 Guard before Seen'
if edit 'a = at("- Seen:"); b = at("- Guard:"); L[a], L[b] = L[b], L[a]'; then
  verdict prj-line-order "$(line_of '- Guard:')" P-0007
fi

begin 'C25 heading without a trigger'
if edit 'L[at("### ")] = "### P-0007 must"'; then verdict prj-heading "$(line_of '### ')" '### P-0007 must'; fi

begin 'C26 weight may'
if edit 'i = at("### "); L[i] = L[i].replace(" must ", " may ", 1)'; then verdict prj-weight "$(line_of '### ')" may; fi

begin 'C27 empty Seen line'
if edit 'L[at("- Seen:")] = "- Seen: "'; then verdict prj-line-empty "$(line_of '- Seen:')" Seen; fi

begin 'C28 other text in an entry'
if edit 'L.insert(at("- Siblings:"), "A note of no kind.")'; then
  verdict prj-stray "$(line_of 'A note')" 'A note of no kind.'
fi

begin 'prj-stray a repeated line'
if edit 'i = at("- Why:"); L.insert(i + 1, L[i])'; then verdict prj-stray "$(line_of '- Why:' 2)"; fi

begin 'prj-stray another section after an entry'
if edit 'L.insert(at("- Guard:") + 1, "## Notes")'; then verdict prj-stray "$(line_of '## Notes')" '## Notes'; fi

begin 'prj-stray text below a section that is not known'
if edit 'i = at("- Guard:") + 1; L[i:i] = ["## Notes", "A first line.", "A second line.", "A third line."]'; then
  verdict prj-stray "$(line_of '## Notes')" '## Notes'
fi

begin 'F81 an id used twice'
printf '\n' >> "$file"
passes 1
export SECOND="$(entry 7)"
if edit 'i = at("## Covered"); L[i:i] = E("SECOND").split("\n") + [""]'; then
  verdict prj-id-twice "$(line_of '### ' 2)" P-0007
fi

begin 'F82 next id set to an id in use'
if edit 'L[1] = "Next id: P-0007"'; then verdict prj-next-wrong 2 P-0007; fi

# The higher id stands first: a next id has to be above all ids, not the last one.
label='F82 next id below an earlier entry'
new_dir
file="$dir/project.md"
{ head_lines 13; entry 12; printf '\n'; entry 7; } > "$file"
passes 2
if edit 'L[1] = "Next id: P-0009"'; then verdict prj-next-wrong 2 P-0012; fi

begin 'F83 unknown catalogue id in the section'
if edit 'i = at("- L-"); L[i] = "- L-9999: wave 9 BC"'; then
  verdict prj-lesson-unknown "$(line_of '- L-9999')" L-9999
fi

begin 'F83 unknown catalogue id in an entry'
if edit 'L[at("- Check:")] = "- Check: Read L-9999 before the next step."'; then
  verdict prj-lesson-unknown "$(line_of '- Check:')" L-9999
fi

begin 'F84 two sightings and no guard'
if edit 'L[at("- Guard:")] = "- Guard: none"'; then verdict prj-seen-guard "$(line_of '- Guard:')" P-0007; fi

begin 'prj-seen-guard none with a capital and a full stop'
if edit 'L[at("- Guard:")] = "- Guard: None."'; then verdict prj-seen-guard "$(line_of '- Guard:')" P-0007; fi

wide="$(printf '%*s' 201 '' | tr ' ' x)"
begin 'F85 Siblings of 201 characters'
export WIDE="- Siblings: $wide"
if edit 'L[at("- Siblings:")] = E("WIDE")'; then verdict prj-siblings-long "$(line_of '- Siblings:')" 201 200; fi

begin 'F86 Guard of 201 characters'
export WIDE="- Guard: $wide"
if edit 'L[at("- Guard:")] = E("WIDE")'; then verdict prj-guard-long "$(line_of '- Guard:')" 201 200; fi

begin 'F87 six sightings'
if edit 'L[at("- Seen:")] = "- Seen: wave 1 SEA; wave 2 SEA; wave 3 BC; wave 4 BC; wave 5 TEET; wave 6 TEET"'; then
  verdict prj-seen-many "$(line_of '- Seen:')" 6 5
fi

label='F88 a fifty-first entry'
new_dir
file="$dir/project.md"
write_many "$file" 50
passes 50
export SECOND="$(entry 51)"
if edit 'L[1] = "Next id: P-0052"; L.extend(E("SECOND").split("\n") + [""])'; then
  verdict prj-entries-many "$(line_of '### ' 51)" 51 50
fi

begin 'C29 a covered line without an id'
if edit 'i = at("- L-"); L[i] = "- wave 9 BC"'; then verdict prj-covered-form "$(line_of '- wave 9')" '- wave 9 BC'; fi

begin 'C29 a covered line without where the miss was seen'
export BARE="- $CAT: "
if edit 'L[at("- L-")] = E("BARE")'; then verdict prj-covered-form "$(line_of "- $CAT")" "$BARE"; fi

# ---- a heading in the header that no search finds (CHK-01, SE-01) ----------------
#
# The readers search for lines that start with "### ". A line above the first
# entry that looks like a heading but that this search does not find is a lost
# lesson, not free text.
declare -a HIDDEN=(
  'one space before|1| ### |'
  'two spaces before|2|  ### |'
  'three spaces before|3|   ### |'
  'one mark|0|# |'
  'two marks|0|## |'
  'four marks|0|#### |'
  'five marks|0|##### |'
  'six marks|0|###### |'
  'seven marks|0|####### |'
  'no space after the marks|0|###|'
  'two marks and no space|0|##|'
  'indented and no space after the marks|2|  ###|'
)
for row in "${HIDDEN[@]}"; do
  IFS='|' read -r what _ marks _ <<< "$row"
  begin "CHK-01 $what"
  export HIDE="${marks}P-0001 must When a list gains a state"
  if edit 'L.insert(2, E("HIDE"))'; then verdict prj-heading 3 P-0001; fi
done

# The first entry of a file is the one that is lost: no good entry anywhere.
label='CHK-01 the only entry, headed with two marks'
new_dir
file="$dir/project.md"
{ head_lines 8; entry 7 | sed '1s/^###/##/'; } > "$file"
verdict prj-heading 4 P-0007

begin 'CHK-01 control, a sample indented by four spaces'
if edit 'L.insert(2, "    ### P-0001 must When a list gains a state")'; then passes 1; fi
begin 'CHK-01 control, a heading named inside a sentence'
if edit 'L.insert(2, "Write ### P-0001 at the start of a line.")'; then passes 1; fi

# ---- a heading that is spelled wrong in another way (SC2-05, ruling T4) --------------
#
# The only entry of the file is whole and right but for its heading. A second
# prj-heading for its lines is allowed; the heading line itself must be named.
sole_entry() {
  # sole_entry <label> <heading> -- a fresh file with one entry under that
  # heading, after the same file was shown clean with a right heading
  begin "$1"
  { head_lines 8; entry 1; } > "$file"
  passes 1
  export HEAD="$2"
  edit 'L[at("### ")] = E("HEAD")'
}
heading_named() {
  # heading_named <id as typed> -- a prj-heading at line 4 that quotes the
  # heading, and no fault of another code
  lessons_run "$repo" project "$file"
  [ "$(lessons_exit_code)" = 1 ] &&
    command grep '^FAULT prj-heading ' "$LESSONS_OUT" | command grep -F "$file:4: " | command grep -q -F -- "$1" ||
    { fail "$label: want prj-heading at line 4 naming $1, got: $(tr '\n' ' ' < "$LESSONS_OUT")"; return 1; }
  ! command grep '^FAULT ' "$LESSONS_OUT" | command grep -q -v '^FAULT prj-heading ' ||
    fail "$label: a fault of another code"
}
rest_of_heading='When a list gains a state'
declare -a MISSPELT=(
  "a tab after the marks|P-0001|###"$'\t'"P-0001 must"
  "a no-break space after the marks|P-0001|###"$'\u00a0'"P-0001 must"
  'a small p|p-0001|## p-0001 must'
  'an id of one digit|P-1|## P-1 must'
  'the id in backticks|P-0001|## `P-0001` must'
  'the id without its dash|P0001|###P0001 must'
  'the weight before the id|P-0001|## must P-0001'
)
for row in "${MISSPELT[@]}"; do
  IFS='|' read -r what ident start <<< "$row"
  if sole_entry "SC2-05 $what" "$start $rest_of_heading"; then heading_named "$ident"; fi
done

# The outcome: a "- Check: " line above the first entry is an entry whose
# heading was not recognised, whatever that heading looked like.
unknown_heading='**Lesson one** When a list gains a state'
if sole_entry 'SC2-05 a check line with no entry above it' "$unknown_heading"; then
  verdict prj-heading "$(line_of '- Check:')" '- Check:'
fi

label='SC2-05 a check line before the first recognised entry'
new_dir
file="$dir/project.md"
{ head_lines 9; entry 7; printf '\n'; entry 8; } > "$file"
passes 2
export HEAD="$unknown_heading"
if edit 'L[at("### ")] = E("HEAD")'; then
  verdict prj-heading "$(line_of '- Check:')" '- Check:'
fi

begin 'SC2-05 control, the sample of the template in the header'
export SAMPLE="$(command grep '^    ' "$TEMPLATE" | sed -n '/### /,/- Guard:/p')"
[ "$(printf '%s\n' "$SAMPLE" | command grep -c '^    - Check: ')" = 1 ] || fail "$label: the sample of the template was not found"
if edit 'L[2:2] = E("SAMPLE").split("\n")'; then passes 1; fi
begin 'SC2-05 control, an id named in a sentence of the header'
if edit 'L.insert(2, "The first entry of this project was P-0001, and it must stay.")'; then passes 1; fi

# An ordinary heading of the header that only starts like an id (ruling U7): an
# id has the dash after its letter, or at least three digits. A line that starts
# with "### " is an entry, not a header line, so none is planted here.
for HEADER_LINE in '## P1 priorities' '## P2 and P3 items' '#### P12 notes' '## Phase P-style notes'; do
  export HEADER_LINE
  begin "U7 control, a header heading: $HEADER_LINE"
  if edit 'L.insert(2, E("HEADER_LINE"))'; then passes 1; fi
done

# ---- a byte order mark is named (CHK-08) ------------------------------------------
begin 'CHK-08 a byte order mark before the first line'
if edit 'L[0] = "\ufeff" + L[0]'; then verdict prj-first-line 1 'byte order mark'; fi

# ---- the other place ------------------------------------------------------------
two_places() {
  # two_places <label> -- a project folder with the two places, both empty
  label="$1"
  new_dir
  mkdir -p "$dir/docs" "$dir/.wave"
}

second_file() {
  # second_file <given, as passed> <other file, its end> [folder to run from]
  local out re
  if [ -n "${3:-}" ]; then
    cd "$3" || { fail "$label: cannot enter the project"; return 1; }
    lessons_run "$repo" project "$1"
    cd "$repo" || return 1
  else
    lessons_run "$repo" project "$1"
  fi
  [ "$(lessons_exit_code)" = 1 ] || fail "$label: the exit code is not 1"
  [ ! -s "$LESSONS_ERR" ] || fail "$label: standard error is not empty"
  re='^RESULT project faults=1 files=1 entries=1$'
  [[ "$(tail -n 1 "$LESSONS_OUT")" =~ $re ]] || fail "$label: no RESULT line with one fault"
  out="$(command grep '^FAULT ' "$LESSONS_OUT")"
  case "$out" in
    'FAULT prj-second-file '*"$2:1: "*) : ;;
    *) fail "$label: want one prj-second-file at the other file $2, got: ${out:-none}"; return 1 ;;
  esac
  case "${out#*:1: }" in *.wave/lessons.md*) : ;; *) fail "$label: the message does not name .wave/lessons.md" ;; esac
  case "${out#*:1: }" in *docs/wave-lessons.md*) : ;; *) fail "$label: the message does not name docs/wave-lessons.md" ;; esac
}

add_file() {
  # add_file <folder> <name> [crlf] -- plants a project lessons file there
  export ADD="$2" EOL="${3:-}" BODY
  BODY="$(head_lines 8; entry 7)"
  lessons_plant "$1" <<'PY' || { fail "$label: not planted"; return 1; }
import os, sys
data = (os.environ["BODY"] + "\n").encode()
if os.environ["EOL"] == "crlf":
    data = data.replace(b"\n", b"\r\n")
with open(os.path.join(sys.argv[1], os.environ["ADD"]), "wb") as handle:
    handle.write(data)
PY
}

two_places 'F89 given the shared file'
write_example "$dir/docs/wave-lessons.md"
passes 1 "$dir/docs/wave-lessons.md"
if add_file "$dir/.wave" lessons.md; then second_file "$dir/docs/wave-lessons.md" .wave/lessons.md; fi

two_places 'F89 given the local file, the other with Windows line ends'
write_example "$dir/.wave/lessons.md"
passes 1 "$dir/.wave/lessons.md"
if add_file "$dir/docs" wave-lessons.md crlf; then
  [ "$(command grep -c $'\r$' "$dir/docs/wave-lessons.md")" != 0 ] || fail "$label: the other file has no Windows line ends"
  second_file "$dir/.wave/lessons.md" docs/wave-lessons.md
fi

two_places 'F89 a relative path'
write_example "$dir/.wave/lessons.md"
passes 1 "$dir/.wave/lessons.md"
if add_file "$dir/docs" wave-lessons.md; then second_file docs/wave-lessons.md .wave/lessons.md "$dir"; fi

two_places 'a byte order mark before the first line of the second file'
write_example "$dir/.wave/lessons.md"
passes 1 "$dir/.wave/lessons.md"
if add_file "$dir/docs" wave-lessons.md; then
  { printf '\357\273\277'; cat "$dir/docs/wave-lessons.md"; } > "$dir/marked" && mv "$dir/marked" "$dir/docs/wave-lessons.md"
  second_file "$dir/.wave/lessons.md" docs/wave-lessons.md
  command grep -q '^FAULT prj-second-file .*byte order mark' "$LESSONS_OUT" || fail "$label: the fault does not name the byte order mark"
fi

two_places 'the local place is a link to the shared file'
write_example "$dir/docs/wave-lessons.md"
if ln -s ../docs/wave-lessons.md "$dir/.wave/lessons.md"; then
  passes 1 "$dir/docs/wave-lessons.md"
  passes 1 "$dir/.wave/lessons.md"
else
  fail "$label: could not be set up"
fi

two_places 'the shared place is a link to the local file'
write_example "$dir/.wave/lessons.md"
if ln -s ../.wave/lessons.md "$dir/docs/wave-lessons.md"; then
  passes 1 "$dir/.wave/lessons.md"
  passes 1 "$dir/docs/wave-lessons.md"
else
  fail "$label: could not be set up"
fi

two_places 'another first line in the second file'
write_example "$dir/.wave/lessons.md"
printf '# Team notes\nAnything.\n' > "$dir/docs/wave-lessons.md"
passes 1 "$dir/.wave/lessons.md"
two_places 'another first line in the local file'
write_example "$dir/docs/wave-lessons.md"
printf '# Project lessons learned\n' > "$dir/.wave/lessons.md"
passes 1 "$dir/docs/wave-lessons.md"

# ---- which file is a project lessons file: one table of first lines -------------
#
# The table is FIRST_LINES of init-lessons-brief.sh, read as text, never run.
# A row there is name|bytes|yes or no:
#   yes   a project lessons file: judged. With a second line it is filled up
#         with a good entry here and is clean; without one it has only that fault
#   no    somebody else's: one prj-first-line, though the rest holds a fault too
# One row of this case on top: a folder at the path, which is in-unreadable.
TABLE_FROM="$repo/tests/cases/init-lessons-brief.sh"
declare -a TABLE=()
reading=0
quote="'"
while IFS= read -r line; do
  if [ "$reading" = 0 ]; then
    [ "$line" != 'declare -a FIRST_LINES=(' ] || reading=1
    continue
  fi
  [ "$line" != ')' ] || { reading=2; break; }
  line="${line#*"$quote"}"
  TABLE+=("${line%"$quote"}")
done < "$TABLE_FROM"
[ "$reading" = 2 ] && [ "${#TABLE[@]}" -ge 10 ] ||
  fail "table of first lines: FIRST_LINES of $TABLE_FROM was not read, rows: ${#TABLE[@]}"
TABLE+=('folder||folder')

WHY=""
table_holds() {
  # table_holds <checker> -- 0 when every row is judged as the table says. It
  # records no failure itself, so a stand-in can be judged with it too.
  local script="$1" row nm rest bytes verdict want path got want_rc bad
  WHY=""
  bad="$({ head_lines 8; entry 7; } | sed '1,2d;s/ must / may /')"
  for row in "${TABLE[@]}"; do
    nm="${row%%|*}"
    rest="${row#*|}"
    bytes="${rest%|*}"
    verdict="${rest##*|}"
    new_dir
    path="$dir/project.md"
    case "$verdict" in
      folder) want=folder; mkdir "$path" ;;
      yes)
        case "$bytes" in
          *'Next id:'*)
            want=mine
            { printf '%b' "${bytes%%Next id:*}"; printf 'Next id: P-0008\n\n'; entry 7; printf '\n'; covered; } > "$path"
            case "$bytes" in *'\r\n'*) sed -i 's/\r*$/\r/' "$path" ;; esac ;;
          *) want=bare; printf '%b' "$bytes" > "$path" ;;
        esac ;;
      no)
        want=other
        if [ -z "$bytes" ]; then : > "$path"; else { printf '%b' "$bytes"; printf 'Next id: P-0001\n%s\n' "$bad"; } > "$path"; fi ;;
      *) WHY="row $nm has no verdict"; return 1 ;;
    esac
    lessons_run_at "$script" --root "$repo" project "$path"
    got="$(command grep '^FAULT ' "$LESSONS_OUT" | sed 's/^FAULT \([^ ]*\) .*:\([0-9]*\): .*/\1:\2/')"
    want_rc=1
    case "$want" in
      mine) want_rc=0; [ -z "$got" ] || { WHY="row $nm"; return 1; } ;;
      bare) [ "$got" = 'prj-next-form:2' ] || { WHY="row $nm"; return 1; } ;;
      other) [ "$got" = 'prj-first-line:1' ] || { WHY="row $nm"; return 1; } ;;
      folder) [ "${got%:*}" = 'in-unreadable' ] || { WHY="row $nm"; return 1; } ;;
    esac
    [ "$(lessons_exit_code)" = "$want_rc" ] && [ ! -s "$LESSONS_ERR" ] || { WHY="row $nm"; return 1; }
    command grep -q '^RESULT project faults=' "$LESSONS_OUT" || { WHY="row $nm"; return 1; }
  done
  return 0
}

table_holds "$LESSONS_CHECK" || fail "table of first lines: $WHY"

# N70: a stand-in that looks only at the beginning of the first line.
printf '%s' "$LESSONS_CHECK" > "$LESSONS_TMP/real-path"
cat > "$LESSONS_TMP/beginning-only.py" <<'PY'
import os
import subprocess
import sys

here = os.path.dirname(os.path.abspath(__file__))
real = open(os.path.join(here, "real-path")).read()
args = sys.argv[1:]
path = args[-1]
if os.path.isfile(path):
    data = open(path, "rb").read()
    first, mark, rest = data.partition(b"\n")
    if first.startswith(b"# Project lessons") and first.rstrip(b"\r") != b"# Project lessons":
        copy = os.path.join(here, "shortened.md")
        with open(copy, "wb") as handle:
            handle.write(b"# Project lessons" + mark + rest)
        args[-1] = copy
done = subprocess.run([sys.executable, "-I", real] + args)
sys.exit(done.returncode)
PY
if table_holds "$LESSONS_TMP/beginning-only.py"; then
  fail 'fault N70: a checker that compares only the beginning passes the table'
else
  [ "$WHY" = 'row longer-word' ] || fail "fault N70: the table went red for: $WHY"
fi

lessons_done "$rc"
