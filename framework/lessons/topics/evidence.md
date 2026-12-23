# evidence
Question: Are you about to accept, repeat or report a result, a number or a claim, or to start a run that must prove one?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-1171 must When a search, scan or query finds nothing and that zero will be used as evidence
- Check: Accept empty only when the same command, settings and account also report a known or planted case, and record that hit and the number of items examined. An error, no such hit or no items examined means failed or unknown, never empty.
- Why: A wrong filter, a skipped folder, a failed login or a missing permission looks exactly like a clean result.

### L-1172 must When a completion notice quotes the findings or verdict of a delegated worker or background job
- Check: Before you decide or dispatch anything, open the full output file, confirm its end marker and copy it to a folder that survives a restart. The decision cites that copy.
- Why: Notices are cut short without warning, often before the verdict, and temporary output can vanish.

### L-1173 must When only an exit code or status notice says that a wrapped, remote or background command worked
- Check: Accept success only from what the real command left: its own exit code, its totals or closing record, and the effect at the destination. An empty log, a usage message or missing totals proves nothing; give no verdict on it.
- Why: A launcher succeeds as soon as the job starts, so a run that failed or never began is recorded as a pass.

### L-1174 must Before you act on or pass on claims that a worker, reviewer or colleague has just reported
- Check: For each claim that carries weight, open its source (raw result, cited lines, history) and mark it accurate, inaccurate or unverifiable, with the claimed and the measured value. Label every claim you did not check.
- Why: A report can hold correct counts beside a false conclusion, and every later step builds on it.

### L-1175 must When a conclusion rests on a listing, log or error text that may have been cut short
- Check: Save the complete output to a file, count it with a command and cite the file. If a line, page or display limit cut it, fetch the rest first; never conclude from cut output that something is absent.
- Why: The rows or words that reverse the conclusion can lie just past the cut.

### L-1176 must When a hand-off, note or brief says that something is broken, blocked, limited or impossible
- Check: Mark the claim measured, with date and evidence, or assumed. Before an assumed or older claim shapes a plan, run the smallest safe probe that could disprove it, record the result and correct the note where it is stored.
- Why: Obstacles that expired or never existed steer the plan and stop work that could have run.

### L-1177 must When you are about to write never, only, unused, missing, untouched or does not exist
- Check: Attach the full list of the population, or limit the sentence to the scope searched: folders, branches, file types and result limit. Name the sources you did not check.
- Why: A narrow or unfinished search is reported as proof and spreads to everyone who cites it.

### L-1178 must When a type check, linter or scanner is cited as evidence that code is clean
- Check: Record the command, its configuration, the number of files it loaded and its own exit code. The changed files are among those loaded, and the same command has been shown to fail on an error planted in a source file.
- Why: A command whose configuration covers no files succeeds every time and is accepted as a pass.

### L-1179 must Before a figure quoted from a note or report decides work or is told to the user
- Check: Trace it to the log or query that first measured it, for the same object, population, period and unit, and cite that source and its date. Without one, call it an estimate and let it decide nothing.
- Why: Estimates turn into facts as they pass from summary to summary.

### L-1180 must When a worker that could change files reports success, failure or no edits, or stops silently
- Check: Tick each brief item against the diff, compare the changed files with the allowed scope and list deleted tests. Then someone else makes a fresh build and runs the tests on the final tree.
- Why: A worker can skip part of the task or delete a test and report success, or report failure with good work on disk.

### L-1181 should Before a manual click-through, screenshot or end-to-end run on a system that is already running
- Check: List the build time and source revision or fingerprint of every running image and bundle next to the candidate commit. Refuse the run when any is older, and discard results that came from an older build.
- Why: An old build reports fixed defects as open and says nothing about the new code.

### L-1182 should When a test, job or whole suite is cut, postponed or left out of a run
- Check: Run it now, or in the same turn create a backlog entry naming it and the risk to users, or cite the user's ruling to drop it. Every mention of the gap carries that reference; a suite that could not run is a blocker in the headline.
- Why: A postponed suite reads as a passing one in every later summary.

### L-1183 should Before an earlier scan, review, manual check or waiver is used as evidence for a close or release
- Check: The report has a line "covers: <full commit id>". List the product files changed between that commit and the candidate; any such file blocks the claim until a repeat or a review of the difference covers it.
- Why: Reports that passed on earlier code are otherwise accepted for a final version nobody checked.

### L-1184 should When a build or test runs in a copied, synchronised or remote source tree
- Check: Before the run, compare a hash of every tracked file with the commit and list extra files. Store the commit and fingerprint beside the logs and read them before the exit code; a mismatch voids the run.
- Why: Leftover or missing files change the result, and the report names a commit that was never really tested.

### L-1185 should Before you call a deliverable ready, done, clean or releasable
- Check: Give two lists: the checks that ran, with their counts, and the checks that did not run, with the reason, even when that list is empty. Name the exact version the results cover.
- Why: The word ready otherwise hides a skipped step or results that belong to an older version.

### L-1186 should When you report or accept a tally of passing tests
- Check: Write "ran N of M, filter F or none, K skipped", with M the full total; give each skipped test a reason and the suite that covers it. Call the suite green only after an unfiltered run, and a property proven only if its tests ran.
- Why: Tests that were filtered out or disabled never ran, yet the run still reports success.

### L-1187 should When a worker, even a read-only one, has had access to a live or shared system
- Check: List every file, container, service and scheduler entry created or changed there during its time window. Compare the list with its report and explain each item in one line.
- Why: A worker may not know what it triggered, and an overwritten live service can stay unnoticed until it does damage.

### L-1188 should After you change a setting, resize a system or alter how it starts
- Check: Read the live value from the running system after the restart and compare it with the intended one; record both values and the command used. Explain any gap, such as overhead the tool subtracts, before calling it a failure.
- Why: A system can ignore a setting silently, so a change that never took effect is recorded as working.

### L-1189 should When a defect is downgraded or a case skipped as unreachable, unused, rare or the same as another
- Check: Attach the proof: a query on real data with its count, a trace of the callers, a compared value or the code path that rules the case out. A comment or an opinion is no proof; without proof the item stays open.
- Why: These words hide untested cases, and a fault called latent may already be met by real records.

### L-1190 should When you write or read the report of a scan, validator or audit with few or no findings
- Check: Report the findings, the items evaluated and the items not evaluated, each with its reason. A timeout, a missing tool or an unreadable file counts as not evaluated, never as zero findings.
- Why: A skipped item is not counted as an error, so a clean result can hide a fault.

### L-1191 should When a count or log line noticed during other work contradicts what the design takes for granted
- Check: Raise it the same day as a top-priority finding that states the number and names the design assumption it contradicts. A footnote or a background remark in a report does not count as raising it.
- Why: The decisive evidence is already in hand but stays a footnote until a user meets the failure.

### L-1192 should When you resume from notes that say every check is green
- Check: Compare the recorded commit and base with the current ones, read the live pipeline result for the exact commit, and list pipeline checks that the local run omits. If anything differs or was not run, report the state as unknown.
- Why: An old pass says nothing about the present combination of code and base.

### L-1193 should Before you archive, attach or share a log, a report or a screenshot
- Check: Redact known token and password formats, scan the result and refuse to store it while a match remains. If a live secret is found, report where it is without its value and ask at once for it to be revoked.
- Why: Logs and pasted commands can carry a working credential into shared or versioned storage.

### L-1194 should When you measure a time, speed or failure rate, or use one to decide what is built or released
- Check: Store the raw log, build identity, core count, and load and busiest other processes before and after with each figure. Repeat samples taken above the stated load limit; label a figure without a log "not reproduced".
- Why: A figure without its log cannot be checked, and on a busy computer it also measures the competing work.

### L-1195 should When someone else merges, squashes or stacks a change that you gated
- Check: Compare the tree id of the merge commit with the tree id your gate certified, and record both. If they differ, a full suite run on the merge commit stays an open item until it passes.
- Why: The merged result can contain other changes, so a pass on the branch does not cover it.

### L-1196 should When a change alters behaviour but the gate ran no more tests than it did before the change
- Check: Report the executed test counts before and after. If they are equal, do not count the green gate as evidence for the change: name the untested behaviours in the verdict and require tests for them before promotion.
- Why: A change without tests can pass the gate while it carries blocking defects.

### L-1197 should When you accept screenshots, videos or a manual test report as proof
- Check: Look for anything wrong, not only for the answer you wanted. Write one line on what each picture shows, and name who is responsible for each item that could not be reached.
- Why: A visible defect can sit in the evidence unnoticed, and a manual test can report a pass for a screen it never opened.

### L-1198 should When a verification passes and you are about to close its step
- Check: Write two lines beside the evidence, 'proved:' and 'still untested:', and compare them with the property the user depends on. Keep the step open while the two differ.
- Why: A correct check of the wrong property is read as full proof.

### L-1199 should When you design or fill in a pass record that a guard reads before a commit, push or release
- Check: Only the checking script writes the record, as its last step after every check passed, and it stores its own fingerprint in the record. Nobody creates or edits a record by hand.
- Why: A record that a person or a delegated worker can write by hand proves nothing.

### L-1200 should Before you write a completion report for work that started several test batches
- Check: List every batch started, one line each: how it started, how it ended and its passed, failed and skipped counts. Do not report completion while any batch is running, unread or red.
- Why: A pass from an earlier batch hides failures in a later one.

### L-1201 should When you write or accept a verification report that a release script will read
- Check: Accept only a plain pass or a pass that lists the ids of its open items, and send back other wording and missing sections. A data audit shows each query with its count or states that nothing applied.
- Why: A missing section looks the same as a check nobody did, so steps that never ran slip into a release.

### L-1202 should When reviewers disagree, or a reviewer overturns a result
- Check: List every disputed point, check each against the artefact yourself and mark it accepted or refuted with the evidence. Do not average the verdicts, and do not deploy while a point is open.
- Why: A warning explained away reaches production, and a mistaken refutation sends finished work back.

### L-1203 should When a saved test log is used to call a run red or green
- Check: Find the command, the exit status of the test runner and the passed, failed and skipped counts in it. Green needs a zero status; a log with no status or no executed-test count is neither red nor green.
- Why: An error outside any test fails the run while its summary looks clean.

### L-1204 should Before you start a long test run whose result will be used as evidence
- Check: Run it on the final commit in a separate worktree with no active writer. Record the commit id and a clean tree before the start and after the end; if either differs, the result is void.
- Why: A run over changing files certifies no revision, and a second build can replace the programs under test.

### L-1205 should When a branch is reported finished and is about to be counted, merged or released
- Check: Before you count, merge or release it, list the head commit, the number of uncommitted files and whether each claimed file is in that commit. Refuse the finished status while changes are uncommitted.
- Why: A finished claim can describe changes that exist only in a working folder.

### L-1206 should When a reviewer, worker or tool says that a recorded fact or citation is wrong
- Check: Keep the old value until you have read the source or measured again with a tool shown to pass a good case and fail a planted fault. Publish the correction with its command, its output and the revision that was read.
- Why: A correction is believed more readily than the first claim, so a wrong one spreads further.

### L-1207 should When the next piece of work comes from a backlog, issue list or earlier ruling
- Check: Before dispatching it, read the cited code at the current revision, search the history for the item id and rerun its failing case. Note the revision it was recorded on and the one you checked.
- Why: Work is dispatched for defects already fixed, features already shipped or fixes that later changes forbid.

### L-1208 should Before you take a size, speed or layout measurement from a served page or a built file
- Check: Assert three things first: a good response status, a marker that only this artefact has, and an output newer than every source, template and data file behind it.
- Why: Another server on the same port, an old build or an error page returns believable numbers.

### L-1209 should When a monitoring probe times out, fails or returns nothing
- Check: Report the state as unknown and name the failed probe. Keep missing values empty instead of using a default, and test the failed-probe, idle and busy cases separately.
- Why: A default value reads as a real result, although a failed probe says nothing about its subject.

### L-1210 should When the next task builds on earlier work that nobody checked independently
- Check: List that work and verify it first, starting with the changes that altered existing test expectations. For each changed assertion record the old value, the new value and the reason.
- Why: A test edited to match new behaviour can hide a break, and the next task then builds on it.

### L-1211 should When some jobs of a hosted pipeline run fail and a rerun is needed
- Check: Rerun the whole pipeline, not only the failed jobs. Merge or release evidence names one complete run in which every job ran and passed; a rerun of the failed jobs alone is refused as evidence.
- Why: A verdict pieced together from several attempts hides unstable jobs and never shows one complete pass.

### L-1212 should When criteria, findings or review reports for new work go into a folder that earlier work used
- Check: Move the earlier criteria, findings and reports to an archive, or put an id for the new work in every file name. Before accepting a report, confirm that the id inside it matches the work under review.
- Why: An old report with the expected name passes as valid evidence for different work.

### L-1213 should When a green hosted check is offered as proof that a change is tested
- Check: Read its build flags and quote the number of executed tests from its log. If there is none, build with tests enabled, run them and link that run before saying anything about test status.
- Why: A pipeline can build the product with its tests switched off, so new tests may never have been compiled.

### L-1214 should When a script copies, exports or archives test evidence
- Check: Count the files at the destination, not the copy commands, and exit non-zero when results were found but no files were written. Give the script its own test for that case.
- Why: Everyone believes the proof is stored while the tool has saved nothing.

### L-1215 should Before a test run, rerun or fix that follows a run whose evidence matters
- Check: First copy the logs, inputs, command, commit and exit status of the earlier run to its own named evidence folder. Give the next run a new output folder, and make it refuse to start when that folder already exists.
- Why: Many test runners empty their output folder at launch, so even a small rerun destroys the proof of the failure.

### L-1216 should When a measurement, a finding or a worker's result appears while work is still in progress
- Check: Add a dated entry to a durable log at that moment and copy the raw output out of temporary folders. Every output that a report cites has a copy in the evidence folder.
- Why: Evidence that exists only in temporary output is cleared or forgotten before anyone records it.
