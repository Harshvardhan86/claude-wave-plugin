# Lessons: a catalogue, a brief line and a project lessons file

Status: describes the release that first ships the catalogue, called "this release" below. Statements about the plugin before it refer to commit `27cdb0d`.

The *release rows* are `CIP`, `EDGE`, `PROD-WALK` and `FTU-WALK`, together with what is planned beside them: the row `PTEET` with its fix row, the archiving of all reports of an earlier wave, the six-line cleanup report and the external-services item of the checkpoint. They belong to a later release and are not part of this one. Part 11 lists what changes when they arrive. For that reason texts refer to the new section of reference 03 by its title, "Lessons", and not by its number.

"Reference 03" means `framework/references/03-wave-pipeline.md`; other references are named the same way. "The orchestrator skill" means `skills/wave-orchestrator/SKILL.md`. "The contract table" means the `row(...)` table in `tests/lib/contracts031.py`. Token figures assume four bytes per token. The *project lessons file* is the file in which a project keeps its own misses. It is not the token ledger `.wave/ledger.jsonl`. The *copy* is the copy of the catalogue in the wave folder, `.wave/lesson-catalogue/`, and the *brief file* is `.wave/lessons-brief.md`; the start of a wave writes both (part 2).

## 1. The idea in ten lines

1. A lesson is a heading with id, weight and trigger, then a `Check:` line, then a `Why:` line.
2. Lessons sit in 50 topic files of at most 60 entries. The headings are the index, so there is no second copy that could drift.
3. Every row of `hooks/phases.tsv` has one topic, except two rows that need none. Twenty-three more topics each belong to a kind of work and are chosen by a yes-or-no question. Twelve belong to the orchestrator.
4. The start of a wave copies the catalogue into the wave folder, and agents read that copy. The dispatch brief delivers the lessons: fixed lines name the exact files and every duty that goes with them, so an agent needs nothing else to look a lesson up, hand it on or record a miss.
5. In a demo wave the phase skill names the topic as a fallback. In a full wave the phase entry in reference 03 only reminds the orchestrator, which is the one that reads it. Something stands behind the brief line there only where the brief names a phase skill (4.1).
6. The first agent of a phase searches the headings, reads only the entries that match, and returns a short `LESSONS` block, which the closing agent copies into the phase's file. Later roles read the ids named there, and the reviewer checks the applied ones.
7. A project keeps its own misses in one project lessons file in the same format. Every phase that looks up lessons searches it too.
8. The bug-fix reviewer records a miss while its cause is known. The orchestrator accounts for the remaining misses before cleanup.
9. Tests pin the format, ids, sizes, topic map, pointers and wording. An allow-list of words shows every word not seen before.
10. Three scripts change: the start script makes the copy and archives what belonged to the earlier wave, the paste gate skips it, and the scorecard reports blocks and misses. A fourth script is new and writes the file of the checkpoint command (4.4). No rule, table column or state field changes. Nothing forces an agent to look; part 10 says how to tell when that is no longer good enough.

## 2. File layout

### New files

| File | Purpose | Limit |
|---|---|---|
| `framework/lessons/topics/<topic>.md` (50) | The entries. The only place where a lesson is written | 60 entries, 33,000 bytes |
| `framework/lessons/topics.tsv` | The map: topic, kind, phases, question | 50 topic rows and one `exempt` row, 8,000 bytes |
| `framework/lessons/retired.tsv` | The next free id, and every retired id with what replaced it | one line per id |
| `framework/lessons/project-lessons-template.md` | An empty project lessons file. Its header explains the format and the upkeep rules, because it is the text a writer has in hand | 2,500 bytes |
| `framework/lessons/README.md` | For people who add, change or retire a lesson. No agent needs it during a wave | 6,000 bytes |
| `framework/lessons/check.py` | One checker for the catalogue, for the texts that point at it and for a project lessons file, used by the tests and the scorecard and available to projects. It only reads; `words --write` alone rewrites the word list | about 1,800 lines, Python 3.8 or later, standard library only |
| `scripts/wave-checkpoint.sh` | Writes the file of the checkpoint command (4.4) | about 7,400 bytes |
| `tests/generated/lesson-words.txt` | Every word the catalogue uses (part 6). It is generated, so it stands outside `tests/golden/`, which holds independent data | about 33,000 bytes |
| Twenty-three cases under `tests/cases/`, their helper `tests/lib/lessons.sh` and the self-check of that helper | Part 6 | - |

At about 1,400 entries of about 400 bytes the catalogue is about 570 KB. The ceiling is 2,400 entries. No agent loads the folder.

The folder stands beside `framework/references/`, not inside it, so the README's count of 12 reference documents stays true. `check.py` is not under `scripts/`, because it is not part of the engine and no hook calls it. During a wave only the scorecard runs it, and only when Python is available.

The checker has one mode for each kind of check. `format`, `ids`, `topics`, `size`, `words` and `hygiene` check the catalogue. `pointers` and `block` check the texts that lead to it. `all` runs these eight. `project <file>` checks a project lessons file, and `near <topic>` lists the closest pairs of a topic. Each fault is one line with its code, file and line number, and the last line is `RESULT` with the counts. The exit code is 0 without a fault and 1 otherwise. A file that cannot be read is a fault, never an empty result.

### Changed files

| File | Change | Added bytes, about |
|---|---|---|
| Reference 03 | A `Lessons:` pointer in each phase entry, with the sentence for the brief where 4.1 lists one; two sentences in section 3.4; one sentence in the deferral check; the new section "Lessons" | 15,100 |
| The orchestrator skill | New section "Lessons"; one sentence each in rule 1, in rule 5, in the deferral check, in "Ledger and scorecard" and in "When auto-compact looms" | 7,200 |
| Six phase skills | One paragraph each, and one more in `ac-writer` and in `teet-verify` | 1,000 to 1,200 each; 1,500 in `ac-writer`, 2,200 in `teet-verify` |
| `commands/wave-start.md` | One item in Step 2; the rule for the next wave id; the one form in which the scripts are called, and what to do with a line on standard error; one sentence below the context lines; the `solo` paragraph gains ten sentences | 2,300 |
| `commands/wave-checkpoint.md` | One item (4.4); `scripts/wave-checkpoint.sh` writes the file, and the session fills in the rest | 1,200 |
| Reference 02, the team table and sections 2.3 to 2.6 | The Bug Fix Team has three members; its reviewer records the miss; the dashboard sample and the checkpoint schema count misses; the deferral check leaves out the lessons files; cleanup keeps the project lessons file and the copy | 450 |
| Reference 01 section 1.4, reference 06, reference 12 | The fourth member of the Bug Fix Team is removed; reference 12, section 12.3, gains the two sentences of section 3.4 | 150 |
| Reference 07, reference 09, `framework/SKILL.md` | One line each | 600 |
| Reference 08, section 8.4 | Two lines on the project lessons file of a wave worktree | 400 |
| Reference 11 | The paste gate does not search the copy; the scorecard has a Lessons section; the approvals, the token ledger and the state of an earlier wave go to the archive when a new wave starts; a start ignores three signals; how the checkpoint command saves its file | 1,200 |
| `README.md`, `CONTRIBUTING.md`, `CHANGELOG.md` | What the catalogue is, that a wave keeps a copy of it, how to propose a lesson, Python as an optional prerequisite, the Lessons section of the scorecard, the release entry (part 7, "Commits") | 3,800 without the release entry |
| `tests/lib/contracts031.py` | Rows, two new headings and checks over all guidance files at once (part 6, case 8) | 58,000 |
| `scripts/wave-init.sh`, which also archives what belonged to the earlier wave (below) | One function: the copy, the brief file, the archive of saved blocks (below) | 14,000, with its helpers; 30,000 for the whole script |
| `scripts/hooks/pre-agent.sh` | The paste gate skips the copy (part 7) | 900 |
| `scripts/wave-scorecard.sh` | One section (part 7) and the header comment that lists the sections | 13,200 |
| `tests/e2e.sh` | Two more checks in scenario f and one new scenario (part 6) | - |
| The drivers in `tests/tools/` (`mutants-*.sh`) | The one for the lifecycle scripts, which runs cases of `wave-init.sh`, also copies `framework/` into its working copy and gains five faults; the one for `pre-agent.sh` gains two | 3,500 |

The new section of reference 03 has the heading "3.5 Lessons".

### What the start of a wave writes

A host may refuse an agent a read outside the project folder, so the start script copies the catalogue into the wave folder. No agent reads the installed catalogue during a wave. `scripts/wave-init.sh`, which the start command runs without a permission decision when it is called in the one form that command gives (4.4), does the work in full, demo and solo mode:

| Path | What the script does |
|---|---|
| `.wave/lesson-catalogue/` | Holds `topics/*.md`, `topics.tsv`, `retired.tsv` and `project-lessons-template.md`, unchanged, and a file `COPY`. Replaced as a whole at every start |
| `.wave/lessons-brief.md` | Written anew with four lines |
| `.wave/archive/<previous start>-lessons.md` | Takes the saved blocks of the last wave, `.wave/reports/*-lessons.md`, joined into one file, each under a line `## <file name>`. They are then removed from `reports/`. A block that cannot be read stays there, and all of them stay when `reports/` is a link. Without an earlier state, or with a start time that cannot be used in a file name, the name is `unknown-<time>-lessons.md` |
| `.wave/lessons.md` | An existing project lessons file is never changed. In a linked worktree without one, the script copies in that of the main work tree, unless the wave uses `docs/wave-lessons.md` (part 5) |

`COPY` holds exactly this text:

```text
Copied from the plugin by wave-init.sh. This folder is replaced at every wave start. Write your own lessons to the project lessons file, never here.
```

`.wave/lessons-brief.md` holds for each line a key, a colon, a space and a value that runs to the end of the line:

```text
wave: <id>
topics: <absolute path of .wave/lesson-catalogue/topics/>
project lessons: <absolute path>
template: <absolute path of the copied project-lessons-template.md>
```

Without a copy the second line is `topics: none (no catalogue found)`, `topics: none (the installed catalogue is incomplete)` or `topics: none (the copy failed)`, and the last is `template: none`. The file does not say whether the project lessons file exists, so it cannot go stale. It does not hold the subjects either: the orchestrator chooses them, and once `[AC]` has written its block they stand in `.wave/ac.md`.

- **The folder is replaced only if it is a real folder that holds `COPY`.** Anything else at that path, such as a folder without `COPY`, a file or a link, is first moved to `.wave/archive/<time>-lesson-catalogue`, with one line on standard error. A link is moved, never followed. A folder that cannot be entered stays as it is, because nobody can tell whose it is.
- **No half-written copy.** The copy is made in a new folder below `.wave/`, made writable for the user, and then swapped in. A read-only installation or a stopped run therefore does no harm; the next start removes the folder that a stopped one left.
- **A lesson never stops a wave.** If the installed catalogue is missing or the copy fails, no `.wave/lesson-catalogue/` is left except one that cannot be entered, moved or removed, one line goes to standard error, and the exit code of the start does not change.
- **A refused start leaves the lessons and the earlier wave as they were.** The function runs after the new state is in place and before the lock is released, and every refusal of the script comes earlier.
- **A new wave gets its own approvals, token ledger and state.** Before the new state is built, the script moves what belonged to the earlier wave to `.wave/archive/`: the approval files except `scope.md` to `<previous start>-approvals/`, the token ledger to `<previous start>-ledger.jsonl` and the state to `<previous start>-state.json`. Ledger lines that still wait in `.wave/ledger.pending/` are moved too and joined to the archived ledger once the new state is installed. This is one step. If a part cannot be moved, or a later step fails before the new state is installed, the parts already moved go back, and the start is refused with the path and what to do about it. So no approval and no token count of an earlier wave is taken for the new one. The phase files, such as `ac.md`, stay in place. An agent of the earlier wave with no stop recorded (still running, stopped by hand, or died) is named by the start, and what it reports afterwards is counted in the new wave.
- **A start is not stopped part way.** From the moment it holds the wave lock to its end, the script ignores TERM, INT and HUP. The price: these signals do not end a start that hangs there either, and after a KILL nothing is put back. If the state had not been moved yet, the next start names the part that is already in the archive, also when it refuses because the wave is active; a start that goes ahead completes it under the same name, or takes a second name where a file stands in the way.
- **What is passed over is named.** One line on standard error names a `docs/wave-lessons.md` that is not used because its first line is another one, a project lessons path that is not a regular file or cannot be read, a `.wave/lessons.md` that cannot be written, a link there to a file that does not exist yet, a project lessons file of the main work tree that could not be looked for or copied, and a saved block that stays in `reports/`. The start goes on.
- `check.py` and the README of the folder are not copied. No agent runs the checker, and no script file is put into a user's tree.
- Standard output, the fields of the state and the programs that the script needs stay as they are.

### The topics

| Kind | Topics |
|---|---|
| `phase` (15) | `benefit` (UIA, BEN, BEN-CLOSE), `criteria` (AC, ACB), `design` (DR), `red-tests` (TDE-RED), `implementation` (TDE-GREEN), `bug-scan` (BC), `silent-scan` (ES, SEA, BSEA), `dependency-scan` (DS), `fix-rounds` (every `BF-*` row), `alignment` (OA), `e2e-design` (TEET-TC, BTEET), `e2e-run` (TEET, BTEET-X), `version-commit` (VB, COMMIT), `cleanup` (CL), `checkpoint` (CCP) |
| `subject` (23) | `real-data`, `design-interface`, `test-fixtures`, `test-isolation`, `interface-check`, `user-guide`, `writing`, `ui-layout`, `ui-state`, `ui-forms`, `data-model`, `data-sync`, `integration`, `validation-rules`, `build`, `packaging`, `infrastructure`, `shell`, `processes`, `machine-load`, `ci-parity`, `deploy`, `live-walk` |
| `orchestrator` (12) | `dispatch`, `briefs`, `parallel-work`, `recovery`, `evidence` (what a result proves, claims, proof), `gates` (gate runs, instruments, false red and false green), `waiting` (long runs, monitoring, liveness), `questions`, `reports`, `release-planning`, `miss-capture`, `hand-off` |
| `exempt` | CR (one external tool call), AD (a display redraw). A dispatch that reproduces a reported defect under the tag `P:AD` is real work and gets the project lessons file (4.1) |

This covers 31 rows: 29 with a topic, two exempt. `ci-parity`, `deploy` and `live-walk` are `subject` topics with these questions:

| Topic | Question |
|---|---|
| `ci-parity` | Will this wave push commits to a remote that runs automated checks or a deploy? |
| `deploy` | Will this wave's result be deployed to a running environment that people or other systems use? |
| `live-walk` | Will somebody check the running release after a deploy? |

These three do not compete for the three subject places of a wave, because the answer to the first question is yes for most waves. The `Subjects:` line names at most three of the other twenty. The orchestrator answers the three questions itself, just before the step they ask about. The paragraph "Pushing, deploying, checking" in the new section of reference 03 says so (4.1).

Agents do not read that paragraph, so three texts tell their reader to leave out `ci-parity`, `deploy` and `live-walk`: the sentence for the first `[AC]` dispatch (4.1), the one in `ac-writer` (4.3) and the choice of subjects in the orchestrator skill (4.2).

**Size.** The catalogue has about 1,400 entries in 50 topics. Each topic holds at most 55 entries and at most 10 `must`, so no topic is over a limit. A file may hold 60 entries, which leaves at least five free places in each for later additions, and the total is well under the ceiling of 2,400. When a topic is full, its entries are ranked (part 8).

## 3. Formats

### Entry

```text
### L-<4 digits> <must|should> <trigger>
- Check: <what to do or verify>
- Why: <what goes wrong without it>
```

| Part | Rule |
|---|---|
| id | Names no topic, so an entry can move and keep it. Never reused |
| weight | `must`: neglect is costly **and** hard to notice. At most 10 per topic. Everything else is `should` |
| trigger | At most 100 characters. Starts with When, Before, After, While or If. Names something the reader can see **before** the mistake |
| Check | At most 240 characters, one or two sentences. Another person can tell whether it was done |
| Why | At most 160 characters, one sentence, no digits. A general effect, never an event |
| all | ASCII only, one line per field, one blank line between entries |

The limits agree with each other: an entry at every limit is 538 bytes, 60 of them are 32,280, and the file header fits in the rest of the 33,000.

**One home per lesson:** the topic of the earliest phase that can act on it.

Three examples, with sample ids.

From `test-fixtures`:

```text
### L-0231 must When test fixtures always contain settings or reference data that are optional
- Check: Count the rows of each optional table in a real installation. Where the count can be zero, add a test that runs with none.
- Why: Tests pass on a setup that no real installation has, and the first real use fails.
```

From `data-sync`:

```text
### L-0894 must When an incremental copy selects its records by creation time
- Check: Select by modification time with an overlap, schedule a full comparison, and test a record that changes after its first copy.
- Why: Later changes to records already copied never arrive, and nothing reports it.
```

From `waiting`:

```text
### L-1093 must Before you put a time limit around a client that drives a remote job
- Check: Test with a short trial job whether it survives the expiry of the local limit. If it does not, start the job detached, limit only the local wait and poll its status by run id.
- Why: Stopping a local client can also cancel the remote job, and its result is lost.
```

### Index

The index is the result of one search for lines that start with `### `. Entries are read with one more search, for example `^### (L-0231|L-0894) ` with two lines after each hit. Both work with a search tool and with plain `grep`.

There is no index file. It would need a generator, a committed second copy and a case that compares the two. Its one benefit is that a careless read of the whole file costs less. The 60-entry limit bounds that mistake instead: about 4,400 tokens for a file of 45 entries, 5,900 for a full one, 8,250 at most.

The heading carries no short title of the check. A title would add a second wording of the check to maintain, and opening a doubtful entry costs only about 100 tokens.

Each topic file starts with a title, a question and a note on how to search it, so that it explains itself to an agent that opens it directly:

```text
# data-sync
Question: Does the wave import, copy, cache, queue, resend or reconcile records or messages between stores or systems?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.
```

In a phase topic the second line names its rows instead, for example `Question: none; phase topic of TDE-RED`. The codes are those of the map.

A topic without entries carries the line `No entries yet.` instead. A file with neither entries nor that line fails the tests.

### Map

`framework/lessons/topics.tsv`:

```text
topic	kind	phases	question
red-tests	phase	TDE-RED	-
data-sync	subject	-	Does the wave import, copy, cache, queue, resend or reconcile records or messages between stores or systems?
recovery	orchestrator	-	Has an agent, a run or the computer stopped, stalled or been restarted?
evidence	orchestrator	-	Are you about to accept, repeat or report a result, a number or a claim, or to start a run that must prove one?
gates	orchestrator	-	Are you about to start, judge, cite or repair a test run, a gate, a guard or another check?
waiting	orchestrator	-	Will something keep running after this step, so that someone must wait for it or watch it?
-	exempt	CR,AD	-
```

### Retired ids

The first line of `retired.tsv` is `next` and the next free id. Every other line has three columns: id, release and `became`. `became` is `row:<code>`, `rule:<id>`, `lesson:<id>`, `text:<file>` or `dropped`. A `lesson:` target may be retired later; the chain must end in something that exists or in `dropped`. An agent that does not find an id in the topic files looks into the copy of this file; the brief line says so.

### Reading cost

| Reader | Headings, at most | Expected tokens | All files full, usual line length | Every line at its limit |
|---|---|---|---|---|
| Phase topic, one subject, project lessons file | 170 | 2,800 | 4,900 | 7,300 |
| Phase topic, two subjects, project lessons file (`[AC]`, `[DR]`, `[TDE-RED]`) | 230 | 3,800 | 6,300 | 9,100 |
| Orchestrator, whole wave, about seven topics | 420 | 7,500 | 10,100 | 14,100 |

"Expected" assumes 45 entries per topic, a project lessons file of 10, five catalogue entries read and one of the project's own. A heading costs about 22 tokens. That is the bare line: a shell search over several files prints the whole path before every hit, so the brief line asks for one file at a time or for output without file names. In ordinary use a lookup costs a few thousand tokens; it costs more only when the files are full. The row "Orchestrator, whole wave, about seven topics" does not count `ci-parity`, `deploy` and `live-walk`.

## 4. How each role consults the lessons

### 4.1 Reference 03 (full mode)

In a full wave only the orchestrator reads this file. No dispatched agent is sent to it, and a full-mode agent reads a phase skill only if its brief names one. So **in full mode delivery rests on the brief line**, and the pointer in a phase entry reminds the orchestrator to write it.

A fallback behind the brief line exists in full mode only where the brief names a phase skill, because the skill holds the path (4.3). There is one such case: `[BEN]`, a row of full waves only, when its brief names the skill `benefit-contract`. No shipped text asks for that, so it is not certain.

For every other row of a full wave the brief line is the only way a lesson reaches the agent.

**Pointers.** The last line of every phase entry in section 3.1 names the topic, inside the tree. Where a match has to become something definite, or the row has a duty of its own, the same line says what, and the orchestrator copies those sentences into the brief:

```text
│  Lessons: `red-tests`. Each matching check that a test can express becomes a failing test.
```

| Phase entry | Sentences for the brief |
|---|---|
| `[AC]` | "Turn each matching check into a criterion or a negative case. Cover each case on the `Siblings:` line of a matching project entry, or write why it does not apply." The brief of the first dispatch adds: "Answer the questions in <absolute path of `.wave/lesson-catalogue/topics.tsv`> and return `Subjects: <topic>, ...` with your block, at most three. Leave out `ci-parity`, `deploy` and `live-walk`. If more than three answers are yes, take the three whose topic files have the most entry headings (lines that start with `### `) that match the goal." |
| `[ACB]` | "Cover each case on the `Siblings:` line of a matching project entry, or write why it does not apply." |
| `[DR]` | "Change the design to meet a matching check, or put it under set-aside with the reason. Write an OPEN item only when the choice belongs to the user. Cover each case on the `Siblings:` line of a matching project entry, or write why it does not apply." |
| `[TDE-RED]` | "Each matching check that a test can express becomes a failing test." |
| `[TDE-GREEN]` | "Apply the matching checks before you write code." |
| `[TEET]` | "Add the matching checks to the walk." |
| `[BEN]` | "Use the matching checks in the census." |
| `[COMMIT]` | "Include `docs/wave-lessons.md` when the project uses it. An entry added after the last passing test run is a change for 'Commit only what passed'." |
| `[CCP]` | "Name the project lessons file, and say so if it is shared and has uncommitted entries." |

The skills in 4.3 carry the same sentences for demo waves, so both homes share one wording. Only the subjects are handed over differently, because in a demo wave one agent does the whole phase.

`[CR]` and `[AD]` say ``Lessons: none``.

**Section 3.4**, and section 12.3 of reference 12, which holds the second table of tools: two sentences below the table. Some rows list only a shell today, and some list nothing that writes:

> Every dispatch whose brief has a `Lessons` line also gets Read and Grep. If that line names a file to write, it also gets Write.

**New section**, exact text:

> ## 3.5 Lessons
>
> `framework/lessons/topics/` holds the lessons, one file per topic; `wave-init.sh` copies them to `.wave/lesson-catalogue/` when a wave starts, and agents read the copy. The `Lessons:` line of a phase entry names the topic of that phase and, where it matters, what a matching check becomes. No agent reads the whole folder.
>
> **The brief carries the lookup.** No dispatched agent reads this file, so what the brief leaves out does not happen. Every duty of an agent therefore has a fixed line. Put the lines into the prompt, not into the description, with absolute paths and the wave id filled in. Square brackets mark a part that is left out where it does not apply.
>
> ```text
> Lessons, first reader: search <topic file> [<topic file>] [<topic file>] <project lessons file> for lines that start with "### ", one file per search or with the file-name prefix switched off, so that every hit starts with "### ". Read only the entries whose trigger matches this work, must first: at most 8 from the catalogue, and every matching entry of the project lessons file. If <project lessons file> does not exist, go on without it; do not create it. <Sentences of the phase entry.> Return `LESSONS: wave=<id> topics=<names> applied=<ids> set-aside=<ids> unread=<n>`[, then one line `<id>: <at most ten words>` for each applied entry and each matching must entry you set aside]. Write `none` for an empty list. `unread` counts matching entries beyond the 8. A criterion, a gate, an invariant or a decision of the user wins over a lesson: report the conflict. Keep your whole message within 2,000 characters[; longer reasons go into <saved block file>].
> Lessons, later role: read entries <applied ids>[, and <set-aside ids>, which were set aside,] in <topics folder> and <project lessons file>; give that folder as the path of your search. If <project lessons file> does not exist, go on without it; do not create it. If an `L-` id has no entry in <topics folder>, look the id up in the file `retired.tsv`, which stands next to that folder. If the last column of its line there says `lesson:<id>`, read that entry instead, and follow further retired ids the same way; any other target needs no check from you: name the id and the target in your report. Check the work against each applied entry. A set-aside entry is not a defect; name it only if you find that it applies.
> Lessons, closing agent: copy every block whose first line says `wave=<id>` from <saved block file, or your own block> into <phase file>[, above its verdict line][, and write `Subjects: <names>` as the last line of that file]. Report any block with another wave id and do not copy it.[ You review this phase, so open the saved block only after your review.]
> Lessons, recorder: after your review, give every miss of this phase one answer and write it down yourself; no later agent does it for you. A miss is a confirmed defect that this wave's own failing-first tests did not catch. The answers are a new entry or an extended entry in <project lessons file>, `covered by <L-id>` with one line under "Covered by the catalogue" in that file, or `single` with a reason. First search that file, <topic file of the phase that found the defect> and <subject topic files>. The header of <template path> holds the format and the rules. Describe the kind of defect, not the one case. Write `MISSES: total=<n> new=<n> known=<n> covered=<n> single=<n>` into <phase file>: known counts extended entries, and the last four add up to the first. Write each `single` answer with its reason into <phase file>.
> Lessons, cleanup: write down the answers listed here, which no other agent has written: <each miss with its answer>. The new, extended and covered answers go into <project lessons file>, and each `single` answer with its reason goes into <path of .wave/cl.md>. The header of <template path> holds the format and the rules. Write <path of .wave/cl.md> anew; its first line is `CLEANUP wave=<id>`. End that file with one line for these answers, `MISSES: total=<n> new=<n> known=<n> covered=<n> single=<n>`: known counts extended entries, and the last four add up to the first. Never remove <project lessons file> or `.wave/lesson-catalogue/`.
> ```
>
> **Who gets which.** Every dispatch gets the first or the second line, except `[CR]` and an `[AD]` dispatch that only redraws the dashboard or takes counts. The first dispatch of a phase gets the first line, whatever its role. Agents that start a phase in parallel each get the phase topic and one subject topic, each a different one, also in `[AC]`, `[DR]` and `[TDE-RED]`, without the bracket for longer reasons. Every other role gets the second line, with the applied and the set-aside ids from the block. The agent that closes the phase gets the third line as well, if the row has a file: the reviewer if the row has one, otherwise the lead, otherwise the executor. In a row with one role that is the first reader, and it copies its own block; a phase file then holds one block for each agent that worked in parallel. The reviewer of each `[BF-*]` row also gets the fourth line, and the executor of `[CL]` the fifth. A dispatch that reproduces a reported defect gets the first line with the project lessons file only.
>
> **The LESSONS block.** The first reader returns it with its report:
>
> ```text
> LESSONS: wave=<id> topics=<names> applied=<ids> set-aside=<ids> unread=<n>
> <id>: <what was done, or why it does not apply, in at most ten words>
> ```
>
> Every applied entry and every matching `must` entry that was set aside gets its own line. `unread` counts matching entries beyond the limit of 8. The version bump, the commit, `[CL]`, `[CCP]` and a dispatch that reproduces a defect return the first line only.
>
> **The return stays short.** Report and block together keep within the 2,000 characters that `W-LONG-RETURN` allows. An agent that can write to the saved block file puts longer reasons there. If that rule stopped an agent and its shortened return has no block, search `.wave/reports/<PHASE>-<ROLE>-<agent_id>.md` for `LESSONS:`.
>
> **From the block to the file.** Save the returned block as `.wave/reports/<PHASE>-lessons.md`, above any longer reasons that are already there. Blocks of agents that started in parallel stand one after the other in that file, each with its own first line. The block of a later agent that got the first line for a third subject is added the same way. When a phase runs again and its file is written anew, the closing agent of that round copies the saved block again. Later roles get the ids of all blocks. The first line of the file carries the wave id, and a block with another wave id is never copied or counted. Pass the ids on without the reasons. The closing agent copies the block into the phase's file. If it is also the reviewer, it opens the saved block only after its review, because it judges the work and not the reasons for it. `[CL]` writes its line into `.wave/cl.md`. The version bump, the commit and a dispatch that reproduces a defect have no file, so they leave the line in their return, and nothing is saved for them. No hook checks the LESSONS block. Where the row has a reviewer, the reviewer confirms each applied entry in the work. A set-aside entry is not a defect.
>
> **A lesson is advice.** A criterion, a gate, an invariant or a decision of the user wins over it. Report the conflict.
>
> **Subject topics.** The brief of the first `[AC]` agent names `.wave/lesson-catalogue/topics.tsv` by its absolute path. That agent answers its questions and returns `Subjects: <topic>, ...` with its block, at most three. The closing agent makes it the last line of `.wave/ac.md`. A name that is not in the map is ignored and reported. If that map does not exist, the line is left out. If no answer is yes, the line reads `Subjects: none`, which is not reported, and the first readers search the phase topic only. The first readers of `[AC]`, `[DR]` and `[TDE-RED]` search two of the subjects. If there are three, one later agent of the phase gets the first line as well, with the third subject as its only topic. If the phase has no later agent, the third subject is not searched in that phase. Every other first reader searches one. When the wave has more subjects than a first reader searches, name those whose questions in `topics.tsv` fit the work of its dispatch best, in a `[BF-*]` row the defect; if two fit equally well, take the one that stands higher in `topics.tsv`.
>
> **Pushing, deploying, checking.** `ci-parity`, `deploy` and `live-walk` never stand on the `Subjects:` line. When this wave is about to push, to deploy or to check a running release, put the matching topic into the first line for the agent that does it, or search it yourself if no agent does.
>
> **The project lessons file** holds this project's own misses. It is `docs/wave-lessons.md` of the folder the wave runs in if its first line is `# Project lessons`, otherwise `.wave/lessons.md` of the wave's own folder. `wave-init.sh` decides this and writes the path to the third line of `.wave/lessons-brief.md`. The brief always gives the path. If the project lessons file does not exist when a miss is recorded, create it from the template named in `.wave/lessons-brief.md`. With `template: none`, create it with the first line `# Project lessons` and the second line `Next id: P-0001`. A brief that then asks for an entry also gives its form, because there is no header to read: a heading `### P-<4 digits> <must|should> <trigger>` and the five lines `- Check:`, `- Why:`, `- Siblings:`, `- Seen:` and `- Guard:`, in this order. An empty file counts as one that does not exist. The third line of `.wave/lessons-brief.md` gives the path of the project lessons file and the fourth line the template, whatever wave that file names. If there is no `.wave/lessons-brief.md`, the project lessons file is `.wave/lessons.md` and `template: none` applies. Where the fourth or the fifth line names <project lessons file>, give the path of the third line of the brief file, followed by `(if it does not exist, create it from <template path>)` with the path of the fourth line; if that line says `none`, by `(if it does not exist, create it with the lines "# Project lessons" and "Next id: P-0001")`. In every other line give the path alone. The template is `.wave/lesson-catalogue/project-lessons-template.md`, and its header holds the format and the upkeep rules. An entry that matches always counts, beyond the limit of 8. `[AC]`, `[ACB]` and `[DR]` cover each case on its `Siblings:` line or write why it does not apply; the sentences of their phase entries say so. The deferral check leaves out `.wave/lesson-catalogue/`, `.wave/lessons.md`, `.wave/lessons-brief.md`, `.wave/reports/*-lessons.md` and `.wave/archive/*-lessons.md`.
>
> **A shared file is part of the wave.** `[COMMIT]` includes `docs/wave-lessons.md` when the project uses it; the sentence of its phase entry says so. An entry added after the last passing test run is a change for "Commit only what passed". Entries added at `[CL]` are committed first in the next wave.
>
> **Record a miss.** A miss is a confirmed defect that the wave's own failing-first tests did not catch. The reviewer of each `[BF-*]` row gives every miss one answer: a new entry in the project lessons file, an extended entry, `covered by <L-id>` when a catalogue lesson already says it, with one line under "Covered by the catalogue" in that file, or `single` with a reason. The fourth line tells it so, and names the topics to search first: the topic of the phase that found the defect, and the wave's subject topics. `covered` and `new` are relative to those topics. An entry describes the kind of defect, not the one case. `.wave/bf-<X>.md` then carries `MISSES: total=<n> new=<n> known=<n> covered=<n> single=<n>`. `new` counts new entries and `known` counts extended ones. The last four add up to the first.
>
> **Account for the rest.** Before you dispatch `[CL]`, list every miss that no bug-fix file counts, such as a defect the user reported, and give each its answer. The list goes into the fifth line. The reviewer of a bug-fix row writes down the misses of its row itself, so the list for `[CL]` holds only the misses that no `.wave/bf-*.md` file counts. The executor writes the entries and adds one `MISSES:` line for them at the end of `.wave/cl.md`, whose first line is `CLEANUP wave=<id>`.

The five lines are templates of about 960, 720, 360, 830 and 640 characters. The most that one agent gets is three of them: the second, third and fourth for the reviewer of a bug-fix row, the first, third and fifth for `[CL]`, or the first, second and third for a later agent that gets the first line for a third subject as well and closes the phase. That is about 2,700 characters once the paths are filled in, and for `[CL]` the list of misses comes on top. It is far below the 8,000 characters at which `W-PROMPT` warns.

**The deferral check** stands in three places: the orchestrator skill, section 2.4 of reference 02 and the `[CCP]` entry of reference 03. The copy holds the word "later" many times, so each of the three gains the same sentence:

> Leave out `.wave/lesson-catalogue/`, `.wave/lessons.md`, `.wave/lessons-brief.md`, `.wave/reports/*-lessons.md` and `.wave/archive/*-lessons.md`.

None of the lines `LESSONS:`, `L-…:`, `P-…:`, `MISSES:`, `Subjects:` or `CLEANUP` matches a marker in `hooks/phases.tsv`, so no gate can be passed or broken by them. This holds for the 26 marker patterns of `27cdb0d`, and case 9 in part 6 tests it against the table in the repository. One gate reads lines of a report instead of a marker: `W-DR-OPEN` counts the `OPEN:` lines of `.wave/dr.md`. The `[DR]` sentence above keeps lessons out of it unless the choice belongs to the user.

### 4.2 The orchestrator skill (full and demo)

New section after "Guidance for every wave", exact text:

> ## Lessons
>
> **At the start.** `scripts/wave-init.sh` prepares the lessons when the wave starts: it copies the catalogue to `.wave/lesson-catalogue/`, archives the saved blocks of the last wave and writes `.wave/lessons-brief.md` with four lines, `wave: <id>`, `topics: <absolute path of .wave/lesson-catalogue/topics/>`, `project lessons: <absolute path>` and `template: <absolute path>`. Read that file whenever you start or resume. If it is missing or names another wave, tell the user once that lessons start with the next wave, and go on without them; in a brief, name only the project lessons file then. If the line says `topics: none (<reason>)`, tell the user the reason: the lessons come back when the plugin folder is complete and readable. Go on without them then too, and name only the project lessons file. The third line of `.wave/lessons-brief.md` gives the path of the project lessons file and the fourth line the template, whatever wave that file names. If there is no `.wave/lessons-brief.md`, the project lessons file is `.wave/lessons.md` and `template: none` applies. Never start a running wave again for this: that would discard the record of its finished phases. Never read the installed catalogue during a wave: agents may not be allowed to. Choose at most three subjects by the questions in `.wave/lesson-catalogue/topics.tsv`; leave out `ci-parity`, `deploy` and `live-walk`; if more than three answers are yes, take the three whose topic files have the most entry headings (lines that start with `### `) that match the goal. Replace them with the `Subjects:` line of `.wave/ac.md` once the `LESSONS` block in that file says `wave=<id>` of this wave. If `docs/wave-lessons.md` has uncommitted entries, have them committed before the wave goes on; never stash them.
>
> **In every brief.** Put the matching line into the prompt, with the paths from `.wave/lessons-brief.md` and the wave id:
>
> ```text
> Lessons, first reader: search <topic file> [<topic file>] [<topic file>] <project lessons file> for lines that start with "### ", one file per search or with the file-name prefix switched off, so that every hit starts with "### ". Read only the entries whose trigger matches this work, must first: at most 8 from the catalogue, and every matching entry of the project lessons file. If <project lessons file> does not exist, go on without it; do not create it. <Sentences of the phase entry.> Return `LESSONS: wave=<id> topics=<names> applied=<ids> set-aside=<ids> unread=<n>`[, then one line `<id>: <at most ten words>` for each applied entry and each matching must entry you set aside]. Write `none` for an empty list. `unread` counts matching entries beyond the 8. A criterion, a gate, an invariant or a decision of the user wins over a lesson: report the conflict. Keep your whole message within 2,000 characters[; longer reasons go into <saved block file>].
> Lessons, later role: read entries <applied ids>[, and <set-aside ids>, which were set aside,] in <topics folder> and <project lessons file>; give that folder as the path of your search. If <project lessons file> does not exist, go on without it; do not create it. If an `L-` id has no entry in <topics folder>, look the id up in the file `retired.tsv`, which stands next to that folder. If the last column of its line there says `lesson:<id>`, read that entry instead, and follow further retired ids the same way; any other target needs no check from you: name the id and the target in your report. Check the work against each applied entry. A set-aside entry is not a defect; name it only if you find that it applies.
> ```
>
> Square brackets mark a part that is left out where it does not apply. The first dispatch of a phase gets the first line, whatever its role. It names the topic of the phase and one subject, or two subjects for `[AC]`, `[DR]` and `[TDE-RED]`. Agents that start a phase in parallel each get the phase topic and one subject topic, each a different one, also in `[AC]`, `[DR]` and `[TDE-RED]`. When the wave has more subjects than a first reader searches, name those whose questions in `topics.tsv` fit the work of its dispatch best, in a `[BF-*]` row the defect; if two fit equally well, take the one that stands higher in `topics.tsv`. A dispatch that reproduces a reported defect gets it with the project lessons file only. What a match becomes stands in the phase entry; in a demo wave the skill says it, so leave it out. An agent in another worktree cannot resolve a relative path. Name entries by id; never paste them. In a full wave, save each returned block of a row that has a file as `.wave/reports/<PHASE>-lessons.md`; the lines for the closing agent, for the recorder of misses and for `[CL]` are in the section "Lessons" of reference 03. Blocks of agents that started in parallel stand one after the other in that file, each with its own first line. In a demo wave the agent writes the block into its own artifact, so nothing is saved. An agent that writes its artifact again writes the block again. If a phase returns without its LESSONS block, note it for the close; ask only while the agent can still be resumed.
>
> **For yourself.** Search the topic `dispatch` before the first brief of a wave. Search another `orchestrator` topic when its question in `topics.tsv` describes what you are about to do, once per wave each. When this wave is about to push, to deploy or to check a running release, search `ci-parity`, `deploy` or `live-walk` first, or put that topic into the first line for the agent that does it.
>
> **At the close.** Give every miss its answer: a new or extended entry in the project lessons file, `covered by <L-id>` with one line under "Covered by the catalogue" in the project lessons file, or `single` with a reason. The reviewer of a bug-fix row writes down the misses of its row itself, so the list for `[CL]` holds only the misses that no `.wave/bf-*.md` file counts. In a demo wave, put defects the user reported at the visual gate into the brief of `[TEET]`. After a full or demo wave has closed, run `scripts/wave-scorecard.sh` once before the next wave starts: its Lessons section shows which finished rows that write a file have no lessons block, and no hook runs it for you. A wave that is closed by hand keeps its unanswered misses: answer them before the next wave starts.

A full wave reads the rest of the contract in the section "Lessons" of reference 03. A demo wave does not load that file, so the two lines it can need stand here as well, and case 9 keeps the two copies equal.

Nobody moves files by hand: the next start of a wave joins the saved blocks into one archive file (part 2).

In "Rules you enforce in BOTH modes", rule 1 gains: "The `Lessons` line is part of what a phase needs." Rule 5 keeps its wording and gains: "Lessons about this project go into its project lessons file; see Lessons." The paragraph "Ledger and scorecard" names the Lessons section among the contents of the scorecard. One sentence in "When auto-compact looms" says what to do when the session may not call the checkpoint command itself: ask the user to type it.

The current rules allow all of this. `scripts/hooks/pre-read.sh` lets the main session read `.wave/` and does not gate searches. `scripts/hooks/pre-edit.sh` exempts `.wave/`. No rule stops the main session from saving a block there or from running the scorecard.

### 4.3 The phase skills

Each skill gets this paragraph, with its own topic and artifact. Five of the six serve demo waves, where one agent does the whole phase and writes the block itself. `benefit-contract` serves `[BEN]`, which runs only in full waves; its paragraph is a fallback when the brief names the skill (4.1).

> **Lessons.** Follow the `Lessons` line of your brief. If there is none, use the `.wave/` folder that holds `state.json`: search `.wave/lesson-catalogue/topics/<topic>.md` and the project lessons file (its path is on the third line of `.wave/lessons-brief.md`; if there is no `.wave/lessons-brief.md`, it is `.wave/lessons.md`), for lines that start with `### `, and read only the entries whose trigger matches. Read at most 8 catalogue entries, `must` first, and every matching entry of the project lessons file; `unread` is the number of matching catalogue entries beyond 8. If the project lessons file does not exist, go on without it; do not create it. If the topic file does not exist, this wave has no catalogue lessons. <What a match becomes.> Unless you only return text, write the block `LESSONS: wave=<id> topics=<names> applied=<ids> set-aside=<ids> unread=<n>`, with the wave id of `.wave/state.json`, and one line of at most ten words per id in `<artifact>`.

| Skill, section | Topic | Artifact | What a match becomes |
|---|---|---|---|
| `ac-writer`, "Procedure" | `criteria` | `.wave/ac.md` | "Turn each matching check into a criterion or a negative case. Cover each case on the `Siblings:` line of a matching project entry, or write why it does not apply." |
| `design-reviewer`, "Inputs" | `design` | `.wave/dr.md` | "Change the design to meet a matching check, or put it under set-aside with the reason. Write an OPEN item only when the choice belongs to the user. Cover each case on the `Siblings:` line of a matching project entry, or write why it does not apply." |
| `red-tests`, "Inputs" | `red-tests` | `.wave/red.md` | "Each matching check that a test can express becomes a failing test." |
| `green-impl`, "Inputs" | `implementation` | `.wave/green.md` | "Apply the matching checks before you write code." |
| `teet-verify`, "Inputs" | `e2e-run` | `.wave/teet.md` | "Add the matching checks to the walk." |
| `benefit-contract`, "Output" | `benefit` | `.wave/ben.md` | "Use the matching checks in the census." |

`ac-writer` gains one more paragraph, on the subjects of the wave:

> Answer the questions in `.wave/lesson-catalogue/topics.tsv` and end the file with `Subjects: <topic>, ...`, at most three. Leave out `ci-parity`, `deploy` and `live-walk`. If more than three answers are yes, take the three whose topic files have the most entry headings (lines that start with `### `) that match the goal. If that map does not exist, the line is left out. If no answer is yes, the line reads `Subjects: none`.

`teet-verify` gains one more paragraph as well, because demo has no bug-fix or cleanup row. It serves demo waves only:

> In a demo wave, record each miss in the project lessons file. A miss is a confirmed defect that the wave's own failing-first tests did not catch. Give each miss one answer: a new or an extended entry, `covered by <L-id>` when a catalogue lesson already says it, with one line under "Covered by the catalogue" in that file, or `single` with a reason. Write each `single` answer with its reason into `.wave/teet.md`. If the project lessons file does not exist when a miss is recorded, create it from the template named in `.wave/lessons-brief.md`; its header holds the format. With `template: none`, create it with the first line `# Project lessons` and the second line `Next id: P-0001`; each entry has a heading `### P-<4 digits> <must|should> <trigger>` and the five lines `- Check:`, `- Why:`, `- Siblings:`, `- Seen:` and `- Guard:`, in this order. An empty file counts as one that does not exist, and without the brief file `template: none` applies. Describe the kind of defect as far as it is known. Then write `MISSES: total=<n> new=<n> known=<n> covered=<n> single=<n>` in `.wave/teet.md`. `known` counts extended entries, and the last four add up to the first.

### 4.4 The commands

`commands/wave-start.md`, Step 2, one more item to pass:

> - The lessons for this wave: `.wave/lessons-brief.md`

The same file, the rule for the next wave id. A wave that has closed is still in `.wave/state.json` until the next one starts, so the archive alone would give its id a second time:

> Pick `<next-wave-id>` as one past the highest id in `.wave/state.json` and in the archived states (`.wave/archive/*-state.json`), or `1` if there is neither.

The same file, directly below the call of the start script. A host asks for permission when the call has another form than the one that is pre-approved, and without somebody to answer the wave would not start:

> Run it as the whole command of one call, in exactly this form: the script path first, then its arguments. Put nothing in front of it and chain nothing after it (no `;`, `&&`, `|` and no redirect). Only the plain call is pre-approved; any other form asks the user for permission or is refused. The result of the call shows the exit code and what the script printed on standard error. The same holds for `wave-set.sh`.

The pre-approved list also covers both scripts with `bash` in front. The command tells the session not to list or read the plugin folder. It also says what to do when the start succeeds with a remark, for example that no catalogue was found:

> If `wave-init.sh` exits 0 and printed a line on standard error, show that line to the user and go on.

The same file, one sentence below the context lines, which stay as they are:

> Never stash `docs/wave-lessons.md`: if it has uncommitted entries, commit that file first, on its own if the other changes are not ready.

`commands/wave-start.md`, the `solo` paragraph:

> Before the first edit, choose the one or two topics that fit the task from `.wave/lesson-catalogue/topics.tsv`. Search those files and the project lessons file (its path is on the third line of `.wave/lessons-brief.md`; if there is no `.wave/lessons-brief.md`, it is `.wave/lessons.md`) for lines that start with `### `, and read the entries that match. If the project lessons file does not exist, go on without it; create it only when you record a miss. Do each matching check before you report the task as done. A decision of the user or an invariant wins over a lesson: tell the user about the conflict. When you fix a defect that your tests had not caught, add it to the project lessons file before you finish. If it does not exist, create it from the template named in `.wave/lessons-brief.md`; its header holds the format. With `template: none`, create it with the first line `# Project lessons` and the second line `Next id: P-0001`; each entry has a heading `### P-<4 digits> <must|should> <trigger>` and the five lines `- Check:`, `- Why:`, `- Siblings:`, `- Seen:` and `- Guard:`, in this order. An empty file counts as one that does not exist, and without the brief file `template: none` applies. A solo dispatch gets no `Lessons` line.

A solo task writes no `LESSONS` block.

`commands/wave-checkpoint.md`, one more item before "Resume instructions". It is item 5, and "Resume instructions" becomes item 6:

> **Lessons** - the four lines of `.wave/lessons-brief.md`, the subjects chosen so far, every miss that has no answer yet, and the project lessons file if it is shared and has uncommitted entries. Without `.wave/lessons-brief.md`, the project lessons file is `.wave/lessons.md`.

`scripts/wave-checkpoint.sh` writes the file while the command text is rendered, so saving it needs no permission decision. It fills in what the wave folder and the repository can tell: for this item the four lines of the brief file, a shared project lessons file with uncommitted entries, the last `Subjects:` line of `.wave/ac.md`, and the findings files of this wave that do not say `FINDINGS: 0`. The session then replaces each line `(not filled in by the session: <part>)` with what only it knows. A subject or a miss that it cannot tell about is not known, never none.

### 4.5 Who reads what

Every reader works in the copy. In a full wave, "Good" holds when the brief carries the line. Without it the reach is none, except in the one case of 4.1.

| Moment | Reader | Reads | Reach |
|---|---|---|---|
| Wave start, first brief | Orchestrator | The brief file, `dispatch`, the questions of the map | Good |
| Phase start | First dispatch of the phase, whatever its role | Phase topic, one or two subjects, headings of the project lessons file | Good |
| Later in the phase | Executor, reviewer | The ids the orchestrator passes on | Good |
| Design review | First `[DR]` agent | `design`, two subjects, project lessons file with siblings | Good |
| Fix round | First `[BF-*]` agent; the reviewer before it answers `covered` | `fix-rounds`, the subject nearest to the defect, project lessons file; the topic of the phase that found the defect and the subjects | Good |
| A reported defect is reproduced | The reproducing agent | Project lessons file | Good |
| Before a question, a claim, a gate run, a long wait, a restart, a release | Orchestrator | The orchestrator topic for that moment | Fair: the orchestrator must think of it |
| Before a push, a deploy or a check of a running release | Orchestrator, or the agent that does it | `ci-parity`, `deploy`, `live-walk` | Fair: the orchestrator must think of it |
| Close | Orchestrator, `[CL]`, `[CCP]` | `miss-capture`, `cleanup`, `checkpoint` | Good |
| Just before one risky command | Whoever runs it | Nothing new; only what was read earlier | **Weak**: this needs a hook (part 7) |

### 4.6 By mode

| | Full | Demo | Solo |
|---|---|---|---|
| Catalogue it reads | The copy | The copy | The copy |
| Text the agent works from | The brief line | The brief line and the phase skill | Command text |
| Fallback without a brief line | **Only where the brief names a phase skill:** `benefit-contract` for `[BEN]`. None for any other row; the pointer in the phase entry reminds the orchestrator | The path of the copy in the skill | Not needed |
| Misses recorded by | `[BF-*]` reviewer, then `[CL]` | `[TEET]` | The main session |
| Enforced by a hook | No | No | No |

## 5. The project lessons file

**Where.** `.wave/lessons.md` in the wave's own folder by default. It needs no commit, it lies inside the session's folder, and it survives there from wave to wave: the start script never changes an existing one. It belongs to one working copy and is lost if `.wave/` is deleted.

A wave that runs in a linked worktree has its `.wave/` there. If that folder has no `lessons.md`, the main work tree has one and the wave does not use `docs/wave-lessons.md`, the start script copies it in, so the wave begins with the entries recorded so far. The main work tree is the first path of `git worktree list --porcelain`, if that path is a work tree and another folder. When a worktree is deleted, git deletes an ignored file in it without a warning, even without a forced removal. Reference 08, section 8.4, therefore says:

> - Successful merge → carry the project lessons over (last bullet), then delete the worktree and its branch.
> - Before you delete a wave worktree, the orchestrator has the new entries, extended entries and lines under 'Covered by the catalogue' of its project lessons file that the main work tree's file lacks carried into that file; a new entry takes the next free id there, and an extended one replaces its older text; a new wave in a worktree starts with a copy of the main file.

A team that wants to share it moves it to `docs/wave-lessons.md` once. No pattern in `hooks/planning-paths.tsv` matches that name, and `docs/**` is in `hooks/orchestrator-writable.tsv`. The plugin never makes this move, because it would publish the project's misses. A `docs/wave-lessons.md` with a different first line is somebody else's file and is left alone.

**A shared file is judged like any tracked file.**

- The `[BF-*]` reviewers write to it before `[COMMIT]`, so `[COMMIT]` includes it, although that row commits specific files only.
- An entry added after the last passing test run counts as a change for "Commit only what passed", so the commit agent runs the checks again. This design adds no exemption to that rule.
- An entry added at `[CL]` stays uncommitted when the wave ends. The checkpoint says so, and it is committed first in the next wave; the start command and the orchestrator skill both say that it is never stashed (4.2, 4.4).
- Two branches that each add an entry can take the same number. If the entries stand close together, git reports a conflict; if they stand further apart, the merge succeeds and leaves two entries with one id. The entry merged second gets the next free number. Run `check.py project` after such a merge: it reports duplicate ids.

**Format.** The entry of part 3 with `P-` ids and the lines `Siblings`, `Seen` and `Guard`:

```text
# Project lessons
Next id: P-0008

### P-0007 must When a list gains a new status and an older screen filters by status
- Check: Open every screen that filters on the status, with one record in the new status.
- Why: The record is saved but appears on no screen.
- Siblings: exports; scheduled reports; counters on the start page
- Seen: wave 12 SEA; wave 15 TEET
- Guard: test new-status-is-visible

## Covered by the catalogue
- L-0412: wave 9 BC
```

- `Siblings` lists the other places where the same omission can occur. It turns one defect into a class.
- `Seen` lists the waves and phases where it occurred.
- `Guard` names what now catches it by running: a test, a lint rule or a build check. It is `none` until there is one.
- "Covered by the catalogue" records misses for which a public lesson already existed. The lesson was there and did not reach the reader, which is the most useful fact for improving delivery.
- The wording rules of the public catalogue do not apply. This is the project's own text.

**Who writes, and when.**

| Mode | Writer | When |
|---|---|---|
| Full | The reviewer of each `[BF-*]` row | With `.wave/bf-<X>.md`, after the fix is verified |
| Full | The `[CL]` executor, from the orchestrator's list | At cleanup |
| Demo | The closing agent of `[TEET]` | Before its marker |
| Solo | The main session | Before it reports the task as done |

One row runs at a time, so there is one writer at a time and no lock is needed. These agents run without isolation, as section 8.1 of `framework/references/08-worktree-strategy.md` requires for files under `.wave/`. The judgement stays with a reviewer or the orchestrator; the cleanup agent only writes down what it is given. If the file does not exist yet, the writer creates it from the copied `project-lessons-template.md`, or with its first two lines if there is no template. An agent that only looks lessons up never creates it and goes on without it. The texts of part 4 say so to every writer, and the header of the template carries the format and the rules below, because this document is not read during a wave.

**The Bug Fix Team loses its fourth member.** Its Learning Recorder "saves learnings globally" but names no file, and `hooks/roles.tsv` has no such role. The reviewer knows the cause, so the reviewer records the miss. The team is Lead, Executor and Reviewer from now on, and every place that names the fourth member changes:

| Place | Change |
|---|---|
| Reference 02, table of the standing teams | "→ Learner" and its model are removed |
| Reference 02, section 2.3, dashboard sample | "Learnings: 3 saved this session" becomes "Misses: 3 recorded this wave" |
| Reference 02, section 2.4, checkpoint schema | `learnings_saved` becomes `misses_recorded` |
| Reference 02, section 2.5, team line, bullet and step 4 | The Learning Recorder and the last "/ Sonnet" of the team line are removed; the reviewer's bullet below is added; step 4 reads "Fix team reviewer (Opus) verifies and records the miss." in place of "Learning recorder saves the pattern" |
| Reference 01, section 1.4 B | The optional third dispatch is removed, and "2-3 dispatches" becomes "2 dispatches" |
| Reference 06, Bug Fix Team | "4 (Lead + Executor + Reviewer + Learner)" becomes "3 (Lead + Executor + Reviewer)", and "Learner: Sonnet" is removed |
| Reference 12, code-review section | "Learner records" is removed; "Reviewer verifies" becomes "Reviewer verifies and records the miss" |
| Reference 09, note on the memory store | Adds that a project's own misses are in the project lessons file |

The new bullet in section 2.5:

> - Reviewer (Opus) also gives the miss one answer and writes it down (section "Lessons" of the pipeline reference): an entry in the project lessons file, a line under "Covered by the catalogue" in that file, or `single` with its reason in the file of the phase. No duplicates: an existing entry is extended first. A learning that helps other projects is also saved in the session's memory store.

Invariant 5 in reference 07 says that every fix is saved globally. It keeps its wording and gains a sub-line that says where a miss and a learning go:

> - *Where:* every miss gets one answer (section "Lessons" of the pipeline reference): an entry in the project lessons file, a line under "Covered by the catalogue" in that file, or `single` with its reason in the file of the phase. A learning that helps other projects is also saved in the session's memory store (reference 09).

The lists that repeat the invariants in `framework/SKILL.md` and `README.md` stay as they are; one sentence below each list gains 'see section "Lessons" of the pipeline reference'. Section 2.6 of reference 02 gains: "Cleanup never removes the project lessons file or `.wave/lesson-catalogue/`."

**Rules that keep it useful.**

- Search before adding. A repeat extends `Seen` and raises the entry to `must`.
- An entry seen twice needs a guard that runs. The text has already failed once.
- A catalogue lesson listed under "Covered" for the second time gets its own `P-` entry in the project's words, because the project lessons file is always searched and most topics are not.
- At most 50 entries. The writer of entry 51 first merges two, or removes one whose guard runs.
- `Siblings` and `Guard` are at most 200 characters each. `Seen` keeps the first and the last four sightings, so it never holds more than five.

**Checking it.** `python3 -I <plugin folder>/framework/lessons/check.py project <file>` reads the file, changes nothing, and reports format errors, a heading that a search for entries would not find, duplicate ids, a wrong next id, a catalogue id that is neither live nor retired, a repeated entry without a guard, a `Siblings` or `Guard` line over 200 characters, a `Seen` line with more than five sightings, and a file with more than 50 entries. When the same work tree also holds a second project lessons file in the other place, it names that file, so that its entries can be moved; a link from one place to the other counts as one file. The scorecard runs it when Python is available and shows its result (part 7); no agent runs it during a wave. There is no script that writes the file. With one writer at a time it would add code that rewrites a user's file without solving a problem that has been seen.

## 6. Tests

All cases follow the shell-case form in `tests/cases/README.md`. Cases 1 to 7, 9, 10 and 12 call `framework/lessons/check.py`; the others do not. Each of those ten runs its check on the real files, and then on scratch copies with one planted fault each, where exactly that fault must be reported. Cases 11 and 13 to 15 run the real scripts from a small stand-in plugin folder in a scratch project, and then changed copies of them, each of which must make the case fail. There is one planted fault for every property a case pins. **A check that finds no topic file, or no entry in the whole catalogue, fails.**

"Guidance" in this table means `skills/*/SKILL.md`, `commands/*.md`, `framework/SKILL.md`, `framework/references/*.md`, `README.md` and `CONTRIBUTING.md`.

| # | Case | What it pins | Planted faults, and what must pass |
|---|---|---|---|
| 1 | `data-lessons-format` | The lines of an entry in order, first word of the trigger, weight, length limits, ASCII, no digits in `Why`, at most 10 `must` per topic, no stray text, no two entries with the same trigger after lower-casing and removing punctuation | No `Why` line; `Why` before `Check`; a trigger that starts with "The"; weight `may`; a trigger of 101, a check of 241 and a reason of 161 characters; a character outside ASCII; a digit in `Why`; an eleventh `must`; a line of stray text; two blank lines between entries; a repeated trigger. A trigger of exactly 100 characters must pass |
| 2 | `data-lessons-ids` | Every number below the next free id is live once **or** retired once, and none stands at or above it; every `became` chain ends; every `L-` id named in guidance is live or retired | Delete a middle entry; delete the **last** entry; use an id twice; add an entry without raising the next free id; an id both live and retired; retire to an unknown rule, row, lesson and text file; retire in a circle; an unknown `L-` id in a guidance file |
| 3 | `data-lessons-topics` | Every code in `hooks/phases.tsv` is in exactly one `phase` topic or the `exempt` row; map rows and topic files match one to one; every `subject` and `orchestrator` topic has a question, repeated in the file header; the header of a phase topic reads `Question: none; phase topic of <codes>` with the codes of the map | A row without a topic; a row in two topics; a file without a map row; a map row without a file; an empty question; a header question that differs from the map; a phase header with a wrong code |
| 4 | `data-lessons-size` | 60 entries and 33,000 bytes per file, 50 topics, 2,400 entries; `topics.tsv` 8,000 bytes, the template 2,500 bytes, the README of the folder 6,000 bytes; prints the largest file and the total | A file with 61 entries; a file one byte too large; a fifty-first topic; a total of 2,401 entries; `topics.tsv`, the template and the README, each over its limit |
| 5 | `data-lessons-words` | The set of words in the catalogue equals `tests/generated/lesson-words.txt` | An invented name at the start of a sentence; an invented lower-case tool name; a listed word nobody uses |
| 6 | `data-lessons-hygiene` | No link, address, host name, home or numbered temporary path, account handle, date, year, amount of money, version number, long number, commit id, ticket code, quotation or first person. Rule ids, row codes, lesson ids and ordinary technical text are allowed | One planted line per kind. The planted path is put together at run time, because `docs-031-misc` searches every file of the repository for such paths. "75 %", "300 seconds", `W-POLL`, `/dev/null`, `--dry-run` and `git status --short` must pass |
| 7 | `docs-lessons-pointers` | The pointer of every phase entry equals the map. The case ties every phase entry of reference 03 to a row code: by the bracketed code where the entry has one, otherwise by a table in the checker (the entries titled "Version Bump" and "Git Commit" are `VB` and `COMMIT`). Every folder in `skills/` except the orchestrator has a lessons paragraph that names the topic of its row, or of each of its rows, as `.wave/lesson-catalogue/topics/<topic>.md`, and each such name has a file in the catalogue. The checker holds the list of which skill serves which rows (below), and its option `--serves` adds a skill to it, and the expected topic is the one the map gives for those rows; the orchestrator skill names `topics.tsv` and the kind `orchestrator`, which makes every such topic reachable because case 3 gives each a question | One pointer removed; one pointer with another topic; a phase entry that cannot be tied to a row code; a skill folder without the paragraph; a new skill folder that is not in the list; one skill given another skill's topic; a renamed topic file; `topics.tsv` removed from the orchestrator skill; the word `orchestrator` removed from that sentence. A skill that names several topics must pass |
| 8 | Rows in the contract table | The operative sentences listed below stand in their sections; the sentences about the Learning Recorder and the Learner are gone | The table's self-proof removes and moves every sentence in turn |
| 9 | `docs-lessons-block` | All six line forms match no marker in `hooks/phases.tsv`: `LESSONS:`, an `L-` id line, a `P-` id line, `MISSES:`, `Subjects:` and `CLEANUP`; the block has the same fields, `wave=` first, in the section "Lessons" of reference 03 and in all six skills; the lines for the first reader and for a later role are equal in that section and in the orchestrator skill; `MISSES:` has the same fields everywhere in that section and in `teet-verify`; guidance has at least one sentence that holds both "hook" and "LESSONS block", and every such sentence starts with "No hook"; a marker that the checker cannot read as the hooks do is reported | A planted marker for each of the lines, for example `^L-[0-9]+`; one skill with a missing field; one skill without `wave=`; one word changed in one copy of a brief line; a missing field in `MISSES:`; the planted sentence "A hook checks the LESSONS block."; the shipped sentence "No hook checks the LESSONS block." removed |
| 10 | `data-lessons-project` | The template passes; a filled example passes. Checked are: the first line, the lines of an entry and their order, the ids, the next id, the catalogue ids, a guard for a repeated entry, 200 characters for `Siblings` and for `Guard`, at most five sightings in `Seen`, 50 entries, and a second project lessons file in the other place | The example with each fault: a different first line; a missing `Siblings` line; `Guard` before `Seen`; a duplicate id; a wrong next id; an unknown catalogue id; an entry seen twice without a guard; a `Siblings` line and a `Guard` line of 201 characters; a `Seen` line with six sightings; a fifty-first entry; a second file in the other place, which must be named. A `Seen` line with exactly five sightings must pass, and so must one file that a link shows in both places |
| 11 | `init-project-lessons-kept` | Closing a wave and starting the next leaves `.wave/lessons.md` byte for byte unchanged; a refused start changes nothing in it | Three changed scripts must each make the case fail: a copy of `scripts/wave-close.sh` that removes the file, a copy of `scripts/wave-init.sh` that removes it when a wave starts, and a copy of `scripts/wave-init.sh` that changes it and then refuses the start |
| 12 | `lessons-check-tool` | `check.py` as a tool, in every mode: it exits 0 only for a clean input, and exits 1 with a message for a fault, a wrong call, a missing or unreadable file and a catalogue that is not there; it prints one `RESULT` line with true counts and the same bytes for the same input; it changes no file; it needs nothing beyond Python 3.8 and its standard library | Each of these, by changed checkers that spoil one thing. A missing file must never read as "no faults" |
| 13 | `init-lessons-copy` | After a start in full, demo and solo mode the copy equals the catalogue file for file and holds `COPY`, and `check.py` is not in it; a file that the catalogue no longer has is gone; an own folder, a file or a link at that path is moved to the archive and never deleted or followed; a second start over a read-only earlier copy works; an earlier copy that cannot be entered stays and is named; the folder of a stopped start is removed, and one of the user with such a name is not. When there is no copy, the wave starts, the exit code is 0, standard error says why, no half-written folder is left, and the brief file has the reason after `topics: none` and `template: none` | A changed `wave-init.sh` for each: no copy in solo mode; `retired.tsv` left out; an old file left in the copy; links in place of copies; an own folder deleted; the folder behind a link emptied; a copy that keeps read-only modes; the exit code of a failed copy passed on; a half-written folder left; a silent failure |
| 14 | `init-lessons-brief` | The brief file has exactly its four lines with the right absolute paths: in a plain project, with `docs/wave-lessons.md`, with a file of that name and another first line, in a linked work tree, and with a path that holds a space. In a linked work tree without a project lessons file, that of the main work tree is copied in, and one that is already there stays. Without a copy the second line gives the reason | A relative path; lines added below the old ones; the id of the earlier wave; the shared file used whatever its first line is; the default file used although the shared one is right; nothing copied in; an existing file overwritten; a path cut at its first space |
| 15 | `init-lessons-archive` | The saved blocks of the last wave are joined into one archive file, each under its file name, also without an earlier state, and leave `reports/`; one that cannot be read stays and is named, and so do all of them behind a link; nothing else there moves; a refused start moves nothing; three waves in a row leave the copy, the archive and the project lessons file right each time | The blocks deleted, or left where they are; another file moved with them; an earlier archive file overwritten |
| 16 | `agent-paste-lessons-copy` | A brief that holds 4,000 bytes of a copied topic file is not refused, while the same block from another file below `.wave/` still is, also from a folder of the same name deeper down; the temporary folder of a stopped start is left out like the copy; both hold in a project whose path has a space or a square bracket | A copy of `scripts/hooks/pre-agent.sh` without the exception; one that leaves out too much; one that compares the whole path. The driver `tests/tools/mutants-pre-agent.sh` plants the first fault as well, and one that searches the temporary folder |
| 17 | `scorecard-006-lessons` | The section `## Lessons` of the scorecard: every line form, and what counts (part 7) | The fixtures listed in part 7 |
| 18 | `e2e-lessons-checks-offline` | The functions with which the live scenarios of `tests/e2e.sh` judge a start and an answer, run on folders and transcripts made by hand | One fault at a time in a good state, each of which must be reported in its own words |
| 19 | `benefit-known-mistake-reaches-the-work` | A mistake that the plugin at `27cdb0d` does not mention reaches the agent that can prevent it, with what to do about it, in a full wave, a demo wave and a solo task. The case starts a wave and then opens only files inside the project and the text that the host hands over | The brief line, the pointer, the skill paragraph or the solo text gone; a pointer to another topic; a misspelt topic name; an emptied topic; a start script that makes no copy; paths of the installed catalogue in a skill. The case fails at `27cdb0d` |

**The list of case 7.** `ac-writer` serves `AC`, `design-reviewer` `DR`, `red-tests` `TDE-RED`, `green-impl` `TDE-GREEN`, `teet-verify` `TEET` and `benefit-contract` `BEN`.

**The sentences of case 8.** From part 4: the five brief lines, each with all its duties: the fields of the block, the limit of 2,000 characters, the saved block file, the copy of the block and of the `Subjects:` line into the phase's file, "only after your review", the difference between applied and set-aside entries, the answers for a miss, and the work of `[CL]`; the sentence that no dispatched agent reads reference 03; the rule for the first dispatch and for who gets which line; the third subject, and which subjects a first reader searches; the way from the block to the file, with the wave id, and what happens when a phase runs again; the sentences for the brief, in the phase entry and in the skill, with the `Siblings:` duty of `[AC]`, `[ACB]` and `[DR]` and the shared file of `[COMMIT]`; the two sentences below the table of section 3.4 and below that of reference 12, section 12.3; the rule for `OPEN` items; the rule for the path of the project lessons file, once, in the section "Lessons", and its short form in the six skills and the solo paragraph; how the file is created, with and without a template, in that section, in `teet-verify` and in the solo paragraph; what a miss is, in that section and in `teet-verify`; the fields of `MISSES:`; the topics to search before `covered`; the exception in each of the three places that state the deferral check; the checkpoint item; the run of the scorecard after the close; the sentence of the `[CCP]` phase entry; in the orchestrator skill, every sentence of the paragraph "At the start", the paragraph "For yourself", the sentence on an artifact that is written again, the one on a wave closed by hand, and those added to rules 1 and 5; the look-up of a retired id in the second brief line; the sentences of the `solo` paragraph on doing each matching check, on a conflict and on a dispatch without a line; in `commands/wave-start.md` the Step 2 item, the rule for the next wave id, the one form of the script calls and the sentence on `docs/wave-lessons.md`; the sentence on where to look after a shortened return; the paragraph "Pushing, deploying, checking" and the three places that leave out its topics; the Lessons section in the four texts that describe the scorecard; the copy in `README.md`; the sentences on the paste gate and on the signals in reference 11. From part 5: the reviewer's bullet, the sub-line of invariant 5, the pointer below the lists in `framework/SKILL.md` and `README.md`, the line in reference 09, the line in reference 08 section 8.4, step 4 of reference 02 section 2.5 and the sentence in section 2.6. As sentences that must be gone: the Learning Recorder in references 01 and 02, the Learner in references 02, 06 and 12, "Learning recorder saves the pattern", "2-3 dispatches", "Learnings: 3 saved this session" and `learnings_saved`. One more row fails when a sentence that tells an agent what to read during a wave names `framework/lessons/`.

The headings "Lessons" and "3.5 Lessons" join `NEW_HEADINGS` in `tests/lib/contracts031.py`, so that the rows fail for the expected reason until the sections exist.

Case 8 adds rows to the existing case `docs-031-contracts` and needs no file of its own. The other eighteen are new. Five more cases are new. `init-approvals-archived` and `init-earlier-wave-archived` hold the archiving of part 2: what belonged to the earlier wave is in the archive, and a start that cannot archive it is refused with nothing changed. `init-start-signals` holds that a signal does not stop a start part way, `checkpoint-command` holds the checkpoint command of 4.4, and `commit-lessons-file-allow` that the commit guard lets `docs/wave-lessons.md` through.

**Counts.** Totals are derived from the files. The numbers in cases 1 and 4 are limits, so ordinary additions never touch them. The README says "about N hundred lessons" or gives no number.

**Why a word list.** Every word not seen before shows up as one new line in a sorted file, so a reviewer sees new vocabulary at a glance. A name that is also an ordinary word, or that is already in the list, does not show up; the readers of a proposal look for those (part 8).

- Words are compared with their capitals, except the first word of a sentence, which is compared in lower case. A new name at the start of a sentence is therefore shown too.
- `python3 -I framework/lessons/check.py words --write` regenerates the list, so a contributor never edits it by hand. It prints each new word with the entry it stands in, and `CONTRIBUTING.md` asks for that output in the pull request. While a field is longer than 1,000 characters it reports that and writes nothing. The value of the list is that somebody reads the diff, not that the test passes.
- The list is regenerated once per change, after its entries are final. If two changes collide in the list, it is regenerated after the merge.
- Most of the words are ordinary English. A report puts the words that are not in an English dictionary first, each in its sentence.

**What the tests cannot see.** An ordinary word can be a project's name. Two entries can say the same in different words. An entry can repeat a rule the plugin already states. A reader must check these three. A test for shared words finds copies but not such repeats, so case 1 checks only identical triggers. `check.py near` lists the closest pairs of a topic for a reader; it never fails. Part 8 says who reads a proposal. One more thing stays unseen: whether the orchestrator really puts the line into a brief. The cases pin the text that tells it to; an omission shows only as a missing LESSONS block.

**Live, before the release.** Scenario f of `tests/e2e.sh` keeps its demands, among them that `/wave-start` needs no permission decision, and gains two checks: after the start the copy and the brief file exist. Both this scenario and the new one run without the user's own settings, because a setting that allows every call would hide a permission decision. The new scenario, also without the flag that skips permissions, starts a wave and has one subagent return the first heading of a copied topic file with no permission decision.

One full wave, one demo wave and one solo task must show three things: in the full wave the scorecard finds a block for every row that has a topic and a file; a miss reaches the project lessons file; and the solo task finds its lessons from the command text alone. The same runs show how the host's own search tool prints hits, and how many output tokens the blocks add (part 7).

A benefit in live use is claimed only after two pairs of runs. Each pair does the same task once with the plugin at `27cdb0d`, where no lesson can reach the agent, and once with this release. One pair cannot rule out chance; it can only show that no benefit was seen. The automated suite cannot show any of these.

## 7. Engine changes

### Essential for this release

Three scripts change: two steps in `scripts/wave-init.sh` (part 2), one that archives the earlier wave and one that prepares the lessons, the file search of the paste gate in `scripts/hooks/pre-agent.sh`, and the scorecard section (below). The start script also ignores three signals from taking the wave lock to its end (part 2). `scripts/wave-checkpoint.sh` is new (4.4). No rule, table column or state field changes, and neither do `hooks/hooks.json`, the rule count, the row count, the budgets and the dispatch cases.

**The paste gate skips the copy.** `wv_paste_gate` compares a prompt of 4,000 bytes or more with every file of 4,000 bytes or more below `.wave/`, and starts programs for each. With 50 topic files this would add one to two seconds to every such dispatch, and more on a busy machine, where the hook has a limit of 10 seconds. The walk therefore leaves out the folder `lesson-catalogue` directly below `.wave/`, and a folder `.lesson-catalogue.*` there, which a stopped start can leave. Every other file below `.wave/` is compared as before, also one in a folder of such a name deeper down. Reference 11 says that the gate searches neither.

| Existing mechanism | Effect on this design |
|---|---|
| `W-READ` (`pre-read.sh`) | Allows `.wave/`, so the main session can read the copy and the brief file. A project lessons file in `docs/` can be searched but not read by the main session, which is enough because subagents write it |
| `W-PASTE` (`wv_paste_gate` in `pre-agent.sh`) | Denies a paste of 4,000 bytes or more of a project lessons file under `.wave/`. Nothing stops a shorter one, and `docs/` and the copy are not compared. For catalogue entries "ids, never text" therefore rests on the text |
| `W-LONG-RETURN` (`WV_LONG_RETURN_CAP` in `subagent-stop.sh`, reason in `hooks/reasons.tsv`) | In full and demo waves, stops an agent once when its returned message is longer than 2,000 characters, and asks for the full report in `.wave/reports/<PHASE>-<ROLE>-<agent_id>.md` and a summary. A block with eight entries takes about 600 characters, because it lists ids with at most ten words each. Longer reasons go to the saved block file. The first line of the brief states the limit, and the section "Lessons" says where to look if the shortened return has no block |
| `W-PROMPT` (`wv_prompt_warn` in `pre-agent.sh`) | Warns above 8,000 characters. The fixed lines take about 2,700 at most, without the list of misses for `[CL]` (4.1) |
| `W-BASH` (`WV_BASH_RUNNER_RE` in `pre-bash.sh`) | Does not match `python3 -I .../check.py` or `scripts/wave-scorecard.sh` |
| `W-ARTIFACT`, `W-MARKER` | Unaffected, because no new line matches a marker |
| `W-DR-OPEN` (`wv_dr_open_gate` in `pre-agent.sh`) | Refuses `TDE-RED` while `.wave/dr.md` has more `OPEN:` lines than recorded decisions. A matching lesson changes the design or is set aside; it becomes an OPEN item only when the choice belongs to the user |
| The budget (`wv_budget_gate` in `pre-agent.sh`) | Adds up the output of a phase, warns above the budget and refuses above twice the budget. The token ledger it reads starts anew with each wave (part 2), so the output of an earlier wave does not count. The blocks add output; see below |
| The round limit (`wv_round_gate` in `pre-agent.sh`) | A new dispatch to fetch a missing block can use up a round. So a missing block is noted for the close, and asked for only while the agent can still be resumed |
| "Commit only what passed" | A shared project lessons file is a tracked file and is judged like any other (part 5) |
| Reports of an earlier wave | Stay in `.wave/` until they are overwritten; its approvals, token ledger and state go to the archive (part 2). The start of the next wave joins the saved blocks into one file in `.wave/archive/` and writes the brief file anew (part 2). `.wave/cl.md` stays where it is; it names its wave in the first line, so an old one is recognised. The block of a row without a file exists only in its return |

**Output tokens.** A block with eight entries has about 150 output tokens, and it is written twice: in the return and in the phase's file. The smallest budgets are 500 for the version bump and 1,000 for `COMMIT`, `CL` and `CCP`, so those rows write only the first line, about 35 tokens. A dispatch that reproduces a defect runs under `AD` in a full wave and under `AC` in a demo wave, where it counts towards that budget; in both it returns the first line only. The next smallest budget is 1,500, for the scans. There the two copies take about a fifth. No budget is changed for it. These are estimates, and the live runs before the release measure them. An entry written by the recorder or by the `[CL]` executor is six lines, about 140 output tokens. A list of six misses reaches the `CL` budget of 1,000; the live runs before the release measure this as well.

**Commits.** The cases compare the checker, the map, the start script and the texts with each other, so a change to one of them often needs a change to another in the same commit. A catalogue without any entry fails the cases. The changelog entry, the version in the manifest and the heading that `docs-376-readme-changelog` pins change together in one commit, the version bump; no other commit touches `CHANGELOG.md`.

### Built last: a `## Lessons` section in the scorecard

It is part of this release. With no warning rule, a skipped lookup shows in two places: the orchestrator sees a return without a block and notes it (4.2), and this section lists the finished rows that write a file and have none.

**Who prints the scorecard, and when.** `scripts/wave-scorecard.sh` writes `.wave/scorecard.md` and prints the same text, and it does so only when somebody runs it. No hook runs it. The hooks print a pointer that names the script:

- When the last phase of a full or demo wave stops and the wave is closed, `scripts/hooks/subagent-stop.sh` prints `W-SCORECARD`, or `W-LEFTOVER` in its place when it reports leftovers (`wv_close_announce` in `scripts/hooks/lib.sh`).
- `scripts/hooks/stop.sh` prints the same pointer only in solo mode, once there is a ledger. For a full or demo wave that is complete but not closed it prints `W-STATE`, which names `scripts/wave-close.sh`.
- `scripts/wave-close.sh`, run by hand, prints no pointer.

So the orchestrator runs the script once after the close and before the next wave starts (4.2). Later the state and the reports are those of the next wave.

**What the section holds.** It is headed `## Lessons` and stands below every other section. It has one line for each row that is done in this wave, has a topic and has a file, and then the misses and the project lessons file. Its lines are exactly these:

```text
- <CODE>: block
- <CODE>: no block
- <CODE>: no file
- CL: file not readable
- CL: empty file
- CL: no CLEANUP wave=<id> first line
- misses: total=<n> new=<n> known=<n> covered=<n> single=<n>
- misses: not recorded (findings: <n, or unknown>)
- misses: not counted in solo mode
- misses do not add up: <file>
- misses not readable: <file>
- lessons: age of the files not checked
- project lessons: <the RESULT line of the checker>[; to list them: <command>]
- project lessons: not checked (<reason>)
```

- *Which file it reads:* the row's artifact. For `CL` that is `.wave/cl.md`, and it counts only when the row is done in this wave and the first line is `CLEANUP wave=<id>` with the id of this wave. A file that is empty, cannot be read or has another first line is named as such. For `CCP` the artifact is the pattern `.wave/checkpoints/*-ccp.md`, which also matches files of earlier waves, so it reads all of them. The version bump and the commit have no file and are not counted.
- *Which block it counts:* only one whose first line has `wave=<id>` with the whole id of this wave, so `wave=1` is not `wave=10`, and only in a file that is not older than the start of the wave (`started` in `.wave/state.json`). A file whose age cannot be told counts, and the section then says that the ages were not checked. One such block is enough for the row.
- *Which misses it adds up:* the `MISSES:` lines of the files of this wave. A line beside a block of another wave does not count. A line whose parts do not add up, and one that cannot be read, is reported with its file. Without any line the section says `not recorded` beside the number of findings, or `unknown` when no row recorded a number. In a solo wave, which has no rows, it says `not counted in solo mode`.
- *The project lessons file:* when Python is available, the script runs `python3 -I <plugin folder>/framework/lessons/check.py project <project lessons file>` and shows the `RESULT` line, with the command that lists the faults if there are any. Otherwise, or when the checker could not read the file or there is none, it says `not checked` with the reason.
- *Without a copy:* the map is that of the copy, `.wave/lesson-catalogue/topics.tsv`. If the copy is absent, if the brief file is missing, cannot be read, names another wave or says `topics: none`, or if the folder it names does not exist, the section is the single line `- lessons: not prepared for this wave (<reason>)`. If the copy has no map, or one that names no row, it is the single line `- lessons: no topic map found`; if the map cannot be read, `- lessons: the topic map cannot be read: <path>`. If the rows of the state have a wrong shape or `hooks/phases.tsv` cannot be read or is empty, `- lessons: rows not readable: <file>` stands in place of the row lines and the misses. The scorecard never fails for any of these reasons. Only a state file that cannot be read stops it: the script says so, ends with exit code 1 and leaves an earlier scorecard as it is.
- *What it buys:* a forgotten capture shows in a report, without a gate, a rule or a blocked stop, provided that the report is run.
- *What it costs:* one section and one shell case, with these fixtures: an artifact without a block; a missing artifact; a wrong sum; a line that cannot be read; findings without a `MISSES:` line; a `.wave/cl.md` of another wave; a block of another wave in an artifact and in an old checkpoint; a block of wave 10 in wave 1; a block with the right id in a file that is older than the start of the wave; a `MISSES:` line beside a block of another wave; an artifact of a row that did not run in this wave; no copy; a brief file of another wave; a map that cannot be read; a solo wave; rows of a wrong shape in the state; a `hooks/phases.tsv` that is absent, unreadable or empty; a plugin folder without topic files; and a project lessons file with a fault, with none and without Python.
- *Planted faults:* the drivers `tests/tools/mutants-*.sh` copy only `scripts/`, `hooks/` and `tests/`. The one that runs cases of `wave-init.sh` also copies `framework/`, so that these cases pass in that copy before a fault is planted.
- *Its limit:* it shows what was written, not whether it is true.

The four texts that describe the scorecard name the new section as well: reference 11, the paragraph "Ledger and scorecard" of the orchestrator skill, `README.md` and the header comment of the script.

### Deferred to a later release

| Item | Why it waits |
|---|---|
| **A checked cleanup report**: `artifact` = `.wave/cl.md` and a marker on the `CL` row | See below |
| `W-LESSONS`: a warning in `pre-agent.sh` when a brief has no `Lessons` line | It costs a rule, its cases and a planted fault. It speaks after the agent has started, so it helps only later dispatches. In a demo wave the skill repairs the omission in time. In a full wave nothing does, except where the brief names a phase skill (4.1), and only the missing block shows it |
| A warning at the agent's stop when the block is missing | Needs evidence that blocks are skipped. It must warn and never block, because a block teaches agents to type the line |
| Handing a lesson to an agent at the moment of one risky action | Each such lesson becomes its own rule, with one case that must fire and one that must not |
| Comparing `MISSES:` totals with the `FINDINGS:` counts | New stop logic, and rejected findings make the two numbers differ for good reasons |

**What a hook could deliver.** This is why delivery rests on the brief.

| Moment | Who receives the text | Use for lessons |
|---|---|---|
| Dispatch allowed | The dispatcher, after the launch | Too late for this agent, in time for the next |
| Dispatch refused | The dispatcher, before the launch | In time, at the price of a repeated call |
| Agent stop blocked | The agent itself | In time for recording, too late for guidance |
| Session start | The main session | No room: the banner is held to 400 characters |

**Why the cleanup report is not checked yet.** A marker on `CL` would make the question about misses impossible to forget, which is a real gain. Two facts speak against it now:

1. It would prove that a line was typed, and `total=0` would always pass.
2. It would touch the test that uses `CL` as its example of a row without an artifact, and about a dozen closing cases, in an area that the release rows reorder.

The file, its first line, the `MISSES:` line and its fields are fixed now, so a later release only has to fill two table cells and limit the check to new waves. Until then the scorecard section makes a gap visible.

Nothing in this design, now or later, interprets the text of a shell command.

## 8. Adding lessons and keeping the catalogue small

This part is for anyone who adds, changes or retires a lesson.

### What a lesson must be

A lesson goes into the catalogue only if all five answers are yes:

- Does the plugin not say it already?
- Can the reader see the trigger before the mistake?
- Can someone else tell whether the check was done?
- Is it true beyond one project, or at least for a family of technology?
- Would a competent agent plausibly get it wrong without it?

A lesson that would make a good row contract or rule is proposed as one instead. What holds for one project only belongs in the project lessons file of that project. Lessons with the same trigger and the same check are one entry.

### Writing an entry

- **Afresh.** Write the entry in your own words from its trigger, its check and its reason, in the format of part 3. Name the kind of tool, not the product.
- **Neutral.** An entry holds no detail of a particular project: no name of an organisation, product, person, machine or place, no date and no event. Several entries from one project, read side by side, can still describe that project; read your new entries together before you propose them.
- **In its place.** Within a topic, `must` comes first. The id is the next free one in `retired.tsv`. If two changes take the same id, the one merged second takes the next free id.

### When a topic is full

Entries are ranked by the cost of neglect, then by how hard the failure is to notice, then by how common the mistake is. The entry that ranks lowest gives way. The limits of part 2 hold whatever the number of entries is.

### Two readers of a proposal

- *The first reader* does not know the contributor's project. This reader reads the new entries together and should not be able to tell what kind of project they come from. An entry that tells it is reworded.
- *The second reader* gets a realistic task and tries to choose lessons for it from the headings alone. If a lesson that fits the task is not chosen, its trigger is rewritten. This reader also looks for repeats, helped by `check.py near`.

### Changing and limiting

| Task | Steps |
|---|---|
| Add | Append the entry, raise the next free id, run `check.py words --write` |
| Change | Edit the entry. The id stays while the trigger means the same |
| Move | Cut and paste. The id stays |
| Retire | Delete the entry, add one line to `retired.tsv`, run `check.py words --write` |

- **A full topic** takes a new entry only when another is merged or retired in the same change.
- **A full phase topic** is relieved by moving entries into a subject topic with its own question, or by retiring. The phase keeps its one topic, because the map, the pointer, the skill and the brief line each name one. The price is that moved entries reach a reader only when the question of that subject is answered yes.
- **A topic file is never renamed or removed; entries leave it by moving or retiring.** Skills, pointers and briefs name it. `framework/lessons/README.md` says the same.
- **A new topic** needs one file, one map row with its question, and a higher limit of topic files in `check.py` and in case 4. Ids stay. All 50 places are taken, so an existing topic comes first. The limits are constants in the checker, and case 4 pins them, so raising one is a visible decision.
- **Promotion.** When a check becomes a row contract or a hook rule, the same change retires the entry. A lesson never stands in two places, and its old id leads to the new one.
- **At each release** the maintainers go through the topics it touched and retire what has become a contract, a rule or common knowledge.
- **From a project.** An entry of a project lessons file may be proposed for the catalogue after it is rewritten by the rules above. Nothing is sent automatically.

### What stays out

The boundary: **a lesson goes in if a team with a different product can act on it as it stands.** An entry does not hold:

- what the plugin's contracts, invariants and rules already say;
- a statement that is true for one project only;
- a fault of one version of one tool, unless the pattern holds for that family of tools;
- a personal preference, unless it can be put as a question to any user;
- advice about keeping a rule set rather than about the work;
- a statement without a check, or one that makes sense only with a longer explanation.

## 9. Compatibility

| Situation | Effect |
|---|---|
| Wave started by an earlier release, continued under this one | It has no copy and no brief file. It is never blocked or started again: it goes on without lessons, the orchestrator tells the user once that lessons start with the next wave, and the scorecard says `lessons: not prepared for this wave` |
| Wave started by this release, continued under an earlier one | The copy, the brief file and the project lessons file are unknown files in `.wave/` and are ignored |
| A new wave finds the copy, the brief file and the saved blocks of the last one | The start replaces the copy, writes the brief file anew and joins the saved blocks into one archive file (part 2) |
| A new wave finds the approvals and the token ledger of the last one | The start moves them to `.wave/archive/` together with the state, so no gate is open and no budget is used from before. If it cannot, it is refused and leaves the lessons and the earlier wave as they were (part 2) |
| Plugin updated during a wave | Agents read the copy that `wave-init.sh` made, so nothing changes in the files they read until the next wave starts. Ids keep their meaning, and `retired.tsv` leads from an old id to its replacement |
| Project without a project lessons file | The brief gives the path all the same. A reader goes on without the file. Only the lines that record a miss add `(if it does not exist, create it from <template path>)`, so the first miss creates the file |
| Project lessons file in both places | `docs/wave-lessons.md` is used if its first line is right. `check.py project` names the other file (part 5), so that its entries can be moved |
| Wave started inside a linked worktree | It uses the file in its own `.wave/`, which begins as a copy of the main one (part 5). New entries are moved before the worktree is deleted |
| The deferral check searches `.wave/` | It leaves out the copy and the lessons files (4.1), so an entry that contains the word "later" does not hold up the close |
| Learnings in a personal memory | A learning that helps other projects is still saved there. The sub-line of invariant 5 says what goes where |
| Permissions | Agents read the copy inside the project, so reading a lesson never asks, and the start of a wave needs no decision when the script is called in the form that the start command gives (4.4). In an attended session with default permissions, every write of a wave asks for the user's approval, as before, except the file of the checkpoint command (4.4) |
| A session that refuses reads of the plugin folder | A full wave reads its references from the plugin folder, as it always has, so such a session cannot run a full wave, with or without lessons |
| `.wave` is a link to a folder outside the project | The copy then lies outside the session's folder, where a read may be refused. Nothing is done about it |
| Something else already stands at `.wave/lesson-catalogue` | It is moved to `.wave/archive/`, never deleted. A folder that cannot be entered stays, and the wave runs without catalogue lessons (part 2) |
| No Python on the machine | Python is an optional prerequisite. Only `check.py` is unavailable. Looking up and recording work without it, and the scorecard says `project lessons: not checked` with the reason |
| Size | About 0.6 MB more in the installation, and the same in the wave folder of each project. `README.md` says so, and that the copy is written again at every start. Neither is ever loaded as a whole |
| A row added in a later release | `data-lessons-topics` and `docs-lessons-pointers` fail until it has a topic and a pointer. This is intended |

## 10. Risks, and the strongest argument against

| Risk | Answer |
|---|---|
| The orchestrator forgets the brief line | In a demo wave the path in the skill is the fallback. In a full wave there is one only where the brief names a phase skill (4.1). For every other row the pointer in reference 03 reminds the orchestrator, and if that fails the agent misses its lessons. The orchestrator can see that the return has no block, and the scorecard lists the row when it is run |
| An agent writes `applied=none` without looking | The reviewer has the same files and can check with one search. Rows without a reviewer have only the orchestrator's glance |
| Triggers are too vague to match | The second reader of a proposal tests this (part 8). In use, a miss under "Covered by the catalogue" points at the trigger to rewrite |
| Agents tick off lessons instead of thinking | At most 8 entries, `must` first, and `none` is a valid answer |
| The `must` entries of three topics overflow the limit of 8 | Possible in theory: up to 30 `must`. Only matching ones count, and `unread` makes the overflow visible |
| Nobody records a miss | The bug-fix reviewer has the duty while writing the file its row requires, and the orchestrator accounts for the rest. Neither is enforced |
| A contribution describes its project | A reader who does not know the project reads the new entries together (part 8), and the word list shows new vocabulary (part 6) |
| Lessons contradict each other or the framework | A topic of 60 is read as a whole. The framework wins by a stated rule, and a contradiction is a defect in the entry |
| The project lessons file is lost with `.wave/` or with a worktree | Reference 08 says to move entries before a worktree is deleted, cleanup never removes the file, and the checkpoint names its path. Sharing it is one move |
| The copy is missing or cannot be made | The wave runs without catalogue lessons. The brief file says `topics: none` with the reason, the orchestrator tells the user once, and the scorecard shows it |
| Somebody writes a lesson into the copy | It is lost at the next start. `COPY` in that folder and `README.md` say where a project's own lessons go |

**The strongest argument against.** *Text that an agent must decide to read is not read when it matters. Stronger arrangements exist: a short index that is always in view, and rules that speak at the moment of the mistake. This design leaves out both and also declines the one check that could make recording unforgettable. In a full wave a single forgotten line cuts most agents off. It would be better to put the best 150 lessons into the row contracts, where they are read anyway, and drop the rest.*

**What is right about it.** The best lessons do belong in row contracts and rules, and part 8 sends them there. A lesson needed at one instant, hours after the headings were searched, is not brought back by anything here.

**Why the design stands.**

1. *An index that is always in view does not scale.* 1,400 headings are about 31,000 tokens in every agent.
2. *Row contracts cannot hold the conditional lessons.* Reference 03 is already about 49 KB and full-mode orchestrators read all of it. Another 150 lessons would more than double it for every reader, whether or not they apply to the wave.
3. *Looking is not left to memory.* The instruction and the exact file are in the brief at the moment the phase starts. The block is written into a file, handed to the next role and checked by a separate reviewer. Most contracts of this plugin work the same way.
4. *A wrong sentence is corrected by editing text. A hook that misfires stops somebody's wave.*
5. *It prepares the stronger form.* The project lessons file shows which lessons fail to reach their reader. Those are the ones that deserve a rule, one at a time, with proper tests.

**How to know when it is not enough.** After about ten full waves, a project can count two things from its own files:

- **Misses under "Covered by the catalogue".** The lesson existed and was not applied. More than one miss in five means that delivery fails: the hook items of part 7 are due, starting with the triggers on that list. The figure is a lower bound, because a miss counts as covered only if the entry stands in a topic the reviewer searched: the topic of the phase that found the defect, or one of the wave's subjects.
- **Rows with a topic and a file, but without a `LESSONS` block.** More than one in five means that the lookup is skipped: add the warning at the stop. Rows without a file are not counted. `.wave/cl.md` counts only when its first line names the wave. A block counts only with the id of the wave. The scorecard shows this figure when somebody runs `scripts/wave-scorecard.sh`, which the orchestrator does once after each close. Note the figure of each wave at its close, because the next wave overwrites the reports.

Both limits are starting values. The plugin collects nothing; a project shares its counts only if it wants to.

## 11. When the release rows arrive

No entry moves, and the number of topics (50) and the limits stay. This changes:

| What | In this release | With the release rows |
|---|---|---|
| Rows in `hooks/phases.tsv` | 31: 29 with a topic, 2 exempt | 37: 35 with a topic, 2 exempt |
| Topics: `phase` / `subject` / `orchestrator` | 15 / 23 / 12 | 18 / 20 / 12 |
| Topics with a question | 35 | 32 |
| `ci-parity`, `deploy`, `live-walk` | subject topics, taken up when the orchestrator answers their question with yes | phase topics of `CIP`, of `EDGE`, and of `PROD-WALK` and `FTU-WALK`, delivered by the brief of their rows |
| Rows of `fix-rounds`; of `e2e-run` | 7; 2 | 8, with `BF-PTEET`; 3, with `PTEET` |
| Phase entries of reference 03 with a `Lessons:` line | 31 | 37. The entries of `CIP`, `EDGE`, `PROD-WALK` and `FTU-WALK` add "Do the matching checks as part of this row's own checks." |
| Phase skills with a lessons paragraph | 6 | 7. `deploy-verify` serves four rows, so its paragraph names one topic and one file per row, and it is a second fallback behind the brief line |
| Heading of the new section of reference 03 | "3.5 Lessons" | "3.5 Lessons"; the release rows take 3.6 |
| Item in `commands/wave-checkpoint.md` | 5 | 6, after "External services"; "Resume instructions" becomes 7 |
| Reports of an earlier wave | stay in `.wave/` until they are overwritten; only the saved blocks, the approvals, the token ledger and the state are archived at a start | all moved to `.wave/archive/` when a wave starts, so earlier waves can be counted later |
| `.wave/cl.md` | its first line, the `LESSONS:` line and the `MISSES:` line | the same, with the other five lines of the cleanup report after the first |

- The paragraph "Pushing, deploying, checking" and the three places that leave out its topics give way to a paragraph on the release rows: the block stands above the verdict line, `[CIP]` puts it, first line only, into `.wave/cip-report.md`, because the parity script is the only writer of `.wave/cip.md`, and a defect from a live walk is a miss that no bug-fix file counts.
- A shared project lessons file that is left out of the commit makes `[CIP]` record `dirty-before`, which no waiver covers, and the push is then refused. The same happens in the next wave if entries from `[CL]` are not committed first.
- The first line of the cleanup report has one form, `CLEANUP wave=<id>`. If the six-line report needs another field there, the scorecard case and case 8 change with it. A marker for that report and one for the lessons should be the same line, and the check has to spare waves that an earlier release started.

## 12. Design decisions

1. **Recording misses is not enforced in this release.** The duty, the file and the `MISSES:` line are fixed in text.
2. **Limits:** 50 topics of at most 60 entries, at most 10 `must` per topic, at most 2,400 entries in all. A full topic is ranked.
3. **A topic without entries is valid.** It carries the line `No entries yet.`
4. **One file per topic.** The headings are the index, and there is no separate index file.
5. **A missing `Lessons` line causes no warning.** In a full wave something stands behind the brief line only where the brief names a phase skill, and the text says so.
6. **Wording is checked against a list of allowed words,** which shows every word not seen before. Two readers read each proposal.
7. **The project lessons file is `.wave/lessons.md` in the wave's own folder,** and a wave in a linked worktree begins with a copy of the main one. Sharing it as `docs/wave-lessons.md` is the project's own step, and a shared file is part of the wave's commit.
8. **The scorecard reports blocks, misses and the state of the project lessons file** when it is run.
9. **Two subject topics for the first readers of `[AC]`, `[DR]` and `[TDE-RED]`,** one for everyone else.
10. **`check.py` is part of the catalogue folder,** read-only and optional, run as `python3 -I` by the scorecard, the tests and maintainers. It is not copied into the wave folder.
11. **A lesson never stops a wave.** It becomes an OPEN item only when the choice belongs to the user.
12. **The first reader is the first dispatch of the phase,** whatever its role.
13. **The dashboard redraw needs no lessons,** and a dispatch that reproduces a reported defect gets the project lessons file.
14. **The Bug Fix Team has three members,** and its reviewer records the miss.
15. **Three orchestrator topics, `evidence`, `gates` and `waiting`,** cover results, checks and long runs.
16. **The release rows move no entry.** What changes when they arrive is listed in part 11.
17. **Agents read a copy in the wave folder,** made by `scripts/wave-init.sh` at every start and replaced as a whole. A missing copy never stops a wave.
18. **The paste gate skips the copy,** so that a long brief costs no more time than before.
