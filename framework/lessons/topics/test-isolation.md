# test-isolation
Question: Could the wave's tests disturb live data, services, people or other test runs at the same time?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0653 must Before a test suite or a dry run executes on a computer that holds live state files
- Check: List every path the run still writes, including state, log, cache and lock files, redirect each to a scratch folder and check that no wrapper resets it. An unredirected path stops the run; live files keep the same checksums.
- Why: A dry-run switch often covers only the main write, so a run that everybody believes harmless changes live state.

### L-0654 must When a test suite starts the real application and asks the system for any free port
- Check: The harness reads back the port that the service reports it has bound, and stops at start when that equals the default or live port.
- Why: A rejected or ignored port setting can fall back to the default, so the tests silently use the real running application.

### L-0655 must When testing a handler that runs on reused threads and reads the current user or similar context
- Check: A test calls it twice on one thread, first with a good input and then with a broken one. The error path of the second call shows an empty identity, not that of the first caller.
- Why: State that leaks from one call into the next is invisible to a test that makes a single call.

### L-0656 must When code under test can install, migrate, restart a service, launch a program or notify people
- Check: The step itself refuses in test mode unless a test opts in by name; one shared fixture sets the safe substitute. A test with no flags expects a loud failure that names the blocked step.
- Why: A guard that relies on each test remembering a skip flag fails at the first omission, and the real step runs.

### L-0657 must When end-to-end tests that can write data need a target address
- Check: All tests and the runner take the address from one helper and one required setting. It stops when the setting is missing, allows local targets, and refuses a public or live address without a separate, named override.
- Why: A default address written into the tests sends test writes to the live system.

### L-0658 must When a test starts work that can go on after the test ends, such as a background job or timer
- Check: The test stops or awaits every task it started before it ends, and points all file writes at a temporary folder. Trace late damage to the task that caused it, not to the test that was active.
- Why: Leftover background work can change or delete files while unrelated tests are running, and the wrong test gets the blame.

### L-0659 must Before a test or a person deletes test data from a store that also holds other records
- Check: Delete only by recorded ids or a reserved test prefix, through a call the service really offers; any failed deletion fails the run. Afterwards the recorded ids are gone and the count of real records is unchanged.
- Why: One wrong condition destroys real data, and a cleanup that swallows its errors lets test records pile up unseen.

### L-0660 should When setting up the test runner of a new project, or when a full test run nears 20 minutes
- Check: Each parallel part has its own database, ports, temporary folder and fixtures; no test depends on order. One runner serves local and hosted runs, and its total equals the full test list; add parts, never a longer time limit.
- Why: A serial suite grows unnoticed until it blocks everyone, and isolation is far harder to add later.

### L-0661 should When a test run creates queues, databases, containers or volumes that can outlive it
- Check: Label each object with a test prefix, owner and expiry; the exit handler removes all, volumes and networks included. Kill a run midway: expiry or a sweep still clears it, and object names and counts return to the baseline.
- Why: A leaking test still passes and a killed run never reaches its cleanup, so leftovers grow unseen and slow the service.

### L-0662 should When a test runner is set to force its own exit and a suite starts child processes
- Check: Stop each child in a teardown that is awaited. Run each suspect suite alone and count the processes, ports and connections that survive it; a survivor check fails the suite that leaked.
- Why: Forced exit ends the runner but not its detached children, which keep ports and connections until removed by hand.

### L-0663 should When several test classes share one database
- Check: Compare exact row counts of all shared tables before and after each class; fail the class that changed them, naming class, table and count. No class can opt out; seeded rows are the baseline; shuffle the order regularly.
- Why: Leaked rows otherwise break an innocent later test, and people investigate the wrong code.

### L-0664 should When a test stack runs a scheduler or any job that starts at a set time
- Check: Set each job time to the stack start plus an offset beyond the run's time limit and any allowance for late starts; a guard refuses fixed times. Wait helpers stop with a named reason if the stack is too close to a job time.
- Why: The same commit passes at one hour and fails at another, and the cause looks like a slow start.

### L-0665 should Before handing over a test that uses a port, disk path or shared service and has only run alone
- Check: Each process takes a free port from the system and its own temporary folder outside the source tree, removed at exit; search the suite for other users of each fixed name. The whole group passes in parallel, also as two copies.
- Why: A test that passes alone can still clash with its neighbours over a port, a path or a record.

### L-0666 should When a test helper starts a worker pool, queue or logger that later tests in the process also use
- Check: Empty it in the setup, stop and drain it in the teardown, and assert that it is idle afterwards. Record a pass both alone and inside the full suite in shuffled order.
- Why: Work left by earlier tests arrives in the next one, so tests are green alone and red in the suite.

### L-0667 should When automated tests start a program that can wait for user input after a crash
- Check: The test command runs without a display, disables every interactive crash prompt and sets a time limit. A test that needs the missing display fails cleanly instead of waiting.
- Why: A crash prompt waits for an answer that nobody will give, so one crash blocks the whole run.

### L-0668 should When tests rely on environment variables that are set only for the direct test command
- Check: Write down every route that starts the test program, including a build that runs tests as a later step, and set the same values on each one, the build command included.
- Why: Tests started by a build inherit its environment, so protecting only the direct command lets the problem return.

### L-0669 should When two or more people or automated jobs will run tests against the same database at one time
- Check: Each run is given its own named database, or the fixtures generate unique values for each run and a check rejects fixed literal keys in shared suites.
- Why: Separate source checkouts do not separate a shared database, so fixed records from two runs collide and spoil both results.
