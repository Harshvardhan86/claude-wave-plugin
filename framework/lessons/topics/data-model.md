# data-model
Question: Does the wave change stored fields, identifiers or queries, or how records are created, updated, merged or deleted?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0757 must When you add or rename a field, or write a mapper that passes one record on to another layer
- Check: List every schema, allow-list and mapper the record passes. A test gives each field a distinct value, sends it through the real code and storage and back, and fails on any field that is missing, null or changed.
- Why: A dropped or misnamed field is merely empty, so the request reports success and the type check still passes.

### L-0758 must When a wide integer, time or counter crosses a language, wire or storage boundary
- Check: List its type in every layer; remove each narrowing conversion or carry the value as text. A test sends a value above the 32-bit range, and above the limit of any other narrower type found, and compares for equality.
- Why: Small test values pass, while a large real one silently becomes a different value that can point to the wrong record.

### L-0759 must When a change adds another way to create a record, such as an import, copy, bulk job or API call
- Check: Create the same full record as users do, through the real screen and not a bare interface call, and by the new path. Compare the stored rows field by field, mark each difference intended or a defect, and test the readers of those fields.
- Why: The original path fills in values that the new one leaves blank, and later code relies on them without any check.

### L-0760 must When one action writes more than one record, such as a main row and its audit entry
- Check: Put all the writes in one transaction owned by that action; a later clean-up job is no substitute. A test makes the last write fail and asserts that nothing was stored.
- Why: A failure halfway leaves records that contradict each other, and nothing reports it.

### L-0761 must When the order of query results matters: a running total, a paged list or a test
- Check: End every ordered query the wave touches with a unique column. Test with several rows that share one sort value: order and running totals are the same on every run, and each row appears exactly once across the pages.
- Why: Rows with equal sort values come back in any order, so totals vary and pages repeat some rows and skip others.

### L-0762 must When an update writes back a whole record although only one part of it changes
- Check: A test sets every field to a different non-default value, changes one, and asserts that all the others are unchanged. It takes the field list from the record definition, not from the caller.
- Why: Fields missed by the read or the caller are reset silently, and a test with the same short list approves the loss.

### L-0763 must When you choose the key by which code removes duplicates, groups records or merges them
- Check: Mark every field of the record "in key" or "ignored, because". For each key field, a test uses two records that differ only in that field and expects both to survive.
- Why: A key that is too narrow silently discards real records, and a fixture with one kind of record hides it.

### L-0764 must When loading, joining, filtering or showing identifiers, even if every sample looks numeric
- Check: Keep identifiers as text at every step, cleaned by one shared function; only values used in arithmetic are numbers. Test a key with a leading zero and one that contains letters.
- Why: Conversion to a number drops leading zeros, breaks matching and loses every identifier that contains letters.

### L-0765 must When a field is added to stored records that are also merged, restored or partly updated
- Check: Write one round-trip test per record shape: old rows without the field, duplicates merged in both orders, restored rows, and copies held only in memory. Another test sends an update without the field and expects the old value to remain.
- Why: The normal path works, while a merge or a restore drops the value or overwrites it with a blank.

### L-0766 must When a request must be safe to repeat
- Check: Enforce it with a unique key or a row lock inside the transaction, not only in the handler. A test sends the same request twice at the same moment and counts one main row and one row in each derived table.
- Why: Two simultaneous requests both pass a check in application code before either writes, and both are stored.

### L-0767 should When a service keeps state in one shared file or document that several requests rewrite
- Check: Hold one lock or queue around the whole read, change and write, not only the write. A test sends several updates at the same time and asserts that every one is present afterwards.
- Why: Parallel writers overwrite each other while each one reports success.

### L-0768 should When a change splits one field into two, or lets two fields that were always equal differ
- Check: List every reader of either field with the one it needs, and check the list against a search for both. Test each reader with two different values.
- Why: A reader written when the two were equal silently uses the wrong one, so its result or validation is wrong.

### L-0769 should When you type, review or update a lookup table or constants that another source defines
- Check: Extract the table from the defining source with a script kept in the repository, and let the script report conflicts between sources. A test compares the product's table with the generated output.
- Why: Hand-copied values contain mistakes that look plausible, so nobody questions them.

### L-0770 should When code builds an address or a key by adding a prefix or suffix
- Check: Use one shared helper everywhere the address or key is built. Test it with the short form and with the full form that already holds the prefix or suffix, and expect the same result.
- Why: The affix is added twice, and lookups or messages for the affected records fail silently.

### L-0771 should When code forwards a user's choice in a form or dialog to another service
- Check: Store the choice itself with the submission, and read it before calling the other service. List every place that makes the call, and test that a declined choice is never sent as an accepted one.
- Why: Completing the form is taken for acceptance, and the other service records the opposite of what the user chose.

### L-0772 should When stored decisions can replace each other, such as grant and revoke
- Check: Number each decision from a durable counter when it is made, copy it unchanged on retry, let the highest win, and show that no time or write order still decides. Test that an old grant retried after a later revoke loses.
- Why: A retried write of an old decision gets a fresh timestamp and outranks a newer decision.

### L-0773 should When a lookup tries one kind of identifier and then falls back to another
- Check: Query real data for values that exist in both ranges, and define the outcome for such a value. A test uses the same value in both ranges and asserts that outcome.
- Why: A value valid in both ranges returns the wrong record, and tests with separate ranges can never show it.

### L-0774 should When a new store, cache, index or handler is modelled on an existing one
- Check: In the design review, list every place that refers to the original and mark each one ported or waived with a reason. Tests fire a rename, a delete and a reset, and check the new store after each.
- Why: Upkeep usually lives away from the read and write methods, so the copy loses state and collects orphaned entries.

### L-0775 should When a design replaces the backup copy on every successful write
- Check: Keep several generations, or one last-known-good copy that the next write cannot replace. A test shows that a good copy survives two bad writes in a row that were accepted as successful.
- Why: A bad write accepted as successful pushes out the last good copy, just when the backup is needed.

### L-0776 should When a throttle, cool-down or expiry decides from a stored timestamp
- Check: List every writer of that field, not only the throttle or expiry code itself. A test runs several full cycles and counts how often the guarded action really runs.
- Why: Another step that refreshes the timestamp makes the throttle or expiry apply always or never.

### L-0777 should When code loads a stored record that may not have the shape its type requires
- Check: Keep a malformed record unchanged as a read-only item with a visible warning; never cast it to the expected type. A test loads one and asserts that it is flagged, cannot be used and is saved back unchanged.
- Why: A cast makes the malformed record look valid, and it is then acted on or overwritten.

### L-0778 should When you pick a default for a field whose value may not be known when the record is created
- Check: Store an explicit empty value, never zero or another plausible default, and reject the save where the value is required. A test creates the record without the value and finds no placeholder in storage or at the reader.
- Why: The reader acts on the placeholder as if it were real data.

### L-0779 should Before a setting switches on a second workspace or other separate set of data
- Check: Trace the workspace key from record creation to the last write, and keep the setting off until every record carries it. Take one record of the new workspace through the whole flow before enabling.
- Why: Records without a key are silently written to the default workspace.

### L-0780 should When a feature with an on-off switch stores restrictions that must stay in force
- Check: Let the switch stop new work only; read and enforce stored restrictions at every start. Test a start with stored restrictions while the feature is off, and again while its configuration is rejected.
- Why: Switching the feature off, or a rejected configuration, drops every stored restriction at the next start.

### L-0781 should When an existing field, record or message starts to carry a new form of value
- Check: List every reader of the field in the design review: validators, save checks, displays, counters and size checks. Each gets a test with the new form; a save-and-reload test alone is not enough.
- Why: An older reader rejects or misreads valid data in the new form while the rest of the suite passes.

### L-0782 should When you select records by name to change, hide, merge or grant access to
- Check: Resolve the names to stable identifiers once, report duplicates, list the identifiers in the change, and before a rename search for logic that reads the display name. Test with two records that share a name.
- Why: A bulk change touches unrelated records, or a harmless-looking rename changes what the code does.

### L-0783 should Before deleting a record that looks like a duplicate or is out of date
- Check: List the foreign keys with their delete rules, the dependent rows of each copy, and the copy the live lookup selects. Keep that copy; disable or merge the other through the supported interface.
- Why: A cascading delete erases attached history, or the copy that is still in use disappears.

### L-0784 should When a write depends on a value that was just read or counted
- Check: Do both in one transaction whose locking or isolation stops two requests from both passing the check. A concurrent test tries to force the order that would break the rule, and asserts that the rule still holds.
- Why: Two requests at the same moment both pass the check and together break the rule it protects.

### L-0785 should Before a job deletes and rebuilds stored results
- Check: Generate the list of all tables keyed to the results from the schema, and snapshot all of them. Rehearse on a copy with real history and show that the snapshot restores every row.
- Why: Leftover rows in a forgotten table collide with the rebuild, and an incomplete snapshot cannot undo it.

### L-0786 should When a create request can be rejected by a check that runs after its first write
- Check: Test a rejection: no row remains, and a retry with corrected input and the same unique key succeeds.
- Why: A leftover partial row turns the corrected retry into a duplicate, and the user cannot continue.

### L-0787 should When a check, join or lookup involves a record with both an internal and an external identifier
- Check: Convert through the one existing mapping function; never compare the raw fields. List every comparison between the two in the design review, and test with a record whose two identifiers differ.
- Why: A raw comparison works only where the two values happen to match, and otherwise rejects valid requests.

### L-0788 should When code builds a lookup keyed by a column that has no uniqueness constraint
- Check: Record for each lookup key whether the database enforces uniqueness. Where it does not, treat an ambiguous match like a missing one, never as an arbitrary pick or a crash, and test with two valid rows that share a key.
- Why: One pair of valid rows with the same key makes the read fail for every caller, or returns the wrong row.

### L-0789 should When a change adds or alters state that a running service holds
- Check: Give each piece of state a restart row in the design: where it is saved, how it is restored, and how unknown differs from default. Test a service restart in the middle of a flow.
- Why: After a restart the state is lost, or a default replaces it and is taken for a real value.

### L-0790 should When a release rewrites saved files to a new format
- Check: Keep the original and write to a new copy, after checking both the declared version and the real shape. Test with files whose content does not match their declared version, and test the rollback.
- Why: A one-way rewrite can damage the only copy of a file whose version stamp was wrong.

### L-0791 should When code sorts, compares or subtracts times
- Check: Convert every time to an instant in one explicit time zone through one shared helper; never compare times as text. Tests mix time-zone notations and run under a server time zone other than UTC.
- Why: The order is silently wrong, or every duration is off by the time-zone offset.

### L-0792 should When one of several functions that return the same entity renames a field
- Check: Route every function that returns the entity through one shared mapper, and test that all of them return the same field names. A search finds no inline copy of the mapping.
- Why: The same record has different shapes depending on the function used, and callers read missing values.

### L-0793 should When a wave adds a setting or a section of settings
- Check: Register it in every validating schema. A test saves it through the real endpoint, reloads it, asserts the value at the component that uses it, and checks that the other sections are unchanged.
- Why: A strict schema can drop an unknown key without an error, so the save seems to work while the feature stays inactive.

### L-0794 should When a numeric setting that may hold a fraction crosses a language, process or storage boundary
- Check: List the declared type at every hop beside the type of the field that finally uses it, and make them agree. A test sets a value such as 2.5 and reads the same value back at the end.
- Why: Whole-number test values hide truncation, so the setting is rounded without any error.

### L-0795 should When code computes a value such as a token, saves it and returns it to the caller
- Check: Keep computation and network calls outside the transaction, with only reads and writes inside, and return the result only after the commit. A test makes the commit fail and asserts an error and no usable result.
- Why: The caller can receive a credential or identifier that was never stored, and long transactions hold locks.
