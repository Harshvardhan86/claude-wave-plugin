# live-walk
Question: Will somebody check the running release after a deploy?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0516 must Before you call a release done when it changes a task that users perform
- Check: In each user role, have someone with no product knowledge, holding only the guide, finish every guide flow on the live system from a cold sign-in at the public address. Confirm outcomes in stored data; mark unfinished flows not proven.
- Why: Suites that run on self-made data stay green while a newcomer cannot finish the task on the live system.

### L-0517 must Before you say that a feature with several variants works in production
- Check: With a read-only query on live data, count attempts and successes per variant and rows in each table it needs. Attempts without a success, or an empty table, are a top-severity defect; walk a variant with zero attempts to its outcome.
- Why: A variant can fail for every real user while all suites are green, and an error log does not show that nobody succeeded.

### L-0518 must After a deploy of a feature that creates, converts, copies or syncs data
- Check: Open at least one real record at its destination on the live system and compare every field with its source. The walk note explains each blank field.
- Why: A page that loads or a success message does not show that the content arrived, and an empty field raises no error.

### L-0519 must Before you declare a production problem fixed, or when users still report it after the fix
- Check: Repeat the failing action through the public address, signed in, with realistic input; a tunnel, local call or tiny probe does not count. If it is refused, send the same request directly to the application and name the layer that refuses.
- Why: A direct check skips whatever sits between users and the application, so a refusal there stays hidden.

### L-0520 must When a feature needs each user to hold their own access to a resource outside the application
- Check: Test it signed in with a real user role, with the client setup and network that role uses, or find those users' successful access in the server log. An administrator's check on the server is not proof.
- Why: The administrator's check passes on rights the users do not have, and the first real user is blocked.

### L-0521 must When a live watch or query reports no errors or events, or when you set one up
- Check: Cause one known event and see a count move; read the underlying log and report the log, period, count and real traffic covered. A standing watch also needs a control count that is never zero, and an alert when it or its sign-in lapses.
- Why: A broken watch, an expired sign-in or a period without real traffic looks exactly like a healthy system.

### L-0522 must When a release adds or moves an endpoint that writes data
- Check: Perform one real write to each such endpoint through the public address, as an outside user would. The report lists every endpoint with its method, the action and the response status.
- Why: Layers in front of an application can treat paths and methods differently and refuse real writes while direct tests pass.

### L-0523 must Before a test or walk creates records in a live system
- Check: Record row counts and tag every test record. Afterwards delete the tagged records, their dependants and files by recorded id, then show by query that none remain and that the counts, apart from real use, match the start.
- Why: Leftover test records look like real data to users and build up run after run.

### L-0524 must Before you report a newly deployed scheduled job as working
- Check: Quote the dated success record of a run the scheduler itself started, open what it produced, and name the alert for a missing run. Before you promise a finish time, measure one real run and reserve time for several.
- Why: A job can install cleanly and log every launch while each run fails or produces nothing.

### L-0525 must When a change touches access rules, visibility or the separation of data between user groups
- Check: Prepare an account with only the ordinary role before the live walk and verify each refusal with it. The report names the role and what it must not see; evidence from an administrator account is rejected.
- Why: An administrator bypasses the rule by design, so the check passes whether or not the rule works.

### L-0526 should When you install, change or replace a scheduled job
- Check: Record a dated open item with the first run time, log path, expected counts, rollback command and who checks it. Close it only after that person has read the log of the unattended run.
- Why: The job can fail long after the session that shipped it has ended, with nobody watching.

### L-0527 should When a feature sends messages to people, or its channel is configured or repaired
- Check: Send one controlled message through the live path to an outside inbox you control. Call the channel working only if it arrived there and was not filed as junk; record arrival time, subject and folder.
- Why: An accepted send looks the same when the message is captured, lost or filed as junk.

### L-0528 should After a fix for a reported defect goes live, before you close the report or start new work
- Check: Repeat the original failing steps of every fix on the live system, in every variant of the item, also those the fix does not name. Table the steps, old value, live value and verdict, no cell blank; reopen each failed fix as high severity.
- Why: A merged fix is not proof that the problem is gone, and it may be connected to only one variant.

### L-0529 should When a green health check is the evidence that a deploy worked
- Check: Search the logs written since the restart for sign-in and allow-list warnings, and load the application in a browser that records network traffic. The report gives the time range and explains every failed request.
- Why: A health check can stay green while one feature or data source fails.

### L-0530 should When you ship or review a rate limit, client-address rule or secure cookie behind a proxy
- Check: On the live route, send slightly more requests than the limit from your own test client and require the refusals. Read the cookie attributes from a real response.
- Why: The proxy can change the value the control depends on, so the limit never trips in production.

### L-0531 should When a deploy changes what a screen shows or how its controls behave
- Check: Open the deployed address in a fresh browser with no stored data; walk each main and changed route from its empty state, use every control and check where its result appears. Keep a screenshot per route that someone has read.
- Why: Empty states, positions and overlaps can go wrong only in the deployed application, although all tests pass.

### L-0532 should After a deploy to production, before the release is reported as done
- Check: In the same turn, sign in and visit every route a criterion names: expected words, no error overlay, screenshot, note, or blocked. Start the newcomer walk, record the live commit, remind the owner of the tag, update release note and guide.
- Why: A release can pass its health check while part of a feature is missing, and deferred walks tend not to happen.

### L-0533 should When a live check would use a real person's account or change its state for good
- Check: Use a dedicated test identity, named in the test plan with the list of changes that cannot be undone. Never set a password or issue a token for a real person.
- Why: A trial on a real user is impersonation and can change that account for good.

### L-0534 should Before you put a test message on a live queue or channel that other jobs read
- Check: Mark the message, list every reader of the channel, and record the proof that each one drops marked messages. Send only when the list is complete.
- Why: A downstream job treats the test message as real and acts on it.

### L-0535 should Before a live walk removes the test record it created
- Check: Keep the identifier of the record, a screenshot and the server reply in the walk report. If any of the three is missing, mark the step unproven and repeat it.
- Why: After the clean-up, an empty table looks the same whether the save worked or was never tried.
