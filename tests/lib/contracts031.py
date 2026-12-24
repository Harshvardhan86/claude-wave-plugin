#!/usr/bin/env python3
"""tests/lib/contracts031.py -- the wording contracts of 0.3.1 and of the lessons mechanism as one table.

Used by tests/cases/docs-031-contracts.sh (the table case) and
tests/cases/docs-031-refused-commands.sh (the refused-command check).

Each ROW names one target file, the one section of it the text must sit in,
and the needles that section must carry: the contract's title and its
operative sentences. A row may also name sentences that must be GONE (a
replaced sentence is removed, not left beside the new one). The rows of the
lessons mechanism also fail when a sentence stands twice in its section, and
SWEEPS names texts that may stand in one place of all the guidance, or in none.

Reading rules, identical for every row:
  * only the named section is read (a Markdown heading up to the next heading
    of the same or a higher level, a phase entry of the ASCII pipeline tree up to
    the next phase entry, the part of a file above its first "##" heading, the header
    comment of a script, or the whole file),
  * line breaks, the tree margin (box-drawing characters at the start of a
    line) and bold/italic asterisks are folded into single spaces first, so a
    sentence wrapped across tree lines is still one sentence. An asterisk inside a
    code span is part of the text and stays.

Modes (python3 -I tests/lib/contracts031.py <mode> <repo-root>):
  check       read the real tree, print one line per failing row, exit 1 on any
  selfproof   prove the reader is not vacuous on an in-memory tree built from
              this very table: it passes whole, fails (naming the row and the
              needle) with any single needle removed, fails with a row's text
              moved to another section, and fails with a "gone" sentence put back;
              the same for a sentence written twice, for words that must share a
              sentence, and for every sweep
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


def top(path):
    """The part of a file above its first "##" heading."""
    return ("top", path, "")


def header(path):
    """The comment lines at the head of a script, up to the first line that is not a comment."""
    return ("header", path, "")


# (id, location, needles, gone, new_section)
ROWS = []


# Headings the release creates: a row naming one fails with "heading to be created"
# until the heading exists, which is its expected reason (not a typo in the row).
NEW_HEADINGS = ("What the brutal review rejects", "Long-running work", "Lessons", "3.5 Lessons")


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
    ["A later release is planned to add the two checks that have to happen after a deploy"],
    gone=["0.3.1 is planned", "0.4.0 is planned"])
row("design-030-scope.", whole("docs/design/2026-09-18-benefit-contract-phases.md"),
    ["Out of scope, planned for a later release:"], gone=["planned for 0.3.1", "planned for 0.4.0"])
row("compact-fresh-terminal.R04-compact", md(R04, "4.5 Auto-Compact Handling"),
    ["start a fresh terminal and read the newest file in `.wave/checkpoints/`"],
    gone=["{decision: \"block\"}", "--resume"])
row("checkpoint-command.wave-checkpoint", whole("commands/wave-checkpoint.md"),
    ["the code of the phase in progress"],
    gone=["which of AC / DR / RED / GREEN / TEET"])
# the manual checkpoint saves its file without a permission decision: the script
# writes it while the command text is rendered, and the session fills in the rest
row("checkpoint-allow.wave-checkpoint", top("commands/wave-checkpoint.md"),
    ['Bash("${CLAUDE_PLUGIN_ROOT}"/scripts/wave-checkpoint.sh:*)',
     "Bash(${CLAUDE_PLUGIN_ROOT}/scripts/wave-checkpoint.sh:*)",
     'Bash(bash "${CLAUDE_PLUGIN_ROOT}"/scripts/wave-checkpoint.sh:*)',
     "Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/wave-checkpoint.sh:*)",
     "Edit(//**/.wave/checkpoints/**)"],
    gone=["Bash(mkdir:*)", "Bash(date:*)", "Bash(git:*)"])
row("checkpoint-render.wave-checkpoint", md("commands/wave-checkpoint.md", "The file"),
    ["A script has just written this checkpoint.",
     '!`"${CLAUDE_PLUGIN_ROOT}"/scripts/wave-checkpoint.sh --render`'], new=True)
row("checkpoint-fallback.wave-checkpoint", md("commands/wave-checkpoint.md", "Instructions"),
    ["The last line above says whether there is a file: `CHECKPOINT: <path>` or `NOT SAVED: <reason>`.",
     "If there is no such line, make this one plain call and read its last line instead, with nothing in front "
     "of it and nothing after it:",
     '``` "${CLAUDE_PLUGIN_ROOT}"/scripts/wave-checkpoint.sh ```'])
row("checkpoint-fill.wave-checkpoint", md("commands/wave-checkpoint.md", "Instructions"),
    ["replace each line that begins `(not filled in by the session:` with the text for its part, one call of "
     "the Edit tool for each line.",
     "Do not search the project, run no other command, and write no other file.",
     "In part 5, a subject or a miss that this session cannot tell about is not known, never none: say so and "
     "leave the lines the script printed to the next session.",
     "If an Edit is refused, leave that line as it is."],
    gone=["Save a wave checkpoint to `.wave/checkpoints/<timestamp>.md` containing:",
          "If `.wave/` does not exist, create it."])
row("checkpoint-reply.wave-checkpoint", md("commands/wave-checkpoint.md", "Instructions"),
    ["`Checkpoint saved: <path>`",
     "`NO CHECKPOINT WAS SAVED: <reason>`",
     "with the six parts written out in the reply",
     "this command to run in a terminal in the project folder: "
     '`"${CLAUDE_PLUGIN_ROOT}"/scripts/wave-checkpoint.sh`',
     "Do not commit checkpoints."])
# the session may not call the command by itself: the skill says what to do then,
# and the hook reference says how the manual file is written
row("checkpoint-refused.orchestrator", whole("skills/wave-orchestrator/SKILL.md"),
    ["If that call is refused, ask the user to type `/wave-orchestrator:wave-checkpoint`",
     "during an active wave the `PreCompact` hook writes its own checkpoint before a compaction"])
row("checkpoint-script.R11", whole("framework/references/11-hooks-and-automation.md"),
    ["`scripts/wave-checkpoint.sh` writes the manual form",
     "`(not filled in by the session: <part>)`"])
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
    ["0.3.1", "A later release is planned to add the checks that happen after a deploy", "icon"],
    gone=["0.4.0 is planned"])
row("release-notes.lessons-release", whole("docs/releases/v0.4.0.md"),
    ["It adds no phase row, no scope flag and no hook rule.",
     "## Known limits",
     "No hook checks that an agent looked up its lessons.",
     "It has not been measured in live waves whether results are better with the catalogue.",
     "From the moment it locks the wave folder, a start ignores the signals TERM, INT and HUP.",
     "A time limit placed around a start can report a failure for a start that completed.",
     "**Run the scorecard of a wave before you start the next one.**",
     "**Links are refused.**",
     "They are not part of this release and are planned for a later one."])
row("release-notes.readme-lessons-delivery", md("README.md", "What you get"),
    ["The project lessons file is `.wave/lessons.md`, or `docs/wave-lessons.md` in a project that shares it.",
     "No hook checks that an agent looked: the scorecard shows which finished rows that write a file have no lessons block."])
row("release-notes.readme-checkpoint", md("README.md", "Quickstart"),
    ["A fresh session reads that file and goes on from there; a part that was not filled in says so in the file."],
    gone=["picks up exactly where you left off"])
row("release-notes.readme-checkpoint-script", md("README.md", "Repository structure"),
    ["wave-checkpoint.sh # writes the checkpoint file"])


# ---------------------------------------------------------------------------
# the lessons mechanism
# ---------------------------------------------------------------------------
# These rows are stricter than the ones above in one way: a sentence must stand
# exactly once in its section (ONCE). A sentence that stands twice could lose one
# copy without any row noticing. Short words that a section may well repeat are
# added with once=False.

R01 = "framework/references/01-architecture.md"
R06 = "framework/references/06-team-quick-reference.md"
R11 = "framework/references/11-hooks-and-automation.md"
R12 = "framework/references/12-mcp-and-plugins.md"
FSK = "framework/SKILL.md"
BEN = "skills/benefit-contract/SKILL.md"
START = "commands/wave-start.md"
CHECKPOINT_CMD = "commands/wave-checkpoint.md"
CONTRIB = "CONTRIBUTING.md"
SCORECARD = "scripts/wave-scorecard.sh"
LESSONS_README = "framework/lessons/README.md"
LESSONS_TEMPLATE = "framework/lessons/project-lessons-template.md"
LESSONS_DESIGN = "docs/design/2026-12-23-lessons-catalogue.md"

R03L = md(R03, "3.5 Lessons")
OSL = md(OS, "Lessons")
SOLO = md(START, "Step 3")

ONCE = set()


class Together(str):
    """A needle for a sentence whose wording is free: one sentence holds all the words."""

    def __new__(cls, *words):
        self = super().__new__(cls, " ".join(words) + ".")
        self.words = words
        return self


class Below(str):
    """A needle that must stand below another text of its section (a table, a list, the context lines)."""

    def __new__(cls, after, sentence):
        self = super().__new__(cls, sentence)
        self.after = after
        return self


def lesson(rid, loc, needles, gone=(), once=True):
    row("lessons." + rid, loc, needles, gone=gone)
    if once:
        ONCE.add("lessons." + rid)


BLOCK_LINE = "LESSONS: wave=<id> topics=<names> applied=<ids> set-aside=<ids> unread=<n>"
MISSES_LINE = "MISSES: total=<n> new=<n> known=<n> covered=<n> single=<n>"

# ---- the five brief lines ------------------------------------------------
# one constant for both copies of the first and of the second line
# a reader never creates the project lessons file; the first and the second line say so
NO_CREATE_LINE = "If <project lessons file> does not exist, go on without it; do not create it."
FIRST_READER = (
    "Lessons, first reader: search <topic file> [<topic file>] [<topic file>] <project lessons file> for "
    "lines that start with \"### \", one file per search or with the file-name prefix switched off, so that "
    "every hit starts with \"### \". Read only the entries whose trigger matches this work, must first: at most "
    "8 from the catalogue, and every matching entry of the project lessons file. " + NO_CREATE_LINE + " "
    "<Sentences of the phase entry.> "
    "Return `" + BLOCK_LINE + "`[, then one line `<id>: <at most ten words>` for each applied entry and each "
    "matching must entry you set aside]. Write `none` for an empty list. `unread` counts matching entries "
    "beyond the 8. A criterion, a gate, an invariant or a decision of the user wins over a lesson: report the "
    "conflict. Keep your whole message within 2,000 characters[; longer reasons go into <saved block file>].")
LATER_ROLE = (
    "Lessons, later role: read entries <applied ids>[, and <set-aside ids>, which were set aside,] in <topics "
    "folder> and <project lessons file>; give that folder as the path of your search. " + NO_CREATE_LINE + " "
    "If an `L-` id has no entry in <topics folder>, look the id up in the file `retired.tsv`, which stands "
    "next to that folder. If the last column of its line there says `lesson:<id>`, read that entry "
    "instead, and follow further retired ids the same way; any other target needs no check from you: name the "
    "id and the target in your report. Check the work against each applied entry. A set-aside entry is not a "
    "defect; name it only if you find that it applies.")
CLOSING_AGENT = (
    "Lessons, closing agent: copy every block whose first line says `wave=<id>` from <saved block file, or "
    "your own block> into <phase file>[, above its verdict line][, and write `Subjects: <names>` as the last "
    "line of that file]. Report any block with another wave id and do not copy it.[ You review this phase, so "
    "open the saved block only after your review.]")
RECORDER = (
    "Lessons, recorder: after your review, give every miss of this phase one answer and write it down "
    "yourself; no later agent does it for you. A miss is a confirmed defect that this "
    "wave's own failing-first tests did not catch. The answers are a new entry or an extended entry in "
    "<project lessons file>, `covered by <L-id>` with one line under \"Covered by the catalogue\" in that file, "
    "or `single` with a reason. First search that file, <topic "
    "file of the phase that found the defect> and <subject topic files>. The header of <template path> holds "
    "the format and the rules. Describe the kind of defect, not the one case. Write `" + MISSES_LINE + "` into "
    "<phase file>: known counts extended entries, and the last four add up to the first. Write each `single` "
    "answer with its reason into <phase file>.")
CLEANUP_LINE = (
    "Lessons, cleanup: write down the answers listed here, which no other agent has written: <each miss with "
    "its answer>. The new, extended and covered answers go into <project lessons file>, and each `single` "
    "answer with its reason goes into <path of .wave/cl.md>. The "
    "header of <template path> holds the format and the rules. Write <path of .wave/cl.md> anew; its first "
    "line is `CLEANUP wave=<id>`. End that file with one line for these answers, `" + MISSES_LINE + "`: known "
    "counts extended entries, and the last four add up to the first.")
FIRST_READER_GONE = ["each file separately or without file names", "must first, at most 8 from the catalogue"]
lesson("line-first-reader.R03", R03L, [FIRST_READER], gone=FIRST_READER_GONE)
lesson("line-first-reader.orchestrator", OSL, [FIRST_READER], gone=FIRST_READER_GONE)
LATER_ROLE_GONE = ["Look up an id that is not found in retired.tsv"]
lesson("line-later-role.R03", R03L, [LATER_ROLE], gone=LATER_ROLE_GONE)
lesson("line-later-role.orchestrator", OSL, [LATER_ROLE], gone=LATER_ROLE_GONE)
lesson("line-closing-agent.R03", R03L, [CLOSING_AGENT],
       gone=["copy the block from <saved block file", "copy nothing and report that"])
lesson("line-recorder.R03", R03L, [RECORDER], gone=["after your review, give every miss one answer."])
lesson("line-cleanup.R03", R03L, [CLEANUP_LINE],
       gone=["check.py", "The first line of <path of .wave/cl.md> is",
             "Lessons, cleanup: write the new, extended and covered answers",
             "write these answers into <project lessons file>"])

# ---- reference 03, section "3.5 Lessons" ---------------------------------
WHERE = ("`framework/lessons/topics/` holds the lessons, one file per topic; `wave-init.sh` copies them to "
         "`.wave/lesson-catalogue/` when a wave starts, and agents read the copy.")
FILE_RULE = ("`docs/wave-lessons.md` of the folder the wave runs in if its first line is `# Project lessons`, "
             "otherwise `.wave/lessons.md` of the wave's own folder")
# the condition is part of the first needle: an unconditional order would write a project's file over
FROM_TEMPLATE = ["does not exist, create it from the template named in `.wave/lessons-brief.md`",
                 "create it with the first line `# Project lessons` and the second line `Next id: P-0001`"]
MISS = "A miss is a confirmed defect that the wave's own failing-first tests did not catch."
# a covered miss also leaves a line in the project lessons file
COVERED_ANSWER = ("`covered by <L-id>` when a catalogue lesson already says it, with one line under "
                  "\"Covered by the catalogue\" in that file, ")
COVERED_OLD = ["when a catalogue lesson already says it, or `single`"]
lesson("where.R03", R03L,
       [WHERE,
        "The `Lessons:` line of a phase entry names the topic of that phase and, where it matters, what a "
        "matching check becomes.",
        "No agent reads the whole folder."],
       gone=["holds lessons from"])
lesson("brief-delivers.R03", R03L,
       ["No dispatched agent reads this file, so what the brief leaves out does not happen.",
        "Every duty of an agent therefore has a fixed line.",
        "Put the lines into the prompt, not into the description, with absolute paths and the wave id filled in.",
        "Square brackets mark a part that is left out where it does not apply."])
# agents that start a phase in parallel: one subject each, the same words in both places
PARALLEL = ("Agents that start a phase in parallel each get the phase topic and one subject topic, each a "
            "different one, also in `[AC]`, `[DR]` and `[TDE-RED]`")
PARALLEL_GONE = "each get the phase topic and a different subject topic"
lesson("who-gets-which.R03", R03L,
       ["Every dispatch gets the first or the second line, except `[CR]` and an `[AD]` dispatch that only "
        "redraws the dashboard or takes counts.",
        "The first dispatch of a phase gets the first line, whatever its role.",
        PARALLEL + ", without the bracket for longer reasons.",
        "Every other role gets the second line, with the applied and the set-aside ids from the block.",
        "The agent that closes the phase gets the third line as well, if the row has a file: the reviewer if "
        "the row has one, otherwise the lead, otherwise the executor.",
        "In a row with one role that is the first reader, and it copies its own block; a phase file then holds "
        "one block for each agent that worked in parallel.",
        "The reviewer of each `[BF-*]` row also gets the fourth line, and the executor of `[CL]` the fifth.",
        "A dispatch that reproduces a reported defect gets the first line with the project lessons file only."],
       gone=["gets the third line as well: the reviewer", PARALLEL_GONE])
# the first line of the block also stands inside the first brief line, so it is pinned with the line below it
lesson("block.R03", R03L,
       [BLOCK_LINE + " <id>: <what was done, or why it does not apply, in at most ten words>",
        "Every applied entry and every matching `must` entry that was set aside gets its own line.",
        "`unread` counts matching entries beyond the limit of 8.",
        "The version bump, the commit, `[CL]`, `[CCP]` and a dispatch that reproduces a defect return the "
        "first line only."])
lesson("short-return.R03", R03L,
       ["Report and block together keep within the 2,000 characters that `W-LONG-RETURN` allows.",
        "An agent that can write to the saved block file puts longer reasons there.",
        "If that rule stopped an agent and its shortened return has no block, search "
        "`.wave/reports/<PHASE>-<ROLE>-<agent_id>.md` for `LESSONS:`."])
lesson("block-to-file.R03", R03L,
       ["Save the returned block as `.wave/reports/<PHASE>-lessons.md`, above any longer reasons that are "
        "already there.",
        "Blocks of agents that started in parallel stand one after the other in that file, each with its own "
        "first line.",
        "The block of a later agent that got the first line for a third subject is added the same way.",
        "When a phase runs again and its file is written anew, the closing agent of that round copies the "
        "saved block again.",
        "Later roles get the ids of all blocks.",
        "The first line of the file carries the wave id, and a block with another wave id is never copied or "
        "counted.",
        "Pass the ids on without the reasons.",
        "The closing agent copies the block into the phase's file.",
        "If it is also the reviewer, it opens the saved block only after its review, because it judges the "
        "work and not the reasons for it.",
        "`[CL]` writes its line into `.wave/cl.md`.",
        "The version bump, the commit and a dispatch that reproduces a defect have no file, so they leave the "
        "line in their return, and nothing is saved for them.",
        "No hook checks the LESSONS block.",
        "Where the row has a reviewer, the reviewer confirms each applied entry in the work.",
        "A set-aside entry is not a defect."],
       gone=["Blocks of agents that started in parallel become one block."])
lesson("advice.R03", R03L,
       ["A criterion, a gate, an invariant or a decision of the user wins over it. Report the conflict."])
# which subjects a first reader searches when the wave has more: the same words in both places
WHICH_SUBJECT = ("When the wave has more subjects than a first reader searches, name those whose questions in "
                 "`topics.tsv` fit the work of its dispatch best, in a `[BF-*]` row the defect; if two fit equally "
                 "well, take the one that stands higher in `topics.tsv`.")
# the paragraph "Subject topics" and the ac-writer paragraph use the same words for these two cases
NO_MAP = "If that map does not exist, the line is left out."
NO_SUBJECT = "If no answer is yes, the line reads `Subjects: none`"
lesson("subjects.R03", R03L,
       ["The brief of the first `[AC]` agent names `.wave/lesson-catalogue/topics.tsv` by its absolute path.",
        "That agent answers its questions and returns `Subjects: <topic>, ...` with its block, at most three.",
        "The closing agent makes it the last line of `.wave/ac.md`.",
        "A name that is not in the map is ignored and reported.",
        NO_MAP, NO_SUBJECT,
        "The first readers of `[AC]`, `[DR]` and `[TDE-RED]` search two of the subjects.",
        "If there are three, one later agent of the phase gets the first line as well, with the third subject "
        "as its only topic.",
        "If the phase has no later agent, the third subject is not searched in that phase.",
        "Every other first reader searches one.", WHICH_SUBJECT],
       gone=["names `framework/lessons/topics.tsv`", "in a fix round the defect"])
lesson("push-deploy-check.R03", R03L,
       ["`ci-parity`, `deploy` and `live-walk` never stand on the `Subjects:` line.",
        "When this wave is about to push, to deploy or to check a running release, put the matching topic into "
        "the first line for the agent that does it, or search it yourself if no agent does."])
# the third and the fourth line of the brief file hold whatever wave it names: the same words in both places
BRIEF_PATH = ("The third line of `.wave/lessons-brief.md` gives the path of the project lessons file and the "
              "fourth line the template, whatever wave that file names. If there is no `.wave/lessons-brief.md`, "
              "the project lessons file is `.wave/lessons.md` and `template: none` applies.")
BRIEF_PATH_GONE = "If the brief file is missing, the project lessons file is"
lesson("project-file.R03", R03L,
       [FILE_RULE, BRIEF_PATH,
        "The template is `.wave/lesson-catalogue/project-lessons-template.md`, and its header holds the format "
        "and the upkeep rules.",
        "An entry that matches always counts, beyond the limit of 8.",
        "`[AC]`, `[ACB]` and `[DR]` cover each case on its `Siblings:` line or write why it does not apply; the "
        "sentences of their phase entries say so.",
        "The deferral check leaves out `.wave/lesson-catalogue/`, `.wave/lessons.md`, `.wave/lessons-brief.md`, "
        "`.wave/reports/*-lessons.md` and `.wave/archive/*-lessons.md`."],
       gone=["in the main work tree otherwise", "`(create it from <template path>)`",
             "The template is `framework/lessons/project-lessons-template.md`",
             "The deferral check leaves out this file", BRIEF_PATH_GONE])
# how a filled brief line names the file; only the two lines that record a miss carry the words on creating it
BRIEF_NAMES_FILE = (
    "Where the fourth or the fifth line names <project lessons file>, give the path of the third line of the brief file, followed by "
    "`(if it does not exist, create it from <template path>)` with the path of the fourth line; if that line "
    "says `none`, by `(if it does not exist, create it with the lines \"# Project lessons\" and "
    "\"Next id: P-0001\")`.")
lesson("project-file-created.R03", R03L,
       ["If the project lessons file does not exist when a miss is recorded, create it from the template "
        "named in `.wave/lessons-brief.md`.",
        FROM_TEMPLATE[1], BRIEF_NAMES_FILE,
        "In every other line give the path alone."],
       gone=["If the file does not exist, create it from the template named in",
             "If the file does not exist when a miss is recorded",
             "Where a line names <project lessons file>"])
lesson("shared-file.R03", R03L,
       ["`[COMMIT]` includes `docs/wave-lessons.md` when the project uses it; the sentence of its phase entry "
        "says so.",
        "An entry added after the last passing test run is a change for \"Commit only what passed\".",
        "Entries added at `[CL]` are committed first in the next wave."])
lesson("record-a-miss.R03", R03L,
       [MISS,
        "The reviewer of each `[BF-*]` row gives every miss one answer: a new entry in the project lessons file, "
        "an extended entry, " + COVERED_ANSWER + "or `single` with a reason.",
        "The fourth line tells it so, and names the topics to search first: the topic of the phase that found "
        "the defect, and the wave's subject topics.",
        "`covered` and `new` are relative to those topics.",
        "An entry describes the kind of defect, not the one case.",
        "`.wave/bf-<X>.md` then carries `" + MISSES_LINE + "`.",
        "`new` counts new entries and `known` counts extended ones. The last four add up to the first."],
       gone=COVERED_OLD)
# who has already written what, said where the list for the cleanup agent is made
ALREADY_WRITTEN = ("The reviewer of a bug-fix row writes down the misses of its row itself, so the list for "
                   "`[CL]` holds only the misses that no `.wave/bf-*.md` file counts.")
lesson("account-for-the-rest.R03", R03L,
       ["Before you dispatch `[CL]`, list every miss that no bug-fix file counts, such as a defect the user "
        "reported, and give each its answer.",
        "The list goes into the fifth line.", ALREADY_WRITTEN,
        "The executor writes the entries and adds one `MISSES:` line for them at the end of `.wave/cl.md`, "
        "whose first line is `CLEANUP wave=<id>`."])

# ---- phase entries, and the same sentences in the skills -----------------
SIBLINGS = ("Cover each case on the `Siblings:` line of a matching project entry, or write why it does not "
            "apply.")
LEAVE_OUT = "Leave out `ci-parity`, `deploy` and `live-walk`."
# more than three subjects: what is counted is named
MOST = ("take the three whose topic files have the most entry headings (lines that start with `### `) that "
        "match the goal.")
MOST_OLD = ["take the three whose headings match the goal most often"]
BECOMES_AC = ["Turn each matching check into a criterion or a negative case.", SIBLINGS]
BECOMES_DR = ["Change the design to meet a matching check, or put it under set-aside with the reason.",
              "Write an OPEN item only when the choice belongs to the user.", SIBLINGS]
BECOMES_RED = ["Each matching check that a test can express becomes a failing test."]
BECOMES_GREEN = ["Apply the matching checks before you write code."]
BECOMES_TEET = ["Add the matching checks to the walk."]
BECOMES_BEN = ["Use the matching checks in the census."]
lesson("becomes.R03-AC", tree("[AC]"), BECOMES_AC)
lesson("becomes.R03-ACB", tree("[ACB]"), [SIBLINGS])
lesson("becomes.R03-DR", tree("[DR]"), BECOMES_DR)
lesson("becomes.R03-RED", tree("[TDE-RED]"), BECOMES_RED)
lesson("becomes.R03-GREEN", tree("[TDE-GREEN]"), BECOMES_GREEN)
lesson("becomes.R03-TEET", tree("[TEET]"), BECOMES_TEET)
lesson("becomes.R03-BEN", tree("[BEN]"), BECOMES_BEN)
lesson("shared-file.R03-COMMIT", tree("Git Commit"),
       ["Include `docs/wave-lessons.md` when the project uses it.",
        "An entry added after the last passing test run is a change for 'Commit only what passed'."])
lesson("checkpoint-names-file.R03-CCP", tree("[CCP]"),
       ["Name the project lessons file, and say so if it is shared and has uncommitted entries."])
lesson("first-subjects.R03-AC", tree("[AC]"),
       ["Answer the questions in `.wave/lesson-catalogue/topics.tsv` and return `Subjects: <topic>, ...` with "
        "your block, at most three.",
        LEAVE_OUT,
        "If more than three answers are yes, " + MOST],
       gone=MOST_OLD)
lesson("first-subjects.ac-writer", md(ACW, "Procedure"),
       ["Answer the questions in `.wave/lesson-catalogue/topics.tsv` and end the file with "
        "`Subjects: <topic>, ...`, at most three.",
        LEAVE_OUT,
        "If more than three answers are yes, " + MOST,
        NO_MAP, NO_SUBJECT],
       gone=MOST_OLD)

# the two sentences below both tables of tools
TOOLS = ["Every dispatch whose brief has a `Lessons` line also gets Read and Grep.",
         "If that line names a file to write, it also gets Write."]
# both sentences stand below the table of their section: the anchor is the last row of that table
lesson("tools.R03", md(R03, "3.4 Per-Phase Tool Scoping"),
       [Below("| `[CL]`, `[CCP]`, `[AD]` | Bash, Write |", t) for t in TOOLS], gone=["| Bash only |"])
lesson("tools.R12", md(R12, "12.3 Per-phase MCP scoping"),
       [Below("| `[CL]`, `[CCP]`, `[AD]` | `select:Bash,Write,TaskUpdate` |", t) for t in TOOLS])

# ---- the orchestrator skill, section "Lessons" ---------------------------
lesson("start-prepares.orchestrator", OSL,
       ["`scripts/wave-init.sh` prepares the lessons when the wave starts: it copies the catalogue to "
        "`.wave/lesson-catalogue/`, archives the saved blocks of the last wave and writes "
        "`.wave/lessons-brief.md` with four lines, `wave: <id>`, "
        "`topics: <absolute path of .wave/lesson-catalogue/topics/>`, "
        "`project lessons: <absolute path>` and `template: <absolute path>`.",
        "Read that file whenever you start or resume."],
       gone=["write `.wave/lessons-brief.md` with four lines", "`subjects: <at most three topics>`",
             "with three lines", "if it is missing, write it", "`topics: <absolute path>`"])
# the sentence on the reason stands below the one on a missing brief file; its needle comes first so that the
# self-proof can tell the order
lesson("not-prepared.orchestrator", OSL,
       [Below("If it is missing or names another wave",
              "If the line says `topics: none (<reason>)`, tell the user the reason: the lessons come back when "
              "the plugin folder is complete and readable."),
        "If it is missing or names another wave, tell the user once that lessons start with the next wave, and "
        "go on without them",
        "in a brief, name only the project lessons file then.",
        "Never start a running wave again for this: that would discard the record of its finished phases.",
        BRIEF_PATH],
       gone=[BRIEF_PATH_GONE, "run `wave-init.sh` for it", "tell the user to start the wave again",
             "A file with another wave id is an old one", "names another wave or says `topics: none`"])
lesson("reads-the-copy.orchestrator", OSL,
       ["Never read the installed catalogue during a wave: agents may not be allowed to."],
       gone=["Ask for permission to read the catalogue folder", "copy what the briefs name",
             "leave the checker sentence out", "send it the new path", "seen from this skill's folder"])
lesson("subjects.orchestrator", OSL,
       ["Choose at most three subjects by the questions in `.wave/lesson-catalogue/topics.tsv`;",
        "leave out `ci-parity`, `deploy` and `live-walk`;",
        "if more than three answers are yes, " + MOST,
        "Replace them with the `Subjects:` line of `.wave/ac.md` once the `LESSONS` block in that file says "
        "`wave=<id>` of this wave."],
       gone=["by the questions in `framework/lessons/topics.tsv`", "line of `.wave/ac.md` once it exists"]
       + MOST_OLD)
lesson("uncommitted-file.orchestrator", OSL,
       ["If `docs/wave-lessons.md` has uncommitted entries, have them committed before the wave goes on; never "
        "stash them."],
       gone=["in the main work tree"])
lesson("in-every-brief.orchestrator", OSL,
       ["Put the matching line into the prompt, with the paths from `.wave/lessons-brief.md` and the wave id:",
        "Square brackets mark a part that is left out where it does not apply.",
        "The first dispatch of a phase gets the first line, whatever its role.",
        "It names the topic of the phase and one subject, or two subjects for `[AC]`, `[DR]` and `[TDE-RED]`.",
        PARALLEL + ".",
        WHICH_SUBJECT,
        "A dispatch that reproduces a reported defect gets it with the project lessons file only.",
        "What a match becomes stands in the phase entry; in a demo wave the skill says it, so leave it out.",
        "An agent in another worktree cannot resolve a relative path. Name entries by id; never paste them."],
       gone=["with the paths from that file", "in a fix round the defect", PARALLEL_GONE])
lesson("saved-block.orchestrator", OSL,
       ["In a full wave, save each returned block of a row that has a file as "
        "`.wave/reports/<PHASE>-lessons.md`;",
        "the lines for the closing agent, for the recorder of misses and for `[CL]` are in the section "
        "\"Lessons\" of reference 03.",
        "Blocks of agents that started in parallel stand one after the other in that file, each with its own "
        "first line.",
        "In a demo wave the agent writes the block into its own artifact, so nothing is saved.",
        "An agent that writes its artifact again writes the block again.",
        "If a phase returns without its LESSONS block, note it for the close; ask only while the agent can "
        "still be resumed."],
       gone=["save each returned block as"])
lesson("for-yourself.orchestrator", OSL,
       ["Search the topic `dispatch` before the first brief of a wave.",
        "Search another `orchestrator` topic when its question in `topics.tsv` describes what you are about to "
        "do, once per wave each.",
        "When this wave is about to push, to deploy or to check a running release, search `ci-parity`, `deploy` "
        "or `live-walk` first, or put that topic into the first line for the agent that does it."])
lesson("at-the-close.orchestrator", OSL,
       ["Give every miss its answer: a new or extended entry in the project lessons file, `covered by <L-id>` "
        "with one line under \"Covered by the catalogue\" in the project lessons file, or `single` with a "
        "reason.", ALREADY_WRITTEN,
        "In a demo wave, put defects the user reported at the visual gate into the brief of `[TEET]`.",
        "After a full or demo wave has closed, run `scripts/wave-scorecard.sh` once before the next wave starts",
        "its Lessons section shows which finished rows that write a file have no lessons block, and no hook runs it "
        "for you.",
        "A wave that is closed by hand keeps its unanswered misses: answer them before the next wave starts."],
       gone=["`covered by <L-id>`, or `single`", "shows the rows without a block"])
# each is pinned together with the end of the rule it extends, so it cannot land in another rule
lesson("part-of-the-need.orchestrator-rule1", md(OS, RULES),
       ["Each Agent gets only what its phase needs. The `Lessons` line is part of what a phase needs."])
lesson("own-lessons.orchestrator-rule5", md(OS, RULES),
       ["No duplicates; enhance existing notes. Lessons about this project go into its project lessons file; "
        "see Lessons."])

# ---- the deferral check, in each of the three places that state it -------
DEFERRAL_LEAVES_OUT = [
    "Leave out `.wave/lesson-catalogue/`, `.wave/lessons.md`, `.wave/lessons-brief.md`, "
    "`.wave/reports/*-lessons.md` and `.wave/archive/*-lessons.md`."]
lesson("deferral-leaves-out.orchestrator", md(OS, "Guidance for every wave"), DEFERRAL_LEAVES_OUT)
lesson("deferral-leaves-out.R02-checkpoint", md(R02, "2.4 Checkpoint Team"), DEFERRAL_LEAVES_OUT)
lesson("deferral-leaves-out.R03-CCP", tree("[CCP]"), DEFERRAL_LEAVES_OUT)

# ---- the six phase skills ------------------------------------------------
FILE_SHORT = ("the project lessons file (its path is on the third line of `.wave/lessons-brief.md`; if there "
              "is no `.wave/lessons-brief.md`, it is `.wave/lessons.md`)")
FILE_SHORT_GONE = ["if that file is missing"]
# one needle, so that the two new sentences stand directly after the one they follow
SKILL_READS = (
    "for lines that start with `### `, and read only the entries whose trigger matches. "
    "Read at most 8 catalogue entries, `must` first, and every matching entry of the project lessons file; "
    "`unread` is the number of matching catalogue entries beyond 8. "
    "If the project lessons file does not exist, go on without it; do not create it.")
OLD_PATHS = ["if its first line is `# Project lessons`", "in the main work tree", "../../framework/lessons/",
             "seen from this skill's folder"]


def skill_lessons(name, loc, topic, artifact, becomes):
    lesson("lookup." + name, loc,
           ["Follow the `Lessons` line of your brief. If there is none, use the `.wave/` folder that holds "
            "`state.json`: search `.wave/lesson-catalogue/topics/" + topic + ".md` and the project lessons file",
            SKILL_READS,
            "If the topic file does not exist, this wave has no catalogue lessons.",
            "Unless you only return text, write the block `" + BLOCK_LINE + "`,",
            "with the wave id of `.wave/state.json`, and one line of at most ten words per id in `"
            + artifact + "`."],
           gone=OLD_PATHS + ["in the folder that holds `.wave/state.json`"])
    lesson("project-file." + name, loc, [FILE_SHORT], gone=FILE_SHORT_GONE)
    lesson("becomes." + name, loc, becomes)


skill_lessons("ac-writer", md(ACW, "Procedure"), "criteria", ".wave/ac.md", BECOMES_AC)
skill_lessons("design-reviewer", md(DR, "Inputs"), "design", ".wave/dr.md", BECOMES_DR)
skill_lessons("red-tests", md(RED, "Inputs"), "red-tests", ".wave/red.md", BECOMES_RED)
skill_lessons("green-impl", md(GRN, "Inputs"), "implementation", ".wave/green.md", BECOMES_GREEN)
skill_lessons("teet-verify", md(TEET, "Inputs"), "e2e-run", ".wave/teet.md", BECOMES_TEET)
skill_lessons("benefit-contract", md(BEN, "Output"), "benefit", ".wave/ben.md", BECOMES_BEN)
lesson("record-a-miss.teet-verify", md(TEET, "Inputs"),
       ["In a demo wave, record each miss in the project lessons file.",
        MISS,
        "Give each miss one answer: a new or an extended entry, " + COVERED_ANSWER + "or `single` with a reason.",
        "Then write `" + MISSES_LINE + "` in `.wave/teet.md`.",
        "`known` counts extended entries, and the last four add up to the first.",
        "If the project lessons file does not exist when a miss is recorded, create it from the template "
        "named in `.wave/lessons-brief.md`; its header holds the format."] + FROM_TEMPLATE[1:],
       gone=["create it from the template named in your brief, or from",
             "If the file does not exist, create it",
             "If the file does not exist when a miss is recorded"] + COVERED_OLD)

# ---- the commands --------------------------------------------------------
lesson("next-wave-id.wave-start", md(START, "Step 0"),
       ["Pick `<next-wave-id>` as one past the highest id in `.wave/state.json` and in the archived states "
        "(`.wave/archive/*-state.json`), or `1` if there is neither."],
       gone=["one past the highest wave id already recorded under `.wave/archive/`"])
# ---- the start of a wave needs no permission decision --------------------


def start_row(rid, loc, needles):
    """A row of the start command; each needle stands once in its section."""
    row("start." + rid, loc, needles)
    ONCE.add("start." + rid)


# the two entries of the pre-approved list stand in the front matter, above the first "##" heading
start_row("allow-wave-init.wave-start", top(START),
          ["Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/wave-init.sh:*)"])
start_row("allow-wave-set.wave-start", top(START),
          ["Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/wave-set.sh:*)"])
# below the last line of the wave-init.sh block
start_row("plain-call.wave-start", md(START, "Step 0"),
          [Below('--feature "<feature description>"',
                 "Run it as the whole command of one call, in exactly this form: the script path first, then "
                 "its arguments."),
           "Put nothing in front of it and chain nothing after it (no `;`, `&&`, `|` and no redirect).",
           "Only the plain call is pre-approved; any other form asks the user for permission or is refused.",
           "The result of the call shows the exit code and what the script printed on standard error.",
           "The same holds for `wave-set.sh`."])
# that both stand with the sentence on <next-wave-id> is checked by the case init-374-wave-start-md
start_row("no-plugin-listing.wave-start", md(START, "Step 0"),
          ["Do not list or read the plugin folder: the scripts are at the paths given here.",
           "Look only at `.wave/state.json` and at the names in `.wave/archive/`, each with one plain call."])
lesson("stderr-shown.wave-start", md(START, "Step 0"),
       ["If `wave-init.sh` exits 0 and printed a line on standard error, show that line to the user and go on."])
lesson("uncommitted-file.wave-start", md(START, "Context"),
       [Below("- Dirty tree:",
              "Never stash `docs/wave-lessons.md`: if it has uncommitted entries, commit that file first, on its "
              "own if the other changes are not ready.")],
       gone=["If the only uncommitted file is `docs/wave-lessons.md`"])
lesson("passes-the-brief-file.wave-start", md(START, "Step 2"),
       ["The lessons for this wave: `.wave/lessons-brief.md`"],
       gone=["The lesson catalogue, `${CLAUDE_PLUGIN_ROOT}/framework/lessons/`"])
lesson("solo.wave-start", SOLO,
       ["Before the first edit, choose the one or two topics that fit the task from "
        "`.wave/lesson-catalogue/topics.tsv`.",
        "Search those files and the project lessons file",
        "for lines that start with `### `, and read the entries that match. If the project lessons file does not "
        "exist, go on without it; create it only when you record a miss.",
        "Do each matching check before you report the task as done.",
        "A decision of the user or an invariant wins over a lesson: tell the user about the conflict.",
        "When you fix a defect that your tests had not caught, add it to the project lessons file before you "
        "finish.",
        "A solo dispatch gets no `Lessons` line."] + FROM_TEMPLATE,
       gone=["${CLAUDE_PLUGIN_ROOT}/framework/lessons/",
             "If the file does not exist, go on without it"] + OLD_PATHS)
lesson("project-file.solo", SOLO, [FILE_SHORT], gone=FILE_SHORT_GONE)
# the item is pinned together with the one that follows it, so its place in the list is part of the row
lesson("item.wave-checkpoint", md(CHECKPOINT_CMD, "Instructions"),
       ["5. Lessons",
        "the four lines of `.wave/lessons-brief.md`, the subjects chosen so far, every miss that has no answer "
        "yet, and the project lessons file if it is shared and has uncommitted entries. Without "
        "`.wave/lessons-brief.md`, the project lessons file is `.wave/lessons.md`. 6. Resume instructions"],
       gone=["5. Resume instructions", "the three lines of `.wave/lessons-brief.md`",
             "`.wave/lessons-brief.md`, every miss"])

# ---- the other references ------------------------------------------------
lesson("two-dispatches.R01", md(R01, "B. Sequential-Dispatch Team"),
       ["The orchestrator fires 2 dispatches in order:"],
       gone=["2\u20133 dispatches", "2-3 dispatches", "Learning Recorder", "(Bug Fix Team only)"])
# the table of teams stands above the first "##" heading
lesson("fix-team.R02-table", top(R02),
       ["SDT-seq (Lead \u2192 user decision \u2192 Executor \u2192 Reviewer) | Opus / Sonnet / Opus |"],
       gone=["Reviewer \u2192 Learner", "Opus / Sonnet / Opus / Sonnet"])
lesson("misses-counted.R02-dashboard", md(R02, "2.3 Dashboard Team"),
       ["Misses: 3 recorded this wave"], gone=["Learnings: 3 saved this session"])
lesson("misses-counted.R02-checkpoint", md(R02, "2.4 Checkpoint Team"),
       ["\"misses_recorded\": []"], gone=["learnings_saved"])
MEMORY_STORE = "A learning that helps other projects is also saved in the session's memory store"
lesson("fix-team.R02-bug-operations", md(R02, "2.5 Bug Operations Center"),
       ["SDT-seq: Lead \u2192 user decision \u2192 Executor \u2192 Reviewer. Models: Opus / (user) / Sonnet / Opus.",
        "Reviewer (Opus) also gives the miss one answer and writes it down (section \"Lessons\" of the "
        "pipeline reference): an "
        "entry in the project lessons file, a line under \"Covered by the catalogue\" in that file, or `single` "
        "with its reason in the file of the phase. No duplicates: an existing entry is extended first. "
        + MEMORY_STORE + ".",
        "Fix team reviewer (Opus) verifies and records the miss."],
       gone=["Learning Recorder", "Learning recorder saves the pattern", "Opus / (user) / Sonnet / Opus / Sonnet",
             "also records the miss in the project lessons file", "is saved globally as well",
             "also gives the miss one answer (section"])
lesson("cleanup-keeps.R02-cleanup", md(R02, "2.6 Cleanup Team"),
       ["Cleanup never removes the project lessons file or `.wave/lesson-catalogue/`."],
       gone=["Cleanup never removes the project lessons file."])
lesson("fix-team.R06", md(R06, "Standing Teams"),
       ["Bug Fix Team | SA | 3 (Lead + Executor + Reviewer) | SDT-seq | Lead: Opus \u00b7 Executor: Sonnet "
        "\u00b7 Reviewer: Opus |"],
       gone=["Reviewer + Learner", "Learner: Sonnet"])
# reference 07 has one heading only, so no narrower place can be named: a move inside it is not noticed
lesson("where-a-miss-goes.R07-rule5", whole(R07),
       ["Every bug fix \u2192 learning saved globally. No duplicates. Enhance existing. - Where: every miss "
        "gets one answer (section \"Lessons\" of the pipeline reference): an entry in the project lessons file, "
        "a line under \"Covered by the catalogue\" in that file, or `single` with its reason in the file of the "
        "phase. " + MEMORY_STORE + " (reference 09)."],
       gone=["Where this line and the sentence above differ, this line holds.",
             "every miss is recorded in the project lessons file", "is saved globally as well"])
lesson("worktree-entries.R08", md(R08, "8.4 Cleanup Protocol"),
       ["Successful merge \u2192 carry the project lessons over (last bullet), then delete the worktree and its "
        "branch.",
        # the last bullet: its wording is free beyond what it covers
        Together("Before you delete a wave worktree",
                 "new entries, extended entries and lines under 'Covered by the catalogue'"),
        "next free id there",
        "a new wave in a worktree starts with a copy of the main file."],
       gone=["the default file lies in the main work tree",
             "move new entries of its project lessons file",
             "delete worktree and its branch immediately"])
lesson("own-misses.R09", md(R09, "9.6 Known gaps"), ["project lessons file"])
lesson("approvals-belong-to-a-wave.R11", md(R11, "11.4 Rule ids and remedies"),
       ["An approval and the token ledger belong to the wave they were made in: `wave-init.sh` moves the approval "
        "files, the ledger and the state of the earlier wave to `.wave/archive/` when a new wave starts, and "
        "refuses the start if it cannot."],
       gone=["An approval belongs to the wave it was given in"])
lesson("signals-at-a-start.R11", md(R11, "11.4 Rule ids and remedies"),
       ["From the moment it holds the wave lock to its end `wave-init.sh` ignores TERM, INT and HUP, so such a "
        "signal does not stop a start part way; these signals do not end a start that hangs there; KILL does."],
       gone=["does not end by them"])
lesson("paste-gate-skips-the-copy.R11", md(R11, "11.4 Rule ids and remedies"),
       [Together("`W-PASTE`", " not ", "`.wave/lesson-catalogue/`")])
lesson("review-records.R12", md(R12, "12.2 CodeRabbit plugin"),
       ["Reviewer verifies and records the miss"], gone=["Learner records"])

# the lists of the invariants stay word for word; the pointer stands below them
POINTER = "see section \"Lessons\" of the pipeline reference"
INVARIANT_5 = "5. Save learnings globally after every bug fix (no duplicates, enhance existing). 6. Planning docs"
BELOW_THE_LIST = Below("all decisions and user interactions flow through it.", POINTER)
lesson("invariant5-pointer.framework-skill", md(FSK, "The 10 Invariant Rules"), [INVARIANT_5, BELOW_THE_LIST])
lesson("invariant5-pointer.readme", md("README.md", "The 10 invariants"), [INVARIANT_5, BELOW_THE_LIST])

# ---- the four places that list what the scorecard shows ------------------
lesson("scorecard-contents.orchestrator", md(OS, "Hook-enforced contract"),
       [Together("`scripts/wave-scorecard.sh`", "`## Lessons`")])
lesson("scorecard-contents.R11", md(R11, "11.5 Ledger, checkpoints and commit guard"),
       [Together("`scripts/wave-scorecard.sh`", "Lessons")])
lesson("scorecard-contents.readme", md("README.md", "Hook enforcement"),
       [Together("`scripts/wave-scorecard.sh`", "Lessons")])
# the header comment only: the code of the script prints the same heading
lesson("scorecard-contents.script-header", header(SCORECARD), ["## Lessons"])

# ---- README, CONTRIBUTING and the texts of the catalogue folder ----------
# "What you get" holds the subsection on the catalogue, its heading included
lesson("catalogue.readme", md("README.md", "What you get"),
       ["`framework/lessons/`", "`.wave/lesson-catalogue/`", "about 0.6 MB", "written again at every start",
        "a project's own lessons go into the project lessons file"])
# "ptional": the word may open the sentence with a capital
lesson("catalogue.readme-python", md("README.md", "Prerequisites"), [Together("Python", "ptional")],
       gone=["Not optional", "not optional"])
lesson("catalogue.readme-structure", md("README.md", "Repository structure"),
       ["\u2500\u2500 lessons/", "\u2500\u2500 generated/"])
lesson("catalogue.contributing", md(CONTRIB, "Proposing a lesson"),
       ["framework/lessons/README.md", "check.py words --write"])
# the next three files have one subject each and are read whole: a sentence moved inside one is not noticed
lesson("upkeep.lessons-readme", whole(LESSONS_README),
       ["A topic file is never renamed or removed; entries leave it by moving or retiring.",
        "An entry holds no detail of a particular project: no name of an organisation, product, person, machine "
        "or place, no date and no event.",
        "Several entries from one project, read side by side, can still describe that project; read your new "
        "entries together before you propose them."])
lesson("upkeep.project-template", whole(LESSONS_TEMPLATE),
       ["Search before adding.",
        "A repeat extends `Seen` and raises the entry to `must`.",
        "An entry seen twice needs a guard that runs.",
        "At most 50 entries.",
        "`Siblings` and `Guard` are at most 200 characters each.",
        "`Seen` keeps the first and the last four sightings",
        "Covered by the catalogue",
        "for the second time gets its own `P-` entry",
        "Raise the next id with every new entry.",
        "the wording rules of the catalogue do not apply"],
       gone=["the wording rules of the public catalogue do not apply"])
# once=False: a design document states a path or a line of output wherever its argument needs it
lesson("delivery.design-document", whole(LESSONS_DESIGN),
       ["`.wave/lesson-catalogue/`", "not prepared for this wave"],
       gone=["write `.wave/lessons-brief.md` with four lines",
             "the orchestrator writes it when it reads the new text",
             "The orchestrator moves the saved blocks",
             "The orchestrator writes the brief file again",
             "the orchestrator moves them to the same folder",
             "The permission is requested with the others at the start",
             "the orchestrator copies what the briefs name",
             "a subagent can search the installed catalogue"], once=False)

# ---- what holds for every guidance file at once --------------------------
# (id, path beginnings that are read, texts, the only sentences that may hold them)
# Each allowed sentence must stand in its section; the texts stand nowhere else.
SWEEPS = [
    ("installed-path", ("skills/", "commands/", R03), ["framework/lessons"], [(R03L, WHERE)]),
    ("old-copy-folder", ("",), [".wave/lessons/"], []),
    # the title and a sentence of the check, so that a copy without its title is seen too
    ("deferral-places", ("",), ["Deferral check.", "backlog entry named for what a user would notice"],
     [(loc, t) for loc in (whole(OS), md(R02, "2.4 Checkpoint Team"), tree("[CCP]")) for t in DEFERRAL[:2]]),
    ("one-file-rule", ("",), ["if its first line is `# Project lessons`"], [(R03L, FILE_RULE)]),
    ("create-hint", ("",), ["(create it from"], []),
    ("two-rules-line", ("",), ["Where this line and the sentence above differ", "saved globally as well"], []),
    ("fourth-member", ("",), ["Learning Recorder", "Learning recorder", "Learner", "learnings_saved"], []),
]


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
    # the odd parts of the split are code spans and fence marks, where an asterisk is text
    parts = re.split(r"(```|`[^`]*`)", s)
    s = "".join(p if i % 2 else p.replace("*", "") for i, p in enumerate(parts))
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
    if kind in ("whole", "top", "header"):
        lines = text.split("\n")
        if kind != "whole":
            ends = "##" if kind == "top" else None
            for i, ln in enumerate(lines):
                if ln.startswith(ends) if ends else not ln.startswith("#"):
                    lines = lines[:i]
                    break
        if kind == "header":
            return fold([re.sub(r"^#\s?", "", ln) for ln in lines]), lines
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
    if kind == "top":
        return "%s [above the first ## heading]" % path
    if kind == "header":
        return "%s [header comment]" % path
    return "%s [pipeline entry: %s]" % (path, where)


def count(folded, needle):
    """How often the section holds the needle; for Together, the number of sentences with all its words."""
    if isinstance(needle, Together):
        # the end space lets a word with spaces around it match at both ends of a sentence
        return sum(all(w in " %s " % sentence for w in needle.words)
                   for sentence in re.split(r"(?<=[.!?])\s+", folded))
    return folded.count(fold([needle]))


def holds(folded, needle):
    if isinstance(needle, Below):
        after = folded.find(fold([needle.after]))
        return after >= 0 and folded.find(fold([needle]), after) >= 0
    return count(folded, needle) > 0


def shown(needle):
    """The needle as a failure line names it."""
    if isinstance(needle, Together):
        return "one sentence must hold: " + ", ".join(json.dumps(w.strip()) for w in needle.words)
    if isinstance(needle, Below):
        return "%s standing below %s" % (json.dumps(needle), json.dumps(needle.after))
    return json.dumps(needle)


def check(files, rows=None):
    """-> list of failure lines (empty when every row holds)."""
    bad = []
    read = {}
    for rid, loc, needles, gone, new in (rows or ROWS):
        if loc not in read:
            read[loc] = section(files, loc)[0]
        folded = read[loc]
        if folded is None:
            if loc[1] not in files:
                bad.append("ROW %s FILE-MISSING %s" % (rid, loc[1]))
            else:
                tag = "heading to be created" if new else "section not found"
                bad.append("ROW %s SECTION-MISSING (%s) %s" % (rid, tag, describe(loc)))
            continue
        for n in needles:
            if not holds(folded, n):
                bad.append("ROW %s MISSING %s :: %s" % (rid, describe(loc), shown(n)))
            elif rid in ONCE and count(folded, n) > 1:
                bad.append("ROW %s TWICE %s :: %s" % (rid, describe(loc), shown(n)))
        for g in gone:
            if fold([g]) in folded:
                bad.append("ROW %s STILL-PRESENT %s :: %s" % (rid, describe(loc), json.dumps(g)))
    return bad


def guidance(root):
    """-> ({path: text} of every guidance file, failure lines for a class without a file)."""
    found, bad = {}, []

    def take(what, paths):
        here = [p for p in paths if os.path.isfile(os.path.join(root, p))]
        if not here:
            bad.append("ROW lessons.sweep.guidance FILE-MISSING %s" % what)
        for p in here:
            with open(os.path.join(root, p), encoding="utf-8") as f:
                found[p] = f.read()

    def names(folder):
        full = os.path.join(root, folder)
        return sorted(os.listdir(full)) if os.path.isdir(full) else []

    take("skills/<name>/SKILL.md", ["skills/%s/SKILL.md" % n for n in names("skills")])
    take("commands/<name>.md", ["commands/" + n for n in names("commands") if n.endswith(".md")])
    take("framework/references/<name>.md",
         ["framework/references/" + n for n in names("framework/references") if n.endswith(".md")])
    for p in (FSK, "README.md", CONTRIB):
        take(p, [p])
    return found, bad


def sweep(files):
    """-> failure lines of SWEEPS over the given guidance files."""
    bad = []
    for sid, starts, texts, allowed in SWEEPS:
        may = {}
        for loc, sentence in allowed:
            folded, _ = section(files, loc)
            if folded is None or fold([sentence]) not in folded:
                bad.append("ROW lessons.sweep.%s MISSING %s :: %s" % (sid, describe(loc), json.dumps(sentence)))
                continue
            for t in texts:
                may[loc[1], t] = may.get((loc[1], t), 0) + sentence.count(t)
        for path in sorted(files):
            if not path.startswith(starts):
                continue
            # the margin of the pipeline tree is dropped, so a text wrapped there is seen too
            flat = fold(files[path].split("\n"), tree_mode=True)
            for t in texts:
                n, most = flat.count(t), may.get((path, t), 0)
                if n > most:
                    bad.append("ROW lessons.sweep.%s STILL-PRESENT %s [found %d, allowed %d] :: %s"
                               % (sid, path, n, most, json.dumps(t)))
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


def synth(rows, moved=None, dropped=None, readded=None, above=None):
    """An in-memory tree built from the table.

    moved:   row id -> that row's text is put in a decoy section of the same file
    dropped: (row id, needle) -> that single needle is left out
    readded: (row id, sentence) -> the old sentence is added to the row's section
    above:   (row id, needle) -> that Below needle is put above the text it must stand below
    """
    layout = {}
    order = []
    for rid, loc, needles, gone, new in rows:
        kind, path, where = loc
        key = (path, kind, where)
        if key not in layout:
            layout[key] = []
            order.append(key)
        use = []
        for n in needles:
            if isinstance(n, Below):
                if n.after not in use:
                    use.append(n.after)
                if above == (rid, n):
                    use.insert(use.index(n.after), n)
                    continue
            if dropped != (rid, n):
                use.append(n)
        if readded and readded[0] == rid:
            use = use + [readded[1]]
        layout[key].append((rid, use))
    perfile = {}
    for key in order:
        perfile.setdefault(key[0], []).append(key)
    files = {}
    for path, keys in perfile.items():
        # a needle that is a fence marker opens a fence that nothing closes: such a section stands last
        # the part above the first heading stands first
        keys.sort(key=lambda k: (k[1] != "top", any("```" in n for _, use in layout[k] for n in use)))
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
            elif kind == "top":
                for b in blocks:
                    out.extend(render("md", b))
                    out.append("")
                out.extend(["## Decoy after the top", ""])
                if decoy:
                    out.extend(render("md", decoy))
                    out.append("")
            elif kind == "header":
                for b in blocks:
                    out.extend("# " + w for w in render("md", b))
                out.append("code=1")
                if decoy:
                    out.extend("# " + w for w in render("md", decoy))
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


def selfproof_sweeps():
    errors = []
    tree_files = {p: t for p, t in synth(ROWS).items() if p.startswith(("skills/", "commands/", "framework/"))}
    base = sweep(tree_files)
    if base:
        return ["the sweeps do not pass on the synthetic tree: %s" % base[:3]]
    for sid, starts, texts, allowed in SWEEPS:
        name = "ROW lessons.sweep.%s " % sid
        # a skill, the solo paragraph, one brief line, and a file that no row names
        for path in (GRN, START, R03, "commands/planted.md"):
            for t in texts:
                planted = dict(tree_files)
                planted[path] = planted.get(path, "# Planted\n") + "\nLook here first: " + t + "\n"
                if not [b for b in sweep(planted) if b.startswith(name + "STILL-PRESENT " + path)]:
                    errors.append("sweep %s does not notice %s in %s" % (sid, json.dumps(t), path))
        for loc, sentence in allowed:
            emptied = dict(tree_files)
            emptied[loc[1]] = "# Emptied\n"
            if not [b for b in sweep(emptied) if b.startswith(name + "MISSING " + describe(loc))]:
                errors.append("sweep %s does not notice that %s lost its sentence" % (sid, describe(loc)))
    if len(guidance(os.path.join(os.sep, "dev", "null"))[1]) != 6:
        errors.append("a folder without guidance files is not reported for each of the six kinds")
    return errors


def selfproof():
    errors = selfproof_sweeps()
    ids = [r[0] for r in ROWS]
    if len(set(ids)) != len(ids):
        errors.append("duplicate row ids in the table")
    base = check(synth(ROWS))
    if base:
        errors.append("the synthetic tree built from the table does not pass: %s" % base[:3])
        return errors
    # a change to one file cannot reach a row of another file, so each proof builds one file
    of_file = {}
    for r in ROWS:
        of_file.setdefault(r[1][1], []).append(r)
    for rid, loc, needles, gone, new in ROWS:
        near = of_file[loc[1]]
        for n in needles:
            bad = check(synth(near, dropped=(rid, n)), near)
            hit = [b for b in bad if b.startswith("ROW %s " % rid) and shown(n) in b]
            other = [b for b in bad if not b.startswith("ROW %s " % rid)]
            if not hit:
                errors.append("removing %s from row %s was not detected" % (json.dumps(n), rid))
            if other:
                errors.append("removing %s from row %s also failed other rows: %s" % (json.dumps(n), rid, other[:2]))
            if rid in ONCE:
                bad = check(synth(near, readded=(rid, n)), near)
                if not [b for b in bad if b.startswith("ROW %s TWICE" % rid) and shown(n) in b]:
                    errors.append("row %s does not notice %s written twice" % (rid, json.dumps(n)))
            if isinstance(n, Together):
                bad = check(synth(near, dropped=(rid, n), readded=(rid, ". ".join(n.words) + ".")), near)
                if not [b for b in bad if b.startswith("ROW %s MISSING" % rid) and shown(n) in b]:
                    errors.append("row %s passes with the words of %s in two sentences" % (rid, json.dumps(n)))
            if isinstance(n, Below):
                bad = check(synth(near, above=(rid, n)), near)
                if not [b for b in bad if b.startswith("ROW %s MISSING" % rid) and shown(n) in b]:
                    errors.append("row %s passes with %s above its place" % (rid, json.dumps(n)))
            bare = re.sub(r"`[^`]*`", lambda m: m.group(0).replace("*", ""), n)
            if bare != n and not isinstance(n, (Together, Below)):
                bad = check(synth(near, dropped=(rid, n), readded=(rid, bare)), near)
                if not [b for b in bad if b.startswith("ROW %s MISSING" % rid) and shown(n) in b]:
                    errors.append("row %s passes without the asterisk of a code span in %s" % (rid, json.dumps(n)))
        if loc[0] != "whole":
            bad = check(synth(near, moved=rid), near)
            if not [b for b in bad if b.startswith("ROW %s " % rid)]:
                errors.append("row %s still passes with its text moved to another section" % rid)
        for g in gone:
            bad = check(synth(near, readded=(rid, g)), near)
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
    (text that was already there is not a contract of this release). A command that stands in
    several places is returned once, with the first of them. The design document describes the
    build and tells nobody to run anything, so only the table's own sentences are read for it."""
    found, seen = [], set()

    def add(src, s):
        s = s.strip()
        if s and s not in seen:
            seen.add(s)
            found.append({"src": src, "cmd": s})

    for rid, loc, needles, gone, new in ROWS:
        for n in needles:
            for m in re.finditer(r"`([^`]+)`", n):
                add("table:" + rid, m.group(1))
        if base is None or loc[1] == LESSONS_DESIGN:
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
        texts, bad = guidance(root)
        bad = check(load(root)) + bad + sweep(texts)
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
