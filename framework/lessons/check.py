#!/usr/bin/env python3
"""Check the lessons catalogue, the texts that point at it and a project lessons file.

  python3 -I check.py [--root DIR] [--serves SKILL=CODE[,CODE...]] <mode> [arguments]

Modes: format ids topics size words hygiene pointers block project near all.
Every mode only reads; `words --write` alone rewrites the word list, and only
after its NEW and GONE lines are printed.
Exit code 0 without a fault, 1 otherwise. The last output line is RESULT. When
the output cannot be written, the exit code is 1 and there may be no RESULT;
`words --write` then says whether the word list was written.

Rules that hold across the modes:
- A path that exists and cannot be opened, entered or listed is in-unreadable,
  never "not found".
- A fault line that names a file which starts with a byte order mark says so.
- L-0000 is not an id (ids-zero, ids-retired-form).
- A field (trigger, check, reason, question) of more than 1000 characters is a
  fault (hyg-field-long, wrd-field-long) and no pattern of those modes is
  applied to it; `near` leaves it out of the score and does not print it,
  `words` calls no word unused then, and `words --write` writes nothing.
- In the header of a project file two things are prj-heading: a line that looks
  like an entry heading (its id has a dash after the P or at least three digits)
  and does not start with "### ", and a line that starts with "- Check: " before
  the first entry, unless it is the first one below a heading already named so
  (it shows an entry whose heading was not recognised).
"""
import os
import re
import stat
import sys
import tempfile
import warnings

MODES = ("format", "ids", "topics", "size", "words", "hygiene", "pointers", "block",
         "project", "near", "all")
ALL_MODES = ("format", "ids", "topics", "size", "words", "hygiene", "pointers", "block")

LESSONS_DIR = "framework/lessons"
TOPICS_DIR = "framework/lessons/topics"
MAP_FILE = "framework/lessons/topics.tsv"
RETIRED_FILE = "framework/lessons/retired.tsv"
TEMPLATE_FILE = "framework/lessons/project-lessons-template.md"
README_FILE = "framework/lessons/README.md"
PHASES_FILE = "hooks/phases.tsv"
REASONS_FILE = "hooks/reasons.tsv"
WORDS_FILE = "tests/generated/lesson-words.txt"
PIPELINE_FILE = "framework/references/03-wave-pipeline.md"
ORCHESTRATOR = "wave-orchestrator"
ORCHESTRATOR_FILE = "skills/wave-orchestrator/SKILL.md"
GUIDANCE = ("skills/*/SKILL.md", "commands/*.md", "framework/SKILL.md",
            "framework/references/*.md", "README.md", "CONTRIBUTING.md")
SKILL_ROWS = {"ac-writer": ["AC"], "design-reviewer": ["DR"], "red-tests": ["TDE-RED"],
              "green-impl": ["TDE-GREEN"], "teet-verify": ["TEET"],
              "benefit-contract": ["BEN"]}
MISSES_SKILL = "teet-verify"

SEARCH_LINE = ('Search this file for lines that start with "### ". '
               'Read only the entries whose trigger matches your work.')
NONE_YET = "No entries yet."
PHASE_QUESTION = "Question: none; phase topic of "
MAP_HEADER = "topic\tkind\tphases\tquestion"
KINDS = ("phase", "subject", "orchestrator", "exempt")
WEIGHTS = ("must", "should")
FIRST_WORDS = ("When", "Before", "After", "While", "If")
FIELD_LIMIT = 1000
NO_ID = "L-0000"             # ids start at 1
BYTE_ORDER_MARK = b"\xef\xbb\xbf"
UNLISTED = ()                # a folder that is there and cannot be listed
HEADING = re.compile(r"### ([^ ]+) ([^ ]+) ([^ ].*)\Z")
LESSON_ID = re.compile(r"(?<![\w-])L-[0-9]{4}(?![\w-])")
BACKTICKED = re.compile(r"`([^`]*)`")
# A project heading that the readers' search for "### " does not find: any blank
# or none after the "#" signs, the weight first, or the id written another way.
# An id there has the dash or three digits, so "## P1 priorities" is not one.
LOST_HEADING = re.compile(r" {0,3}#+\s*(?:(?:must|should)\s+)?`?[Pp](?:-[0-9]|[0-9]{3})")


# ---- output ------------------------------------------------------------------

def ascii_line(text):
    text = re.sub(r"[\x00-\x08\x0a-\x1f\x7f]", lambda m: "\\x%02x" % ord(m.group()), text)
    return text.encode("ascii", "backslashreplace")


def quoted(thing):
    return "`%s`" % thing


def emit(rows, state=""):
    """Write the rows and flush them; False when the output is lost. `state`
    then ends the message: what became of a file the run writes."""
    data = b"".join(ascii_line(row) + b"\n" for row in rows)
    try:
        if sys.stdout is None:
            raise OSError("standard output is closed")
        sys.stdout.buffer.write(data)
        sys.stdout.flush()
    except OSError as error:
        lose_output(error, state)
        return False
    return True


def lose_output(error, state):
    """Say once that the output is lost, and let nothing fail on it again."""
    if sys.stdout is not None:
        # What is still buffered is flushed when Python ends.
        os.dup2(os.open(os.devnull, os.O_WRONLY), sys.stdout.fileno())
    try:
        sys.stderr.buffer.write(ascii_line("check.py: the output could not be written: %s%s"
                                           % (error.strerror or error, state)) + b"\n")
        sys.stderr.flush()
    except (OSError, AttributeError):
        # Standard error is lost too and the exit code alone tells. What it
        # still holds would fail again when Python ends, and change that code.
        if sys.stderr is not None:
            os.dup2(os.open(os.devnull, os.O_WRONLY), sys.stderr.fileno())


class Out:
    """What one run of one mode found."""

    def __init__(self):
        self.faults = set()
        self.lines = []          # INFO, NEW, GONE and NEAR lines, in print order
        self.files = 0
        self.entries = 0
        self.marked = set()      # files that start with a byte order mark
        self.lost = False        # the output could not be written
        self.list_state = ""     # of `words --write`: what became of the word list

    def fault(self, code, path, line, message):
        self.faults.add((path, line, code, message))

    def merge(self, other):
        self.faults |= other.faults
        self.lines += other.lines
        self.files = max(self.files, other.files)
        self.entries = max(self.entries, other.entries)
        self.marked |= other.marked
        self.lost = self.lost or other.lost
        self.list_state = self.list_state or other.list_state

    def write(self, mode):
        if self.lost:
            return 1
        rows = list(self.lines)
        for path, line, code, message in sorted(self.faults):
            if path in self.marked:
                message += " (the file starts with a byte order mark)"
            rows.append("FAULT %s %s:%d: %s" % (code, path, line, message))
        rows.append("RESULT %s faults=%d files=%d entries=%d"
                    % (mode, len(self.faults), self.files, self.entries))
        if not emit(rows, self.list_state):
            return 1
        return 1 if self.faults else 0


# ---- reading -------------------------------------------------------------------

class Stop(Exception):
    """An input fault: the mode ends here."""


def look(path):
    """(status, None) of a path that is there, (None, None) of one that does not
    exist, (None, reason) when that cannot be told."""
    try:
        return os.stat(path), None
    except (FileNotFoundError, NotADirectoryError, ValueError):
        return None, None
    except OSError as error:
        return None, error.strerror


def there(path):
    """False only for a path that does not exist: reading any other says why not."""
    return look(path) != (None, None)


class Text:
    """A file as read: its bytes, its lines and whether a newline ends it."""

    def __init__(self, path, raw, text):
        self.path = path
        self.raw = raw
        self.text = text.replace("\r\n", "\n")
        self.lines = self.text.split("\n")
        self.ends_newline = self.text.endswith("\n")
        if self.ends_newline or not self.text:
            self.lines.pop()

    def line(self, number):
        return self.lines[number - 1] if number <= len(self.lines) else None


class Inputs:
    """Collects every input fault of a mode before the mode stops."""

    def __init__(self, root, out):
        self.root = root
        self.out = out
        self.bad = False

    def path(self, rel):
        return os.path.join(self.root, *rel.split("/"))

    def fault(self, code, rel, message):
        self.out.fault(code, rel, 0, message)
        self.bad = True

    def stop(self):
        if self.bad:
            raise Stop()

    def read(self, rel, as_given=False):
        """The file as Text, or None with an input fault. A path as given on the
        command line is taken from the current folder, any other from the root."""
        full = rel if as_given else self.path(rel)
        status, reason = look(full)
        if reason:
            self.fault("in-unreadable", rel, "cannot read: %s" % reason)
            return None
        if status is None:
            link = ": the link leads nowhere" if os.path.islink(full) else ""
            self.fault("in-missing", rel, "file not found" + link)
            return None
        if not stat.S_ISREG(status.st_mode):
            self.fault("in-unreadable", rel, "cannot read: not a regular file")
            return None
        try:
            with open(full, "rb") as handle:
                raw = handle.read()
            if raw.startswith(BYTE_ORDER_MARK):
                self.out.marked.add(rel)
            return Text(rel, raw, raw.decode("utf-8"))
        except FileNotFoundError:
            self.fault("in-missing", rel, "file not found")
        except OSError as error:
            self.fault("in-unreadable", rel, "cannot read: %s" % error.strerror)
        except UnicodeDecodeError:
            self.fault("in-unreadable", rel, "cannot read: not UTF-8")
        return None

    def names(self, rel):
        """The entries of a folder that do not start with a dot, sorted; None
        when there is no such folder. A folder that cannot be listed, or a file
        in its place, is an input fault and gives UNLISTED."""
        try:
            return sorted(n for n in os.listdir(self.path(rel)) if not n.startswith("."))
        except FileNotFoundError:
            return None
        except NotADirectoryError as error:
            if look(self.path(rel))[0] is None:      # a file higher up: no such folder
                return None
            self.fault("in-unreadable", rel, "cannot read: %s" % error.strerror)
            return UNLISTED
        except OSError as error:
            self.fault("in-unreadable", rel, "cannot read: %s" % error.strerror)
            return UNLISTED

    def topics(self, need_entries=True):
        """Every topic file, in name order."""
        listed = self.names(TOPICS_DIR)
        if listed == UNLISTED:
            return []
        names = [n for n in listed or [] if n.endswith(".md")]
        if not names:
            self.fault("in-no-topics", TOPICS_DIR, "no topic file")
            return []
        found = [self.read(TOPICS_DIR + "/" + n) for n in names]
        topics = [Topic(n[:-3], t) for n, t in zip(names, found) if t is not None]
        if need_entries and len(topics) == len(names) and not any(t.entries for t in topics):
            self.fault("in-no-entries", TOPICS_DIR, "no entry in the catalogue")
        return topics

    def table(self, rel, columns):
        """The rows of a table as (line number, {column: value})."""
        text = self.read(rel)
        if text is None:
            return []
        data = table_lines(text)
        header = data[0][1].split("\t") if data else []
        missing = [c for c in columns if c not in header]
        for column in missing:
            self.fault("in-table", rel, "missing column %s" % quoted(column))
        if not missing and len(data) < 2:
            self.fault("in-table", rel, "no rows")
        rows = []
        for number, line in data[1:]:
            values = line.split("\t")
            values += [""] * (len(header) - len(values))
            rows.append((number, dict(zip(header, values))))
        return rows

    def topic_map(self):
        """The map as (header line, its number, [(line number, columns)])."""
        text = self.read(MAP_FILE)
        if text is None:
            return "", 1, []
        data = table_lines(text)
        if len(data) < 2:
            self.fault("in-table", MAP_FILE, "no rows")
            return "", 1, []
        return data[0][1], data[0][0], [(n, line.split("\t")) for n, line in data[1:]]

    def guidance(self):
        found = {}
        for pattern in GUIDANCE:
            paths = expand(self, pattern)
            if paths == UNLISTED:
                continue
            if not paths:
                self.fault("in-missing", pattern, "file not found")
            for rel in paths:
                text = self.read(rel)
                if text is not None:
                    found[rel] = text
        return found


def table_lines(text):
    return [(n, line) for n, line in enumerate(text.lines, 1)
            if line and not line.startswith("#")]


def expand(inputs, pattern):
    """The paths of one guidance pattern; a star stands for one name. UNLISTED
    when the folder of the star cannot be listed."""
    if "*" not in pattern:
        return [pattern] if there(inputs.path(pattern)) else []
    folder, rest = pattern.split("/*", 1)
    names = inputs.names(folder)
    if names == UNLISTED:
        return UNLISTED
    names = names or []
    if rest.startswith("/"):
        paths = [folder + "/" + n + rest for n in names]
        # A link that leads nowhere is kept: reading it says so.
        return [p for p in paths if os.path.lexists(inputs.path(p)) or there(inputs.path(p))]
    return [folder + "/" + n for n in names if n.endswith(rest)]


# ---- topic files, read leniently -----------------------------------------------

class Entry:
    def __init__(self, line, heading):
        words = heading.split()
        self.line = line
        self.heading = heading
        self.id = words[1] if len(words) > 1 and re.match(r"L-[0-9]{4}\Z", words[1]) else None
        form = HEADING.match(heading)
        self.weight = form.group(2) if form else None
        self.trigger = form.group(3) if form else heading[4:]
        self.checks = []         # (line number, text)
        self.whys = []


class Topic:
    def __init__(self, name, text):
        self.name = name
        self.rel = text.path
        self.text = text
        self.entries = []
        entry = None
        for number, line in enumerate(text.lines, 1):
            if line.startswith("###"):
                entry = None
                if line.startswith("### "):
                    entry = Entry(number, line)
                    self.entries.append(entry)
            elif entry and line.startswith("- Check: "):
                entry.checks.append((number, line[9:]))
            elif entry and line.startswith("- Why: "):
                entry.whys.append((number, line[7:]))

    def fields(self):
        """(line, entry name, field text) for every field, in line order."""
        found = []
        second = self.text.line(2)
        if second and second.startswith("Question: ") and not second.startswith(PHASE_QUESTION):
            found.append((2, "question", second[10:]))
        for entry in self.entries:
            name = entry.id or "-"
            found.append((entry.line, name, entry.trigger))
            found += [(n, name, t) for n, t in sorted(entry.checks + entry.whys)]
        return found


def count(out, topics):
    out.files = len(topics)
    out.entries = sum(len(t.entries) for t in topics)


# ---- mode format ---------------------------------------------------------------

def check_header(topic, out):
    expected = ("# " + topic.name, "Question:", SEARCH_LINE, "")
    for number, want in enumerate(expected, 1):
        line = topic.text.line(number)
        if number == 2:
            good = line is not None and line.startswith("Question: ")
        else:
            good = line == want
        if not good:
            out.fault("fmt-header", topic.rel, number,
                      "expected %s" % (quoted(want) if want else "an empty line"))


def check_heading(topic, number, line, seen, musts, out):
    rel = topic.rel
    form = HEADING.match(line)
    if not form:
        out.fault("fmt-heading", rel, number, "not `### <id> <weight> <trigger>`: %s" % quoted(line[:40]))
        return
    ident, weight, trigger = form.groups()
    if not re.match(r"L-[0-9]{4}\Z", ident):
        out.fault("fmt-id", rel, number, "the id %s is not L- and four digits" % quoted(ident))
    if weight not in WEIGHTS:
        out.fault("fmt-weight", rel, number, "the weight %s is not must or should" % quoted(weight))
    if weight == "must":
        musts.append(number)
    first = trigger.split(" ")[0]
    if first not in FIRST_WORDS:
        out.fault("fmt-trigger-first", rel, number,
                  "the trigger starts with %s, not When, Before, After, While or If" % quoted(first))
    if len(trigger) > 100:
        out.fault("fmt-trigger-long", rel, number, "trigger of %d characters, limit 100" % len(trigger))
    if trigger != trigger.strip(" "):
        out.fault("fmt-space", rel, number, "space around the field %s" % quoted("trigger"))
    plain = "".join(c for c in trigger.lower() if c.isalnum() or c.isspace())
    plain = " ".join(plain.split())
    if plain in seen:
        out.fault("fmt-trigger-twice", rel, number, "same trigger as %s" % quoted(seen[plain]))
    else:
        seen[plain] = ident


def check_region(topic, start, stop, seen, musts, out):
    """One entry, lines start..stop-1; returns True when it holds a stray line."""
    rel, lines = topic.rel, topic.text.lines
    heading = lines[start - 1]
    check_heading(topic, start, heading, seen, musts, out)
    words = heading.split()
    ident = words[1] if len(words) > 1 else "?"
    found = {}
    stray = False
    for number in range(start + 1, stop):
        line = lines[number - 1]
        if not line:
            continue
        match = re.match(r"- (Check|Why):( ?)(.*)\Z", line)
        if not match or match.group(1) in found or (match.group(3) and not match.group(2)):
            out.fault("fmt-stray", rel, number, "text that belongs nowhere: %s" % quoted(line[:40]))
            stray = True
            if match:
                found.setdefault(match.group(1), None)
            continue
        name, text = match.group(1), match.group(3)
        found[name] = number
        limit = 240 if name == "Check" else 160
        if not text or text != text.strip(" "):
            out.fault("fmt-space", rel, number, "empty field or space around the field %s" % quoted(name))
        if len(text) > limit:
            out.fault("fmt-%s-long" % name.lower(), rel, number,
                      "%s of %d characters, limit %d" % (name, len(text), limit))
        if name == "Why" and re.search(r"[0-9]", text):
            out.fault("fmt-why-digit", rel, number, "a digit in the reason of %s" % quoted(ident))
    for name in ("Check", "Why"):
        if name not in found:
            out.fault("fmt-%s-missing" % name.lower(), rel, start,
                      "no %s line in %s" % (name, quoted(ident)))
    if found.get("Check") and found.get("Why") and found["Why"] < found["Check"]:
        out.fault("fmt-order", rel, found["Why"], "Why stands before Check in %s" % quoted(ident))
    return stray


def check_lead(topic, start, stop, has_entries, out):
    """The lines before the first heading; returns True when one is stray."""
    stray = False
    allowed = not has_entries
    for number in range(start, stop):
        line = topic.text.lines[number - 1]
        if line == NONE_YET and allowed:
            allowed = False
        elif line:
            out.fault("fmt-stray", topic.rel, number, "text that belongs nowhere: %s" % quoted(line[:40]))
            stray = True
    return stray


def check_blank(topic, regions, strays, out):
    rel, lines = topic.rel, topic.text.lines
    last = len(lines)
    while last and not lines[last - 1]:
        last -= 1
    for index, (start, stop) in enumerate(regions):
        if strays[index]:
            continue
        follows = index + 1 < len(regions)
        end = stop if follows else last + 1
        full = [n for n in range(start, end) if lines[n - 1]]
        text_end = full[-1] + 1 if full else start
        inner = [n for n in range(start, text_end) if not lines[n - 1]]
        trailing = list(range(text_end, end))
        if index == 0:              # line 4 is the only empty line before the first heading
            extra = inner + trailing
        else:
            extra = inner + trailing[1:]
        if extra:
            out.fault("fmt-blank", rel, extra[0], "no empty line may stand here")
        elif index and follows and not trailing:
            out.fault("fmt-blank", rel, stop, "one empty line must stand before this heading")
    if not topic.text.ends_newline:
        out.fault("fmt-blank", rel, len(lines), "the file must end with one newline")
    elif last < len(lines):
        out.fault("fmt-blank", rel, last + 1, "the file must end with one newline, not more")


def check_topic_format(topic, seen, out):
    rel, lines = topic.rel, topic.text.lines
    if not topic.text.raw:
        out.fault("fmt-empty", rel, 1, "no entry and no `No entries yet.`")
        return
    check_header(topic, out)
    for number, line in enumerate(lines, 1):
        odd = re.search(r"[^ -~]", line)
        if odd:
            out.fault("fmt-ascii", rel, number, "character U+%04X in column %d is not printable ASCII"
                      % (ord(odd.group()), odd.start() + 1))
    fourth = topic.text.line(4)
    body = 4 if fourth is not None and (fourth.startswith("###") or fourth == NONE_YET) else 5
    heads = [n for n in range(body, len(lines) + 1) if lines[n - 1].startswith("###")]
    empty = not heads and NONE_YET not in lines[body - 1:]
    if empty:
        out.fault("fmt-empty", rel, 1, "no entry and no `No entries yet.`")
    bounds = [body] + heads + [len(lines) + 1]
    regions = [(bounds[i], bounds[i + 1]) for i in range(len(bounds) - 1)]
    musts = []
    strays = [check_lead(topic, body, regions[0][1], bool(heads), out)]
    strays += [check_region(topic, a, b, seen, musts, out) for a, b in regions[1:]]
    if len(musts) > 10:
        out.fault("fmt-must-many", rel, musts[10], "%d entries are must, limit 10" % len(musts))
    if not empty:
        check_blank(topic, regions, strays, out)


def mode_format(inputs, out):
    topics = inputs.topics()
    inputs.stop()
    count(out, topics)
    seen = {}
    for topic in topics:
        check_topic_format(topic, seen, out)


# ---- mode ids ------------------------------------------------------------------

def read_retired(text, out):
    """(next free number or None, [(line, id, became)]) of the well-formed lines."""
    zero = "%s is not an id: ids start at 1" % quoted(NO_ID)
    first = re.match(r"next\t(L-[0-9]{4})\Z", text.line(1) or "")
    if not first:
        out.fault("ids-retired-form", RETIRED_FILE, 1, "line 1 is not `next`, a tab and an id")
    elif first.group(1) == NO_ID:
        out.fault("ids-retired-form", RETIRED_FILE, 1, zero)
        first = None
    rows = []
    for number, line in table_lines(text):
        if number == 1:
            continue
        columns = line.split("\t")
        if not (len(columns) == 3 and all(c.strip() for c in columns)
                and re.match(r"L-[0-9]{4}\Z", columns[0])):
            out.fault("ids-retired-form", RETIRED_FILE, number,
                      "not an id and three columns, each filled")
        elif columns[0] == NO_ID:
            out.fault("ids-retired-form", RETIRED_FILE, number, zero)
        else:
            rows.append((number, columns[0], columns[2]))
    return (int(first.group(1)[2:]) if first else None), rows


def check_lost(live, retired, next_free, out):
    runs = []
    for number in range(1, next_free):
        ident = "L-%04d" % number
        if ident in live or ident in retired:
            continue
        if runs and runs[-1][1] == number - 1:
            runs[-1][1] = number
        else:
            runs.append([number, number])
    for first, last in runs:
        what = quoted("L-%04d" % first)
        if last != first:
            what = "%s to %s" % (what, quoted("L-%04d" % last))
        out.fault("ids-lost", RETIRED_FILE, 1, "neither live nor retired: %s" % what)


def check_became(rows, known, codes, rules, inputs, out):
    for number, _ident, became in rows:
        kind, colon, value = became.partition(":")
        if became == "dropped":
            continue
        if not colon or kind not in ("row", "rule", "lesson", "text") or not value.strip():
            out.fault("ids-became-form", RETIRED_FILE, number,
                      "%s is not row:, rule:, lesson:, text: or dropped" % quoted(became))
        elif kind == "row" and value not in codes:
            out.fault("ids-became-row", RETIRED_FILE, number, "unknown row code %s" % quoted(value))
        elif kind == "rule" and value not in rules:
            out.fault("ids-became-rule", RETIRED_FILE, number, "unknown rule %s" % quoted(value))
        elif kind == "lesson" and value not in known:
            out.fault("ids-became-lesson", RETIRED_FILE, number, "unknown lesson %s" % quoted(value))
        elif kind == "text":
            below = not (value.startswith("/") or ".." in value.split("/"))
            status, reason = look(inputs.path(value)) if below else (None, None)
            if reason:
                out.fault("in-unreadable", value, 0, "cannot read: %s" % reason)
            elif status is None or not stat.S_ISREG(status.st_mode):
                out.fault("ids-became-text", RETIRED_FILE, number,
                          "no such file below the root: %s" % quoted(value))


def check_circles(retired, out):
    """retired: {id: (line, became)}."""
    target = {i: b[7:] for i, (_n, b) in retired.items() if b.startswith("lesson:")}
    done = set()
    for start in sorted(target):
        trail = []
        here = start
        while here in target and here not in done and here not in trail:
            trail.append(here)
            here = target[here]
        if here in trail:
            circle = trail[trail.index(here):]
            low = circle.index(min(circle))
            circle = circle[low:] + circle[:low]
            out.fault("ids-became-circle", RETIRED_FILE, retired[circle[0]][0],
                      "retired in a circle: %s" % ", ".join(quoted(i) for i in circle))
        done.update(trail)


def mode_ids(inputs, out):
    topics = inputs.topics()
    text = inputs.read(RETIRED_FILE)
    codes = {r["code"] for _n, r in inputs.table(PHASES_FILE, ["code"]) if "code" in r}
    rules = {r["rule_id"] for _n, r in inputs.table(REASONS_FILE, ["rule_id"]) if "rule_id" in r}
    guidance = inputs.guidance()
    inputs.stop()
    count(out, topics)

    next_free, rows = read_retired(text, out)
    live = {}
    for topic in topics:
        for entry in topic.entries:
            if entry.id == NO_ID:
                out.fault("ids-zero", topic.rel, entry.line,
                          "%s is not an id: ids start at 1" % quoted(NO_ID))
            elif entry.id:
                live.setdefault(entry.id, []).append((topic.rel, entry.line))
    retired = {}
    for number, ident, became in rows:
        if ident in retired:
            out.fault("ids-retired-twice", RETIRED_FILE, number, "%s is retired twice" % quoted(ident))
        else:
            retired[ident] = (number, became)

    for ident, places in live.items():
        for rel, line in places[1:]:
            out.fault("ids-twice", rel, line,
                      "%s stands already at %s" % (quoted(ident), quoted("%s:%d" % places[0])))
    for ident in set(live) & set(retired):
        out.fault("ids-live-and-retired", RETIRED_FILE, retired[ident][0],
                  "%s is live and retired" % quoted(ident))
    if next_free is not None:
        used = [(i, rel, line) for i, places in live.items() for rel, line in places]
        used += [(i, RETIRED_FILE, number) for number, i, _b in rows]
        for ident, rel, line in used:
            if int(ident[2:]) >= next_free:
                out.fault("ids-not-below-next", rel, line, "%s is not below the next free id %s"
                          % (quoted(ident), quoted("L-%04d" % next_free)))
        check_lost(live, retired, next_free, out)

    known = set(live) | set(retired)
    check_became(rows, known, codes, rules, inputs, out)
    check_circles(retired, out)
    for rel, page in guidance.items():
        for number, line in enumerate(page.lines, 1):
            for ident in LESSON_ID.findall(line):
                if ident not in known:
                    out.fault("ids-guidance-unknown", rel, number,
                              "%s is neither live nor retired" % quoted(ident))


# ---- mode topics ---------------------------------------------------------------

def map_codes(column):
    return [] if column in ("", "-") else column.split(",")


def map_row_wrong(columns):
    """The first thing wrong with a row of a known kind, or None."""
    topic, kind, phases, question = columns
    if kind == "exempt":
        if topic != "-":
            return "topic", "exempt row with a topic name %s" % quoted(topic)
    elif not re.match(r"[a-z0-9-]+\Z", topic):
        return "topic", "wrong topic name %s" % quoted(topic)
    codes = map_codes(phases)
    if kind == "phase" and not codes:
        return "phases", "phases are missing for a phase row"
    if kind in ("subject", "orchestrator") and codes:
        return "phases", "phases must be empty for this kind"
    if kind == "phase" and question != "-":
        return "question", "the question of a phase row must be `-`"
    return None


def read_map(header, header_line, rows, out):
    """The well-formed rows and every topic the first column names."""
    wrong = {}
    if header != MAP_HEADER:
        wrong[header_line] = "header line is not `topic kind phases question`"
    good, named = [], set()
    exempt = []
    for number, columns in rows:
        if not (len(columns) > 1 and columns[1] == "exempt" and columns[0] == "-"):
            named.add(columns[0])
        if len(columns) != 4:
            wrong.setdefault(number, "a row needs four columns")
            continue
        if columns[1] not in KINDS:
            found = map_row_wrong([columns[0], "subject", "-", columns[3]])
            word = found[1] if found else "unknown kind %s" % quoted(columns[1])
            wrong.setdefault(number, word)
            continue
        if columns[1] == "exempt":
            exempt.append(number)
        found = map_row_wrong(columns)
        if found:
            wrong.setdefault(number, found[1])
        good.append((number, columns))
    if not exempt:
        wrong.setdefault(1, "no `exempt` row")
    elif len(exempt) > 1:
        wrong.setdefault(exempt[1], "more than one `exempt` row")
    for number, message in wrong.items():
        out.fault("top-map-form", MAP_FILE, number, message)
    return good, named


def mode_topics(inputs, out):
    topics = inputs.topics()
    header, header_line, rows = inputs.topic_map()
    phases = inputs.table(PHASES_FILE, ["code"])
    inputs.stop()
    count(out, topics)

    good, named = read_map(header, header_line, rows, out)
    known = {r["code"]: n for n, r in phases}
    by_name = {t.name: t for t in topics}
    owners, seen = {}, set()
    for number, (topic, kind, column, question) in good:
        if kind != "exempt":
            if topic in seen:
                out.fault("top-map-twice", MAP_FILE, number, "%s has two rows" % quoted(topic))
            seen.add(topic)
        if kind in ("phase", "exempt"):
            owner = topic if kind == "phase" else "exempt"
            for code in map_codes(column):
                if code in owners:
                    out.fault("top-code-twice", MAP_FILE, number, "%s stands in %s and in %s"
                              % (quoted(code), quoted(owners[code]), quoted(owner)))
                owners.setdefault(code, owner)
                if code not in known:
                    out.fault("top-code-unknown", MAP_FILE, number, "unknown row code %s" % quoted(code))
        if kind == "exempt":
            continue
        page = by_name.get(topic)
        if page is None:
            out.fault("top-file-missing", MAP_FILE, number, "no file for %s" % quoted(topic))
        second = page.text.line(2) if page else None
        if kind == "phase":
            if page and map_codes(column) and second != PHASE_QUESTION + column:
                out.fault("top-header-codes", page.rel, 2,
                          "line 2 does not name the codes %s" % quoted(column))
        elif question.strip() in ("", "-"):
            out.fault("top-question-empty", MAP_FILE, number, "no question for %s" % quoted(topic))
        elif page and second != "Question: " + question:
            out.fault("top-header-question", page.rel, 2,
                      "line 2 differs from the question of %s in the map" % quoted(topic))

    for code, number in known.items():
        if code not in owners:
            out.fault("top-code-missing", PHASES_FILE, number, "%s is in no row of the map" % quoted(code))
    names = inputs.names(TOPICS_DIR)       # looked at again: it may have changed
    if names is None:
        out.fault("in-missing", TOPICS_DIR, 0, "folder not found: it went away during the run")
    for name in names or []:
        markdown = name.endswith(".md")
        if not markdown or name[:-3] not in named:
            out.fault("top-file-unmapped", TOPICS_DIR + "/" + name, 0,
                      "no map row for %s" % quoted(name[:-3] if markdown else name))


# ---- mode size -----------------------------------------------------------------

def mode_size(inputs, out):
    topics = inputs.topics()
    others = [(inputs.read(rel), code, limit) for rel, code, limit in
              ((MAP_FILE, "siz-map", 8000), (TEMPLATE_FILE, "siz-template", 2500),
               (README_FILE, "siz-readme", 6000))]
    inputs.stop()
    count(out, topics)

    def over(code, path, line, value, limit, what):
        if value > limit:
            out.fault(code, path, line, "%d %s, limit %d" % (value, what, limit))

    for topic in topics:
        if len(topic.entries) > 60:
            over("siz-entries-file", topic.rel, topic.entries[60].line, len(topic.entries), 60, "entries")
        over("siz-bytes-file", topic.rel, 0, len(topic.text.raw), 33000, "bytes")
    if len(topics) > 50:
        over("siz-topics", topics[50].rel, 0, len(topics), 50, "topic files")
    over("siz-entries-all", TOPICS_DIR, 0, out.entries, 2400, "entries")
    for text, code, limit in others:
        over(code, text.path, 0, len(text.raw), limit, "bytes")
    largest = max(topics, key=lambda t: len(t.text.raw))     # first by name among equals
    out.lines.append("INFO size files=%d entries=%d bytes=%d largest=%s.md largest-bytes=%d"
                     % (out.files, out.entries, sum(len(t.text.raw) for t in topics),
                        largest.name, len(largest.text.raw)))


# ---- mode words ----------------------------------------------------------------

WORD = re.compile(r"[^\W_]+(?:'[^\W_]+)*")
SENTENCE_START = re.compile(r"""(?:^|[.?!]["')\]]*\s)[\s"'(\[`]*""")


def is_word(text):
    return bool(WORD.fullmatch(text)) and any(c.isalpha() for c in text)


def words_of(field):
    starts = {m.end() for m in SENTENCE_START.finditer(field)}
    for match in WORD.finditer(field):
        word = match.group()
        if any(c.isalpha() for c in word):
            yield word.lower() if match.start() in starts else word


def too_long(field):
    return "field of %d characters, limit %d" % (len(field), FIELD_LIMIT)


def catalogue_words(topics, out):
    """{word: (file, line, entry name, field text)} at the first place of each word.
    A field over the limit is a fault and gives no word."""
    found = {}
    for topic in topics:
        for line, name, field in topic.fields():
            if len(field) > FIELD_LIMIT:
                out.fault("wrd-field-long", topic.rel, line, too_long(field))
                continue
            for word in words_of(field):
                found.setdefault(word, (topic.rel, line, name, field))
    return found


def listed_words(text):
    """{word: first line} of the list, lines that are not one word left out. A
    byte order mark before the first line is no part of its word."""
    listed = {}
    for number, line in enumerate(text.lines, 1):
        if number == 1 and line.startswith("\ufeff"):
            line = line[1:]
        if is_word(line):
            listed.setdefault(line, number)
    return listed


def check_list_form(text, out):
    if not text.raw:
        return
    previous, seen = None, set()
    for number, line in enumerate(text.lines, 1):
        wrong = None
        if not line:
            wrong = "empty line"
        elif not is_word(line):
            wrong = "not one word"
        elif line in seen:
            wrong = "word repeated"
        elif previous is not None and line < previous:
            wrong = "words not sorted"
        if wrong:
            out.fault("wrd-list-form", WORDS_FILE, number, wrong)
            return
        previous = line
        seen.add(line)
    if not text.ends_newline:
        out.fault("wrd-list-form", WORDS_FILE, len(text.lines), "no newline at the end")


def mode_words(inputs, out):
    topics = inputs.topics()
    text = inputs.read(WORDS_FILE)
    inputs.stop()
    count(out, topics)
    check_list_form(text, out)
    used, listed = catalogue_words(topics, out), listed_words(text)
    for word in set(used) - set(listed):
        rel, line, name, _field = used[word]
        out.fault("wrd-new", rel, line, "%s in entry %s is not in the word list" % (quoted(word), quoted(name)))
    # A word of a field that was left out would be called unused.
    if not any(code == "wrd-field-long" for _path, _line, code, _message in out.faults):
        for word in set(listed) - set(used):
            out.fault("wrd-unused", WORDS_FILE, listed[word], "%s is in no entry" % quoted(word))


def replace_file(path, data):
    """Write through a temporary file, so a stopped run leaves the old file. A
    link stays one: the file it points to is written."""
    path = os.path.realpath(path)
    folder = os.path.dirname(path)
    os.makedirs(folder, exist_ok=True)
    if os.path.exists(path):
        mode = os.stat(path).st_mode & 0o777
    else:
        mask = os.umask(0)
        os.umask(mask)
        mode = 0o666 & ~mask
    handle, temporary = tempfile.mkstemp(dir=folder, prefix=".lesson-words.")
    try:
        with os.fdopen(handle, "wb") as stream:
            stream.write(data)
        os.chmod(temporary, mode)
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.remove(temporary)


def mode_write_words(inputs, out):
    topics = inputs.topics()
    text = inputs.read(WORDS_FILE) if there(inputs.path(WORDS_FILE)) else None
    inputs.stop()
    count(out, topics)
    used = catalogue_words(topics, out)
    out.list_state = "; the word list was not changed"
    if out.faults:
        return      # a field was left out: its words would be taken off the list
    listed = listed_words(text) if text else {}
    wanted = "".join(word + "\n" for word in sorted(used))
    changes = ["NEW %s %s:%d: %s: %s" % ((word,) + used[word])
               for word in sorted(set(used) - set(listed))]
    changes += ["GONE " + word for word in sorted(set(listed) - set(used))]
    # Printed before the list is replaced: a second run would not tell them again.
    if not emit(changes, out.list_state):
        out.lost = True
        return
    if text is None or text.text != wanted:
        try:
            replace_file(inputs.path(WORDS_FILE), wanted.encode("utf-8"))
            out.list_state = "; the word list was written"
        except OSError as error:
            out.fault("in-unreadable", WORDS_FILE, 0, "cannot write: %s" % error.strerror)


# ---- mode hygiene ---------------------------------------------------------------

# Patterns that name home or temporary folders are put together from parts.
PATH_PARTS = ("/(?:" + "home|Users" + r")/\w+", "/" + "root/", r"(?<!\w)[~][/]\w+",
              r"\b[A-Za-z]:\\", "/(?:var/)?" + "tmp" + r"/\S*\d")
MONTHS = "January|February|March|April|June|July|August|September|October|November|December"
SHORT = "Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sept?|Oct|Nov|Dec"
HOST_ENDINGS = ("com|org|net|edu|gov|io|dev|app|cloud|ai|co|us|uk|eu|de|fr|in|info|biz|internal"
                "|intranet|corp|lan|local|home|example")
# Tested in this order; a match that overlaps an earlier one is not reported.
KIND_PATTERNS = [(name, re.compile(pattern)) for name, pattern in (
    ("link", r"(?i)\b[a-z][a-z0-9+.-]*://\S+|\bwww\.\w\S*|\]\([^)]+\)"),
    ("address", r"[\w.+-]+@[\w-]+(?:\.[\w-]+)+|(?<![\d.])(?:\d{1,3}\.){3}\d{1,3}(?![\d.])"
                r"|(?i:\b[0-9a-f]{2}(?::[0-9a-f]{2}){5}\b)"
                r"|(?i:\b(?:[0-9a-f]{1,4}:){2,7}(?::|[0-9a-f]{1,4}\b))"),
    ("path", "|".join(PATH_PARTS)),
    ("host", r"(?i)(?<![\w./-])(?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+"
             r"(?:" + HOST_ENDINGS + r")(?![\w-])"
             r"|\blocalhost\b|(?<![\w/])[a-z][a-z0-9.-]*:\d{2,5}\b"),
    ("handle", r"(?<![\w.])@[A-Za-z0-9][\w-]*"),
    ("date", r"\b\d{4}-\d{1,2}(?:-\d{1,2})?\b|\b\d{1,2}[/.]\d{1,2}[/.]\d{2,4}\b"
             r"|\b(?:" + MONTHS + r")\b|\b(?:" + SHORT + r")\.? \d{1,4}\b"
             r"|\b\d{1,2}(?:st|nd|rd|th)? (?:" + SHORT + r")\b"
             r"|\b(?:[Ii]n|[Ss]ince|[Uu]ntil|[Bb]y|[Oo]f|[Dd]uring) May\b"
             r"|\b(?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day\b"),
    ("version", r"(?i:\bv\d+(?:\.\d+)*\b)|\b\d+\.\d+\.\d+\b|(?i:\b(?:version|release) \d[\d.]*)"
                r"|(?<=[\w,;:)`] )[A-Z][A-Za-z+#]+ \d+\.\d+\b"),
    ("money", r"\$ ?\d[\d,.]*\d|\$ ?\d(?= ?(?:[kKmM]\b|thousand|million))"
              r"|(?i:\b(?:usd|eur|gbp|inr|rs\.?) ?\d+)"
              r"|(?i:\d[\d,.]* ?(?:usd|eur|gbp|inr|dollars?|euros?|pounds?|rupees?|cents?)\b)"),
    ("commit", r"\b(?=[0-9a-f]*[a-f])(?=[0-9a-f]*\d)[0-9a-f]{7,40}\b"),
    ("ticket", r"\b(?!(?:[LP]-\d{4}|(?:AC|UIA)-\d+|(?:UTF|SHA|ISO|RFC)-\d+)\b)"
               r"[A-Z][A-Z0-9]*-[A-Z]?\d+\b|(?<![\w&])#\d+\b"),
    ("long-number", r"(?<![\w.])\d{5,}(?!\w)|\b\d{1,3}(?:,\d{3})+\b"),
    ("year", r"\b(?:199\d|20[0-3]\d)\b"),
)]
QUOTATION = re.compile(
    r"""(?<![A-Za-z0-9])(["'])(?:[A-Z](?:(?!\1(?![A-Za-z0-9])).)*?\s(?:(?!\1(?![A-Za-z0-9])).)*"""
    r"""|(?:(?!\1(?![A-Za-z0-9]))\S)+(?:\s+(?:(?!\1(?![A-Za-z0-9]))\S)+){11,})\1(?![A-Za-z0-9])""")
FIRST_PERSON = re.compile(r"\b(?:[Ww]e|us|Us|[Oo]urs?|[Oo]urselves|[Mm]y|[Mm]ine|[Mm]e|[Mm]yself|[Ll]et's)\b"
                          r"|\bI\b(?![/-])")
QUOTED_SPAN = re.compile(r"""(?<![A-Za-z0-9])(["'])(?:(?!\1(?![A-Za-z0-9])).)*\1(?![A-Za-z0-9])""")


# Most fields cannot match most patterns, and finding that out by running the
# pattern is slow. NEEDS holds, for a kind, something that every match of its
# pattern holds: a field without it is not searched. Each condition is read off
# the pattern, one alternative at a time, and may be true for a field with no
# match but never false for a field with one. Change a pattern and its condition
# together; a kind without a condition is searched in every field.
DIGIT = re.compile(r"\d").search                  # the same \d as in the patterns
WWW = "www."
DOT_DIGIT = re.compile(r"\d\.\d").search
HOME_FOLDERS = ("/" + "home/", "/" + "Users/", "/" + "root/", "tmp" + "/")
TILDE, DRIVE = "~" + "/", ":\\"
# Ignoring case as the host pattern does, so both take the same letters.
DOT_ENDING = re.compile(r"(?i)\.(?:" + HOST_ENDINGS + ")").search
LOCALHOST = re.compile(r"(?i)localhost").search
PORT = re.compile(r":\d\d").search
# MONTHS leaves May out: that month is found with a word before it or a number.
MONTH_OR_DAY = re.compile(MONTHS + "|May|day").search
VERSION_MARK = re.compile(r"\d\.\d|[vV]\d|[nNeE] \d").search
HEX_RUN = re.compile(r"[0-9a-f]{7}").search
TICKET_MARK = re.compile(r"[-#][A-Z]?\d").search
LONG_MARK = re.compile(r"\d{5}|\d,\d{3}").search
YEAR_MARK = re.compile(r"199|20[0-3]").search
# Each is called with the field and with whether it holds a digit.
NEEDS = {
    # `x://`, `](` or `www.` in any case: one for each alternative.
    "link": lambda f, digit: "://" in f or "](" in f or WWW in f.lower(),
    # A mail address has `@`; an IPv4 address a digit, a dot and a digit; the
    # two forms with colons two of them or more.
    "address": lambda f, digit: "@" in f or f.count(":") >= 2 or bool(digit and DOT_DIGIT(f)),
    # Each part of PATH_PARTS spells one of these; `/(?:var/)?` + `tmp/` ends in
    # the last folder.
    "path": lambda f, digit: (TILDE in f or DRIVE in f
                              or ("/" in f and any(name in f for name in HOME_FOLDERS))),
    # A dot before an ending of the list, `localhost`, or `:` and two digits.
    "host": lambda f, digit: bool(("." in f and DOT_ENDING(f)) or LOCALHOST(f)
                                  or (digit and PORT(f))),
    # The pattern starts its match with `@`.
    "handle": lambda f, digit: "@" in f,
    # The numeric forms have a digit; the others name a month of MONTHS, hold
    # `May` after a word such as `in`, or end in `day`.
    "date": lambda f, digit: bool(digit or MONTH_OR_DAY(f)),
    # `v1`; a digit, a dot and a digit; or `version 1` and `release 1`, which
    # have the last letter, a space and a digit.
    "version": lambda f, digit: bool(digit and VERSION_MARK(f)),
    # Every alternative asks for a digit.
    "money": lambda f, digit: digit,
    # Seven or more hex characters, at least one of them a digit.
    "commit": lambda f, digit: bool(digit and HEX_RUN(f)),
    # `-` or `#`, then at most one capital, then a digit.
    "ticket": lambda f, digit: bool(digit and TICKET_MARK(f)),
    # Five digits in a row, or a comma between a digit and three digits.
    "long-number": lambda f, digit: bool(digit and LONG_MARK(f)),
    # The two alternatives start `199` and `20` with 0 to 3.
    "year": lambda f, digit: bool(digit and YEAR_MARK(f)),
}


def private_matches(field):
    """(kind, matched text) for everything in a field that must not be public."""
    spans = []
    digit = DIGIT(field) is not None
    for kind, pattern in KIND_PATTERNS:
        need = NEEDS.get(kind)
        if need and not need(field, digit):
            continue
        for match in pattern.finditer(field):
            start, end = match.span()
            if not any(start < b and a < end for a, b in spans):
                spans.append((start, end))
                yield kind, match.group()
    # A quotation and a quoted span open and close with the same mark.
    if field.count('"') > 1 or field.count("'") > 1:
        for match in QUOTATION.finditer(field):
            yield "quotation", match.group()
        rest = QUOTED_SPAN.sub('""', field)
    else:
        rest = field
    for match in FIRST_PERSON.finditer(rest):
        yield "first-person", match.group()


def mode_hygiene(inputs, out):
    topics = inputs.topics()
    inputs.stop()
    count(out, topics)
    for topic in topics:
        for line, _name, field in topic.fields():
            if len(field) > FIELD_LIMIT:
                out.fault("hyg-field-long", topic.rel, line, too_long(field))
                continue
            for kind, text in private_matches(field):
                out.fault("hyg-" + kind, topic.rel, line, "%s in %s" % (kind, quoted(text)))


# ---- guidance texts --------------------------------------------------------------

def section(text, heading):
    """(number of the heading, number after the last line) of a section, or None."""
    start, fenced = None, False
    for number, line in enumerate(text.lines, 1):
        if line.lstrip().startswith("```"):
            fenced = not fenced
        elif start is None:
            if not fenced and heading.match(line.rstrip()):
                start = number
        elif not fenced and (line.startswith("## ") or line.startswith("# ")):
            return start, number
    return None if start is None else (start, len(text.lines) + 1)


ORCHESTRATOR_HEADING = re.compile(r"## Lessons\Z")
PIPELINE_HEADING = re.compile(r"## [0-9]+\.[0-9]+ Lessons\Z")


def sentences(lines, first=1):
    """(first line of the text block, sentence) for every sentence."""
    blocks, current = [], None
    for number, line in enumerate(lines, first):
        bare = line.strip()
        if not bare:
            current = None
            continue
        if current is None or re.match(r"(?:#|[-*+] |[0-9]+[.)] |\||```)", bare):
            current = [number, []]
            blocks.append(current)
        current[1].append(bare)
        if bare.startswith("#") or bare.startswith("```"):
            current = None
    for number, parts in blocks:
        for sentence in re.split(r"(?<=[.?!])\s+", " ".join(parts)):
            yield number, re.sub(r"""^(?:\s|[-+>|#"'`]|\*+|_+|[0-9]+[.)]\s)+""", "", sentence)


# ---- mode pointers ----------------------------------------------------------------

BRANCH = "\u251c\u2500"
PHASE_ENTRY = re.compile(BRANCH + r" Phase ([0-9]+(?:\.[0-9]+)?): +(?:\[([A-Z0-9-]+)\] +)?(.*)\Z")
POINTER = re.compile(r"Lessons: (?:`([a-z0-9-]+)`|none)(?=[.\s]|\Z)")
UNCODED_TITLES = (("Version Bump", "VB"), ("Git Commit", "COMMIT"))


def phase_tree(text):
    """[(line number, line)] of the first fenced block below heading 3.1."""
    lines = text.lines
    start = next((i for i, l in enumerate(lines) if l.startswith("## 3.1 ")), len(lines))
    fences = [i for i in range(start, len(lines)) if lines[i].lstrip().startswith("```")]
    if not fences:
        return []
    end = fences[1] if len(fences) > 1 else len(lines)
    return [(i + 1, lines[i]) for i in range(fences[0] + 1, end)]


def phase_entries(tree, codes, out):
    """[(line, code or None, [(line, pointer line)])] for every phase entry."""
    entries, current = [], None
    for number, line in tree:
        if line.startswith(BRANCH):
            match = PHASE_ENTRY.match(line)
            code, title = None, line[len(BRANCH):].strip()
            if match:
                code, title = match.group(2), match.group(3)
                if code is None:
                    code = next((c for t, c in UNCODED_TITLES if title.startswith(t)), None)
            if code not in codes:
                code = None
                out.fault("ptr-entry-unknown", PIPELINE_FILE, number,
                          "no row code for the entry %s" % quoted(title))
            current = (number, code, [])
            entries.append(current)
            continue
        bare = line.lstrip("\u2502 ")
        if bare.startswith("Lessons:"):
            if current is None:
                out.fault("ptr-entry-unknown", PIPELINE_FILE, number,
                          "a pointer outside every entry %s" % quoted(bare))
            else:
                current[2].append((number, bare))
    return entries


def check_pipeline(text, codes, topic_of, out):
    seen = set()
    for number, code, pointers in phase_entries(phase_tree(text), codes, out):
        if code is None:
            continue
        if code in seen:
            out.fault("ptr-twice", PIPELINE_FILE, number, "a second entry for %s" % quoted(code))
        seen.add(code)
        for line, _bare in pointers[1:]:
            out.fault("ptr-twice", PIPELINE_FILE, line, "a second pointer for %s" % quoted(code))
        if not pointers:
            out.fault("ptr-missing", PIPELINE_FILE, number, "no pointer for %s" % quoted(code))
            continue
        line, bare = pointers[0]
        match = POINTER.match(bare)
        found = (match.group(1) or "none") if match else bare
        expected = topic_of.get(code, "a row of the map")
        if found != expected:
            out.fault("ptr-topic", PIPELINE_FILE, line, "%s points to %s, expected %s"
                      % (quoted(code), quoted(found), quoted(expected)))
    for code in codes:
        if code not in seen:
            out.fault("ptr-row-no-entry", PIPELINE_FILE, 0, "no phase entry for %s" % quoted(code))


def lessons_paragraph(text):
    """[(line number, line)] of the first lessons paragraph and its table."""
    lines = text.lines
    mark = re.compile(r"\s*(?:(?:[-*+]|[0-9]+\.)\s+)?\*\*Lessons\.\*\*")
    start = next((i for i, l in enumerate(lines) if mark.match(l)), None)
    if start is None:
        return []
    end = start
    while end < len(lines) and lines[end].strip():
        end += 1
    table = end
    while table < len(lines) and not lines[table].strip():
        table += 1
    while table < len(lines) and lines[table].lstrip().startswith("|"):
        table += 1
        end = table
    return [(i + 1, lines[i]) for i in range(start, end)]


def check_skill(name, text, expected, all_topics, inputs, out):
    paragraph = lessons_paragraph(text)
    if not paragraph:
        out.fault("ptr-skill-paragraph", text.path, 0, "no lessons paragraph in %s" % quoted(name))
        return
    found, paths = set(), {}
    for number, line in paragraph:
        found.update(re.findall(r"topics/([a-z0-9-]+)\.md", line))
        found.update(t for t in BACKTICKED.findall(line) if t in all_topics)
        for topic in re.findall(r"\.wave/lesson-catalogue/topics/([a-z0-9-]+)\.md", line):
            paths.setdefault(topic, number)
    if found != expected:
        def listing(topics):
            return ", ".join(quoted(t) for t in sorted(topics)) or "none"
        out.fault("ptr-skill-topic", text.path, paragraph[0][0],
                  "names %s; the map gives %s" % (listing(found), listing(expected)))
    for topic, number in paths.items():
        rel = "%s/%s.md" % (TOPICS_DIR, topic)
        status, reason = look(inputs.path(rel))
        if reason:
            out.fault("in-unreadable", rel, 0, "cannot read: %s" % reason)
        elif status is None or not stat.S_ISREG(status.st_mode):
            out.fault("ptr-skill-path", text.path, number, "no catalogue file for %s"
                      % quoted(".wave/lesson-catalogue/topics/%s.md" % topic))


def check_orchestrator(text, out):
    bounds = section(text, ORCHESTRATOR_HEADING)
    if not bounds:
        out.fault("ptr-orch-section", ORCHESTRATOR_FILE, 0, "no section `## Lessons`")
        return
    body = text.lines[bounds[0] - 1:bounds[1] - 1]
    if not any("topics.tsv" in line for line in body):
        out.fault("ptr-orch-map", ORCHESTRATOR_FILE, bounds[0], "the section never names `topics.tsv`")
    elif not any("topics.tsv" in s and re.search(r"(?<![\w-])orchestrator(?![\w-])", s)
                 for _n, s in sentences(body)):
        out.fault("ptr-orch-kind", ORCHESTRATOR_FILE, bounds[0],
                  "no sentence holds `topics.tsv` and the kind `orchestrator`")


def mode_pointers(inputs, out, serves):
    _header, _line, rows = inputs.topic_map()
    codes = [r["code"] for _n, r in inputs.table(PHASES_FILE, ["code"]) if "code" in r]
    pipeline = inputs.read(PIPELINE_FILE)
    orchestrator = inputs.read(ORCHESTRATOR_FILE)
    listed = inputs.names("skills")
    if listed is None:
        inputs.fault("in-missing", "skills", "file not found")
    folders = []
    for name in listed or []:
        status, reason = look(inputs.path("skills/" + name))
        if reason:
            inputs.fault("in-unreadable", "skills/" + name, "cannot read: %s" % reason)
        elif status is not None and stat.S_ISDIR(status.st_mode):
            folders.append(name)
    skills = {name: inputs.read("skills/%s/SKILL.md" % name) for name in serves
              if there(inputs.path("skills/%s/SKILL.md" % name))}
    inputs.stop()

    topic_of, all_topics = {}, set()
    for _number, columns in rows:
        if len(columns) != 4:
            continue
        topic, kind, column, _question = columns
        if kind != "exempt":
            all_topics.add(topic)
        if kind in ("phase", "exempt"):
            for code in map_codes(column):
                topic_of[code] = topic if kind == "phase" else "none"

    check_pipeline(pipeline, codes, topic_of, out)
    for name in folders:
        if name != ORCHESTRATOR and name not in serves:
            out.fault("ptr-skill-unlisted", "skills/" + name, 0,
                      "%s is not in the list of skills" % quoted(name))
    for name, served in serves.items():
        if name not in skills:
            out.fault("ptr-skill-missing", "skills/" + name, 0, "no skill %s" % quoted(name))
            continue
        expected = {topic_of[c] for c in served if topic_of.get(c, "none") != "none"}
        check_skill(name, skills[name], expected, all_topics, inputs, out)
    check_orchestrator(orchestrator, out)


# ---- mode block --------------------------------------------------------------------

SAMPLES = (
    ("LESSONS:", ("LESSONS: wave=w12 topics=design,data-sync applied=L-0231,P-0007 set-aside=none unread=0",
                  "LESSONS: wave=<id> topics=<names> applied=<ids> set-aside=<ids> unread=<n>")),
    ("L- id", ("L-0231: optional table counted and tested without rows",)),
    ("P- id", ("P-0007: every filter opened with the new status",)),
    ("MISSES:", ("MISSES: total=2 new=1 known=0 covered=1 single=0",
                 "MISSES: total=<n> new=<n> known=<n> covered=<n> single=<n>")),
    ("Subjects:", ("Subjects: data-sync, real-data", "Subjects: <topic>, ...")),
    ("CLEANUP", ("CLEANUP wave=w12", "CLEANUP wave=<id>")),
)
FIELD_LINE = re.compile(r"\b(LESSONS|MISSES):(?:\s+[a-z-]+=[^\s`]+)+")
LESSONS_FIELDS = ["wave", "topics", "applied", "set-aside", "unread"]
MISSES_FIELDS = ["total", "new", "known", "covered", "single"]
BRIEFS = ("Lessons, first reader:", "Lessons, later role:")


# A named class, and the signs for a word or text boundary (`\<`, `\>`, `` \` ``,
# `\'`): the hooks' engine reads them otherwise than Python does.
OTHER_ENGINE = re.compile(r"(\[:[a-z]+:\])|(?<!\\)(?:\\\\)*(\\[<>`'])")


def check_markers(rows, out):
    for number, row in rows:
        code, marker = row.get("code", ""), row.get("marker", "")
        if marker in ("", "-", "exists"):
            continue
        other = OTHER_ENGINE.search(marker)
        pattern, why = None, ""
        if other:
            why = ": the hooks and this check read %s differently" % quoted(other.group(1) or other.group(2))
        else:
            try:
                with warnings.catch_warnings():      # a warning is a refusal too
                    warnings.simplefilter("error")
                    pattern = re.compile(marker)
            except (re.error, OverflowError, RecursionError, Warning):
                pass
        if pattern is None:
            out.fault("blk-marker-unread", PHASES_FILE, number,
                      "the marker of %s cannot be read%s" % (quoted(code), why))
            continue
        for form, samples in SAMPLES:
            if any(pattern.search(s) for s in samples):
                out.fault("blk-marker", PHASES_FILE, number,
                          "the marker of %s matches the %s line" % (quoted(code), quoted(form)))


def check_field_lines(text, out):
    for match in FIELD_LINE.finditer(text.text):
        number = text.text.count("\n", 0, match.start()) + 1
        fields = re.findall(r"\s([a-z-]+)=", match.group())
        listing = " ".join(fields)
        if match.group(1) == "MISSES":
            if fields != MISSES_FIELDS:
                out.fault("blk-misses", text.path, number, "wrong fields %s" % quoted(listing))
        elif fields[0] != "wave":
            out.fault("blk-wave", text.path, number, "`wave` is not first: %s" % quoted(listing))
        elif fields != LESSONS_FIELDS:
            out.fault("blk-fields", text.path, number, "wrong fields %s" % quoted(listing))


def require_line(text, kind, bounds, out):
    first, after = bounds
    body = "\n".join(text.lines[first - 1:after - 1])
    if not any(m.group(1) == kind for m in FIELD_LINE.finditer(body)):
        out.fault("blk-line-missing", text.path, 0, "no %s line with fields" % quoted(kind))


def brief_copy(text, bounds, start_words):
    """(line number, the words) of one brief line in a section, or None."""
    fenced, inside, found = False, False, None
    for number in range(bounds[0], bounds[1]):
        line = text.lines[number - 1]
        bare = line.strip()
        fence = bare.startswith("```")
        if found is None:
            if fence:
                fenced = not fenced
            elif bare.startswith(start_words):
                found, inside = (number, bare.split()), fenced
        elif fence or bare.startswith("Lessons, ") or (not inside and not bare):
            break
        else:
            found[1].extend(bare.split())
    return found


def check_briefs(pipeline, pipeline_bounds, orchestrator, orchestrator_bounds, out):
    for start_words in BRIEFS:
        copies = []
        for text, bounds in ((pipeline, pipeline_bounds), (orchestrator, orchestrator_bounds)):
            if not bounds:
                continue
            found = brief_copy(text, bounds, start_words)
            if found:
                copies.append(found)
            else:
                out.fault("blk-brief-missing", text.path, 0, "no line %s" % quoted(start_words))
        if len(copies) == 2 and copies[0][1] != copies[1][1]:
            one, two = copies[0][1] + ["(end)"], copies[1][1] + ["(end)"]
            a, b = next((a, b) for a, b in zip(one, two) if a != b)
            out.fault("blk-brief-differs", orchestrator.path, copies[1][0],
                      "%s: first difference %s here, %s in the reference"
                      % (quoted(start_words), quoted(b), quoted(a)))


def check_hook_claims(guidance, out):
    mentioned = False
    for rel, text in guidance.items():
        for number, sentence in sentences(text.lines):
            if "hook" in sentence.lower() and "LESSONS block" in sentence:
                mentioned = True
                if not sentence.startswith("No hook"):
                    out.fault("blk-hook-claim", rel, number, "claims a hook: %s" % quoted(sentence))
    if not mentioned:
        out.fault("blk-hook-missing", PIPELINE_FILE, 0, "no sentence on the hook and the LESSONS block")


def mode_block(inputs, out):
    rows = inputs.table(PHASES_FILE, ["code", "marker"])
    pipeline = inputs.read(PIPELINE_FILE)
    orchestrator = inputs.read(ORCHESTRATOR_FILE)
    skills = {name: inputs.read("skills/%s/SKILL.md" % name) for name in SKILL_ROWS}
    guidance = inputs.guidance()
    inputs.stop()

    check_markers(rows, out)
    for text in [pipeline, orchestrator] + list(skills.values()):
        check_field_lines(text, out)
    found = []
    for text, pattern, heading, kinds in (
            (pipeline, PIPELINE_HEADING, "## <n>.<n> Lessons", ("LESSONS", "MISSES")),
            (orchestrator, ORCHESTRATOR_HEADING, "## Lessons", ("LESSONS",))):
        bounds = section(text, pattern)
        found.append(bounds)
        if not bounds:
            out.fault("blk-section", text.path, 0, "no heading %s" % quoted(heading))
            continue
        for kind in kinds:
            require_line(text, kind, bounds, out)
    for name, text in skills.items():
        whole = (1, len(text.lines) + 1)
        require_line(text, "LESSONS", whole, out)
        if name == MISSES_SKILL:
            require_line(text, "MISSES", whole, out)
    check_briefs(pipeline, found[0], orchestrator, found[1], out)
    check_hook_claims(guidance, out)


# ---- mode project ------------------------------------------------------------------

PROJECT_FIRST = "# Project lessons"
PROJECT_LINES = ("Check", "Why", "Siblings", "Seen", "Guard")
PROJECT_HEADING = re.compile(r"### (P-[0-9]{4}) ([^ ]+) ([^ ].*)\Z")
COVERED = "## Covered by the catalogue"
SHARED_PLACE = "docs/wave-lessons.md"
LOCAL_PLACE = ".wave/lessons.md"


class ProjectEntry:
    def __init__(self, number, heading):
        match = re.match(r"### (P-[0-9]{4})(?![0-9])", heading)
        self.number = number
        self.heading = heading
        self.id = match.group(1) if match else None
        self.lines = {}          # name -> (line number, text), in file order


def read_project(text, out):
    """The entries of a project file; faults for headings and stray lines."""
    path = text.path
    entries, state, entry = [], "header", None
    named = []                   # (line number, line) that may name a catalogue id
    lost = False                 # a heading of the header is named, its Check not met

    def stray(number, line):
        out.fault("prj-stray", path, number, "text that belongs nowhere: %s" % quoted(line[:40]))

    for number, line in enumerate(text.lines[2:], 3):
        if line.startswith("### ") or (state != "header" and line.startswith("###")):
            state, entry = "entry", ProjectEntry(number, line)
            entries.append(entry)
            named.append((number, line))
        elif line.rstrip() == COVERED:
            state = "covered"
        elif state == "header":
            if LOST_HEADING.match(line):
                lost = True
                out.fault("prj-heading", path, number,
                          "not `### P-<id> <weight> <trigger>`: %s" % quoted(line))
            # The template indents its sample, so this line belongs to an entry.
            elif line.startswith("- Check: "):
                if not lost:
                    out.fault("prj-heading", path, number,
                              "no `### P-<id>` heading was found above it: %s" % quoted(line))
                lost = False
            continue
        elif line.startswith("## "):
            state = "none"
            stray(number, line)
        elif not line.strip():
            continue
        elif state == "covered":
            named.append((number, line))
            if not re.match(r"- L-[0-9]{4}: .*\S", line):
                out.fault("prj-covered-form", path, number,
                          "not `- L-<id>: <text>`: %s" % quoted(line[:40]))
        elif state == "entry":
            named.append((number, line))
            match = re.match(r"- (%s):(.*)\Z" % "|".join(PROJECT_LINES), line)
            if match and match.group(1) not in entry.lines:
                value = match.group(2)
                entry.lines[match.group(1)] = (number, value[1:] if value.startswith(" ") else value)
            else:
                stray(number, line)
        # Else: text below an unknown heading, which is reported itself.
    return entries, named


def check_project_entry(path, entry, out):
    ident = entry.id or "?"
    form = PROJECT_HEADING.match(entry.heading)
    if not form:
        out.fault("prj-heading", path, entry.number,
                  "not `### P-<id> <weight> <trigger>`: %s" % quoted(entry.heading))
    elif form.group(2) not in WEIGHTS:
        out.fault("prj-weight", path, entry.number,
                  "the weight %s is not must or should" % quoted(form.group(2)))
    for name in PROJECT_LINES:
        if name not in entry.lines:
            out.fault("prj-line-missing", path, entry.number,
                      "%s has no line %s" % (quoted(ident), quoted(name)))
    wanted = [n for n in PROJECT_LINES if n in entry.lines]
    for have, want in zip(entry.lines, wanted):
        if have != want:
            out.fault("prj-line-order", path, entry.lines[have][0],
                      "lines out of order in %s" % quoted(ident))
            break
    for name, (number, value) in entry.lines.items():
        if not value.strip():
            out.fault("prj-line-empty", path, number, "empty line %s" % quoted(name))
    for name in ("Siblings", "Guard"):
        number, value = entry.lines.get(name, (0, ""))
        if len(value) > 200:
            out.fault("prj-%s-long" % name.lower(), path, number,
                      "%s of %d characters, limit 200" % (name, len(value)))
    number, value = entry.lines.get("Seen", (0, ""))
    sightings = len([s for s in value.split(";") if s.strip()])
    if sightings > 5:
        out.fault("prj-seen-many", path, number, "%d sightings, limit 5" % sightings)
    guard_line, guard = entry.lines.get("Guard", (0, ""))
    if sightings >= 2 and guard.strip().lower().rstrip(".") == "none":
        out.fault("prj-seen-guard", path, guard_line,
                  "%s was seen twice or more and has no guard" % quoted(ident))


def check_second_file(given, out):
    """A project lessons file in the other place of the same work tree."""
    for mine, theirs in ((SHARED_PLACE, LOCAL_PLACE), (LOCAL_PLACE, SHARED_PLACE)):
        path = given
        if not (path == mine or path.endswith("/" + mine)):
            path = os.path.abspath(given)
        if not (path == mine or path.endswith("/" + mine)):
            continue
        other = path[:-len(mine)] + theirs
        status, reason = look(other)
        if reason:
            out.fault("in-unreadable", other, 0, "cannot read: %s" % reason)
            continue
        if status is None or not stat.S_ISREG(status.st_mode):
            continue
        try:
            if os.path.samefile(given, other):       # one place is a link to the other
                continue
            with open(other, "rb") as handle:
                first = handle.readline().rstrip(b"\r\n")
        except OSError as error:
            out.fault("in-unreadable", other, 0, "cannot read: %s" % error.strerror)
            continue
        if first.startswith(BYTE_ORDER_MARK):
            first = first[len(BYTE_ORDER_MARK):]
            out.marked.add(other)
        if first == PROJECT_FIRST.encode("ascii"):
            out.fault("prj-second-file", other, 1, "two project lessons files: %s and %s"
                      % (quoted(LOCAL_PLACE), quoted(SHARED_PLACE)))


def mode_project(inputs, out, given):
    topics = inputs.topics()
    retired_text = inputs.read(RETIRED_FILE)
    text = inputs.read(given, as_given=True)
    inputs.stop()
    out.files = 1
    if text.line(1) != PROJECT_FIRST:
        out.fault("prj-first-line", given, 1, "line 1 is not %s" % quoted(PROJECT_FIRST))
        return
    next_free = re.match(r"Next id: P-([0-9]{4})\Z", text.line(2) or "")
    if not next_free:
        out.fault("prj-next-form", given, 2, "line 2 is not `Next id: P-<four digits>`")
    entries, named = read_project(text, out)
    out.entries = len(entries)

    seen = set()
    for entry in entries:
        check_project_entry(given, entry, out)
        if entry.id in seen:
            out.fault("prj-id-twice", given, entry.number, "%s stands twice" % quoted(entry.id))
        if entry.id:
            seen.add(entry.id)
    if next_free and seen and max(seen) >= "P-" + next_free.group(1):
        out.fault("prj-next-wrong", given, 2, "the next id is not above %s" % quoted(max(seen)))
    if len(entries) > 50:
        out.fault("prj-entries-many", given, entries[50].number, "%d entries, limit 50" % len(entries))

    known = {e.id for t in topics for e in t.entries if e.id}
    for _number, line in table_lines(retired_text)[1:]:
        columns = line.split("\t")
        if len(columns) == 3 and all(c.strip() for c in columns):
            known.add(columns[0])
    for number, line in named:
        for ident in LESSON_ID.findall(line):
            if ident not in known:
                out.fault("prj-lesson-unknown", given, number,
                          "%s is neither live nor retired" % quoted(ident))
    check_second_file(given, out)


# ---- mode near -----------------------------------------------------------------------

def mode_near(inputs, out, name):
    rel = "%s/%s.md" % (TOPICS_DIR, name)
    if "/" in name or name.startswith("."):
        inputs.fault("in-missing", rel, "file not found")
        inputs.stop()
    text = inputs.read(rel)
    inputs.stop()
    entries = Topic(name, text).entries
    out.files, out.entries = 1, len(entries)
    bags = []
    for entry in entries:
        fields = [entry.trigger] + [t for _n, t in entry.checks]
        words = {w.lower() for f in fields if len(f) <= FIELD_LIMIT for w in WORD.findall(f)
                 if sum(c.isalpha() for c in w) >= 4}
        shown = entry.trigger
        if len(shown) > FIELD_LIMIT:
            shown = "(%s)" % too_long(shown)
        bags.append((entry.id or "-", words, shown))
    pairs = []
    for index, first in enumerate(bags):
        for second in bags[index + 1:]:
            a, b = sorted((first, second), key=lambda bag: bag[0])
            shared = len(a[1] & b[1])
            score = 100 * shared // len(a[1] | b[1]) if shared else 0
            if score:
                pairs.append((-score, a[0], b[0], a[2], b[2]))
    for score, one, two, left, right in sorted(pairs)[:10]:
        out.lines.append("NEAR %d %s %s: %s | %s" % (-score, one, two, left, right))


# ---- arguments -------------------------------------------------------------------------

class Call:
    def __init__(self):
        self.root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.realpath(__file__))))
        self.serves = dict(SKILL_ROWS)
        self.mode = "-"
        self.argument = None
        self.write = False
        self.wrong = None        # (code, message)


def parse(args):
    call = Call()
    rest = list(args)
    while rest and rest[0].startswith("-"):
        option = rest.pop(0)
        if option not in ("--root", "--serves"):
            call.wrong = ("in-usage", "unknown option %s" % quoted(option))
            return call
        if not rest:
            call.wrong = ("in-usage", "no value for %s" % quoted(option))
            return call
        value = rest.pop(0)
        if option == "--root":
            call.root = value
            continue
        match = re.match(r"([a-z0-9-]+)=([A-Z0-9-]+(?:,[A-Z0-9-]+)*)\Z", value)
        if not match:
            call.wrong = ("in-usage", "bad value of `--serves` %s" % quoted(value))
            return call
        call.serves[match.group(1)] = match.group(2).split(",")
    if not rest or rest[0] not in MODES:
        word = "unknown mode %s" % quoted(rest[0]) if rest else "no mode"
        call.wrong = ("in-mode", "%s; the modes are %s" % (word, ", ".join(MODES)))
        return call
    call.mode = rest.pop(0)
    if call.mode in ("project", "near"):
        if not rest:
            call.wrong = ("in-usage", "missing argument of %s" % quoted(call.mode))
            return call
        call.argument = rest.pop(0)
    elif call.mode == "words" and rest and rest[0] == "--write":
        rest.pop(0)
        call.write = True
    if rest:
        call.wrong = ("in-usage", "extra argument %s" % quoted(rest[0]))
    return call


def run_mode(mode, call):
    out = Out()
    inputs = Inputs(call.root, out)
    plain = {"format": mode_format, "ids": mode_ids, "topics": mode_topics, "size": mode_size,
             "words": mode_write_words if call.write else mode_words,
             "hygiene": mode_hygiene, "block": mode_block}
    try:
        if mode == "pointers":
            mode_pointers(inputs, out, call.serves)
        elif mode == "project":
            mode_project(inputs, out, call.argument)
        elif mode == "near":
            mode_near(inputs, out, call.argument)
        else:
            plain[mode](inputs, out)
    except Stop:
        pass
    return out


def main(args):
    call = parse(args)
    out = Out()
    status, reason = look(call.root)
    if call.wrong:
        out.fault(call.wrong[0], "-", 0, call.wrong[1])
    elif reason:
        out.fault("in-unreadable", call.root, 0, "cannot read: %s" % reason)
    elif status is None or not stat.S_ISDIR(status.st_mode):
        out.fault("in-missing", call.root, 0, "file not found: the root is not a folder")
    else:
        for mode in ALL_MODES if call.mode == "all" else (call.mode,):
            out.merge(run_mode(mode, call))
    return out.write(call.mode)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
