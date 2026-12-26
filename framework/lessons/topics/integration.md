# integration
Question: Does the wave exchange requests or messages with an outside system, or through a message queue?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0817 must Before writing a parser, a message reader or a test stand-in for a system the team does not own
- Check: Save real replies with status, content type and raw body for a success, a no-data and an error case, and build parser and fake from those files. Without a real sample, mark the integration unproven.
- Why: A fake written from documentation repeats your own misunderstanding, so the first real use fails behind a green suite.

### L-0818 must When code or a check reads a list from another service, whether or not it asks for pages
- Check: Read until no new identifiers arrive or the stated total is reached, with a cap on pages, and compare the unique count with an independent total. Test a short middle page and a source that ignores paging.
- Why: The first page or a short page looks like the complete answer, so valid records seem not to exist.

### L-0819 must When one action makes two or more writes to an external system
- Check: Store the outcome and external key of each step before the next one starts. For each step, a test loses the answer after the step took effect, and the retry resumes and completes.
- Why: A step that lands without being recorded makes every later attempt collide with it, and the record stays stuck.

### L-0820 must When a request, option or fallback has never been tried on the real external system
- Check: Send that exact request, read-only, to the real server version and keep the raw reply as the fixture. Make the fake reject what the real system rejects, including an unknown field name.
- Why: A permissive fake lets a wrong request pass every gate, and a fallback that never worked is found only when it is needed.

### L-0821 must When code asks another system, directly or not, to start, change, cancel or remove something
- Check: Read the target's state back before showing success, with separate states for pending, done, rejected and unknown. Test an error status, an explicit rejection, a lost reply, a missing target and a target that ignores the request.
- Why: Many interfaces confirm receipt only, so a rejected or ignored request counts as done and an uncertain one is sent again.

### L-0822 must When a write to an external system can time out after taking effect, or is retried until it succeeds
- Check: Show the outcome as unknown, never as failed, and read the target's state by a stored key before each retry. Tests: a late first success gives one record, and a captured 'already done' reply, with its status code, closes the record.
- Why: The retry repeats finished work, or takes an 'already done' error for a failure and never stops.

### L-0823 must When a release contains a user flow that has only ever run against a fake external system
- Check: Keep a table of user flows with one evidenced success each against that system's own test environment. An empty row blocks the release.
- Why: A flow can pass every gate against a fake and never have worked against the real system.

### L-0824 must When a display or recommendation is computed from an outside feed or tool output
- Check: Check the shape on every read. Tests feed a reply with a missing field and one with a changed shape, and expect a visible "unknown", never zero or a default.
- Why: A silent change of shape turns into confident wrong values.

### L-0825 must When a match on a general error code plus message text is reused for another external call
- Check: Tie each match to one named endpoint, with a captured real reply as its fixture. Test an unrelated failure with similar text and expect it to be reported as a failure.
- Why: A borrowed match disguises a new failure as a harmless one, so nothing is saved and nobody is told.

### L-0826 must When a request that another system already accepted is retried, or its stored identifier is replaced
- Check: At every retry entry point, cancel the original and mark it replaced only once that is confirmed. Keep each replaced identifier in a list, test a successful, a rejected and a failing cancellation, and compare totals on both sides.
- Why: The original request stays active beside its replacement, so the work is done twice and nobody can trace the first one.

### L-0827 should When retry or reconnect code closes the old connection before it opens a new one
- Check: Stop timeout timers only on positive proof, such as the reply arriving. Test close, reopen and a late reply through two attempts.
- Why: The deliberate close looks like a finished attempt, so the timeout is switched off and the retry runs unprotected.

### L-0828 should When building a consumer for an external message feed or callback
- Check: Add a test that publishes through a real message server or endpoint, with an address and body captured from the producer, and checks the final effect. Direct handler calls do not count as proof of intake.
- Why: Handler tests all pass while production receives nothing, because the real address does not match the binding.

### L-0829 should When code creates or changes data in another system and its tests only mock that system
- Check: For each write, have at least one test read the entity back from a real instance, including the fields the request left out. Label each mocked test as proving only the request.
- Why: The receiver can fill an omitted field with a harmful default while every mocked test passes.

### L-0830 should When a saved record that was already copied to another system can be edited again
- Check: List each outside write made at the first save with its update path, or a clear message to the user that it cannot be updated. An end-to-end test corrects a field and reads it back from the other system.
- Why: An integration that only creates leaves the old data in force on the other side.

### L-0831 should When a change adds a lookup table that translates values between two systems
- Check: Look first for an existing copy measured on the real system, generate the table from it and test every entry against it. A second test sends an unknown value and expects an error, not a pass-through.
- Why: A hand-typed table drifts from the real system, and a pass-through stores wrong values without an error.

### L-0832 should When a request handler calls the create endpoint of another system
- Check: Claim the row or take a lock for that item before the outbound call. A test sends the same request twice at once and counts the items created on the other side: one.
- Why: Two identical requests both pass the local check and create duplicates in the other system, which may be impossible to remove.

### L-0833 should When a save that notifies another system is retried until it is acknowledged
- Check: List the side effects of the save call. A test forces several retries and counts the messages the other system receives: exactly one per logical change.
- Why: The end state looks right either way, while the other system receives the same update again and again.

### L-0834 should When a retry copies a value from a mismatch or conflict reply into its next request
- Check: End the automatic path: ask a person, or derive the value again from your own state. A test returns a mismatch reply that carries a different value and asserts that no later attempt adopts it.
- Why: Adopting the reported value defeats the very check that rejected the request.

### L-0835 should When you add a new kind of event or record that another application reads and displays
- Check: Pass each new kind through the reader's real validation, by a contract test or a live probe. Count it as delivered only after a screenshot or query shows it where the person looks.
- Why: A reader can silently drop records that lack a field it expects, so the person never sees them.

### L-0836 should When a missing setting makes a service use a fake in place of the real external system
- Check: Unset the endpoint in a test and prove that the service stops at startup outside development. A second test proves that the fake runs only with its own explicit setting.
- Why: A missing setting selects the fake, and its invented identifiers are stored as real ones behind a success reply.

### L-0837 should When a request that is only valid for a limited time is sent over a connection that can drop
- Check: Mark each request as safe to replay or to be discarded while offline, and check whether the client library buffers by default. Test: send one of the second kind offline, reconnect, and count zero at the receiver.
- Why: A buffered request is delivered after the connection returns, when it is no longer valid.

### L-0838 should When a connection, client or pool is cached and reused
- Check: Key the cache by the finest detail that identifies the target, such as the full address or the account, never by its type. Test two endpoints of the same type: each receives only its own messages.
- Why: One shared client per type silently sends traffic for one target to another.

### L-0839 should When a design depends on a filter or option of an external interface
- Check: Call the live interface unfiltered, with the filter and with a misspelt filter, and compare the result counts. Record the accepted spelling and value format in the design.
- Why: Some services ignore an unknown parameter, so unfiltered data is processed as if it had been filtered.

### L-0840 should When access rules are meant to limit an integration that uses a service token
- Check: Write a table of tokens with the account and rights behind each, and give each service its own account with the least rights it needs. Test the restriction through the service token as well as a user.
- Why: A token tied to an administrator passes every restriction, so the rules have no effect.

### L-0841 should When a web application uses a person's access token to call another service
- Check: Keep the token in an encrypted session managed by the server and make the external calls from the server. A test asserts that no page script, browser storage or response body contains it.
- Why: Any injected script can otherwise steal the credential.

### L-0842 should When an integration writes to another system with a stored credential
- Check: Schedule a harmless authenticated call with that same credential, alert on any failure, and show the time of the last successful write.
- Why: When traffic is occasional a dead credential shows no symptom, so writes fail unnoticed.

### L-0843 should When typing, polling or a batch job sends many calls to a shared service with little capacity
- Check: Set a limit on calls per action, and delay, merge or cancel repeated triggers. A test types fast, counts the real calls at the boundary and fails above the limit.
- Why: Queueing time multiplies across users, so one request per keystroke can stall everyone else.

### L-0844 should When a user can cancel an operation whose writes cannot be rolled back
- Check: Check the cancel state immediately before each write, including retries and reconnects. Tests cancel at every stage and count zero further writes at the target.
- Why: The target is changed after the user was told that the operation had been cancelled.

### L-0845 should When using a queue, topic, table or index that another party owns
- Check: Only check that it exists, at start and on every reconnect, and fail loudly if it does not; make no create, bind or declare call. Test absent, empty and differently typed resources.
- Why: Declaring it can change the other party's setup or hide a wrong name behind an empty resource.

### L-0846 should Before a script or task signs in with an account that other running services share
- Check: Make one attempt, with a credential and target known to be right; if either is missing, stop. The script requires the exact target as input and exits before the sign-in when it is empty.
- Why: A few failed attempts can lock the account and stop every service that uses it.

### L-0847 should When an external system fails or does not respond as expected, before its owners are asked to act
- Check: In one probe, send the subject, a known-good control and an invalid name, and compare the replies. Then check your own configuration, wiring and resource use; ask the owners only with proof that valid input still fails.
- Why: One answer read alone does not show the cause, and a fault on your own side can look like a fault on theirs.

### L-0848 should When writing or tightening a parser for a reply from an external system
- Check: Write one parser test per form seen in captured real replies, for example a number sent bare and as a quoted string, plus tests with malformed values. Only the malformed values are rejected.
- Why: A parser that knows only one form rejects correct values from the live service.

### L-0849 should When code handles a failed or rejected call to an external system
- Check: Give a local timeout, a failed connection and a rejection each its own coded result, and log the status and masked body with the record id. One test per case checks the log line and the message the user sees.
- Why: One general message hides whether a time limit, an outage or a permanent rejection was the cause, so users retry in vain.

### L-0850 should When code sends or receives messages through a message queue or other long-lived connection
- Check: Write into the interface contract what is lost, what is retried and when retries stop. An end-to-end test restarts the queue server and compares the messages sent with those received.
- Why: An unhandled disconnect, or a retry that gives up at its limit, loses messages until someone restarts the service.

### L-0851 should When queued messages depend on an outside provider
- Check: Set the total retry time beyond the provider's known outage lengths, and keep exhausted items in a visible list. A test lets an item expire, finds it in the list and sends it again from there.
- Why: A short give-up time loses messages for good when the provider is down for longer.

### L-0852 should When a side feature such as error or usage reporting needs a credential
- Check: Read it at run time; the source holds no literal token. A test covers the unset case: the feature is off, one clear log line says so, and nothing is sent.
- Why: A token in source ships in every build, and test runs report to the real service.

### L-0853 should When the interface of an external system in use is only partly documented
- Check: Never learn what a request does by sending guesses: ask the system's owners, or record normal traffic. Probing tools are read-only by default; a probe that can change data needs explicit approval for that probe alone.
- Why: A guessed request can change real data, and the change may be permanent.

### L-0854 should When one service passes an identifier that another service must recognise
- Check: List every place where the sender makes the call and capture the value each one sends. Run a receiver test over every captured value, not over the names the receiver expects.
- Why: Each side can use a different name for the same thing, so the receiver passes its own tests and nothing takes effect.

### L-0855 should When two systems first exchange messages through an adapter, proxy or converter
- Check: Capture the real payload at both ends and compare letter case and value types. List each reply that either side expects and which side sends it, then run one request end to end.
- Why: The adapter can pass on a value that the receiver ignores without an error, so the request is never processed.

### L-0856 should When a timeout, debounce or freshness rule compares timestamps from another system
- Check: Run the timer on your own clock and use the source's timestamp only as evidence of a change. A test uses a source that sends only on change and asserts that the rule fires for an unchanged value.
- Why: A source that sends only on change never renews the timestamp of an unchanged value, so the rule never fires.

### L-0857 should When a question about an external system holds up the plan or is about to go to its owners
- Check: Run the query first. Each open question in the plan carries the request and reply of the probe, or the reason a read-only probe cannot answer it.
- Why: Work waits, or needless development is requested, for something that one read shows is already there.

### L-0858 should When a design relies on a hosted service's permissions, built-in token or quota
- Check: Prove each needed permission, feature and quota with one small real job before the workflow is built, and list each probe with its result in the design review.
- Why: Policy limits appear only when the feature is used, so an unproven design is reworked after it is built.

### L-0859 should When a feature depends on a message that another system is said to send but nobody has seen
- Check: Attach to the design one real message or call captured from the other system in production. If none exists, mark the work as blocked.
- Why: A feature gets built for a message nobody sends, because the planned interface differs from the one in use.

### L-0860 should Before a live probe creates a record, queue or repository in a shared system
- Check: Confirm that the same identity may delete it, and write the object and its removal command in the cleanup list first. After the probe, check that the object count is back at its starting value.
- Why: A probe object that you cannot remove becomes residue that somebody else has to find and clear.
