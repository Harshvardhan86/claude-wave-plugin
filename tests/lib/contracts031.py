#!/usr/bin/env python3
"""tests/lib/contracts031.py -- the 0.3.1 wording contracts as one table.

Used by tests/cases/docs-031-contracts.sh (the table case) and
tests/cases/docs-031-refused-commands.sh (the refused-command check).

Each ROW names one target file, the one section of it the text must sit in,
and the needles that section must carry: the contract's title and its
operative sentences. A row may also name sentences that must be GONE (a
replaced sentence is removed, not left beside the new one).

Reading rules, identical for every row:
  * only the named section is read (a Markdown heading up to the next heading
    of the same or a higher level, a phase entry of the ASCII pipeline tree up to
    the next phase entry, or the whole file),
  * line breaks, the tree margin (box-drawing characters at the start of a
    line) and bold/italic asterisks are folded into single spaces first, so a
    sentence wrapped across tree lines is still one sentence.

Modes (python3 -I tests/lib/contracts031.py <mode> <repo-root>):
  check       read the real tree, print one line per failing row, exit 1 on any
  selfproof   prove the reader is not vacuous on an in-memory tree built from
              this very table: it passes whole, fails (naming the row and the
              needle) with any single needle removed, fails with a row's text
              moved to another section, and fails with a "gone" sentence put back
  plant       print the commands extracted from a planted text (one refusal, one prose line)
  plantreal   print the spans found when the planted text is appended to the real orchestrator skill
  spans       print every backtick span and fenced-block line found in the
              sections (JSON, one per line), for the refused-command check
"""
import json
import os
import re
import sys
import textwrap

OS = "skills/wave-orchestrator/SKILL.md"
DR = "skills/design-reviewer/SKILL.md"
ACW = "skills/ac-writer/SKILL.md"
RED = "skills/red-tests/SKILL.md"
GRN = "skills/green-impl/SKILL.md"
TEET = "skills/teet-verify/SKILL.md"
R02 = "framework/references/02-standing-teams.md"
R03 = "framework/references/03-wave-pipeline.md"
R04 = "framework/references/04-meta-orchestration.md"
R07 = "framework/references/07-invariant-rules.md"
R08 = "framework/references/08-worktree-strategy.md"
R09 = "framework/references/09-platform-deltas.md"

LONG = "Long-running work"
RULES = "Rules you enforce in BOTH modes"


def md(path, heading):
    return ("md", path, heading)


def tree(marker):
    return ("tree", R03, marker)


def whole(path):
    return ("whole", path, "")


# (id, location, needles, gone, new_section)
ROWS = []


# Headings the release creates: a row naming one fails with "heading to be created"
# until the heading exists, which is its expected reason (not a typo in the row).
NEW_HEADINGS = ("What the brutal review rejects", "Long-running work")


def row(rid, loc, needles, gone=(), new=False):
    new = new or (loc[0] == "md" and loc[2] in NEW_HEADINGS)
    ROWS.append((rid, loc, list(needles), list(gone), new))


# ---- superseded-test census ----------------------------------------------
SUPERSEDED = ["Superseded-test census.",
      "RED rewrites those tests together with the new ones and keeps the property each one protects."]
row("superseded-census.design-reviewer", md(DR, "Procedure"), SUPERSEDED)
row("superseded-census.R03-DR", tree("[DR]"), SUPERSEDED)
SUPERSEDED_RED = ["Superseded-test census.",
      "Use the list in `.wave/dr.md`. RED rewrites those tests together with the new ones and keeps "
      "the property each one protects.",
      "Add any test found later to the list."]
row("superseded-census.red-tests", md(RED, "Procedure"), SUPERSEDED_RED,
    gone=["Search the whole test tree for the old meaning"])
row("superseded-census.R03-RED", tree("[TDE-RED]"), SUPERSEDED_RED,
    gone=["Search the whole test tree for the old meaning"])
row("red-verifier.R03-RED", tree("[TDE-RED]"),
    ["Verifier runs every new and rewritten test and confirms each fails on its new assertion (RED state)"],
    gone=["Verifier runs every test, confirms ALL fail (RED state)"])
row("censuses-listed.design-reviewer-output", md(DR, "Output"),
    ["Censuses (superseded tests, rule copies, entry points)"])
row("censuses-listed.red-tests-inputs", md(RED, "Inputs"), ["the censuses"])

# ---- rule-copy census ----------------------------------------------------
RULE_COPY = ["Rule-copy census.",
      "RED tests all copies with one shared table of inputs."]
row("rule-copy-census.design-reviewer", md(DR, "Procedure"), RULE_COPY)
row("rule-copy-census.red-tests", md(RED, "Procedure"),
    ["Rule-copy census.",
     "Use the list in `.wave/dr.md`. RED tests all copies with one shared table of inputs, including "
     "every value the interface fills in."],
    gone=["list every copy of it in `.wave/dr.md`"])
row("rule-copy-census.R03-DR", tree("[DR]"), RULE_COPY)

# ---- deferral check ------------------------------------------------------
DEFERRAL = ["Deferral check.",
      "Each item needs a backlog entry named for what a user would notice, or a recorded user decision "
      "to drop it; until then, do not dispatch `[CCP]`.",
      "so dispatch `[CCP]` last, after `[AD]`, and check first."]
row("deferral-check.orchestrator", whole(OS), DEFERRAL)
row("deferral-check.R02-checkpoint", md(R02, "2.4 Checkpoint Team"), DEFERRAL)
row("deferral-check.R03-CCP", tree("[CCP]"), DEFERRAL)

# ---- two situational data states -----------------------------------------
DATA_STATES = ["Two situational data states.",
      "Untouched default: the user submits a value the interface filled in; state whether it is accepted "
      "and, if not, which message appears.",
      "Person unavailable: a step waits for one named person who is away; state who else can act, or "
      "record the user's decision that nobody can."]
row("data-states.ac-writer", md(ACW, "The data-state matrix"), DATA_STATES)
row("data-states.R03-AC", tree("[AC]"), DATA_STATES)

# ---- limits census / timeouts keep their name ----------------------------
row("limits-census.R03-DS", tree("[DS]"),
    ["Limits census.",
     "each inner limit is shorter than the one around it.",
     "A limit on a transfer grows with the size of the data, measured on the largest real example.",
     "A step that writes more than one gigabyte states its peak disk use and runs alone on that disk."])
row("timeouts-keep-name.R03-SEA", tree("[SEA]"),
    ["Timeouts keep their name.",
     "Report every handler that shows a timeout as \"service unavailable\" or as any other cause."])

# ---- long test runs are scarce -------------------------------------------
LONG_RUNS = ["Long test runs are scarce.",
      "If the long run fails, let it finish, collect every failure and fix them in one round.",
      "Start no fix while it runs, and if the code under test changes anyway, stop it and count what it "
      "did not reach as unproven."]
LONG_RUNS_RUN = LONG_RUNS + ["Before a run longer than about ten minutes, run the quick checks first and confirm"]
LONG_RUNS_OLD = ["dispatch the quick checks first"]
row("long-runs.green-impl", md(GRN, "Procedure"), LONG_RUNS_RUN, gone=LONG_RUNS_OLD)
row("long-runs.R03-GREEN", tree("[TDE-GREEN]"), LONG_RUNS_RUN, gone=LONG_RUNS_OLD)
row("long-runs.orchestrator", whole(OS), LONG_RUNS + ["dispatch the quick checks first and confirm"])
# TEET only reports: it never fixes code
LONG_RUNS_TEET = ["Long test runs are scarce.",
      "Before a run longer than about ten minutes, run the quick checks first and confirm",
      "If the long run fails, let it finish and report every failure together, so that they are fixed in one round.",
      "If the code under test changes while it runs, stop it and count what it did not reach as unproven."]
LONG_RUNS_TEET_GONE = LONG_RUNS_OLD + ["collect every failure and fix them in one round", "Start no fix while it runs",
                                       "start it again once"]
row("long-runs.teet-verify", md(TEET, "Procedure"), LONG_RUNS_TEET, gone=LONG_RUNS_TEET_GONE)
row("long-runs.R03-TEET", tree("[TEET]"), LONG_RUNS_TEET, gone=LONG_RUNS_TEET_GONE)

# ---- when an existing test fails -----------------------------------------
EXISTING_FAILS = ["When an existing test fails.",
      "Rewrite an outdated test to the new behaviour without weakening it, and look for the same old "
      "expectation elsewhere.",
      "Never delete or skip a test to make a run pass."]
row("existing-test-fails.green-impl", md(GRN, "Procedure"), EXISTING_FAILS, gone=["treat each as a P0 bug"])
row("existing-test-fails.R03-GREEN", tree("[TDE-GREEN]"), EXISTING_FAILS)
TEET_FAILS = ["When an existing test fails.",
       "Do not fix it in this phase: the user decides, and in a full wave the bug-fix phase makes the change."]
TEET_FAILS_GONE = ["the user decides, and the bug-fix phase makes the change"]
row("teet-existing-test-fails.teet-verify", md(TEET, "Procedure"), TEET_FAILS, gone=TEET_FAILS_GONE)
row("teet-existing-test-fails.R03-TEET", tree("[TEET]"), TEET_FAILS, gone=TEET_FAILS_GONE)

# ---- what the brutal review rejects --------------------------------------
BR = ["Refusals name a way forward.",
      "If the user can fix it on that screen, the control is enabled in the state where the message appears.",
      "Lists reach their last item.",
      "A test selects an item beyond the limit.",
      "Failures keep their cause.",
      "It advises a retry only when a retry can work."]
row("brutal-review.ac-writer", md(ACW, "What the brutal review rejects"), BR, new=True)
row("brutal-review.R03-ACB", tree("[ACB]"), BR)
row("brutal-review.ac-writer-selfcheck", md(ACW, "Self-check before returning"),
    ["What the brutal review rejects"])

# ---- entry-point census --------------------------------------------------
ENTRY_POINT = ["Entry-point census.",
       "A new way to do something is offered at each of them, or the row says why not."]
row("entry-point-census.design-reviewer", md(DR, "Procedure"), ENTRY_POINT)
row("entry-point-census.R03-DR", tree("[DR]"), ENTRY_POINT)

# ---- dependency-validation duties ----------------------------------------
row("automated-job-room.R03-DS", tree("[DS]"),
    ["Room in automated jobs.",
     "Above 75 % is a finding; offer splitting the job or caching before a longer limit."])
row("external-service-census.R03-DS", tree("[DS]"),
    ["External-service census.",
     "A service that someone has to remember to start is a finding."])

# ---- test hygiene (RED) --------------------------------------------------
CLEANUP = ["Clean up what a test creates.",
       "removes it whether it passes, fails or times out."]
DETACHED = ["Detached processes.", "After the RED run, confirm that none is left."]
row("test-cleanup.red-tests", md(RED, "Procedure"), CLEANUP)
row("test-cleanup.R03-RED", tree("[TDE-RED]"), CLEANUP)
row("detached-processes.red-tests", md(RED, "Procedure"), DETACHED)
row("detached-processes.R03-RED", tree("[TDE-RED]"), DETACHED)

# ---- real inputs and evidence (TEET), shared journeys (GREEN) ------------
REAL_INPUTS = ["Real inputs.", "If there is no real data yet, say so in `.wave/teet.md`."]
EVIDENCE = ["Look at the evidence.",
       "Open every screenshot, and every video the run recorded, before you report a result."]
JOURNEYS = ["Repeat the shared journeys.", "List the journeys in `.wave/green.md`."]
row("real-inputs.teet-verify", md(TEET, "Procedure"), REAL_INPUTS)
row("real-inputs.R03-TEET", tree("[TEET]"), REAL_INPUTS)
row("evidence.teet-verify", md(TEET, "Procedure"), EVIDENCE)
row("evidence.R03-TEET", tree("[TEET]"), EVIDENCE)
row("shared-journeys.green-impl", md(GRN, "Procedure"), JOURNEYS)
row("shared-journeys.R03-GREEN", tree("[TDE-GREEN]"), JOURNEYS)

PRECOMPACT = ["The `PreCompact` hook writes the checkpoint itself; it cannot block compaction."]

# ---- cleanup report and checkpoint ---------------------------------------
CLEANUP_REPORT = ["Cleanup report.",
       "Dispatch `[CL]` after the version bump and the commit have stopped, and `[CCP]` after `[CL]`.",
       "Stop a process only by its recorded id or its exact working directory, never by a name pattern."]
CHECKPOINT = ["External services.",
       "The checkpoint names every external service the tests need and the command that starts it."]
row("cleanup-report.R02-cleanup", md(R02, "2.6 Cleanup Team"), CLEANUP_REPORT)
row("cleanup-report.R03-CL", tree("[CL]"), CLEANUP_REPORT)
row("precompact-writes.R02-checkpoint", md(R02, "2.4 Checkpoint Team"), PRECOMPACT,
    gone=["forces a Checkpoint dispatch before any compaction proceeds"])
row("precompact-writes.R09", whole(R09), PRECOMPACT,
    gone=["Force Checkpoint Team save before any compaction"])
row("checkpoint-services.R02-checkpoint", md(R02, "2.4 Checkpoint Team"), CHECKPOINT)
row("checkpoint-services.R03-CCP", tree("[CCP]"), CHECKPOINT)

# ---- reproduce before you answer -----------------------------------------
row("reproduce.orchestrator", whole(OS),
    ["Reproduce before you answer.",
     "In a full wave, tag that dispatch `P:AD R:executor`. In a demo wave, tag it `P:AC R:scanner`. "
     "Neither changes the wave's phases.",
     "Tell the user the cause only after it returns."])

# ---- no deadlock (a replaced sentence) -----------------------------------
NO_DEADLOCK = ["No deadlock.",
       "After the second failed attempt, tell the user; never retry blindly."]
row("no-deadlock.orchestrator-rule9", md(OS, RULES), NO_DEADLOCK,
    gone=["If a dispatch hangs, surface to user, do not retry blindly."])
row("no-deadlock.R07-rule9", whole(R07), ["After the second failed attempt, tell the user; never retry blindly."])

# ---- dispatch and process guidance in the orchestrator -------------------
row("shared-locks.orchestrator", md(OS, LONG),
    ["Shared locks.", "Never delete `.wave/lock`."], new=True)
WORKTREE = ["Prepare the worktree.",
      "installs the dependencies from the lockfile before anything else and writes only inside that tree.",
      "It cannot write the main project's `.wave/` files, which is where the hooks look for them: it returns "
      "that text, and the phase's closing agent, dispatched without isolation, writes the file."]
row("prepare-worktree.orchestrator", whole(OS), WORKTREE)
row("prepare-worktree.R08", md(R08, "8.1 When to Use Worktrees"), WORKTREE)
row("working-or-stopped.orchestrator", md(OS, LONG),
    ["Working or stopped?",
     "An agent that ends without a report has stopped, even if something it started is still running."])
row("override-criterion.orchestrator", whole(OS),
    ["Overriding a criterion.", "Read the evidence itself, not a summary of it."])
row("report-is-claim.orchestrator", md(OS, LONG),
    ["A report is a claim until its agent has stopped.",
     "confirm that no earlier agent is still working there and that its report is no longer changing."])
COMMIT = ["Commit only what passed.",
      "If anything except the version number changed since, it runs them again and commits only when they pass."]
row("commit-only-passed.orchestrator", whole(OS), COMMIT)
row("commit-only-passed.R03-COMMIT", tree("Git Commit"), COMMIT)
row("machine-tests.orchestrator", whole(OS),
    ["Tests that depend on the machine.",
     "Have a subagent run it on the real machine, and read its output before you accept a pass."])
row("long-briefs.orchestrator", whole(OS),
    ["Long briefs.",
     "In a shell, quote the heredoc delimiter so that nothing in the text is expanded."])
row("running-not-progress.orchestrator", md(OS, LONG),
    ["Running is not progress.",
     "Start a background command with its input taken from `/dev/null`, and check within a minute that "
     "its output is growing."])
row("check-remedy-safe.orchestrator", whole(OS),
    ["A check's remedy is safe.",
     "Prove a new check against one correct example and one deliberately broken one."])
row("watch-to-end.orchestrator", md(OS, LONG),
    ["Watch a long job to its end.",
     "When the watch itself times out, start it again at once."])

# ---- text repairs elsewhere ----------------------------------------------
row("contributing-rationale.contributing", md("CONTRIBUTING.md", "Submitting a pull request"),
    ["include a short rationale in the PR description: the general problem the change prevents, without "
     "naming a company, product, person or event."])
row("readme-contributing.readme", md("README.md", "Contributing"),
    ["New rules to the framework: state the general problem they prevent"])
row("readme-rules.readme", md("README.md", "The 5 hard-won rules"),
    ["Each rule prevents a failure seen in real work."])
row("reasons-state.reasons", whole("hooks/reasons.tsv"),
    ["repair a damaged .wave/state.json by hand, or move it aside and run `scripts/wave-init.sh`."],
    gone=["rewrites a damaged .wave/state.json"])
row("release-030-next.", md("docs/releases/v0.3.0.md", "What is next"),
    ["0.4.0 is planned to add the two checks that have to happen after a deploy"],
    gone=["0.3.1 is planned"])
row("design-030-scope.", whole("docs/design/2026-09-18-benefit-contract-phases.md"),
    ["Out of scope, planned for 0.4.0:"], gone=["planned for 0.3.1"])
row("compact-fresh-terminal.R04-compact", md(R04, "4.5 Auto-Compact Handling"),
    ["start a fresh terminal and read the newest file in `.wave/checkpoints/`"],
    gone=["{decision: \"block\"}", "--resume"])
row("checkpoint-command.wave-checkpoint", whole("commands/wave-checkpoint.md"),
    ["the code of the phase in progress"],
    gone=["which of AC / DR / RED / GREEN / TEET"])
row("readme-example.readme", whole("README.md"), ["let users save a search"])
row("readme-install.readme-install", md("README.md", "Install"),
    ["/plugin install wave-orchestrator --marketplace Harshvardhan86/claude-wave-plugin",
     "2.1.275",
     "/plugin marketplace add",
     "```text"],
    gone=["/plugins install", "# Add this repo as a plugin source", "```bash", "plugins/local/wave-orchestrator"])
row("release-notes.demo-phases", whole("docs/releases/v0.3.1.md"),
    ["Full waves get all of them. Demo waves get those for the five demo phases."],
    gone=["The full pipeline and the demo skills both include them."])
row("release-notes.changelog-demo-phases", whole("CHANGELOG.md"),
    ["and, for the five demo phases, in the matching skill"],
    gone=["so full and demo waves both receive it"])
row("release-notes.release-notes", whole("docs/releases/v0.3.1.md"),
    ["0.3.1", "0.4.0", "icon"])


# ---------------------------------------------------------------------------
# reading
# ---------------------------------------------------------------------------

MARGIN = re.compile("^[\\s│┌└├─┐┘┬┴┼]+")
TREE_PHASE = "├─ Phase"


def fold(lines, tree_mode=False):
    out = []
    for ln in lines:
        if tree_mode:
            ln = MARGIN.sub("", ln)
        out.append(ln.strip())
    s = " ".join(x for x in out if x)
    s = s.replace("*", "")
    return re.sub(r"\s+", " ", s).strip()


def md_lines(text, heading):
    infence = False
    started = False
    level = 0
    body = []
    for ln in text.split("\n"):
        if ln.lstrip().startswith("```"):
            infence = not infence
            if started:
                body.append(ln)
            continue
        m = None if infence else re.match(r"^(#{1,6})\s+(.*)$", ln)
        if not started:
            if m and m.group(2).strip().startswith(heading):
                started, level = True, len(m.group(1))
            continue
        if m and len(m.group(1)) <= level:
            break
        body.append(ln)
    return body if started else None


def tree_lines(text, marker):
    body = None
    for ln in text.split("\n"):
        if body is None:
            if ln.startswith(TREE_PHASE) and marker in ln:
                body = [ln]
            continue
        if ln.startswith(TREE_PHASE) or ln.startswith("WAVE N COMPLETE"):
            break
        body.append(ln)
    return body


def section(files, loc):
    """-> (folded text, raw lines), or (None, None) when the file or section is absent."""
    kind, path, where = loc
    text = files.get(path)
    if text is None:
        return None, None
    if kind == "whole":
        lines = text.split("\n")
        return fold(lines), lines
    lines = md_lines(text, where) if kind == "md" else tree_lines(text, where)
    if lines is None:
        return None, None
    return fold(lines, tree_mode=(kind == "tree")), lines


def describe(loc):
    kind, path, where = loc
    if kind == "whole":
        return "%s [whole file]" % path
    if kind == "md":
        return "%s [heading: %s]" % (path, where)
    return "%s [pipeline entry: %s]" % (path, where)


def check(files, rows=None):
    """-> list of failure lines (empty when every row holds)."""
    bad = []
    for rid, loc, needles, gone, new in (rows or ROWS):
        folded, _ = section(files, loc)
        if folded is None:
            if loc[1] not in files:
                bad.append("ROW %s FILE-MISSING %s" % (rid, loc[1]))
            else:
                tag = "heading to be created" if new else "section not found"
                bad.append("ROW %s SECTION-MISSING (%s) %s" % (rid, tag, describe(loc)))
            continue
        for n in needles:
            if fold([n]) not in folded:
                bad.append("ROW %s MISSING %s :: %s" % (rid, describe(loc), json.dumps(n)))
        for g in gone:
            if fold([g]) in folded:
                bad.append("ROW %s STILL-PRESENT %s :: %s" % (rid, describe(loc), json.dumps(g)))
    return bad


def load(root):
    files = {}
    for _, loc, _, _, _ in ROWS:
        p = loc[1]
        fp = os.path.join(root, p)
        if p not in files and os.path.isfile(fp):
            with open(fp, encoding="utf-8") as f:
                files[p] = f.read()
    return files


# ---------------------------------------------------------------------------
# the synthetic tree for the self-proof
# ---------------------------------------------------------------------------

def render(kind, needles, width=38):
    """One block of text, wrapped narrowly so that every sentence breaks across lines."""
    if not needles:
        return []
    flat = "**" + needles[0] + "** " + " ".join(needles[1:])
    wrapped = textwrap.wrap(flat, width=width, break_long_words=False, break_on_hyphens=False)
    if kind == "tree":
        return ["│  │    " + w for w in wrapped]
    return wrapped


def synth(rows, moved=None, dropped=None, readded=None):
    """An in-memory tree built from the table.

    moved:   row id -> that row's text is put in a decoy section of the same file
    dropped: (row id, needle) -> that single needle is left out
    readded: (row id, sentence) -> the old sentence is added to the row's section
    """
    layout = {}
    order = []
    for rid, loc, needles, gone, new in rows:
        kind, path, where = loc
        key = (path, kind, where)
        if key not in layout:
            layout[key] = []
            order.append(key)
        use = [n for n in needles if dropped != (rid, n)]
        if readded and readded[0] == rid:
            use = use + [readded[1]]
        layout[key].append((rid, use))
    perfile = {}
    for key in order:
        perfile.setdefault(key[0], []).append(key)
    files = {}
    for path, keys in perfile.items():
        out = []
        for key in keys:
            _, kind, where = key
            blocks, decoy = [], []
            for rid, use in layout[key]:
                if moved == rid:
                    decoy.extend(use)
                else:
                    blocks.append(use)
            if kind == "whole":
                out.append("# Whole-file filler")
                out.append("")
                for b in blocks + ([decoy] if decoy else []):
                    out.extend(render("md", b))
                    out.append("")
            elif kind == "md":
                out.append("## " + where + " (generated)")
                out.append("")
                for b in blocks:
                    out.extend(render("md", b))
                    out.append("")
                # a fenced line that looks like a heading must not end the section
                out.extend(["```", "# not a heading", "```", ""])
                out.append("## Decoy after " + where)
                out.append("")
                if decoy:
                    out.extend(render("md", decoy))
                    out.append("")
            else:
                out.append(TREE_PHASE + " 9:    " + where + "  Name ──── (E)")
                for b in blocks:
                    out.extend(render("tree", b))
                    out.append("│")
                out.append(TREE_PHASE + " 9.9:  [DECOY]  Other ──── (E)")
                if decoy:
                    out.extend(render("tree", decoy))
                    out.append("│")
        files[path] = "\n".join(out) + "\n"
    return files


def selfproof():
    errors = []
    ids = [r[0] for r in ROWS]
    if len(set(ids)) != len(ids):
        errors.append("duplicate row ids in the table")
    base = check(synth(ROWS))
    if base:
        errors.append("the synthetic tree built from the table does not pass: %s" % base[:3])
        return errors
    for rid, loc, needles, gone, new in ROWS:
        for n in needles:
            bad = check(synth(ROWS, dropped=(rid, n)))
            hit = [b for b in bad if b.startswith("ROW %s " % rid) and json.dumps(n) in b]
            other = [b for b in bad if not b.startswith("ROW %s " % rid)]
            if not hit:
                errors.append("removing %s from row %s was not detected" % (json.dumps(n), rid))
            if other:
                errors.append("removing %s from row %s also failed other rows: %s" % (json.dumps(n), rid, other[:2]))
        if loc[0] != "whole":
            bad = check(synth(ROWS, moved=rid))
            if not [b for b in bad if b.startswith("ROW %s " % rid)]:
                errors.append("row %s still passes with its text moved to another section" % rid)
        for g in gone:
            bad = check(synth(ROWS, readded=(rid, g)))
            if not [b for b in bad if b.startswith("ROW %s STILL-PRESENT" % rid)]:
                errors.append("row %s does not notice the old sentence %s put back" % (rid, json.dumps(g)))
    return errors


PLANTED = "make sure every copy changes\nRun `npm test` first.\n"


def extract(text):
    """Commands in a text: backtick spans and fenced-block lines. Prose is never a command."""
    out = []
    fence = False
    for ln in text.split("\n"):
        if ln.lstrip().startswith("```"):
            fence = not fence
            continue
        if fence:
            out.append(ln.strip())
            continue
        out.extend(m.group(1).strip() for m in re.finditer(r"`([^`\n]+)`", ln))
    return [x for x in out if x]


BASE = "8db033e"


def base_files(root):
    """The files of the release this one builds on, or None when git cannot supply them."""
    import subprocess
    files = {}
    for p in sorted({loc[1] for _, loc, _, _, _ in ROWS}):
        r = subprocess.run(["git", "-C", root, "show", "%s:%s" % (BASE, p)],
                           capture_output=True, text=True)
        if r.returncode == 0:
            files[p] = r.stdout
    return files or None


def sec_spans(files, loc):
    """{(kind, command)} found in one section: backtick spans (read per line, or from the
    folded text for the wrapped pipeline tree) and fenced-block lines."""
    folded, raw = section(files, loc)
    if folded is None:
        return set()
    found = set()
    if loc[0] == "tree":
        found |= {("text", m.group(1).strip()) for m in re.finditer(r"`([^`\n]+)`", folded)}
        raw = [ln for ln in raw]
    fence = False
    for ln in raw:
        if ln.lstrip().startswith("```"):
            fence = not fence
            continue
        if fence:
            if ln.strip():
                found.add(("fence", ln.strip()))
        elif loc[0] != "tree":
            found |= {("text", m.group(1).strip()) for m in re.finditer(r"`([^`\n]+)`", ln)}
    return found


def spans(files, base=None):
    """Commands in the contracts: the table's own sentences, plus every backtick span and
    fenced-block line of a named section that the base release did not already carry
    (text that was already there is not a contract of this release)."""
    found, seen = [], set()

    def add(src, s):
        s = s.strip()
        if s and (src, s) not in seen:
            seen.add((src, s))
            found.append({"src": src, "cmd": s})

    for rid, loc, needles, gone, new in ROWS:
        for n in needles:
            for m in re.finditer(r"`([^`]+)`", n):
                add("table:" + rid, m.group(1))
        if base is None:
            continue
        old = sec_spans(base, loc)
        for kind, cmd in sorted(sec_spans(files, loc) - old):
            add("%s:%s" % (kind, rid), cmd)
    return found


def main(argv):
    if len(argv) < 3:
        print(__doc__)
        return 2
    mode, root = argv[1], argv[2]
    if mode == "check":
        bad = check(load(root))
        for b in bad:
            print(b)
        print("rows=%d failing_lines=%d" % (len(ROWS), len(bad)))
        return 1 if bad else 0
    if mode == "selfproof":
        errs = selfproof()
        for e in errs:
            print("SELFPROOF-FAIL " + e)
        print("selfproof rows=%d needles=%d errors=%d" % (len(ROWS), sum(len(r[2]) for r in ROWS), len(errs)))
        return 1 if errs else 0
    if mode == "plant":
        for c in extract(PLANTED):
            print(json.dumps({"src": "planted", "cmd": c}))
        return 0
    if mode == "plantreal":
        # the real-tree extraction must see text added to a real file: the reference is the
        # unmodified working files, loaded before the planting (no git history needed)
        files = load(root)
        before = dict(files)
        files[OS] = files.get(OS, "") + "\n" + PLANTED
        for c in spans(files, before):
            print(json.dumps(c))
        return 0
    if mode == "spans":
        base = base_files(root)
        if base is None:
            print(json.dumps({"src": "NOTE", "cmd": ""}))
        for s in spans(load(root), base):
            print(json.dumps(s))
        return 0
    print("unknown mode " + mode)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
