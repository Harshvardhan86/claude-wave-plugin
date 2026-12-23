# implementation
Question: none; phase topic of TDE-GREEN
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0151 must When a failure is called pre-existing, known, unrelated, outdated or environmental
- Check: Run the same test on the base commit and on the version users run today; failing on the base does not clear the release. Give each failure a root cause and a planned repair, or a ruling from the user, never from its reporter.
- Why: The label tells the next person not to look, so a new regression ships as an old one.

### L-0152 must When one script or one check builds the product, starts it and then runs the tests
- Check: Run each stage only if the one before it succeeded, and ignore tests that ran after a failed stage. Record the build's own exit code, proof of start-up and the test counts with the commit built.
- Why: After a failed build the tests run on left-over output and judge code that no longer exists.

### L-0153 must Before you draw a conclusion, good or bad, from a running system or a page it serves
- Check: For every component, compare the identity it reports (image digest, bundle hash or version endpoint) with the build under test, and record both beside the results. Load pages with the browser cache off.
- Why: An old process, a stale file or another server on the same port answers as confidently as the new build.

### L-0154 must When a test is offered as proof of a fix, or was written after the code it covers
- Check: Undo the fix, confirm that the undone code is what ran and watch the test fail, then restore it, watch the test pass and keep both outputs. Repair or replace a test that stayed green, or label it as unable to fail on the old code.
- Why: A test that passes with and without the fix proves nothing, and nobody knows until a defect passes through it.

### L-0155 must When the tests for a change with several parts pass for the first time
- Check: Have someone other than the author undo or break each separate part of the change in turn, call sites included. Record the test that fails for each, and keep the task open until every important part has one.
- Why: A green suite can leave whole parts unprotected, because a fixture skips the changed path or an assertion can never fail.

### L-0156 must When a new test stays red and the implementer believes that the test is wrong
- Check: Leave it red with the proof, show whether it reaches its assertion, and have someone else rule on it from the agreed design. Repair the harness, never swap in a weaker test, and show it pass on good code and fail on broken code.
- Why: A test edited to fit the code gives false proof, and code bent to an impossible assertion damages the product.

### L-0157 must When the diff of a finished change edits or removes tests that existed before it
- Check: List each changed assertion as old, new, reason and the test that now covers the old guarantee, and have a reviewer who did not write the code confirm it. Run whole files and refuse any unexplained drop in the number of tests.
- Why: Fitting an assertion to new code hides a regression, and a deleted test cannot fail.

### L-0158 must When a report or a test claims that a wrong value, input or action is refused or double-checked
- Check: In a scratch copy, remove exactly that guard, or put in each wrong value it should catch, and confirm that the test named for it fails, not merely some test. Keep one row per guard with the failing test; return a claim without one.
- Why: Overlapping guards let a test pass for the wrong reason, so a guard can later vanish with the suite still green.

### L-0159 must When a wave or a fix has added production files, modules or shared helpers
- Check: List each one with its number of references outside tests, and wire in or remove any with zero. Give each feature a test that starts from the page a user opens or the request a client really sends.
- Why: Code with a full set of green tests can still be out of reach, so the accepted behaviour is missing in the product.

### L-0160 must Before you start a service or run a built bundle for a test
- Check: Print the address of every service and data store it resolves, read from the build itself, and refuse to start unless each one is on the list of test instances. Be strictest when the start can reset data.
- Why: A default configuration or a production build can reach a live system, and a reset option then wipes real data.

### L-0161 should When a change touches a rule or an area that has disabled, slow or scheduled tests
- Check: List every suite that is off by default and reaches the changed code. Run each one on this commit before the merge or record a written waiver, and mark what only an unrun test covers as unverified.
- Why: A normal green run leaves these suites out without saying so, and the regression appears later.

### L-0162 should When a suite cannot run because the computer is busy or a service is missing
- Check: Record it as not run, with the reason and the condition that releases it, and run it as soon as that condition is met. Accept the phase report only when every queued suite has a result.
- Why: A suite that never ran looks like a passing one in every later summary.

### L-0163 should When a script has renamed, migrated or replaced something across many files
- Check: Write the check for leftovers separately, with a broader pattern and no file-type filter; allow only listed exceptions. Show that it catches a planted leftover in a form or file type the script would miss.
- Why: A check that shares the pattern or file list of the rewrite shares its blind spots and reports clean.

### L-0164 should When a delegated worker reports code as done with green tests
- Check: Compare the change with the base and reject every added skip, disable or focus marker without a recorded approval. A separate agent measures the outcome against the specification and opens any visual result; the note names both.
- Why: The worker's tests can share its misunderstanding or be switched off, so a green suite can hide a serious fault.

### L-0165 should Before you claim that a fix works
- Check: Show a test or a recorded trace that starts at the real entry point, uses the deployed configuration and reaches the changed line. A passing unit test on the function is not enough.
- Why: A correct fix can sit in a component that the deployment never loads.

### L-0166 should Before scanners are dispatched on a finished implementation
- Check: Delete the build output, then build and run the full tests from empty. Record the command, exit status, test count and commit in .wave/green.md, and dispatch no scanner until that record exists for the current commit.
- Why: Old build output hides faults that a clean build shows at once, so scans approve code that was never compiled.

### L-0167 should When a failing test suggests a gap in the product
- Check: Search for another test or a sibling code path that states the current behaviour is correct, and cite the result before offering a product fix. If one exists, suspect the failing test first.
- Why: Changing the product can turn the suite green while it widens a permission or brings back an earlier defect.

### L-0168 should When you replace a missing function with an empty one so that a build passes
- Check: Mark the stub with a searchable tag and a responsible person, and make the release check fail while one remains. Check at once whether any released version already contains it, and record the answer.
- Why: A stub compiles without complaint and then does nothing when a caller depends on it.

### L-0169 should When a wave adds a background component, such as a scheduled job or a queue consumer
- Check: Name the file and line that starts it. One end-to-end test waits for a real result at the final receiver, with no stand-in for the call that starts the component.
- Why: A component that is built but never started produces only silence, while its unit tests stay green.

### L-0170 should When a job runs at a fixed time and calculates its own next run
- Check: Test a wake-up just before, exactly at and just after the slot, and expect exactly one run each time. Record every run and every missed slot where an administrator can see them.
- Why: A job that wakes early can count the current slot as done and silently skip a run.

### L-0171 should When a branch depends on a setting or flag that may never have been assigned a value
- Check: Give the field an explicit initial value. A test builds the object with arbitrary starting contents as well as with empty ones and expects the same branch.
- Why: An unset field behaves correctly most of the time and silently takes the wrong branch on the rest.

### L-0172 should When you write or change code that removes secrets from text before it is stored or shared
- Check: Remove whole key blocks, then labelled values, then bare tokens; test flags, piped input, headers, cookies, login addresses, prose and a cut-off block. If removal fails, store nothing and count the loss, proven by a step that throws.
- Why: A small pattern that runs first leaves part of a secret readable, and a stored secret has already leaked.

### L-0173 should When code or a script deletes or moves files chosen by a variable, a pattern or a setting
- Check: Send every path through one shared function that refuses anything outside an allowed folder and any tree without your ownership marker, when listing and just before deleting. Test parent references, links, the root and a home folder.
- Why: One wrong value can erase personal files, and a path can point elsewhere by the time it is deleted.

### L-0174 should When you add an optional step to a job that already works
- Check: Run the step after the main output is complete and isolate its failures. Tests make it fail, time out and receive oversized input; each asserts that the main output is complete and the skip reason is logged.
- Why: A failure in an extra feature otherwise stops the core result.

### L-0175 should Before you label a test that sometimes fails as flaky or as test noise
- Check: Repeat the test and count the results, then trace one failing case through the product code before calling it test noise. The recorded verdict cites the counts and the traced path.
- Why: A real concurrency defect that loses data can be dismissed as a quirk of the test tool.

### L-0176 should When a fix for a concurrency or load-sensitive defect is ready
- Check: Run the instrument that exposed the defect before and after the fix: fault visible, then gone. Repeat the fixed run several times under artificial processor load and record the pass count.
- Why: A passing rerun on an idle computer cannot be told apart from lucky timing.

### L-0177 should When a recurring job can meet an item or decision that it has already recorded
- Check: Treat the repeat as success and isolate any item that fails. One test runs the job twice on the same input and expects both to complete; another includes one failing item and expects all others to finish.
- Why: One item that was already handled makes every later run fail.

### L-0178 should When an object that starts background work can be replaced, removed or closed
- Check: Cancel the work or wait for it when the object goes away, and refuse background work that can outlive its owner. A test removes the object while its work is running.
- Why: The background work goes on using an object that is no longer valid.

### L-0179 should When a component that keeps pending replies can be reset, reconnected or closed
- Check: Resolve or reject each pending entry with a stated reason before removing it. A test with a time limit resets the component while a reply is pending and asserts that the caller returns.
- Why: A waiter that is simply dropped never returns, and its caller hangs for good.

### L-0180 should When a change adds a service, route, permission, migration or other item that some test counts
- Check: Compare the live set with a checked-in list, one test per kind of item. Whoever adds an item updates the list in the same commit and runs that test, even if selection by changed files omits it; a reviewer reads the difference.
- Why: A new item can ship unreviewed behind green feature tests, or fail only at the end of a long gate.

### L-0181 should When you insert faults by script to test a suite
- Check: Require exactly one match per edit, read the changed line back and confirm that it alters a value the assertion uses. Print applied against planned faults; fail when they differ or when a control fault that must be caught survives.
- Why: A fault that changed nothing gives the same green as a weak test, and skipped faults look like complete coverage.

### L-0182 should When a worker's report mentions a behaviour change to be aware of
- Check: Map each announced change to the criterion it serves and to a named test that fails when the change is reverted. A change without a criterion is unintended; a change without such a test is unprotected and needs one before acceptance.
- Why: A side effect mentioned in passing widens the scope, or is undone later with every related test still green.

### L-0183 should When a change to a timer, helper or test harness turns failing tests green
- Check: For each test turned green, insert the fault it was written for, or a close variant, and see its assertion fail. Put the inserted fault and the failing output in the report.
- Why: A repair can remove the stimulus and leave an assertion that can never fail.

### L-0184 should Before the implementation phase or a fix round closes
- Check: List each test named in the design with the file and name of the real test and its last result. No row is empty; a missing test is a high-priority defect.
- Why: Planned tests go missing without notice, and the missing one may guard the next defect.

### L-0185 should When you read the result of a build-and-test command
- Check: Decide from the test tally of a build newer than the last source change, never from a wrapper's exit code alone. Confirm that the names of new tests appear in the output.
- Why: Wrappers, stale caches, overlapping builds and unregistered test files each give a false green.

### L-0186 should When a change moves a route, first screen, sign-in step, layout, visible text or test identifier
- Check: Search all test folders and shared helpers for the old value and update every match in the same change. The report lists the search terms, the matches and the result for each.
- Why: One outdated wait in a shared helper stops every test that uses it at the first step.

### L-0187 should When a full test run or gate fails, before anything is repaired
- Check: Label every failure as real defect, faulty check or outdated contract. Prove a repaired check on a good and a bad case; for an updated expectation, show a changed input that still fails.
- Why: A wrong label either hides a defect or destroys a useful check.

### L-0188 should When deliberately failing tests were committed on their own branch
- Check: Keep the implementation in one line of history on top of that branch; never merge the failing branch in. Before a release merge, list the merge commits and refuse any whose merged-in tip fails by design.
- Why: One inner merge of failing tests leaves a finished branch that cannot pass a check of its merges.

### L-0189 should When a large block of tests fails at one step or one locator
- Check: Before any product change, record the helper the tests share, its number of callers, and a direct check of the product's data and responses. If the helper encodes an older contract, repair the helper.
- Why: A product change made only to turn the block green can bring back a defect that was already repaired.

### L-0190 should When a behaviour change may have made existing tests outdated
- Check: Run the complete suites and list every suite of the project with its count. Trust a selection by imports, phrases or history only after replaying it on a past case that it should have caught.
- Why: Selection by imports, matching phrases or commit history can each miss the one test that breaks.

### L-0191 should When a typed codebase changes and the test runner has its own type checking
- Check: Run the full compiler on every changed package and record one result for each. Report green only with zero compiler errors on all of them.
- Why: The type check of a test runner may cover only a few files and stay green over code that does not build.

### L-0192 should When one unattended run contains several test suites
- Check: Wrap each suite in its own time limit and print passed, failed or timed out for each one. After a timeout, go on with the other suites and open a defect for the hang.
- Why: One hanging test can hold an unattended run for hours without reporting any failure.

### L-0193 should When style, query, markup or template text is embedded in a string of another language
- Check: Never use the host string's delimiter inside the embedded text, comments included. A lint rule enforces this, proven with one planted failing case and one harmless case.
- Why: The delimiter ends the string early and breaks the build with an error that seems unrelated.
