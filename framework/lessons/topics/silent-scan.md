# silent-scan
Question: none; phase topic of ES,SEA,BSEA
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0233 must When a function is a placeholder, a stub or only partly built
- Check: Make it raise a clear not-implemented error that names the missing feature. The scan lists each function with an empty body or a constant success value, by file and line, and the wave closes only when the list is empty.
- Why: Callers, tests and users take the false success as proof that something was done or checked.

### L-0234 must When a scheduled or unattended job can fail, or its alert channel changes
- Check: The job exits non-zero and its schedule names a failure handler; the sender logs every non-success reply. Force a failure in the deployed job: a named person gets a lasting message saying what stopped and what to do.
- Why: The job looks healthy while the same failure repeats unread, until a user complains.

### L-0235 must When a call to a library or service can fail and local state changes after it
- Check: List the calls whose result is unused. For each state change that follows one, a test makes the call fail and asserts that local state is unchanged and the caller sees the refusal.
- Why: A refused call is recorded as done, and the two systems disagree from then on.

### L-0236 must When code or configuration reads a password, a signing key or another secret
- Check: Scan for secret settings with a literal, empty or placeholder default, expect none, and rotate any real value found. A test starts the service without the secret and expects a clear refusal.
- Why: The service runs with a known or empty secret and gives no warning.

### L-0237 must When an empty log or query result is about to be read as "nothing happened"
- Check: Run the same query, with the same credentials, for an event known to exist, and note the oldest entry kept and the raw source read. Without these, record the finding as unknown or check at the destination.
- Why: Missing permission, short retention or a view emptied by a restart all look like nothing having happened.

### L-0238 must When a store lookup guards a write, an access decision, a login or a not-found answer
- Check: Show separate branches for found, absent and failed. A test runs each such lookup with the store down and expects a logged server fault, never missing, forbidden, wrong login or no duplicate.
- Why: In an outage entitled users are refused, duplicate checks pass, and monitoring shows the wrong cause.

### L-0239 must When code filters, blanks or skips part of a submission or import that otherwise succeeds
- Check: List every dropping path with file and line. On each, a test asserts that the user sees which items were dropped, the response carries their count, and the log holds a named event.
- Why: A partial loss looks like a normal save, so data can keep disappearing before anyone notices.

### L-0240 must When a release or gate script reads a value that a later decision depends on
- Check: Search for fallbacks such as zero, empty or none that feed a comparison or a count, and replace each with a message and an error exit, after a bounded retry at most. A test makes the read fail and expects no pass.
- Why: A failed read passes for an empty result, so an outage can skip a safety step before a release.

### L-0241 must When application code replaces a missing value from another part or service with a default
- Check: Search for default-if-missing expressions on values that should be present. Each logs a warning or counts a metric with the call, its key inputs and the caller, and a test checks that the warning appears.
- Why: The default hides a broken contract, so results look normal while they are wrong.

### L-0242 must When code reports success because a wait has ended or a list of pending items is empty
- Check: List every path that emits success and the evidence each requires. One test per unconfirmed route (error, timeout, giving up, exclusion) asserts that no success is sent.
- Why: The user or the receiving system acts on something that never happened.

### L-0243 should When a screen, tab or selection list loads its data with a request that can fail
- Check: List every load whose failure handler is empty or only sets a default such as an empty list. A test fails each load and each fallback request and asserts a visible error or redirect, not the empty state.
- Why: Users believe that the data does not exist when in fact the request failed.

### L-0244 should When swallowed errors have been fixed in code that depends on a database, disk or outside service
- Check: Someone who did not make the fixes injects faults (store down, upstream errors, disk full, network cut) and fills a table of error paths by faults. Every cell must end in a visible, handled error.
- Why: Reading the code does not show how it behaves when a dependency fails, and outages end in lost data.

### L-0245 should When you word a message about a stop or cancel request, or about why something failed or is missing
- Check: For each such message, list the possible outcomes or causes and the check that confirms the stated one. Reword any message without such a check to say only what is known.
- Why: A false statement leads to a wrong next step, such as starting a second copy of a job that has not ended.

### L-0246 should When a screen tells the user the result of a save
- Check: Show success only after a confirmation that matches this request and a durable write, worded from the counts really saved, deleted and rejected. Test a refusal, a timeout, leaving early, and a save of only unchanged or rejected entries.
- Why: Users see the message of a real save although their entries were never stored.

### L-0247 should When pooled workers handle one message or request after another
- Check: The first statement of each handler sets identity, locale and log fields to a safe marker, and a final block clears them. A test sends two messages on one worker, the second without identity.
- Why: An early failure is handled under the previous identity, so one user's data or errors reach another.

### L-0248 should When one logical change takes several writes and a failure can leave it half done
- Check: Undo all writes on failure, or let a repeat finish them: an 'already done' shortcut must test the observed outputs, not a flag. A test fails each step in turn and asserts that a retry reaches the right end state.
- Why: A half-finished change becomes permanent because every retry is skipped as already done.

### L-0249 should When sibling code paths each get a catch-all error handler, or one of those handlers is widened
- Check: List all handlers with the same protective role and the error class each one catches. Give them the same breadth, or explain each difference in a comment.
- Why: A severe error escapes through the narrowest handler, and review misses it because each file looks right alone.

### L-0250 should When a success status from another service is the only proof that a write took effect
- Check: List every kind of external write with the read-back that confirms its effect. For each, a test sends a wrong field name or type and expects the code to report a failure.
- Why: A service can accept a malformed request and do nothing, while the user is told that it was done.

### L-0251 should When a screen sends a save, upload, delete or export
- Check: List every change request in the client with its visible error path. A test for each returns a refusal and asserts that the server's reason is shown, no navigation happens and the user's input is kept.
- Why: A failed action looks as if it had worked, and the user's input is lost.

### L-0252 should Before a build with stand-in services or mode switches goes to acceptance testing or goes live
- Check: List every registered stand-in with the environments it loads in; acceptance results do not count for a part behind an active one. Each mode switch has a test that observes the effect at the destination, not a status label.
- Why: A fake check that always passes, or a switch that changes only a label, makes the acceptance result meaningless.

### L-0253 should When a release replaces a stub or an always-refusing step with a working one
- Check: Trace each known gap before that step through it to the final effect. The scan report shows every complete chain, and the user sees it before accepting the risk.
- Why: The new path can turn an old, harmless-looking gap into a working exploit.

### L-0254 should When an alert or error line seems to fit a cause that is already known
- Check: Tie that exact alert to that cause by message, time and request, and write the evidence down. Without it, treat the alert as real: open a defect and reproduce it.
- Why: A confident wrong reassurance hides a serious defect for longer than a missed signal does.

### L-0255 should When a check is wired into an integration or release pipeline
- Check: Scan the calling steps for anything that suppresses an exit status. Simulate a release in which the check refuses, and confirm that the run stops before the publish command.
- Why: The check prints refusals and its own tests pass, but the release goes out anyway.

### L-0256 should When the code that tells a user their input was rejected can itself fail
- Check: Add a second signal the user can see, such as a non-success response or an inline notice; a log entry is not enough. A test makes the normal message fail and asserts that the user still sees nothing was saved.
- Why: The log reaches the support staff, but the user still believes that everything was saved.

### L-0257 should When code applies settings and then starts an operation that cannot be undone
- Check: Check the result of every setting call first. A test makes each setting call fail in turn and asserts that the operation is not started.
- Why: The operation runs with old or default settings although the set-up failed.

### L-0258 should When two callers can ask to add or register the same record and the second can be refused
- Check: Return a result the caller must handle, and list how every caller handles the refusal. A test sends two requests for one resource; the second waits on the existing record or gets an explicit error.
- Why: The second caller goes on as if its request had been accepted.

### L-0259 should When an operation can roll itself back
- Check: Report a reverted change as a failure at every layer. A test forces the rollback and asserts a failure in the function result, the interface reply and the message the user sees.
- Why: A success flag on a reverted change makes the user believe that the change is in force.

### L-0260 should When a filter decides who or what is included and reads a setting or a reference file
- Check: Run the filter with an unset setting, an empty reference file and a truncated one. Each run ends in a refusal or an explicit alert, never in everything being included.
- Why: One missing value can send messages or private data to people outside the intended scope.

### L-0261 should When a 'not found', empty or error reply could end a wait or mark an item as done
- Check: End the wait, free the resource or mark the item done only on a positive completion record; otherwise hold or ask a person. List each non-positive reply and test that none of them ends the wait.
- Why: A restart or a lost record looks the same as completion, so unfinished work is counted as done.

### L-0262 should When you build an alert for an expected report, job or message that does not arrive
- Check: Fill the list of expected sources from configuration, never from the first message received. One test uses a source that never reports, another a source that stops reporting later.
- Why: A source that never reports is never expected, so its absence raises no alert.

### L-0263 should When you switch a calculation off for the time being
- Check: Make every consumer show the value as unavailable, and test that state. Add a dated backlog entry for the switch-off, and check that live and historical figures agree.
- Why: A plausible zero hides the outage, and a temporary switch-off is easily forgotten.

### L-0264 should When a silent-error scan ends with an unresolved defect that could cause serious harm
- Check: Mark the step failed, pending a decision, and link a plain-language sheet with ranked options and one blank to fill. The later approval quotes the answer the user gave.
- Why: An assumed approval hides a real exposure and lets it ship.

### L-0265 should When code catches errors around storage or an external call and answers the client
- Check: Turn only an allowlist of named business failures into client errors; report the rest as a temporary service fault and log it as an error. Test one business failure and one outage and expect different results.
- Why: An outage looks like a user mistake and misleads the people who run the service.

### L-0266 should When a check depends on a tool, a file or a reading that may be missing
- Check: Test the check with the tool missing and with the input unreadable: it says that it could not check, and fails or warns. A comparison needs a non-empty reading on both sides.
- Why: Silence is read as all clear, and two broken readings compare as equal.

### L-0267 should When you write or review the server-side error handling of a user action
- Check: List the failure classes of the action: validation, permission, external service, timeout, unexpected error. One test per class expects a log or audit row with record id, status and error code.
- Why: Failures that users report cannot be reconstructed afterwards.

### L-0268 should When one message or status reports a change that had to take effect in several items or services
- Check: Measure the outcome of each part. A test builds a partial success in which one part did not change, and expects the status to name that part.
- Why: The system announces that everything changed while one part did not.

### L-0269 should When one page or response combines several independent pieces of data
- Check: Collect each result separately. A test fails each source in turn: the other sections and controls still work, and the failed part is marked unavailable with a visible error, never shown as zero.
- Why: One slow or dead source blanks the whole page, or a zero hides an outage.

### L-0270 should When one handler turns refusals, timeouts and connection faults of a call into the same error
- Check: Give a lasting refusal, a connection fault and your own time limit separate, tested codes and messages; only the connection fault may advise a retry. The time-limit log line holds record id, size, elapsed time and limit.
- Why: People keep repeating an action that no retry can complete, and nothing in the log shows why.

### L-0271 should When a screen or worker polls a service on a timer
- Check: Double the interval after each error up to a ceiling, reset it on success, and tell the user that the data is not refreshing. A test counts requests to a dead service, then checks the return to the base rate.
- Why: Polling at a fixed rate floods a service that is already down and can get the client blocked.

### L-0272 should When a catch-all handler surrounds a call that waits, sleeps or reads a queue
- Check: Restore or re-raise the cancellation signal first, before logging, retrying or returning. A test requests shutdown during a retry and asserts that the worker ends in time.
- Why: The worker never learns that it should stop, so a graceful shutdown ends in a forced kill.

### L-0273 should When a loading indicator is set before a request and cleared only by the reply
- Check: Add a time limit that clears the indicator and shows a message; a test for each such place withholds the reply and asserts both. If a reply never came, check the server log for requests ignored in the current state.
- Why: A lost or dropped reply traps the user on a loading screen for ever.

### L-0274 should When client code maps or replaces the message of a refused request
- Check: List every client wrapper that does this. For each, a test sends at least two different refusal reasons and asserts that each reason's remedy reaches the screen.
- Why: One fixed sentence is wrong for most reasons and hides what the user should do.
