# real-data
Question: Does the wave convert, copy, link or total existing records, or rely on what logs, files or settings contain?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0586 must When a feature reads optional settings, configuration or reference data
- Check: Record the production row count of each table read and the share of real entities that have the optional row. Write a criterion and a test for the missing row; a count of zero makes that the main path.
- Why: Fixtures that always create the optional record hide the path real users take, which may never have worked.

### L-0587 must When a design, fix or setting assumes that existing data already carries a field, code or structure
- Check: On real records or all configurations in use, count the share that carry it, name what writes it, and list duplicates and odd shapes. Trace the result where it is absent, including lost behaviour; a share near zero blocks the design.
- Why: Schema, types and tidy test inputs look right while most real items lack the value, so the change does nothing or switches off what worked.

### L-0588 must When choosing the field or key by which a filter, grouping or fix selects existing records
- Check: For each candidate, record on real data the empty share, distinct values and what writes it, and dry-run it on known members; if none fits, ask the user. Size the target group with two independent live queries that agree.
- Why: A filled field can hold one constant or mean something else, so the wrong records are selected, or none at all.

### L-0589 must When you report values read from source documents or files that others will build on
- Check: Add one register row per value: the source opened, how much of it was covered (n of N), what independently confirms it, and its status. A value without a complete row is marked unproven.
- Why: A bare number hides partial coverage, and an unmarked assumption is soon treated as fact.

### L-0590 must When you change how held or failed items are retried or released
- Check: Count the items held today and list the fields they lack that the new logic needs. Test one item of that older shape through the new exit, and add a backfill or recovery step for the missing value.
- Why: Items held by the earlier version stay stuck, because nothing ever fills in the missing value.

### L-0591 must Before writing code that decodes messages or interface responses from another system
- Check: Capture real messages, remove personal details and store them as the test fixture. Run the decoder on the capture and on each form seen, such as plain, nested and missing.
- Why: The documented shape may differ from the one sent, and code built on it can extract nothing without any error.

### L-0592 must When extracting values from structured data that is held as text
- Check: Use a pattern only to find a record; cut it out by its matching delimiters, give it to a real parser and filter on the exact identifier. Test two adjacent records where the first lacks the field.
- Why: A lazy wildcard runs into the next record and pairs a key with its neighbour's value.

### L-0593 must Before a rollout limited to some users or records is switched on
- Check: List the real records the filter selects, join them to the authoritative source and count them by each candidate dimension, such as type, status or role. Explain or exclude each unexpected value in writing.
- Why: Tests confirm that the filter does what it says, not what was meant, so wrong records surface only after the action reached them.

### L-0594 must When a tool or analysis finds records, files or runs through a listing with a result cap
- Check: Split the query into windows below the cap and fail if any window reaches it. Print the total found beside a count from a second source.
- Why: A capped list looks complete, so a design can rest on a fraction of the real items.

### L-0595 should When a summary of real data will be the basis for a design or a test fixture
- Check: List every shape found with its count and its share; the shares add up to the whole sample. The design and tests cover each shape, or the summary names each excluded shape with a reason.
- Why: The shape called typical can be a small minority, so a design built on it misses most real records.

### L-0596 should When you plan to detect an event from logs
- Check: Trigger one event of exactly that kind and find it in the log before building the report or alert. The plan shows the log entry with its time and source.
- Why: A report on an event that is never recorded shows zero forever and looks like good news.

### L-0597 should When you design a sync, a comparison or a bulk read of another system
- Check: Measure which date field is stable, whether the requested page size is honoured, how values are formatted and rounded, and the age of the oldest record that can still change. The design cites these values.
- Why: A time window or page size built on assumptions silently misses records.

### L-0598 should When you write a query that totals a metric over time
- Check: Classify each metric from raw samples as a constant, a change per interval or a running total that resets, and record the function that suits it. Compare the query with a total rebuilt from raw samples.
- Why: The wrong function still returns a believable number, so totals and rankings stay wrong unnoticed.

### L-0599 should When a system has several separate copies, such as live and test, and you use a record id
- Check: Write the environment beside every record identifier in briefs, queries, scripts and reports. Scripts refuse a bare identifier, and the environment is confirmed from the running configuration before any write.
- Why: The same identifier can be a test record in one copy and a real one in another, so a probe or a write hits the wrong record.

### L-0600 should When a new column, status or view summarises past events
- Check: Run one read-only query on real data that compares past events with the rows carrying the new field, and record both counts. Write down the decision on a backfill before the tests are written.
- Why: New code fills in only new events, so the view opens empty or wrong although the history exists.

### L-0601 should Before a step that searches, lists or processes external data goes into a scheduled or live job
- Check: Run the step once, read-only, over the complete real data set. Record item and page counts, largest item and run time beside each limit, and block the release if any limit is exceeded.
- Why: A step that is quick on samples can exceed its limits on the first real run although every test is green.

### L-0602 should Before code with hand-written queries runs against a database it has not used before
- Check: Run each query read-only with real parameters on that database and compare its columns with the catalogue. Record missing or differently typed columns and the row count per input; zero rows is a finding.
- Why: Wrong columns, parameter errors and empty results appear only on the live system when unit tests never touch the real engine.

### L-0603 should When a bulk load will add many records to lists and screens that people already use
- Check: Load the expected number of records into a test copy and walk every existing screen and list that shows them. Check each against a time limit, and search each list for a record from before the import.
- Why: Pages built for a few rows become slow, and the original records vanish from selection lists.

### L-0604 should When you report a count or a list taken from one interface, above all zero or a low number
- Check: Confirm that its scope covers every branch, group and private item, then compare it with a second independent source. Report both totals and the reason for every difference.
- Why: Access rules or a narrow query leave out whole groups without an error, and the low number looks plausible.

### L-0605 should Before writing the branches of a classifier, router, rule table or field mapper
- Check: Attach to the design the distinct real inputs with their counts over a representative run. Write branches only for inputs that occur, and report the unmatched ones with counts.
- Why: Guessed branches cover cases that never happen and miss the ones that do.

### L-0606 should When choosing the inputs for acceptance tests, probes or an end-to-end walk
- Check: Take at least half of the inputs from real records and mark each input in the report as real or invented. Open the destination of at least one real entity and compare it with its source.
- Why: Invented inputs share the designer's assumptions about the data, so they pass even when real items fail.

### L-0607 should When records or references must be linked across two or more systems
- Check: Name the identifier each system uses and count, on real records, how many values each candidate key shares between every pair. Choose a key with proven overlap and explain the mismatches.
- Why: An identifier that looks global may be valid in only one system, so a reference can point to something the other system cannot find.

### L-0608 should When code must recognise an element in markup that another party produces
- Check: Select by a structural difference that only the target has, not by a class name that sounds right. Count the matches on a captured real page: the target is found and every other type is missed.
- Why: A class with a fitting name may also be used on many other elements, so the code acts on all of them.
