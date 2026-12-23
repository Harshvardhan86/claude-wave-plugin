# briefs
Question: Are you about to write or change the text of a brief for a worker or a reviewer?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-1090 must When you brief a worker to make supplied tests pass or to build from a fixed plan
- Check: List "blocked" as a valid outcome and what it must contain: the conflicting lines quoted, a reproduction, the test left red, and the file where the repair belongs. The coordinator rules on it and corrects the plan.
- Why: A worker told only to reach green weakens tests or bends the code, and the flaw in the plan stays hidden.

### L-1091 must When you brief read-only work such as discovery, measurement or an audit
- Check: State that no file may be run, sourced or evaluated, on local or remote hosts, and list the read commands that are allowed. Configuration files and scripts are read as text only.
- Why: A file that looks like settings can be a script, and a worker that believes it is only reading changes a live system.

### L-1092 must When a brief, design or decision uses a figure or search result, yours or another worker's
- Check: Put the origin beside it: a dated measurement, a command, or a file and line, taken on the case at hand; mark sample values as placeholders. Measure again any without one, and have an independent worker try to refute your own.
- Why: Each hand-over repeats a figure with more confidence and no new evidence, and the author of a wrong search finds it convincing.

### L-1093 must When a brief gives the worker a fact, limit, count or cause to build on
- Check: Tell the worker to check each claim and inference at its source before building on it. Its report opens with the claims found false, with evidence, or says none; a false claim goes to the coordinator before work continues.
- Why: Workers told only to implement build whatever the brief got wrong, including tests that can never fail.

### L-1094 must Before you ask for an independent review
- Check: Give the reviewer the diff and the requirements, with no verdict, suspected answer or reassurance. The reviewer saves their own findings before opening any earlier review, and only then compares.
- Why: A reviewer who knows the expected answer tends to confirm it and copies the errors of the first report.

### L-1095 must When a note, brief, commit or report must mention a password, token or key
- Check: Keep it in one file with mode 600 outside every repository and write only its path; scan text and staged changes before saving or sending. After any exposure revoke it and issue a new one; deleting the copy is not a fix.
- Why: Notes and prompts are copied and sent onward, so a plain-text password spreads, and deleting one copy does not undo that.

### L-1096 must When a brief passes acceptance criteria to the worker that writes the tests
- Check: Quote each criterion word for word with its id in the brief, and list the test cases separately after it. Send back a brief that only restates the criteria in its own words.
- Why: A paraphrase can reverse the meaning, and then tests, code and green results all follow the wrong version.

### L-1097 must When a worker that writes code may want a rebase, a new base or a merge from another line
- Check: The brief names the base commit and says: stop, report and wait for a ruling. At integration, check that the branch holds no merge, base change or foreign commit without a recorded ruling.
- Why: Such a step can pull unreleased work into a release line without anyone having decided it.

### L-1098 must When you brief a worker to write a report, plan, design or audit
- Check: Give the brief two lines: the local output path, and "do not publish or upload". Check that version control excludes the output path.
- Why: A worker left to its defaults can put internal details on an outside service without being asked.

### L-1099 must When a worker will log in to a server or run in a container, detached or by another launcher
- Check: List every launch path with the guards that see it. For each path no guard sees, repeat the prohibitions in the brief and add an equivalent check to that launcher.
- Why: Commands that are blocked locally stay possible on every path the guard never sees.

### L-1100 should When you give a worker access to a shared, production or external system
- Check: Give an allowed-actions line that matches the scope last told to the user; to narrow it, stop and dispatch again. The report lists each command that could change state, or says none; an accidental change is raised at once.
- Why: A worker acts on its brief at once, and can report that it left nothing behind without mentioning a change it triggered.

### L-1101 should When you turn the conditions of an approved plan into a brief for a worker that builds
- Check: Tabulate each condition of the plan: its effect in the plan, its effect in the brief, and whether they match. Check above all whether it only records or also blocks, and take each difference to the user.
- Why: The builder follows the brief, so a condition meant only for the log can end up rejecting valid input.

### L-1102 should When you plan to give a task to the lightest or cheapest model tier
- Check: Give it only mechanical work; writing and verification go to a stronger tier. Require checks done out of checks assigned, reject a pass when they differ, and measure every number and every claim of absence again.
- Why: A light worker can report a pass after a small part of the checks, or claim checks that never happened.

### L-1103 should When you dispatch a worker to summarise or review the output of several others
- Check: Give the path of the full material on disk and the expected number of workers, records and bytes. The summary opens with expected and received totals; a mismatch stops the conclusion.
- Why: A cut-off extract is taken for the whole, so findings disappear or are reported as missing data.

### L-1104 should While you write the brief of a worker that will change files
- Check: State working copy, owned files, base commit, build command, known failing tests, whether it may commit; forbid pushes and further workers; stop if the base moves. End with a fixed footer: whole suites and local CI checks, exact commands.
- Why: Without these limits workers overwrite each other, build on a moved base or report success from part of the checks.

### L-1105 should Before a worker searches files or repository history, even read-only
- Check: List in the brief the exact folders to search. Refuse a recursive search that starts above them, and have the worker ask before going wider.
- Why: A wide search can exhaust the computer, return old copies of similar code or open unrelated confidential files.

### L-1106 should Before you dispatch a worker that will start servers, builds, test suites or containers
- Check: Name the worker's own stack, a time limit, log file and teardown for each long command, and a cap on parallel jobs. It stops only ids recorded at launch, never by matching command text, and reports what it stopped.
- Why: An unbounded command can freeze the computer, and a stop by text match also hits work that belongs to others.

### L-1107 should When you brief a worker that edits its own worktree
- Check: Forbid stash commands in the brief and have a guard refuse them. Work that must be set aside is saved as a patch file.
- Why: All worktrees of a repository share one stash, so one worker can take or lose the work of another.

### L-1108 should When work starts on code that other projects, with their own lesson notes, also work on
- Check: Read the newest working notes of each of those projects and copy the rules that apply into the briefs. The work record lists each note read and what is being done about each lesson.
- Why: Notes kept in one project are not loaded in another, so mistakes already written down elsewhere are repeated.

### L-1109 should When you launch a worker on a checkout other than your own, or one of several
- Check: Set the folder as the working directory at launch and give the expected commit. The report opens with the absolute folder and the commit it read; reject the whole report if either differs.
- Why: The worker silently reads another checkout, and its line references look sound but belong to other code.

### L-1110 should When you dispatch several reviewers or scanners on one piece of work
- Check: Give each brief its own viewpoint, no two alike; for a generated deliverable, one reviewer gets the raw files. Ask them to break criteria reported as closed, and accept only findings with a runnable reproduction.
- Why: Reviewers who share a viewpoint miss the same defects, and authors rarely notice a criterion that cannot fail.

### L-1111 should When a build or fix worker may meet older or related defects outside its brief
- Check: Require a report section "found, not touched" with file, line and evidence of age, or the word none. The coordinator records a decision on each entry: widen the scope, dispatch again, or pass it to the next bug scan.
- Why: A quiet extra repair looks like a regression, and a problem nobody reports is missing from the next plan.

### L-1112 should When a brief or a report names a revision of the code
- Check: Write the full commit identifier, never a branch name or a shortened form, and tell the worker to copy it in full into its report. Send back a report that shortens it.
- Why: A branch can move and a shortened identifier can be ambiguous, so nobody can tell which version was checked.

### L-1113 should When a reviewer could judge the work against more than one specification or reference system
- Check: Name in the first lines the source that decides what is correct, its exceptions, and the neighbouring sources that do not count. Every critical finding cites that source before a fix starts.
- Why: A reviewer who guesses the wrong reference returns confident but inverted findings.

### L-1114 should Before you brief a worker for criteria, design review, diagnosis, a bug scan or an audit
- Check: Add a line that lists the known kinds of missed defect that apply, or "not applicable" with a reason. Tell the worker to look for each kind in similar places.
- Why: Reviewers look for what they are told has escaped before; without the line, known misses return.

### L-1115 should When you ask a worker for changes that will be committed
- Check: Require a numbered list of the choices and exemptions the brief did not cover, or the word none. Accept or reject each one against the recorded rulings, with a reason, before the commit.
- Why: Exemptions that nobody reviewed become permanent, even when they contradict a ruling.

### L-1116 should When you start to write a brief from memory instead of from a template
- Check: Fill one maintained template: overall goal, task goal, faster path, lessons, known kinds of miss, progress file, time estimate. A check names all missing sections at once; one that does not apply stays, with the reason.
- Why: A missing line is a question the worker guesses at, and nobody can tell a forgotten section from an excluded one.

### L-1117 should When scouting, design or another early phase raises an open question
- Check: Write a ruling for each question in the decision log and copy or cite it in every affected brief. Do not dispatch a worker whose task depends on a question without a ruling.
- Why: Each worker guesses differently or stops midway, and a ruling made after dispatch misses those already running.

### L-1118 should Before you send a worker to run a test suite
- Check: Put the exact command, working folder, configuration and locked environment from the project's own scripts in the brief. Before blaming the product for a failure, check which configuration and interpreter were loaded.
- Why: A different runner, folder or interpreter hangs or fails with errors that look like product defects.

### L-1119 should Before you brief work on a project that keeps recorded lessons
- Check: Search the records for this kind of work and give the brief a lessons section that names only those that apply, or says that none do and why. The review checks the finished work against each one.
- Why: A lesson that is written down but not read at the start does not prevent the repeat.

### L-1120 should When a brief does not yet say what is out of scope or what must be delivered
- Check: Name the folders in scope, explicit exclusions, exact inputs, deliverables with paths, a checklist of success criteria and the expected duration. Review the result against that same checklist.
- Why: A worker without a stated boundary chooses its own, or delivers something nobody can check.

### L-1121 should When the same code or screen will be audited and then repaired
- Check: Use separate dispatches whose briefs list the paths each may write. Compare the changed files with that list before accepting a result, and refuse an audit whose worker changed product code.
- Why: A worker that searches and repairs at once loses its fresh view and may settle a question that belongs to the user.

### L-1122 should Before you brief a worker to change existing code
- Check: List the invariants, guard tests and lifecycle states that the touched code must keep. Accept the report only if it gives a result for each line.
- Why: A fix designed without the list satisfies one rule by breaking another, and its author's own tests still pass.

### L-1123 should When a brief names a file, directory, test or symbol
- Check: Confirm by command, while writing the brief, that each one exists and holds what the brief says, or mark it as unverified. Tell the worker to stop and report if a named input is missing.
- Why: Workers treat the brief as authority, so a wrong path or an invented input spreads into the result.

### L-1124 should Before you dispatch workers whose results will be combined or read by a script
- Check: Put a declared schema, or the literal section skeleton with filled-in examples, in the brief. A script validates the returned file, and a result that does not match is sent back.
- Why: Each worker invents its own layout, and combining the results becomes manual work that loses content.

### L-1125 should When you will wait for a worker's result file
- Check: The brief names the file and a fixed marker that the worker writes as its last act. Wait for that marker, with a time ceiling; do not infer completion from file existence, a steady size or process status.
- Why: A half-written result is read as final, or a finished worker is waited for because something it started still runs.

### L-1126 should When you write the goal of a brief
- Check: Use one line for the overall goal with its date and quality limits, and a separate line for this task's finished outcome: what exists at the end and how the worker can tell.
- Why: A worker that knows only one of the two solves a narrow task without its purpose, or cannot tell when it is done.

### L-1127 should When you choose a name for a backlog entry, branch, test, evidence folder or review finding
- Check: Check the label against the project's list of disallowed terms, and name findings by round and number, never by the reviewing tool. Scan the branch's diff, file names and commit messages before the worker is done.
- Why: Workers copy labels into code, commits and file names without looking, and finished branches must be rebuilt.

### L-1128 should When the user limits where the work may run
- Check: Record the limit with its start time and scope, and stop all use of the excluded environment, reads and uploads included. Name allowed and excluded environments in every brief until the user removes the limit.
- Why: A worker that follows the general guidance goes back to the excluded environment and disturbs the work there.

### L-1129 should When the user calls a library, repository, plan or list by an informal name
- Check: Resolve the name through a recorded table of informal names and canonical locations, and read that source first. The brief names the canonical location, not a similar local copy.
- Why: A guess among similar copies starts work on the wrong source and repeats an error already corrected.

### L-1130 should Before you take features from a long-lived or foreign branch
- Check: Review that branch for defects and write a do-not-port list: location, impact, version to keep. The porting brief carries the list, or says that it is empty.
- Why: A wholesale port brings the branch's defects into the healthy line together with its features.

### L-1131 should When a delegated task will run for more than a few minutes or has several phases
- Check: The brief names an output file, tells the worker to append each finding as soon as it is measured, and says how a second worker resumes from it. The coordinator checks at each milestone that the file grows.
- Why: A worker stopped near the end otherwise returns nothing, and all its analysis has to be repeated.

### L-1132 should When you change a brief template, or the check that refuses incomplete briefs
- Check: Change both together, and run a test that applies the check to a filled-in template and fails when they disagree. Include a harmless brief with ordinary words that must pass.
- Why: Briefs made from the template are refused by its own check, and each refusal costs a round.

### L-1133 should When a brief quotes commands in order to forbid them
- Check: Create the text with the file-writing tool, not a shell heredoc. The launch command holds only the path of the brief file.
- Why: Guards that read shell text cannot tell a quoted ban from a real command, so they refuse harmless launches.
