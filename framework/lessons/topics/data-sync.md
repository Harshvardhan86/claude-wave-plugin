# data-sync
Question: Does the wave import, copy, cache, queue, resend or reconcile records or messages between stores or systems?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0796 must When links, groups or totals are built as records arrive and several can arrive at once
- Check: Link after the record commits, and schedule a sweep that repairs missing links and is safe to repeat. A test saves related records in parallel and asserts the exact set of links.
- Why: Records saved at the same moment cannot see each other, so some links are lost for good and nothing retries them.

### L-0797 must When a sync, cache, index or import fetches only the rows that are new or changed since the last run
- Check: Select by modification time or row version, with an overlap and repeat-safe writes, and schedule a full refresh over a stated window. A test adds a record with an old date, edits one, moves one and deletes one; the copy matches the source.
- Why: Late edits, moves and deletions never reach the copy, so its totals stay wrong without any error.

### L-0798 must When a change adds or ports a queue, an outbox, a retry buffer or a pending table
- Check: Start or schedule the worker that empties it in the same change; the review names the line that does so. A test starts the service the normal way, submits items and counts them at the final destination.
- Why: Every write-side test passes while items stay pending forever and nothing reaches its destination.

### L-0799 must When a scan reports zero, or an import creates a record, because a list call did not return it
- Check: Find out what the call's default filter hides, then request all owners and all states explicitly. A test inserts one record of another user and one hidden record, and both must be found.
- Why: A hidden record looks the same as a missing one, so scans report no problems and imports create duplicates.

### L-0800 must When a guard accepts or stops a data load by its record count or by the percentage it shrank
- Check: Compare with a fixed minimum or independent count, not the last accepted output, and check the share of filled key fields. Tests run several small losses in a row and a full count with blank key fields; each is refused or raises an alert.
- Why: Small permitted losses add up, and a full count with blank key fields passes, while every run reports success.

### L-0801 must When a job deletes local records that are missing from a fetched list
- Check: Treat a failed fetch as an error and stop; also refuse to delete when the list is empty or far below an independent count or set minimum. Tests cover a failed, an empty and a partial fetch and assert that nothing is deleted.
- Why: One failed request reads as an empty source, and the clean-up step erases the whole table.

### L-0802 must When code acts on a value read through a cache or proxy that can replay it after a restart
- Check: List every reader of the value and how it tells a replayed value from a fresh one by the source timestamp. A test restarts the cache or proxy with an old value stored and asserts that no reader acts on it.
- Why: After a restart the layer in between serves its last value as if it were current, and readers decide on outdated data.

### L-0803 must When a background job puts failed work back in the queue
- Check: Limit the attempts, tell permanent refusals from temporary ones, and park the item as failed with a reason the user sees. A test uses an item that can never succeed and expects that final state.
- Why: A permanent failure repeats without end, looks like work in progress and keeps sending rejected requests.

### L-0804 must When a job copies the links between records from another system
- Check: Report links that no longer exist at the source, and remove them only with approval and a backup. A test moves one item from one group to another and asserts that the new link exists and the old one is reported or gone.
- Why: Old links pile up, and one item appears in several groups in every later result.

### L-0805 should When totals that also depend on reference data are recomputed only for the records that changed
- Check: List every input, including reference data that rarely changes, and trigger the recompute on a change in any of them. A test changes reference data that older records use and compares the result with a full rebuild.
- Why: A late change to reference data leaves old results frozen while the checks still report the data as clean.

### L-0806 should When a sender stores or resends outgoing messages and must not create duplicates
- Check: Store each message with an identifier that survives a restart, and remove it only on a confirmed outcome, never on a timer. Test restart, refusal, expiry and shutdown during a resend, counting items at the receiver.
- Why: A new identifier or an expired entry makes a repeat look like new work.

### L-0807 should When a job replaces a file or table that other systems read
- Check: Compare the new record count with a set minimum at the write itself. A test feeds a truncated payload and asserts that the shared copy is unchanged and the refusal is reported.
- Why: An atomic replacement installs a truncated fetch cleanly, and every reader then works on part of the data.

### L-0808 should When a generator rewrites derived files that may have been corrected by hand
- Check: Make the generator exit with an error and a list of the diverged files instead of overwriting them. Back up the files, merge each accepted correction into the source, then regenerate once.
- Why: Regenerating from a stale source erases later corrections and makes the count of differences look clean.

### L-0809 should When another system receives a periodic copy of saved records that can still change
- Check: Send the full history each time, or send every changed record again. A test changes a record that was already sent and asserts that the next copy carries the change.
- Why: Every correction made after a copy was sent is missing at the receiver, and nobody is told.

### L-0810 should Before the first import that matches existing records by a name or other visible key
- Check: Do a dry run and compare the matched records, by internal id, with the list of test and demo records: none may match. Give those records a reserved prefix that the source system cannot produce.
- Why: The import merges real data into a test record, and anyone who knows the shared test login can reach it.

### L-0811 should When a reply that updates stored state can fail, time out, or come back empty or incomplete
- Check: Define what a failed reply, a missing field, an explicit empty list and the first start each mean. Test each case; only an explicit empty list may clear existing state.
- Why: One brief failure is read as an empty state and resets everything at once.

### L-0812 should When a message handler makes helper calls before it accepts or rejects the message
- Check: List every call that comes before the accept or reject step and isolate each against every class of error. For each one, a test makes it throw a severe error and asserts that the message is accepted or rejected exactly once.
- Why: A failing log, counter or cache call skips that step, and the message is delivered again without end.

### L-0813 should When records copied from another system are matched by an identifier that can change there
- Check: Match on a second stable attribute as well, and update the identifier on the existing record. A two-run test removes the old identifier, then sends the new one, and expects one active record and no duplicate.
- Why: The new record collides with the inactive old one, so the same create fails on every run.

### L-0814 should When a change adds a publisher to a monitoring or broadcast queue, or a message broker is reviewed
- Check: Give the queue a maximum length or message lifetime, and alert on a backlog with no reader. An audit lists each queue with its cap, readers and backlog.
- Why: An unread queue grows without limit and slows every start of the broker that holds it.

### L-0815 should When a wrapper or adapter around a service or engine remembers a value that the other side owns
- Check: The review lists each remembered value, the accessor of its owning component, and the refresh rule for any copy that stays. Every other copy is replaced by a read at the time of use.
- Why: A local copy drifts as soon as the owning component changes on its own, and callers then act on wrong values.

### L-0816 should When a rate limit, refresh interval or cache expiry reads a timestamp or counter set by other code
- Check: List every writer of that value and any code that skips or cancels the write. A test makes many calls inside one interval and expects the guarded work to run once.
- Why: An optimisation elsewhere can suppress the write, and work meant for once per interval then runs on every call.
