# alignment
Question: none; phase topic of OA
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0331 must Before you quote a count, total or size taken from a tool or a result file
- Check: State what the counted field means, then have someone else measure it again by a different method, such as a recount from the raw logs. Show both results side by side and explain every difference.
- Why: A field can count something other than its name suggests, and one method can silently miss items stored in another form.

### L-0332 must When a wave adds charts, tables or figures to a screen or report
- Check: List each figure with the code or record that produces it, and reject placeholder, random and constant values. Add one test per figure that expects a real non-zero value through the whole pipeline.
- Why: Invented or empty data draws as well as real data, so rendering tests stay green while the figures mean nothing.

### L-0333 must Before a feature table or integration report marks a control or function as working
- Check: Operate it, observe its effect and label its row, with proof: effect proven, no effect, or needs a live check; the last two go to the backlog. If one proven row turns out false, audit every row with the same kind of evidence.
- Why: A control can be present, or a call accepted, while nothing changes behind it.

### L-0334 must When a feature ships for several platforms, frameworks, modes or variants
- Check: Report each variant with its proof level (ran live, only type-checked, none) and its test count. A variant without a live run is unproven: close the gap or record that the user accepted it.
- Why: One green total hides a variant that was never run.

### L-0335 must When a wave adds or repairs a shared helper, style, template or pipeline
- Check: List every consumer with the version it resolves to, and name those you cannot see. Count the work as delivered only when a check in each consumer shows the new behaviour in effect and no old local copy is left.
- Why: An export nobody imports, or a fix that pinned consumers never receive, meets the criterion on paper and changes nothing.

### L-0336 must When a wave or release is about to be declared ready
- Check: Give independent reviewers separate readiness claims to disprove by experiment, with command output for each verdict. At least one puts an old defect back and shows that the guard fails.
- Why: A reviewer who only runs the suite again confirms what it already sees, so a gate that cannot fail passes as proof.

### L-0337 must When a report, alert or export reads from a cache or a copied store
- Check: Before release, run the report's own query against the live source and compare the results record by record. List every record that differs, mark those that change the outcome, and explain each one in writing.
- Why: Stale or wrong values can reach readers unnoticed while every test stays green.

### L-0338 must When a feature restricted to part of the data is also sent or shown to users chosen from that data
- Check: Derive the audience from the filtered records, list the final recipients and check each one against every scope rule. Test that a person with no record left in scope receives nothing.
- Why: A gap in the scope leaks twice: through the records and through the users chosen from them.

### L-0339 must When figures computed by a script will support a decision
- Check: Write the include and exclude rules into the script, assert the expected group sizes and print the list of records used. An independent reviewer recomputes the main figures from that list.
- Why: A script that includes invalid records, or drops some by hand, gives a confident wrong answer.

### L-0340 must When work that had an earlier review, requirements list or risk assessment is declared done
- Check: Look up each earlier critical item in the delivery and record it as addressed, refused or not mentioned, with the place that shows it. Agree what done means before judging the rest.
- Why: A long and convincing hand-over can leave out every critical finding that was raised before.

### L-0341 should When a report, code comment or file header states a limitation of the wave's main outcome
- Check: Before the close, search agent reports, new comments and new file headers for stated limitations. The close report gives each one a fix, a backlog entry or a recorded user decision, or says that none was found.
- Why: A feature can ship with a gap that its own source file describes, because a written problem is taken for a handled one.

### L-0342 should When work was split into tasks that were each reviewed on their own
- Check: Review the complete change from entry point to storage. Make a table with one row per new parameter or field, naming each place that sends, passes on, stores or reads it, including code that did not change.
- Why: A gap between two tasks belongs to no single review, so a missed call path can pass every one of them.

### L-0343 should When a change to a batch or synchronisation job is about to be released
- Check: Dry-run the deployed version and the new version on the same real input, and compare counts and exit codes side by side. Hold the release while any difference is not explained by the intended change.
- Why: A clean run of the new version alone hides side effects, and old warnings look like new failures.

### L-0344 should When several waves have closed and the combined result is about to be shown or called ready
- Check: Go back to the purpose first stated for the whole series. List each part of it as real, partial or missing, each with evidence from the integrated product.
- Why: Every wave can pass its own criteria while the main goal of the series stays almost untouched.

### L-0345 should Before end-to-end testing starts on a wave whose implementation and scans are finished
- Check: Make a table with one row per criterion, for both the user's intent and the technical criteria: criterion, observed output, evidence, verdict. An unmet row blocks end-to-end testing and release.
- Why: Small departures from the request build up across waves while the tests stay green.

### L-0346 should When the only proof for a criterion is a test that imports the module directly
- Check: Fill a table with criterion, live call site, module and test; a row without a live call site fails. Run the assembled product once through its real command or interface and attach the result.
- Why: Tests that import a module directly cannot show that the product uses it; the calling code may hold its own simpler copy.

### L-0347 should When success counts or completion rates are computed from status values
- Check: Count an item as complete only if its recorded history shows that work started, and report immediate rejections separately. Test the counter with an item that is rejected at once and expect zero completions.
- Why: A final status can also mean the request was rejected at once, so a summary can report many successes when no work was done.

### L-0348 should When you ship a feature that stays inactive until it is configured
- Check: Give the release note two evidence lists: harmless when off, proven at the external system it would act on, and working when on. Name the active steps that ran only in unit tests and the limits nobody measured.
- Why: Strong proof that a feature is harmless when off is easily read as proof that it works.
