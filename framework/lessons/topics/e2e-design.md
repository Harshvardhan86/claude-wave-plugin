# e2e-design
Question: none; phase topic of TEET-TC,BTEET
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0349 must When one build will run under several different configurations or sets of settings
- Check: Make a table: a row per configuration in real use (with its real data), one for the shipped defaults, one minimal (one or zero of each item); a column per changed or default-on switch, on and off. Every cell holds a result.
- Why: One passing configuration proves only itself, so a fault at the default settings can ship without anyone having run it.

### L-0350 must Before you send a test message into a mailbox, queue, chat, folder or feed that others also read
- Check: List every system that reads the channel and the marker it excludes, both where it searches and where it classifies. Send nothing until a test proves, for each reader, that it drops a marked message.
- Why: A reader without the filter stores the test message as a real record, and the result looks correct.

### L-0351 must When changed code calls another process, another language runtime or a remote server
- Check: Run each changed path once in the process layout that will be deployed and record that layout and the observed effect. Include a slow operation that succeeds and a bad target that fails fast.
- Why: Tests inside one process have no reply limits and no lost replies, so a path that breaks across the boundary still passes.

### L-0352 must When writing an end-to-end test, or judging whether one really runs the production code
- Check: For each test, name the production class and method it covers and point to that call in its path. Report a test that rebuilds the logic, creates a stand-in it never uses, or only searches source text.
- Why: Such a test stays green when production breaks, because it never runs the behaviour it claims to prove.

### L-0353 must When one step of a multi-step flow works only after an earlier step has been saved
- Check: Test as a new user with nothing saved or seeded: go straight to the dependent step and assert success, then force a refusal and assert a visible message. List every precondition the test helpers satisfy silently.
- Why: Tests that prepare the state in setup never take a first-time user's path, so it can be blocked while every test is green.

### L-0354 must When an action that a wave changes can be started from more than one place
- Check: List every place the action can be started from and name one end-to-end test that starts at each, the navigation menu first. Check that every hint and empty-state text on the way matches the new rule.
- Why: Runs that begin on the new screen certify only that screen and miss a broken menu route or a dead end.

### L-0355 must When screens are tested in one run mode and users get another, or a new mode becomes the default
- Check: In the mode that ships, from a real start with no mocked response or stubbed readiness flag, open every page and assert every control at least once. A refused data call must show as an error, not as an empty list.
- Why: Pages and controls can fail in the only mode production uses while every test in another mode stays green.

### L-0356 must When a change alters locking or the way concurrent requests share a limited resource
- Check: With the change switched on, let as many concurrent requests as real use can produce need the resource at once. Run it three or more times at normal and at full load, under the defaults and each configuration in use.
- Why: Deadlocks and starvation do not appear in light traffic, so a quiet run says nothing about them.

### L-0357 must Before you offer a test run as proof of a code change
- Check: Name in advance, for each changed branch, a log line that only this branch writes. The run passes only if each line appears at least once, and the report quotes the counts.
- Why: A run in which the changed code never executed, for example behind a switch that is off, passes just as easily.

### L-0358 must When a wave adds or changes a switch that selects where data comes from or how it is sent out
- Check: Run every setting of the switch on the live system and count the effects at the destination, before and after a cold restart. The active path matches the expected count and the inactive path is exactly zero.
- Why: A second path that ignores the switch passes every mocked test and then does everything twice in production.

### L-0359 should When a feature writes data to a buffer or outbox for later delivery to another system
- Check: Compare the count at the real destination before and after three cases: a normal write, a write made while the destination is down and delivered later, and a repeated delivery that must add nothing.
- Why: A successful write to the buffer hides the fact that nothing reached the destination.

### L-0360 should When a service keeps the state of work that passes through several stages
- Check: Add one end-to-end case per stage, and one between stages, that restarts the service there. Each item resumes or is released with no clearing by hand, and each action and notice is counted exactly once at the receiver.
- Why: Recovery that works at one stage can repeat, lose or block the work at another, and a user is the first to find it.

### L-0361 should When you choose the data for the final end-to-end run before a deploy
- Check: From a sanitised copy of live data, run awkward rows against the real external test systems: longest text, largest value, missing optional setting, closed status, slowest response. The report states which data was used.
- Why: Self-made or typical records are tidy, so length, missing-setting and slowness defects appear only after release.

### L-0362 should When the final end-to-end proof is planned to run on a stand-in for a real external system
- Check: Confirm that the product and the stand-in can both be ready at once; if not, record the proof as blocked. Then do one simple operation from the real product and one directly on the stand-in, and read both results back.
- Why: The plan otherwise rests on a proof that can never happen, because the product and the stand-in cannot work together.

### L-0363 should When a feature derives links, indexes or memberships from data that arrives concurrently
- Check: Process a known set of related records in parallel several times and assert the full expected number of relations each time. Add a deterministic test in which reprocessing one record restores its relations to all the others.
- Why: Mocks, ordered data and one-at-a-time demonstrations never create the race, so broken code passes them.

### L-0364 should When a change applies only under a condition such as a screen width, theme, language or flag
- Check: List each condition the wave introduces in the test plan, each with one test run and one screenshot taken while it holds. A condition without both blocks the close.
- Why: A run at the usual settings passes while the conditional behaviour never takes effect.

### L-0365 should When a change depends on the order in which parts of the application start
- Check: Boot the real application in a test and read the state of the external resource directly, for example its open connections. Test the boot path and the runtime path separately.
- Why: A mocked registry has no start-up order, so an action that runs too early looks successful in a unit test.
