# fix-rounds
Question: none; phase topic of BF-BC,BF-ES,BF-SEA,BF-DS,BF-BSEA,BF-TEET,BF-BTEET
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0292 must When the faulty code behind a defect is found and you are about to fix the reported place
- Check: List every match of the pattern in the whole repository, tests included, as fixed with a test, safe with proof, or deferred in the backlog. Add one shared home or a tree-wide check that catches a planted copy and passes a harmless one.
- Why: The reported place is only the first one noticed, and unfixed siblings or later copies bring the same fault back.

### L-0293 must When a defect is reported as fixed
- Check: An agent that did not write the fix replays the original failing input through the same trigger on the final files: it fails without the fix and passes with it. The report shows commands, output and open and closed counts.
- Why: A plausible change can repair a neighbouring path, and a green suite may never have seen the defect.

### L-0294 must When a batch of findings is about to be reported as fixed, or is reviewed again
- Check: Start from the merged list of all findings, not the fixer's reply. Each finding has one row with change, test and a verdict (fixed, partly, not fixed) read at the final commit and in every built copy; rows equal findings.
- Why: A blanket statement hides findings that were skipped, never briefed or corrected in only one of several copies.

### L-0295 must When a round of fixes has passed its tests, before the next phase starts
- Check: Reviewers who took no part in the fixes get the criteria and the exact commit range, try to break the change and trace every caller of the changed code. Their report names the range, the callers and each new defect.
- Why: Fixes bring new serious defects through paths that their authors and their own tests did not consider.

### L-0296 must Before a fix round changes product code with no failing test on record, or edits an existing test
- Check: Record a test that fails at its own assertion on the unfixed code; a setup crash does not count. The fix report names that test for each change and gives a contract reason for each edit to an existing test.
- Why: Untested fixes, and tests bent to match the code, turn the suite into a mirror of the defect.

### L-0297 must When a fix agent reports that it is done and names the tests it ran
- Check: Someone else selects the affected suites from the diff and the guards it could trip, not from the agent's list, and runs them on the current commit. The report gives the selection, the commit and the pass and fail counts.
- Why: Repeating the author's own list repeats its blind spot, and the failure surfaces late in a long run or after the merge.

### L-0298 must When a fix touches threads, locks, startup, shutdown, timeouts or their error handling
- Check: Two fresh agents try to refute it in writing: does each handler catch the error really thrown, does the guarantee hold on timeout, did a hang become a silent no-op, can anything complete twice?
- Why: A careful-looking fix of this kind can turn a hang into a crash or into work that is silently lost.

### L-0299 must When a check fails on correct work, or you are about to repair or narrow a check
- Check: Teach the check to tell the cases apart. In every place it runs, compare the count of covered items before and after, and show that an inserted violation is caught and the harmless case passes.
- Why: The easy repair turns a loud false failure into lasting silence, because a check that covers nothing still reports success.

### L-0300 must When a failure or data problem is reported for a few named people or records
- Check: Before repairing any, search all records, retained logs and past runs for the same signature with a saved read-only query. Record the number affected beside the number reported.
- Why: The person who reports is rarely the only one affected, and the others keep failing or keep wrong data in silence.

### L-0301 must When a test or failure comes and goes, and someone proposes to close, rerun or tolerate it
- Check: Keep a defect open, not a list of tolerated failures, until the mechanism is found. Close it only after the unfixed and fixed builds ran equally often under the same load, or in a forced losing order, and the unfixed one failed.
- Why: Intermittent failures are often real defects, and one passing run on an idle computer does not show that the cause is gone.

### L-0302 should When a worker or another team hands you a repair or a conflict resolution
- Check: Read the whole diff, not its summary, and list each hunk with its finding and reason. Send back a hunk that has none, or that changes real data only to make a validator pass.
- Why: A wrong hunk can sit beside a correct one, and a change made to please a check can silently damage real data.

### L-0303 should When a fix adds a value to a documented closed set, such as a status, reason or error code
- Check: Map it to an existing value, or amend the criterion in the same commit with approval. The fix report lists each new value as mapped or amended, and a test compares the code with the documented set.
- Why: The set grows unnoticed while the tests stay green, and consumers that check the documented set reject the new value.

### L-0304 should When a fix or closure waits because a note, ruling or dependency says to leave the item alone
- Check: Using the source of the deployed version, not a branch or a plain text search, list the held items beside the stated reason and mark each as really covered or released. Fix the released items in the same round.
- Why: A hold that is true for one path gets applied to a whole surface, and serious defects that nothing blocks stay open.

### L-0305 should When you review someone else's change to a check, a scanner or an assertion
- Check: Build at least one defect that the author did not think of, aimed at the new condition, and run the check on it. Report the counter-example and whether it was caught.
- Why: A proof by the author tests the author's idea of the problem and leaves the blind spot in place.

### L-0306 should When a fix round changes tests and no production code
- Check: Compare the test tree before and after by script. Report removed tests, added skips, deleted assertions, dropped expected data and changed thresholds, with a written reason for each count above zero.
- Why: A suite that turned green by lowering its own standard looks the same as a real repair.

### L-0307 should When a fix is merged but not yet released
- Check: Keep the defect open under a name that says what a user would notice. Close it only after showing that the deployed version contains the fix commit; a conditional release names a person and a trigger.
- Why: A merged fix protects nobody, and the defect keeps reaching users while the record says fixed.

### L-0308 should When a fixed component is loaded from more than one build, vendored copy, pinned version or overlay
- Check: For each gate, package and installation, name the artefact it really loads and show the fixed symbol inside that artefact. Until then the fix counts as unverified.
- Why: The fix sits in one copy while the gate runs another, and the pass proves nothing.

### L-0309 should When you fix a shared template, library or pipeline that others pin by revision
- Check: Keep a table of every consumer with its pinned revision and whether that revision contains the fix. The defect stays open while any consumer is without it.
- Why: Consumers pinned to an older revision keep the defect, and nothing tells anyone.

### L-0310 should When a gate fails and other tests failed in recent runs, even if they pass when run alone
- Check: Let the running gate finish, then make one list of run, test, cause group (shared state, timing, load) and fix that covers all runs of the last three days. Repair the whole list in one round and run the gate once.
- Why: Repairing only the failures just seen lets another member of the same group fail the next full run.

### L-0311 should When a second fix to event sorting, a latest-wins rule or replay logic has been refuted
- Check: Before another round, write a table of what each round changed and broke. If the sort key does not show which entry should win, give each entry one fixed number when it takes effect, and test the orderings with generated faults.
- Why: Adjusting a key that does not carry the real order never converges, and each round can add a new defect.

### L-0312 should When you correct a wrong file, permission or stored value by hand or at start-up
- Check: Find every process that can create the bad state again, such as log rotation or a cache writer, and fix it there. Inspect the state again after the service has done real work and after the next such cycle.
- Why: The process that made the wrong state makes it again, and the same failure returns days later.

### L-0313 should When a reported defect resembles one already repaired, or its fix is believed shipped
- Check: List the branches that contain the repairing commit and say whether the release line is one of them. If it is not, port that fix and give a reason for each test expectation you change.
- Why: A finished fix can sit on a side branch while the delivered line keeps the defect and the work is done twice.

### L-0314 should When two or more fix rounds on a crash, restart or ordering defect each reveal one more fault
- Check: Stop fixing point by point. Write a test that generates the fault combinations and asserts the invariant after each restart; on the unfixed code it must find the known defects again.
- Why: Point fixes close only the sequences already found, and some of them introduce the next defect.

### L-0315 should When two fix or review rounds have not closed an item and another round is about to be requested
- Check: Start no further round without the user's decision. Show one row per round (attempt, new findings by severity, caused by the last fix or not), the requested items not started, and ranked options; park the item and start waiting ones.
- Why: Small fixes can use up many rounds without converging while the rest of the requested list stays untouched.

### L-0316 should Before asking another team or an outside party to fix a defect
- Check: The fix plan names who controls each layer on the path. If a layer you control can close the defect, fix and prove it there in this wave; otherwise state why the request must go out.
- Why: A small local fix waits on someone else's approval while the exposure or the blocked delivery stays open.

### L-0317 should When someone proposes to raise or lower a timeout, a wait or a hang guard in a test
- Check: If the larger limit is the only effect, send the fix back for a test that forces the losing order, and fix that cause. Any limit that still changes carries the measured time, its date and a recorded decision.
- Why: A longer limit makes a race rarer or hides a slowdown, and leaves the cause in place to fail a later run.

### L-0318 should When claiming that tests cover a finished fix, above all tests written with or after it
- Check: In a disposable copy, undo that fix alone and record which tests fail; if none fails, the fix is not covered. Restore the file and show that its checksum matches the original.
- Why: A fix can ship with tests that would pass just as well without it.

### L-0319 should When it is decided to stop work on a kind of defect that still has known gaps
- Check: Commit one file that lists the covered cases with evidence and every uncovered case with a command that shows the gap. State the worst severity, and run each command once.
- Why: Without a written limit, later readers take partial protection for full protection.

### L-0320 should When one message, mail, label or screen text proves untrue
- Check: Before fixing any, list every sentence of that feature in every state, with a true or false verdict and its source. Fix all the false ones in one change, with a test per state.
- Why: The same kind of error sits in the neighbouring sentences, and repairs one at a time leave users to find them.

### L-0321 should When a fix adds or changes a shared helper that blocks double calls, undoes work or stops early
- Check: Beside the unit test, add one integration test per kind of real caller, through its public interface, that asserts event count, order and final state.
- Why: A mock caller shows the ideal use, while a real caller may return early and never reach the fixed code.

### L-0322 should When an exploratory or one-off scenario finds a defect
- Check: Add the scenario to the permanent test suite in the same wave as the fix. The defect record names that permanent test; without one it stays open.
- Why: The scenario that proved its worth is thrown away, and the same defect is free to return.

### L-0323 should When you close a crash or a race that appears in only one environment
- Check: In that same environment run the unfixed build as a control and the fixed build, many times each and equally often, changing nothing else; the control must crash. Report a pass elsewhere only as no regression.
- Why: A pass in an environment that never showed the crash proves nothing about the fix.

### L-0324 should When a finding is closed by adding a new flag to a build or check tool, such as a strict mode
- Check: Search for callers of the new option and set it in every build and gate command that people really run. Add a test in which each wrong setting fails.
- Why: Reports call the gap closed while no command uses the option.

### L-0325 should When a fix converts, strips or reshapes data in one of several save or send paths
- Check: List in the fix record every other path that writes or sends the same data, and route each through one shared encoder. One test per path checks the payload it really sends.
- Why: A second path bypasses the fix and keeps sending the wrong shape.

### L-0326 should When you re-check a change after a fix and must choose how many tests to run
- Check: Run the tests that the diff selects, more if a widely used file changed, and the full suite for shared infrastructure and before merge, push, release or wave close. The report states which ran, and on which commit.
- Why: Hours go into full runs for small changes, or a green selection is reported as a green suite.

### L-0327 should When a failure proves to come from a test, fixture, helper, scan or other check, not the product
- Check: Log it as a high-priority defect with its root cause and a list of sibling cases, and fix them all in the same wave. A passing rerun or a patch at the one failing test does not close it.
- Why: Failures dismissed as test noise come back, block later runs and can hide a real product failure.

### L-0328 should When a small defect or missing case is found during a wave and could be left for a later one
- Check: If the fix is in scope and can be verified now, the question to the user puts it first, with its size, its test and the cost of repeating the gate. Deferral comes second, with its consequence.
- Why: Small deferrals pile up and are rarely picked up, and some of them ship lost data or a false message.

### L-0329 should When one system in a chain is reported as slow or stalling
- Check: Before proposing a fix, join the logs of the systems before and after it on a shared identifier, correct for clock differences, and report the share of total time per stage.
- Why: Most of the delay can arise outside the system under study, so the fix goes to the wrong place.

### L-0330 should When a failure is blamed on a change only because nothing else seems to differ
- Check: Name the path from the change to the symptom and prove that it ran in the failing scenario. Repeat the version that was green before under the same conditions.
- Why: Timing or load may be what really changed, and the earlier green may have been one lucky quiet run.
