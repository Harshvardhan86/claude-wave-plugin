# gates
Question: Are you about to start, judge, cite or repair a test run, a gate, a guard or another check?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-1217 must When a report says a failing test was already broken or has nothing to do with the change
- Check: Run the same tests on a clean copy of the commit where the work began (for a deployed system, the installed build) on the same computer. Accept the claim only if each fails there with the same message; otherwise treat the failure as new.
- Why: Real regressions are dismissed as familiar noise and are found much later, or never.

### L-1218 must When a green run of a whole suite is used as evidence
- Check: Compare the test files on disk with the files named in the run report, and the executed count with the last known total. Fail the gate on a missing file or an unexplained drop, even with exit code zero.
- Why: A loading error, an unregistered file or an early exit removes tests without reporting one failure.

### L-1219 must When a run of newly added tests, or of tests picked by name, tag or path, reports success
- Check: Compare the executed count with the number you meant to run, and find each new test by name among the executed ones; fail on zero, a difference, or a missing or disabled test. Prove it once with a filter that matches nothing.
- Why: A filter that matches nothing, a cached file list or an outdated test build drops tests and still reports success.

### L-1220 must When you write or change a check, scanner or cleanup tool that searches or compares items
- Check: Its result line gives the number of items examined, and passed, failed and did not run have separate exit codes. Too few items or a missing result line blocks the caller; a test with an empty input proves it.
- Why: A tool that examined nothing returns the same clean result as a real pass and is then quoted as proof.

### L-1221 must After you install, move or change an automatic guard or its settings entry
- Check: Read its command back from the live configuration, then insert one violation through the real trigger in every place it must cover. Call it active only after you saw it refuse that and let a harmless action through.
- Why: A wrongly nested entry or an early return leaves a correct guard that never fires.

### L-1222 must When a test or its shared setup fails and the tests after it are skipped
- Check: List every skipped test and unreached assertion beside the failure that blocked it, as not run. Once that failure is fixed or waived, run each of them before calling the suite green.
- Why: A broken group reports only its first failure, and the defects behind it surface at the final gate or never.

### L-1223 must When you add a guard that reads input, a rules file or the output of another command
- Check: State in its header what it does when it breaks: a convention guard allows and prints that nothing was enforced; a guard on a destructive or release action refuses. Test it with bad input, missing data and an internal error.
- Why: A broken guard otherwise stops all work, lets an irreversible action through, or passes for a clean check.

### L-1224 must When you compare two test runs, or judge a branch against a trunk that already has failures
- Check: Compare the sorted names of passed, failed and skipped tests, not the totals. Accept only when every test that passed before still passes and every test red in both runs fails with the same message.
- Why: Equal totals can hide a new failure behind a repaired one, or a new break inside a test that was already red.

### L-1225 must When a suite runs in several parts, or tests are added to a suite that is split
- Check: Compare the test ids executed in all parts together with the runner's own full listing. Print every test that is missing and refuse a pass when the lists differ.
- Why: A test that belongs to no part, or a part that was lost, vanishes while every remaining part is green.

### L-1226 should Before you run tests that compare output with stored expected results
- Check: Check that neither the command nor its environment sets a record, update or accept mode. Re-record only in a separate, reviewed run with a written reason, and never count that run as a pass.
- Why: In such a mode the test compares nothing and passes, so an outdated expected result ships as green.

### L-1227 should When a test run reports skipped tests, or its tests need a tool or a compiled part
- Check: Have the suite build or fetch each prerequisite, or stop loudly without it. Group the remaining skips by reason with counts, name those that cover the changed area, and fail the gate on any unexplained skip.
- Why: A skip caused by a missing part looks like a pass and overstates the proof.

### L-1228 should When a commit, push or release is let through because a stored test result says pass
- Check: Have the run store a hash of the content it tested, untracked files included. The guard computes the hash again and refuses when it is missing or different; the age of a log file is never proof.
- Why: A fresh green log from a different tree lets a broken tree through.

### L-1229 should When a check is loosened or rewritten to stop a false positive
- Check: In the same change, run the old and the new version on the same inputs and explain every finding that disappeared. Keep one real defect the old version caught as a permanent test that must still fail.
- Why: A falling failure count looks the same whether the check was repaired or blinded.

### L-1230 should Before you rely on branch protection or an access rule
- Check: Attempt one harmless violation on a throwaway target, as an identity that is not exempt. Record the action, the exact refusal message and proof that nothing changed.
- Why: A rule set can be switched on and still be empty, which gives confidence without protection.

### L-1231 should When somebody waives a required step or accepts a known gap
- Check: Record the step, the person's exact words, who gave or relayed them and the commit ids, and leave the step's success marker absent. The gate ignores the waiver once the head no longer matches those ids.
- Why: A hand-made marker claims a proof that does not exist, and an open-ended waiver excuses changes nobody considered.

### L-1232 should When old logs or result files lie where a new run will write its own
- Check: Delete the old result files at launch and write the run id and commit into every new one. The reader rejects a result whose id or commit is missing or belongs to another run.
- Why: A leftover result makes a job that died early look complete, with the outcome of an earlier run.

### L-1233 should When a suite has tests that are off by default or run only if a real system is reachable
- Check: Before a release, enable and run them all, and report executed and skipped counts. Fail the gate when the real system was up and fewer real-system tests ran than a stated minimum.
- Why: A default skip or a faulty availability check keeps the suite green while the real system was never tested.

### L-1234 should When you write a guard or lint that forbids or limits an action
- Check: List every route to the action, such as a subcommand, a raw interface call, a plugin or a script launcher. Put one violation per route into a test and show that each one is caught.
- Why: A check on one route leaves the others open, so the same mistake passes unseen.

### L-1235 should When a script pipes a test or gate command into another command, or waits for its result
- Check: Have the run write its own exit code to a result file. The waiting script checks a completion marker or the start time, not only the process number, before it reads that file.
- Why: The last command of a pipeline hides the failure, and a reused process number points to another program.

### L-1236 should When a gate script starts the real workload through a wrapper, a container or a remote shell
- Check: Print both the inner and the outer exit status in the result line and fail if either is not zero. Run the script once with a workload that is forced to fail, and expect it to fail.
- Why: An outer success code hides an inner failure, so the gate passes a run that never succeeded.

### L-1237 should When the build of the code under test fails before a test run
- Check: Stop and report the failed build. Before any run, compare the source commit recorded in the image or package with the commit under test, and refuse the run when they differ.
- Why: A fallback to an older build reports a pass for a change that was never executed.

### L-1238 should When a script stops because the file that says a step was passed is missing
- Check: Only the gate script writes that file. If the project has no such gate, say so, run the checks that exist and report their results; never create the file by hand.
- Why: A handwritten pass claims checks that never ran.

### L-1239 should When a tool decides pass or fail from report files that it finds on disk
- Check: Record the origin of each report file and refuse any that a test fixture could have written. Prove it by planting a forged report in the tree and expecting a refusal.
- Why: Evidence that the test suite can write itself can forge the very result it is meant to support.

### L-1240 should When pass or fail is decided by searching a test log for a failure word or mark
- Check: Read the runner's machine-readable report or final summary, never lines with a failure word or mark. Test the parser on a log with a passing title that contains the word and a test that is expected to fail.
- Why: Failure words appear in harmless output, and a part with real failures can be reported as passed.

### L-1241 should When a long gate or suite was stopped, replaced or cut off before its last test ran
- Check: Record it as not run, neither pass nor failure, list each job and assertion it never reached, and run those first on the new candidate. If it keeps dying, split it into fixed parts that together equal the full test list.
- Why: A run that stops part-way proves nothing, and restarts keep leaving the same last checks untried.

### L-1242 should When someone wants to excuse failed tests as flaky, chance or caused by system load
- Check: Rerun the suite, compare the failing names, and run each test alone on an idle computer; the same set twice or a failure alone is a real defect. List any excused test by name with the load, both results and any earlier record.
- Why: Real failures are waved through as instability, and an unnamed exception hides the next one.

### L-1243 should When a guard refuses a step that looks harmless
- Check: Propose the exact narrower rule for approval; do not delete the rule, exempt yourself or open a privileged approval. Tests keep the original bad case refused and the harmless one allowed.
- Why: Dodging the rule brings back the failure it was written to stop and lets dangerous actions through.

### L-1244 should When a run of several stages is judged by one sign, such as a done marker or one exit code
- Check: List the exit code of each stage and the pass and fail counts of each suite, and derive the overall result from that list. A stage with no recorded code is a failure.
- Why: A done marker hides failed stages, and a dropped connection makes a good run look failed.

### L-1245 should When an intermittent failure takes down every test in one job and none in the others
- Check: Print a fingerprint of the built files in every job log, and compare the failing jobs with the passing ones before forming any theory about the tests.
- Why: The build itself can differ from run to run, and the time goes into tests that are not at fault.

### L-1246 should When a test or load run prints a counter, a warning or a timing figure
- Check: Map each printed counter to a threshold that can fail the run or to the role that reads it. The run fails on a counter that is missing from the map or over its threshold.
- Why: Warnings that nobody is asked to read are printed run after run and never treated as evidence.

### L-1247 should Before the first change in newly started work that counts on guards to refuse unsafe actions
- Check: Try one harmless action that must be refused and find its log entry. Stop if the refusal or the entry is missing, and keep the log line with the record of the work.
- Why: A guard that failed to load blocks nothing and logs nothing, which looks the same as a day without violations.

### L-1248 should When you write or change a gate
- Check: Store one good example that must pass and one broken example that must fail next to the gate. A test in the normal suite runs both on every change of the gate.
- Why: A proof made once says nothing about the gate after its next edit.

### L-1249 should When only part of a suite is about to be run because the test server is busy
- Check: Queue the whole suite or use another server. Only the person the work is for may approve a smaller run; its report says which part ran and which did not, and it never counts as the final gate.
- Why: A selected subset misses regressions elsewhere, and they surface at release time.

### L-1250 should When a gate or a test stack selects which build to run
- Check: Choose the build by the commit it was made from, never by a nickname, and refuse it when that commit is not in the repository.
- Why: A nicknamed build can outlive the only copy of its source, and then its results cannot be reproduced.

### L-1251 should When a script derives pass or fail from many log files
- Check: Require a positive sign of a real run in each log, such as a test count or a closing summary; list the logs that lack it and stop with an error. Try the script on a log that holds only a setup error.
- Why: A log that holds only a setup error looks like a genuine failure and produces false claims.

### L-1252 should When you write or repair a guard that decides from the text of a shell command
- Check: Match the program only where it would run, past separators, wrappers and assignments, and tie each option to its own command. Tests refuse plain, wrapped and chained forms and allow a quoted mention and a help call.
- Why: A plain text match refuses notes that mention the action and misses the same action behind a prefix.

### L-1253 should When a test process exits abnormally after its tests have finished
- Check: Accept the run only if the tally is complete with the expected count and zero failures, and the exit code is on a written list of known teardown codes with reasons. Anything else fails the gate.
- Why: Obeying the exit code alone turns good runs red, and ignoring it hides a crash in the middle of a run.

### L-1254 should Before you start a full test gate on a shared computer
- Check: Refuse to start while the load is above a measured limit, and hold other builds and suites until the gate ends. Record the load at the start, at the end and beside every timeout.
- Why: Competing load causes timeouts and crashes that look like product failures and cost a full rerun.

### L-1255 should When a new or throwaway test script reports a failure, or a gate tells you to revert work
- Check: Compare the flagged evidence with the product source and the real artefact, and record "instrument defect" or "product defect" for each failure before any fix or revert starts.
- Why: A new check is at least as likely to be wrong as the work it judges, and obeying it can undo correct work.

### L-1256 should Before you edit an automatic guard that running work depends on
- Check: Edit a copy, run its tests on the copy and have someone else review it. Back up the original, replace it in a single move, and note the change in the handoff.
- Why: A half-saved guard blocks or misjudges every action of all the work in progress.

### L-1257 should When a limit such as permitted load or run time is raised for one gate run
- Check: List every check in the chain that enforces the limit and feed them all from one setting. The preflight prints the limit as each nested check reads it, and all values are equal.
- Why: One nested check that keeps the old limit stops the whole run late.

### L-1258 should When you install for a whole computer a guard that was written for one project
- Check: Make its first step check that the event concerns that project, and exit cleanly if not. Tests prove a block inside the project, also when started from another folder, and a pass in an unrelated project.
- Why: A crash or a rule in one project's guard can block the work of every other project on that computer.
