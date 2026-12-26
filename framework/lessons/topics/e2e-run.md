# e2e-run
Question: none; phase topic of TEET,BTEET-X
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0366 must When a planned walk or live probe is about to be skipped or postponed
- Check: Compare the planned walks and probes with those that ran; walks start from an empty, cold state. Each has evidence or a waiver from the user; any other is listed as not verified, with its steps, and blocks the release.
- Why: Unit tests that share one setup assumption are all blind in the same place, which is where the skipped walk would have looked.

### L-0367 must When a browser or end-to-end run ends green and nobody has opened its recordings
- Check: For each high-stakes test, open one recording and one screenshot and write one line: file, moment, what is visible. Quote pass and fail counts only from the log of this same run.
- Why: Tests with weak assertions pass while the screen is wrong, and a count from another run hides failures.

### L-0368 must When you verify a permission, a block, an isolation rule or a feature switch
- Check: On the running system, record one refused attempt by an account proven to have no special rights and one complete permitted journey by an ordinary account. Record the value in force at run time, including stored overrides.
- Why: A restriction can be configured correctly and still stop nobody, or be so wide that it closes a journey people need.

### L-0369 must When a rehearsal is used to approve a production change, or its result differs from production
- Check: Table version, schema, data, permissions and settings of both environments. The rehearsal counts only when every aspect the change depends on matches; rule out such differences before you doubt the test itself.
- Why: A rehearsal can match production in most aspects and still pass only because of the one that differs.

### L-0370 must When a wave adds a new kind of record or value and every test of it runs on seeded data
- Check: Run the full suite again on a sanitised copy of production that holds none of the new records, and open every affected route on it. The report states the starting count of new records as zero.
- Why: Seeded data hides the state that every user meets right after the deploy.

### L-0371 must When a step fails in an end-to-end test or a demonstration and a workaround is proposed
- Check: Repair the defect that blocks the flow. Search the tests for inserted results, flags that skip a step and sign-in bypasses; each hit is a finding, because every value shown must come from the running system.
- Why: A staged result proves only the shortcut, while the real fault stays in the product.

### L-0372 must When a test uses production configuration, or runs a third-party program near live services
- Check: Point every endpoint at a test service, and run a third-party program in an isolated network. List open connections at the start and at checkpoints during the run; abort on any address outside the allowed list.
- Why: One missed setting or built-in default address lets a test act on a live system.

### L-0373 must When you call a run end to end, or summarise end-to-end results for a decision
- Check: Give each row its data source, services, environment and network path, and one state: run, with evidence; concluded from code; or not run, with a backlog id. A run on prepared fixtures only is never called end to end.
- Why: People trust the phrase as proof on real data and services, and a table that mostly says passed hides what nobody tested.

### L-0374 must Before scoring a run that depends on submitted inputs or a generated dataset or load
- Check: Read the harness's own report file, not the console. Score the run only if it shows no harness error and the number created equals the number requested; prove this gate once with an empty run.
- Why: A scenario that starts empty finishes without errors and looks green.

### L-0375 must When results from a scripted scenario or a special test mode are offered as evidence
- Check: For each test mode used, name the entry point into the product and show a log line that the product itself wrote for the exact operation under test. A mode without such a line is not evidence.
- Why: A test mode that never contacts the product passes whatever the product does.

### L-0376 should When you write pass criteria for a test in which several instances or nodes take part
- Check: Assert the verdict written in the result body, not the exit status. Add a table with the outcome of every instance that took part, not of one sample, and leave no gap unexplained.
- Why: A run can end with a normal exit status although one of its instances never finished.

### L-0377 should When a release gate passes without having exercised a feature that is on by default
- Check: The gate includes a configuration that enables each such feature, and a log line or counter shows that its code path ran on the candidate commit. A feature that was not exercised stays unproven, even if the run passed.
- Why: A pass from an environment where the feature is off is accepted as proof for environments where it is on.

### L-0378 should When a sign-off relies on a test environment that keeps its own copy of configuration files
- Check: Record the name and hash of every configuration and data file the run loaded, beside the production hashes. Each difference is explained or blocks the sign-off.
- Why: A test copy can contain a setting that production lacks, so the feature passes and is never reached in production.

### L-0379 should When the environment cannot build or run the full integration
- Check: Reproduce the blocker, show that the change does not cause it, and prove the parts with real engines at a lower level. Report the integrated check as an open item that says what is owed and where it can run.
- Why: A pass at component level is otherwise read as proof of the whole system.

### L-0380 should When a web server answers unknown paths with the start page of the application
- Check: Prove a route by its content type and parsed body, not by status or size. Request a path that does not exist as well, and show that the check fails for it.
- Why: Every missing path answers with success, so status checks report a broken page as healthy.

### L-0381 should When a test gate is about to discard a run as invalid
- Check: Show how many requests the run submitted and how many were processed. Discard the run only if none was submitted; report requests submitted but not processed as a product finding.
- Why: A real stall is thrown away as a fault of the test environment.

### L-0382 should When a wave adds a database migration or changes seed data
- Check: Create and seed a new database at the candidate commit and run the affected endpoint and page checks on it. Compare the list of applied migrations with the migrations in the source.
- Why: A crash that affects every caller can stay hidden behind a long-lived database whose state differs from the source.

### L-0383 should When a live check or long run gives varying counts, or fails only in some of its repeats
- Check: Repeat it at least five times at full length and record each result; if a change is suspected, also with it off and on the base version. It is a product defect until a cause is traced in code; test paths that share the mechanism too.
- Why: Varying results get written off as noise, or blamed on a change although the base version already had the fault.

### L-0384 should Before you enable a feature that will message or change many people or records
- Check: Run it on real data without side effects and report the number in scope, the number it would touch and a sample. Enable it only after the user has seen the counts and approved.
- Why: An enabled mass action with a scope mistake reaches far more people or records than were meant.

### L-0385 should Before a walk that covers screens which need a role
- Check: Table every changed screen with its role, login and result. Get the missing role or a prepared account, or mark that screen not walked; any such row prevents an overall pass.
- Why: A pass for everything reachable hides exactly the screen that changed.

### L-0386 should When a wave adds or changes an end-to-end suite
- Check: Show an executed count above zero for the suite, and a table of the artefacts it needs with the step that builds each one. Treat a refusal during setup as a defect of the wave, not as a pass or a skip.
- Why: A suite that stops in setup gives no coverage and hides every fault behind it.

### L-0387 should When a run reports a test that failed and then passed on retry, even if the job is green
- Check: Record one finding per unstable test with its cause from the trace, its earlier occurrences and a list of similar tests. Fix it at the source in the same wave.
- Why: Unstable tests keep coming back because the jobs still pass.

### L-0388 should When an end-to-end or scripted run fails and a fix is about to start
- Check: First give each failed row one verdict from a read-only look: product fault, test setup fault or wrong expectation. Write the evidence for it and against the other two; without that line no fix is dispatched.
- Why: An early fix for a fault of the test setup changes a correct product or hides the one real gap.

### L-0389 should Before a walk or test against a service that limits how many clients may connect
- Check: List the clients connected to the service and record that a connection is available. If your own leftover tab, test run or tool holds one, close that first; judge connection behaviour only afterwards.
- Why: A client over the limit causes disconnects that look like a product fault.

### L-0390 should Before you start a test stack or long run again after one was stopped, crashed or replaced
- Check: Name every container, network, volume and port reservation with its run id. The launcher prints how many objects of earlier runs remain and refuses to start while the count is above zero.
- Why: Leftover ports and containers make the next run abort or mix with the old one.
