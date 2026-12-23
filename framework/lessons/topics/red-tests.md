# red-tests
Question: none; phase topic of TDE-RED
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0099 must When tests replace a child component, service, connection or loaded bundle with a stand-in
- Check: List each stub, the contract it hides and the test that reaches the real counterpart through the live entry point. Break the real part once and record that this test turns red.
- Why: A stub hides whatever the real side enforces, so every unit test passes while the live path is blocked or blank.

### L-0100 must When code is tested from a second working copy, a worktree or a shared build host
- Check: Give each parallel task its own workspace; scripts find the tree from their own location. Before any test, print the commit, the path of one loaded module and the launcher path; stop on a mismatch.
- Why: Search paths, an old launcher or a shared workspace can silently test another version, so the result belongs to other code.

### L-0101 must When a change adds a trigger, hook, handler, guard or scheduled task that other code must call
- Check: Count its callers outside the tests; zero is a finding. One test starts at the real user action or framework event, never fires the mechanism itself, and turns red when the wiring is removed.
- Why: Tests that fire a mechanism themselves stay green while nothing in production ever calls it.

### L-0102 must When a tool or a person inserts a deliberate fault into source files to prove a test
- Check: Force a clean rebuild after each swap. Restore the originals in a step that runs after success, failure, timeout and stop, then compare checksums with those taken before the fault; commit only when they match.
- Why: A leftover fault can ship as a real defect, and a stale build credits one variant with the result of another.

### L-0103 must When tests are added to a file or a new folder, or a green suite is cited as proof
- Check: Subtract the test files and cases the runner executed from those in the tree. Wire in, move or delete every file left over, and report each skipped or disabled case by name with its reason.
- Why: A runner may search only part of the tree, so tests that never run look like coverage.

### L-0104 must When a test, scan or count passes because it found nothing
- Check: In every run, make the same detector catch an inserted example that differs from the real case only in the fault. The check fails when the example is missed, or when the tool or the scanned path is missing.
- Why: A broken detector, a scan that never ran and a clean system all give the same empty result.

### L-0105 must When a test or gate reads a built file, fixture, report or environment variable that may be absent
- Check: Remove the input once and confirm a hard failure with a clear message, not a skip. Search the tests for skip-if-missing conditions on required inputs, make each a failure, then run the checks they were hiding.
- Why: A skip hides both the missing input and every assertion behind it, and it looks the same as a pass.

### L-0106 must When a wave adds or changes a stored field, a written file or a save-and-resume flow
- Check: Write through the real storage layer, read back in a new session with no client state, and compare every field exactly with what was entered. List every schema the field passes through.
- Why: A second schema can drop a field without an error, and a mock that echoes the request cannot reveal the loss.

### L-0107 must When a test runs a script that can deploy, delete or log in to another computer
- Check: Use a temporary home, a recording stub for every external command and blocked outbound connections. Print the resolved path of each stub before the run, then assert the exact list of recorded commands.
- Why: The test can silently start the real tool and change a live system or destroy the data the script should protect.

### L-0108 must When you write or change a guard, hook, lint rule, code scan or test against a forbidden pattern
- Check: Test it on violations, one in a newly added file, and on harmless near misses; it finds its targets at run time and fails if there are none. Tests can replace each path, limit, clock and state folder it uses.
- Why: A guard with a fixed list, one tested direction or untestable inputs misses the next violation or blocks honest work.

### L-0109 should When a wave adds or changes messages, instructions or option names, or text that varies by a switch
- Check: Write one failing test that renders every text once per value of each switch and checks it against the agreed wording rules. `.wave/red.md` gives the number of texts; later reviews read the full list.
- Why: Sampled review misses wrong wording, and a fix in the branch in use leaves the other branch wrong.

### L-0110 should When a test expects a refused, skipped, suppressed or empty result
- Check: Set up everything the action needs, so that it would certainly happen. Assert that the mechanism was consulted, and add a paired test with the mechanism off in which the action does occur.
- Why: A trigger that never fires or a missing input gives the same quiet result, so a broken guard stays green.

### L-0111 should When the product delivers a reference table taken from an outside source
- Check: Compare every row with a committed file generated from that source, never with values retyped in the test. Check the keys in both directions, and confirm that swapping two values turns the test red.
- Why: Values retyped in a test are edited together with the table, so both can be wrong and still agree.

### L-0112 should When a rule changes behaviour from a given date
- Check: Test the rule with the clock before the date and after it, and drive the new branch end to end once. `.wave/red.md` lists each cutoff date, the side the default test clock is on and the test for each side.
- Why: A test clock fixed before the date keeps every test on the old branch, so a broken new branch stays unseen.

### L-0113 should When you add a setting that is read from the environment or a configuration file
- Check: One test writes the setting in its real source, starts through the real loader and sees the behaviour change. A second test feeds an unknown key and expects the loader to report it.
- Why: A loader with a fixed list of known keys drops the new one, so the setting looks set and has no effect.

### L-0114 should When adding a route, listener or service that the application must register at start-up
- Check: One lasting test boots the production entry point and reaches the new part over a real network connection. Remove the registration once and record that the test fails; harness and entry point share one wiring function.
- Why: A test that does its own registration passes even when production never registers the part or something ahead blocks it.

### L-0115 should When a test or comparison computes its expected value with the same code or rule that it judges
- Check: Write expected values separately, from the specification or an independent measurement. Insert an error into the shared rule; a check that still passes proves only that two copies agree and is not cited as evidence.
- Why: When both sides come from the same source they move together, and the check can never fail.

### L-0116 should When a field travels through several layers, or several places assemble the same response
- Check: Make a table with one row per layer boundary and per place that assembles the response. Each row names a test that asserts the field name and nesting on real output; tests of the two ends alone do not count.
- Why: Both ends can be green while a layer between them drops, renames or flattens the field.

### L-0117 should When a message, refusal or alert depends on a status, an enumerated value or a flag
- Check: For each value, name the reachable code path that produces it and one test that goes through that path. A value that no path produces is a finding.
- Why: A test that injects the value proves the switch, not that the case can ever occur.

### L-0118 should When code publishes, sends or writes to another system and several paths can cause the same effect
- Check: List every path that reaches the effect and the one that may emit in each mode. For each mode, a test counts messages or rows at the receiver and expects the exact number.
- Why: A mock assertion can demand the very call that is the defect, so a green suite protects a duplicate effect.

### L-0119 should When a check over many kinds of item reports clean and its code has skip or filter conditions
- Check: List every condition that skips items. Make the check print compared and skipped counts per class with reasons, fail when nothing was compared, and prove with a planted defect that it can fail.
- Why: A check can work correctly and still never fail, because the one class it exempts is the class that is broken.

### L-0120 should When client code adds or changes a call, filter or search parameter of a server interface
- Check: Set each call beside the server source: method, path, parameter names and response field names match exactly. Test each filter on the real server with one value, several values and a query that must exclude rows.
- Why: A mock repeats the client's assumptions, and a server can ignore a misnamed parameter without an error.

### L-0121 should When test results depend on a mode or setting that differs between deployments
- Check: Make a table of test and production values for each relevant setting. Run at least one test in every mode in real use, and explain each remaining difference before drawing conclusions.
- Why: Tests pass in the default mode while the mode in real use hides a failure.

### L-0122 should When a message or an endpoint carries a list
- Check: Write three contract tests per list field on the sending and the receiving side: no entry, one entry and several entries. Take the messages from captured output of the real sender.
- Why: Some senders write a single entry in a different shape from a list, and the receiver then drops the message without an error.

### L-0123 should When a change ships behind a switch, or its main effect is a log line or a message
- Check: Test with the switch in its production position and assert the content of the effect. Then remove the effect once and record the failing run.
- Why: Output that is captured but never read lets the test pass after the effect is deleted.

### L-0124 should When a test can print, record or update its expected output instead of comparing it
- Check: Only one exact value of the switch turns that mode on, never its mere presence. The log shows a comparison count above zero, and a planted change fails when started the way the gate starts it.
- Why: A script that always forwards an empty switch disables the comparison, so every green run compares nothing.

### L-0125 should When an interface is tested mainly in a simulated browser
- Check: Keep at least one test in the suite that loads the built application in a real browser and performs one core action. Break that action on purpose once and record that the test turns red.
- Why: A simulated browser accepts calls that real ones reject, so a green suite can cover an application that does not work.

### L-0126 should When a change adds a migration, an engine-specific type, an index or a partitioned table
- Check: Start a disposable instance of the production database engine, run the real migrations, then assert the resulting schema and a data round trip.
- Why: An in-memory substitute built from the code's data model never runs the migrations, so a green suite says nothing about them.

### L-0127 should When a rule such as masking, validation or conversion must hold for a whole range of inputs
- Check: For each place that produces the value, generate cases across the full range, for example every input length from zero to the maximum, and assert the property. Named examples serve only as documentation.
- Why: Hand-picked examples leave gaps in which a broken version still passes.

### L-0128 should When a readiness check passes as soon as any message arrives
- Check: Parse the message at the receiving end and require the full expected set, by count and identity. Show that the check fails when the set is empty.
- Why: Routine messages can arrive whether or not the thing being proven exists.

### L-0129 should When you add or fix a selector, parser or filter whose result a later report or decision uses
- Check: One test feeds the real output of the first component into the second and requires the final text to name the affected item and show the expected warning.
- Why: A correct intermediate value does not show that the final report warns the reader about the right thing.

### L-0130 should When you write or refactor code that reads several on/off options packed into one integer
- Check: A table test sets one bit at a time and asserts that exactly the matching option turns on, and that every option is off when no bit is set.
- Why: A swapped mask and shift compiles cleanly and reports enabled options as disabled.

### L-0131 should When an application has separate entry files for development and production
- Check: A parity test lists the initialisers, guards and handlers that each entry file starts, and fails on any difference that is not on a list with a reason.
- Why: A feature wired only into the development entry passes every local check and does not exist for real users.

### L-0132 should When a failure is intermittent, appears only under load or moves between runs
- Check: Write a test that forces the losing order with a latch, barrier or explicit gap; it fails every time before the fix and passes every time after. A pass on retry never closes the item.
- Why: An idle computer nearly always wins the race, so a green suite can hide a permanent hang or an overwritten result.

### L-0133 should When a change touches a file that a server, proxy, service manager, pipeline or database parses
- Check: Start the real program with the file in a disposable environment, wait until it is ready and make one request to it. The step fails when the program refuses the file or exits.
- Why: Text checks accept values the program rejects, so a green suite can ship a change that stops the service from starting.

### L-0134 should When you build or change a pipeline script, a deploy script or a gate, however small the change
- Check: Write its acceptance criteria and failing tests first and record the failing run. After it works, break the script once per test and rewrite any test that stays green.
- Why: Checks made after the build find only what the author thinks to try, so defects reach the release path.

### L-0135 should When code removes, discards, undoes or converts an item of a collection
- Check: Add one test in which that item is the first and one in which it is the only item. Take the collection to length zero and assert what the user sees.
- Why: Fixtures that always hold an earlier item hide the crash that happens when the collection becomes empty.

### L-0136 should When a test suite is written or repaired after the code exists, or is cited as proof
- Check: Insert one fault per assertion: remove the code behind a presence claim, force the forbidden effect for an absence claim; rewrite any that stays green. New tests for existing code come from someone who saw only the specification.
- Why: Tests written from the code assert what it does, and an always-true assertion reports success for a broken product.

### L-0137 should When a list or component declares operations, options, commands or attributes as supported
- Check: A test loops over the whole declared list, uses each item and asserts a visible effect; reading a value back is not proof. It fails on any item without a handler, and the product refuses such an item.
- Why: A declared item with nothing behind it does nothing, or reports success while nothing changes.

### L-0138 should When failing tests are committed or merged before the code that satisfies them
- Check: Keep a file that names each expected failure, who clears it, and the commit and complete run it came from. Compare later runs with it by test name as well as by count; any other failure fails the gate.
- Why: A real regression hides among failures that everyone has been told to expect.

### L-0139 should While writing failing tests from numbered acceptance criteria, or when those criteria change
- Check: Put the criterion id in each test's title. A script compares those ids with the criteria, negative ones included, and fails on any without a test; rerun it after every change to the criteria.
- Why: Test counts look healthy while some criteria, such as negative or structural ones, have no test at all.

### L-0140 should When the failing tests are written and implementation is about to start
- Check: Someone who did not write the tests asks of each assertion: can a correct implementation pass it, and does it fail if the handler does nothing and returns success? Implementation waits until every answer is yes.
- Why: Assertions that prove nothing, can never pass or forbid the right fix all look like a normal failing test.

### L-0141 should When testing a guard, a validator or any other refusal
- Check: Assert the named reason, the exit code or the exact event count, not only that something failed. Give each guard at least one harmless input that it must accept.
- Why: A guard that crashes also ends in failure, so it is certified as working while it rejects everything.

### L-0142 should When writing the failing tests for one method that will replace several older call sites
- Check: Make a table of old call sites against their side effects and name a test in every filled cell. Each test watches the collaborator and checks its arguments, not only the main result.
- Why: Tests of the main result stay green while a secondary effect has disappeared.

### L-0143 should When testing that a chosen or configured value is passed on
- Check: Use a value that differs from the seeded value and from every default in the code and the test double, and assert it at the final consumer. The test turns red when the line that passes it on is removed.
- Why: When the values are equal, the test still passes after the connection has been deleted.

### L-0144 should When several consumers must take up one shared stylesheet, template or snippet
- Check: Put a versioned marker in the asset and raise it on every breaking change. One test per consumer finds the current marker in the output that consumer really applies, separate from any test of the asset's content.
- Why: A stale local copy goes unnoticed, because a test of the asset's content does not show who uses it.

### L-0145 should When you write a test, probe or acceptance check to prove a fix
- Check: Run it on the unfixed and the fixed version and keep both results. List the plausible wrong fixes and name, for each, the assertion that fails under it.
- Why: A check that passes on both versions proves nothing, and a tempting wrong fix can satisfy a simple test.

### L-0146 should When a test step needs an element to be there, or asserts that it has gone
- Check: Assert that the element is present, with no condition, swallowed error or early return around the step. Before asserting that it has gone, assert its presence in the same test with the same locator.
- Why: A skipped step or a locator that can never match lets the test pass without doing what its title says.

### L-0147 should When building a detector for a stuck state or a timeout
- Check: List each signal that arms the detector with its value in the stuck state. Add a test that creates the stuck state through the real producer and requires the detector to fire.
- Why: A detector that waits for a signal the stuck case never sends stays silent, and the silence reads as health.

### L-0148 should When a suite passes for time-based, slow or repeated behaviour
- Check: Fill a table in `.wave/red.md`: each harness simplification, such as a shifted clock or an instant stub, the defect it could hide, and the realistic case that covers it. Add the missing cases.
- Why: A simplified harness can make a whole class of failure impossible, so real defects stay invisible.

### L-0149 should When a change adds a throttle, an expiry window or a revalidation interval
- Check: A test sends many requests inside one window and asserts the allowed number of reads at the backing store. List every other path that can stop the timestamp behind the window from advancing.
- Why: Other code can stop the timestamp from advancing, so every request reloads everything while the throttle looks correct.

### L-0150 should When a change adds a check that can block a transition alongside other checks
- Check: With all checks in place, a test triggers the refusal and counts zero teardown calls. In a live run, attempt it and read the affected state twice to show it still updates; its presence is not proof.
- Why: Each check passes alone, while the refused combination silently leaves the system in a changed state.
