# recovery
Question: Has an agent, a run or the computer stopped, stalled or been restarted?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-1161 must When you resume work from a saved status note or hand-over note
- Check: Before its next step, list uncommitted files and commits newer than the note, and correct that step if they change it. Tie each passing claim to a commit; commit any missing files and rerun the checks on that exact commit.
- Why: Work done after the note makes its next step wrong, and a passing result may describe files that no commit contains.

### L-1162 must When a guard or permission check refuses an action
- Check: Report what was refused and the permitted route, or give the user the action to run. Repeat only the identical action, openly and with the user's explicit approval; never seek the same effect by another route, helper or changed setting.
- Why: A workaround defeats the oversight that the guard exists for, and nobody learns that it happened.

### L-1163 must When you are about to record or pass on the state of a worker that was stopped or ended early
- Check: First show that no process holds its folder and its log stays the same size in two spaced samples. Then record pass counts, failing tests and finished outputs from its files and the end of its log, not from its last progress line.
- Why: A surviving process can still replace the recorded result, and progress notes can claim too much or too little.

### L-1164 must When a test run that puts deliberate defects into the code was stopped or lost
- Check: Compare the source with the last verified version before anything else uses it, remove any deliberate defect still in it, and list the cases that did not finish. The test script itself restores the source whenever it exits.
- Why: A deliberate defect can stay in the production code and be committed.

### L-1165 must When a worker ends in an error, limit, timeout or cancellation, or its report is empty or cut off
- Check: Before giving the task out again, read the end of its log and its files, and list each part as landed, partial or missing. Save and recheck valid work and findings, fix or revert partial edits, and give out only the rest.
- Why: Often only the report was lost, and starting again overwrites finished work or builds on edits that nobody has reviewed.

### L-1166 should When you want to continue an earlier worker or send it a follow-up
- Check: Resume only by the identifier saved when it started, never by picking the latest; if unknown, start a new worker with a full brief. State the commits, files and outputs you can see, and allow it to report lost results as missing.
- Why: The latest worker may belong to another task, and a worker asked for results it no longer has may guess them.

### L-1167 should Before you stop, restart or replace a running worker, test suite, long check or monitor
- Check: Read its progress, results and file changes from disk; note the last finished step, the time left and whether the change affects only a later step. Let a nearly finished, still useful run end; otherwise restart from the last valid record.
- Why: A stop on an impression throws away nearly finished work or leaves partial changes that nobody knows about.

### L-1168 should When a delegated worker is reported as completed
- Check: Before you accept or continue its work, record the changed files, whether the required report exists, a search for deliberate test defects left in the source, and a fresh run of the affected suites.
- Why: The status only means that the worker stopped, and it can stop in the middle of a task.

### L-1169 should When a job or build was killed, timed out or is recorded as never run
- Check: Before any other diagnosis, list the files it left, check the installed dependencies against the lockfile, and run the build again, recording its own exit code.
- Why: A half-installed dependency looks like a fault in the code, and finished work is recorded as never done.

### L-1170 should When you write a script that starts several workers
- Check: Put every worker call inside a retry, and tell every worker to continue from what is already on disk. Refuse to run a script in which any worker call lacks the retry or that instruction.
- Why: Interruptions are normal in long runs, and one unprotected call can lose its work and stop the whole run.
