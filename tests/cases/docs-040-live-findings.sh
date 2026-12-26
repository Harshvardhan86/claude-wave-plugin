#!/usr/bin/env bash
# tests/cases/docs-040-live-findings.sh -- what a reader has to be told about
# agents without a recorded stop, rejected criteria, approval files that stay,
# new worktrees, recommended options, the reviewer that rejects, the known
# limits of the release and the token figures.
#
# Each check names one file, one part of it and the tokens one unit must hold.
# A unit is a sentence, a point of a list, or a line of a table file, as the
# check says; the wording is otherwise free. Tokens are matched whole.
#
# Every check is proven both ways before the real files are read: its good
# sample passes and each of its bad samples fails.
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"

name="${WV_CASE_NAME:-$(basename "$0" .sh)}"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }

checker="$(mktemp "$WV_RUN_TMP/$name.XXXXXX")"
cat > "$checker" <<'PY'
import re
import sys

root = sys.argv[1]
OS = "skills/wave-orchestrator/SKILL.md"
R03 = "framework/references/03-wave-pipeline.md"
R08 = "framework/references/08-worktree-strategy.md"
R11 = "framework/references/11-hooks-and-automation.md"
NOTES = "docs/releases/v0.4.0.md"
LOG = "CHANGELOG.md"
READ = "README.md"
TSV = "hooks/reasons.tsv"


def w(alternatives):
    """A pattern that matches whole tokens only."""
    return r"(?<![\w-])(?:%s)(?![\w])" % alternatives


# ---- parts of a file -------------------------------------------------------

def md(text, heading):
    """The body of a Markdown section, or None."""
    body, level, fence = None, 0, False
    for ln in text.split("\n"):
        if ln.lstrip().startswith("```"):
            fence = not fence
        m = None if fence else re.match(r"^(#{1,6})\s+(.*)$", ln)
        if body is None:
            if m and m.group(2).startswith(heading):
                body, level = [], len(m.group(1))
        elif m and len(m.group(1)) <= level:
            break
        else:
            body.append(ln)
    return None if body is None else "\n".join(body)


def para(text, title, until=None):
    """From the line that opens with **title** to the next bold title or heading."""
    body = None
    for ln in text.split("\n"):
        if body is None:
            if ln.startswith("**%s**" % title):
                body = [ln]
        elif ln.startswith("#") or (ln.startswith("**" + until) if until else ln.startswith("**")):
            break
        else:
            body.append(ln)
    return None if body is None else "\n".join(body)


def tree(text, marker):
    body = None
    for ln in text.split("\n"):
        if body is None:
            if ln.startswith("\u251c\u2500 Phase") and marker in ln:
                body = [ln]
        elif ln.startswith("\u251c\u2500 Phase"):
            break
        else:
            body.append(re.sub(r"^[\s\u2502\u250c\u2514\u251c\u2500]+", "", ln))
    return None if body is None else "\n".join(body)


def fold(s):
    s = s.replace("**", "").replace("`", "")
    return re.sub(r"\s+", " ", s).strip()


def sentences(part):
    return [x for x in re.split(r"(?<=[.!?])\s+", fold(part)) if x]


def points(part):
    """The points of a list, each folded into one line."""
    out, cur = [], None
    for ln in part.split("\n"):
        if ln.startswith("- "):
            out.append(ln[2:])
            cur = True
        elif cur and ln.startswith("  "):
            out[-1] += " " + ln.strip()
        else:
            cur = False
    return [fold(x) for x in out]


def known_notes(text):
    return md(text, "Known limits")


def known_log(text):
    entry = md(text, "[0.4.0]")
    return None if entry is None else md(entry, "Known limits")


def fixed_notes(text):
    return md(text, "Fixed")


def fixed_log(text):
    entry = md(text, "[0.4.0]")
    return None if entry is None else md(entry, "Fixed")


def marker_row(text):
    rows = [ln for ln in text.split("\n") if ln.startswith("W-MARKER\t")]
    return rows[0] if rows else None


# ---- the checks ------------------------------------------------------------
# (id, file, part, split, patterns that one unit holds, good sample, bad samples)
CHECKS = []
GONE = []


def check(cid, path, part, split, need, good, bad):
    CHECKS.append((cid, path, part, split, need, good, bad))


def whole(part):
    return [fold(part)]


# an agent that is stopped from outside
P_STOP = lambda t: para(t, "Working or stopped?")
check("no-stop-recorded", OS, P_STOP, sentences,
      [w("you stop|stop yourself|by hand|yourself"), w("dies|died|killed"),
       w("no stop|records no|not recorded|never recorded")],
      "An agent that you stop yourself, or that dies, records no stop.",
      ["An agent that ends without a report has stopped, even if something it started is still running.",
       "An agent that you stop yourself, or that dies, records its stop.",
       "An undies agent you stop yourself records no stop."])
check("phase-not-judged", OS, P_STOP, sentences,
      [w("phase"), w("not judged|never judged|cannot be judged|not be judged")],
      "Its phase is then not judged.",
      ["Its phase is then judged.", "Its multiphase run is not judged."])
check("rounds-not-counted", OS, P_STOP, sentences,
      [w("rounds?"), w("not counted|never counted|not be counted|does not count|do not count")],
      "Its rounds are not counted.",
      ["Its rounds are counted.", "Its background is not counted."])
check("delete-the-entry", OS, P_STOP, sentences,
      [w("delete|remove"), w("entry"), w("active"), r"\.wave/state\.json", w("before"),
       w("closing (?:agent|role)")],
      "Delete its entry under `active` in `.wave/state.json` before the closing agent of that phase stops.",
      ["Delete its entry under `active` in `.wave/state.json`.",
       "Before you replace an agent, confirm that it has stopped."])

# a rejected review of the criteria
for where, path, part in (("orchestrator", OS, lambda t: para(t, "Artifacts and markers.", until="Approvals.")),
                          ("R03-AC", R03, lambda t: tree(t, "[AC]"))):
    check("rejected-does-not-stop." + where, path, part, sentences,
          [w("reject(?:s|ed|ion)?"),
           w("does not (?:stop|block|hold|close)|still counts? as done|counts? as done|is done|still opens?|"
             "stays open|is still allowed|nothing (?:stops|blocks|holds)|no (?:hook|gate) (?:stops|blocks|holds)")],
          "A rejected verdict does not stop the next phase by itself.",
          ["Reviewer: Challenges every criterion.",
           "A rejected verdict stops the next phase."])
    check("do-not-dispatch." + where, path, part, sentences,
          [w("do not dispatch|must not dispatch|never dispatch|dispatch no"), w("reject(?:s|ed|ion)?")],
          "Do not dispatch the next phase on a rejected file.",
          ["Dispatch the next phase on a rejected file.",
           "Do not dispatch the next phase until the file exists."])

# an approval file stays
P_APPR = lambda t: para(t, "Approvals.")
check("valid-until-removed", OS, P_APPR, sentences,
      [w("approvals?|approval files?|it"), w("valid|stays?|remains?|counts?|opens?|holds?|passes"),
       w("until") + r".*" + w("removed|renamed|deleted|remove it|rename it|delete it|you (?:remove|rename|delete)")],
      "An approval file stays valid until it is removed.",
      ["Record the user's decision before creating the corresponding file.",
       "An approval file is invalid until it is renamed."])
check("every-later-round", OS, P_APPR, sentences,
      [w("(?:every|all|any) (?:later|further|following) rounds?|(?:every|all|any) rounds? after")],
      "It opens every later round, not only the one it was written for.",
      ["`rerun-<PHASE>-<role>.md`: approval before a third round of the same phase and role.",
       "It opens every lateral round."])
check("remove-after-the-round", OS, P_APPR, sentences,
      [w("remove|rename|delete"), w("after"), w("round")],
      "After the round it covers, remove or rename the file.",
      ["Remove the file before a third round.", "After the round it covers, keep the file."])
check("names-the-kinds", OS, P_APPR, sentences,
      [w(k) if k != "bf" else r"(?<![\w-])bf(?![\w])" for k in
       ("rerun", "budget", "bf", "green-visual", "commit-doc")],
      "This holds for the rerun, budget, bf, green-visual and commit-doc approvals.",
      ["This holds for the rerun, budget, green-visual and commit-doc approvals.",
       "`.wave/approvals/budget-<PHASE>.md`: approval to exceed twice the phase budget."])

# a new worktree starts from a commit
for where, path, part in (("orchestrator", OS, lambda t: para(t, "Prepare the worktree.")),
                          ("R08", R08, lambda t: md(t, "8.1 When to Use Worktrees"))):
    check("uncommitted-not-there." + where, path, part, sentences,
          [w("worktree"), w("uncommitted|not committed|untracked"), w("staged"),
           w("not|no|nothing|none|neither|only")],
          "A new worktree does not hold uncommitted or staged files.",
          ["An agent working in a new worktree installs the dependencies from the lockfile.",
           "A new worktree holds uncommitted and staged files."])
    check("tests-before-the-implementer." + where, path, part, sentences,
          [w("failing tests?"), w("commit(?:ted)?"), w("brings?|brought"), w("before"), w("implementer")],
          "Commit the failing tests, or have the implementer bring them in, before the implementer starts.",
          ["Failing tests committed (or staged).",
           "Commit the failing tests after the implementer."])
    check("implementer-checks." + where, path, part, sentences,
          [w("implementer"), w("checks?|confirms?|verifies|verify"), w("tests?|them|they"),
           w("present|there|exist"), w("first|before")],
          "The implementer first checks that they are present.",
          ["The implementer installs the dependencies before anything else.",
           "The implementer checks the dependencies first."])

# a recommended option
check("may-mark-recommended", OS, P_APPR, sentences,
      [w("marks?|marked"), w("option|choice"), w("recommended|recommendation")],
      "A question to the user may mark one option as recommended.",
      ["The selected strategy before a `BF-<X>` dispatch.", "Present options, not a recommendation."])
check("answer-recorded-with-option", OS, P_APPR, sentences,
      [w("as recommended|go with your recommendation"), w("records?|recorded"), w("option|choice")],
      "An answer \"as recommended\" is recorded with the option it meant.",
      ["Record the user's decision before creating the corresponding file.",
       "An answer \"as recommended\" is enough."])

# the reviewer that rejects
check("W-MARKER-reviewer-who-rejects", TSV, marker_row, whole,
      [w("reviewer"), w("rejects?|rejected|rejecting"),
       w("without (?:the |a )?marker|marker out|no marker|omits? (?:the )?marker|leaves? it out")],
      "W-MARKER\t13\t[W-MARKER] x; remedy: write the marker; a reviewer that rejects hands back without the marker.",
      ["W-MARKER\t13\t[W-MARKER] x; remedy: the artifact must contain at least one line matching the marker regex.",
       "W-MARKER\t13\t[W-MARKER] x; remedy: a reviewer that rejects writes the marker."])

# known limits, each a point of its own, in both release texts
LIMITS = (
    ("hand-stopped",
     [w("by hand|stop(?:ped)? yourself|you stop"), w("agent"),
      w("no stop|records no|not recorded|never recorded")],
     "- An agent stopped by hand records no stop.",
     ["- An agent that was started by hand is recorded.",
      "- No hook checks that an agent looked up its lessons."]),
    ("approval-stays",
     [w("approval"), w("every (?:later|further) round|all (?:later|further) rounds|every round after")],
     "- An approval file opens every later round until it is removed.",
     ["- A start moves the approval files to the archive."]),
    ("old-criteria-file",
     [w("earlier|previous|last"), w("criteria files?|phase files?|ac\\.md"),
      w("satisf(?:y|ies|ied)|pass(?:es|ed)?|counts?")],
     "- A criteria file of an earlier wave, left in place, satisfies the check of the new wave.",
     ["- A start ended by a hard kill can leave a part of the earlier wave in the archive."]),
    ("budgets",
     [w("budgets?"), w("approv(?:e|al|als|ed)"), w("(?:most|every) phases?")],
     "- The output budgets date from earlier models: expect to approve an overrun in most phases.",
     ["- The budget check starts at zero in every phase."]),
)
for where, path, part in (("release-notes", NOTES, known_notes), ("changelog", LOG, known_log)):
    for lid, need, good, bad in LIMITS:
        check("%s.%s" % (lid, where), path, part, points, need, good, bad)

# the old claim is wider than the repair: the phase files stay
GONE.append(("starts-clean-claim.release-notes", NOTES, w("(?:new|every) wave (?:now )?starts (?:completely )?clean"),
             "A new wave starts with clean approvals, ledger and state.",
             "**A new wave starts clean.** Approvals stayed."))

# the token figures
USUAL = [w("budgets?|overruns?"), w("approval|approve[sd]?"),
         w("usual|normal|expect(?:ed)?|most phases"), w("(?:present|current|today's|recent) models")]
for where, path, part in (("readme", READ, lambda t: md(t, "Hook enforcement")),
                          ("R11", R11, lambda t: md(t, "11.4 Rule ids and remedies")),
                          ("orchestrator", OS, P_APPR)):
    check("overrun-is-usual." + where, path, part, sentences, USUAL,
          "With present models a budget overrun approval is the usual case.",
          ["Third rounds and output-token budget overruns require recorded approval.",
           "approval to exceed twice the phase budget.",
           "With present models a budget overrun approval is unusual."])
FIXED = [w("ledger"), w("repl(?:y|ies)"), w("(?:each|every) (?:of its )?(?:part|line|block)s?|per (?:part|line|block)"),
         w("too high"), w("tokens?"), w("now|once")]
for where, path, part in (("release-notes", NOTES, fixed_notes), ("changelog", LOG, fixed_log)):
    check("counted-once." + where, path, part, points, FIXED,
          "- The token ledger counted a reply once for each of its parts, so tokens were several times too high. "
          "Each reply is now counted once.",
          ["- The token ledger of the earlier wave stayed, so tokens were already counted.",
           "- The ledger counts each reply once."])


def holds(units, need):
    return any(all(re.search(p, u, re.I) for p in need) for u in units)


bad_lines = []
for cid, path, part, split, need, good, bad in CHECKS:
    # the samples are units already, read the way a file is
    def units(sample, split=split):
        return split(sample)
    if not holds(units(good), need):
        bad_lines.append("SELFPROOF %s: the good sample does not pass" % cid)
    for sample in bad:
        if holds(units(sample), need):
            bad_lines.append("SELFPROOF %s: a bad sample passes: %s" % (cid, sample))
for cid, path, pattern, good, bad in GONE:
    if re.search(pattern, fold(good), re.I):
        bad_lines.append("SELFPROOF %s: the harmless sample is flagged" % cid)
    if not re.search(pattern, fold(bad), re.I):
        bad_lines.append("SELFPROOF %s: the old claim is not flagged" % cid)

files = {}


def text(path):
    if path not in files:
        with open("%s/%s" % (root, path), encoding="utf-8") as f:
            files[path] = f.read()
    return files[path]


for cid, path, part, split, need, good, bad in CHECKS:
    section = part(text(path))
    if section is None:
        bad_lines.append("%s: %s: the part the check reads is not there" % (cid, path))
    elif not holds(split(section), need):
        bad_lines.append("%s: %s does not say it, for example: %s" % (cid, path, good.replace("\t", " ")))
for cid, path, pattern, good, bad in GONE:
    if re.search(pattern, fold(text(path)), re.I):
        bad_lines.append("%s: %s still claims that a new wave starts clean" % (cid, path))

# The decisive sentences, word for word. The token checks above also pass on a
# sentence that says the opposite; these do not. Change text and pin together.
PINNED = (
    (OS, "An agent that you stop yourself records no stop; the same can happen when an agent dies."),
    (OS, "Delete its entry under active in .wave/state.json before the closing agent of that phase stops;"),
    (OS, "so a rejected verdict does not stop the next phase by itself."),
    (OS, "and do not dispatch the next phase on a rejected file."),
    (OS, "An approval file stays valid until you remove or rename it, or until a new wave starts: it opens every later round,"),
    (OS, "After the round it covers, remove or rename the file."),
    (OS, "A new worktree starts from a commit and holds no uncommitted or staged files."),
    (R08, "A new worktree starts from a commit and holds no uncommitted or staged files."),
    (OS, "A question to the user may mark one option as recommended and say why."),
    (OS, "With present models, an approval for a budget overrun is the usual case, not an exception."),
    (READ, "With present models, an approval for a budget overrun is the usual case, not an exception."),
    (R11, "which with present models is the usual case, not an exception."),
    (TSV, "if the marker states a pass, a reviewer who rejects the work leaves it out, says so and stops again."),
) + tuple((path, sentence) for path in (NOTES, LOG) for sentence in (
    "An agent that you stop by hand records no stop; the same can happen when an agent dies.",
    "An approval for a rerun, a budget or a bug fix opens every later round of the phase it names until its file is removed or a new wave starts.",
    "A start leaves the phase files of the earlier wave in place, and they satisfy the checks of the new wave.",
    "so expect to approve an overrun in most phases.",
    "Each reply is now counted once.",
))
for path, sentence in PINNED:
    if sentence not in fold(text(path)):
        bad_lines.append("pinned: %s does not hold: %s" % (path, sentence))

print("checks=%d failing=%d" % (len(CHECKS) + len(GONE) + len(PINNED), len(bad_lines)))
for line in bad_lines:
    print("FAIL " + line)
sys.exit(1 if bad_lines else 0)
PY

out="$(python3 -I "$checker" "$WV_REPO_ROOT" 2>&1)" || {
  while IFS= read -r line; do
    case "$line" in 'FAIL '*) fail "${line#FAIL }" ;; esac
  done <<< "$out"
  fail "${out%%$'\n'*}"
}

printf 'RAN docs-040 %s decision=%s\n' "$name" "$([ "$rc" = 0 ] && echo allow || echo deny)" >> "$log"
exit $rc
