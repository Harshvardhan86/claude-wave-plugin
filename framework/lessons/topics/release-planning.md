# release-planning
Question: Are you about to plan a release or deadline, choose or replace a release candidate, or start a full test gate?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-1326 must Before a change alters the tests, jobs, shards, pins or time limits of an automated gate
- Check: Put the change in its own commit, show the test or job list before and after, have it reviewed independently and quote the dated approval of the person who owns the gate. Agreement among reviewers is no approval.
- Why: A narrower gate still reports green, so coverage disappears without anyone noticing.

### L-1327 must Before calling a release candidate ready or advising that a build be promoted
- Check: Compare the full list of jobs, stages and platforms with the passes recorded for that exact commit. Run what is missing, or list it as failed or unproven with its risk, and advise against promotion while a required row is open.
- Why: Checks that never ran hide behind a green summary, and an unknown state reaches production.

### L-1328 must Before you release finished work that has so far passed only its own checks
- Check: From a clean build of the release commit, run every check of every pipeline job. The release tool refuses unless each required scan, audit and end-to-end step has a passing report for that commit; no override exists except for a rollback.
- Why: Steps skipped under time pressure, and checks that only another job runs, leave defects for users to find.

### L-1329 must Before you build, release or deploy from a newly merged commit
- Check: Report the review decision, the approvals at the merged head and whether the target branch enforces reviews. If the review is missing, hold every build and deploy from that commit until it exists.
- Why: An unreviewed change becomes the source of the next release when its status is reported as a neutral fact.

### L-1330 must Before you release on an approval that was given in advance
- Check: List each condition of the approval with its result and an evidence path. Count a condition without proof as failed; if any failed, finish the build, hold it and report.
- Why: A release goes out on an approval whose conditions were never met.

### L-1331 should When planning a release or any work with a fixed deadline
- Check: Write a dated plan with measured gate time, observed failure rate, agreed cuts, and each job, test, release condition, input and recurring log error still unproven on this candidate. Schedule the unproven items first.
- Why: A plan that shows only running work hides unproven items and cannot absorb a single failure.

### L-1332 should When a plan would merge branches that have been apart for a long time
- Check: Record the common ancestor, the commits on each side and the conflict count of a trial merge, then confirm the target and method with the release owner. Stop if the base branch must change.
- Why: Branches that grew apart can conflict in many places, which makes the merge a project of its own.

### L-1333 should Before a long unattended run or a release that depends on a login that can expire
- Check: List each sign-in with its expiry, or "not checkable", beside the planned end of the run. Ask for all renewals early in one request, and do not start while one ends before the run plus a margin.
- Why: A predictable expiry stops unattended work or leaves a finished run out of reach.

### L-1334 should Before a full gate on a candidate whose behaviour changed
- Check: Run each end-to-end job once in parallel, repair the outdated tests, and refuse the gate while any job lacks a pass. If only a slow serial run is possible, ask the release owner to waive it for that exact commit.
- Why: Outdated end-to-end tests fail late in the gate and cost the whole run, while a serial rehearsal delays the release by its full length.

### L-1335 should When you give a finish time for a release, a gate or a delivery
- Check: State how many more rounds of findings and fixes the time assumes, at least one, and the time for each. Record the frozen commit beside it; later changes go to the next candidate unless the release owner accepts their cost in writing.
- Why: A best-case time is almost never met, and each late addition restarts the proof and moves the time again.

### L-1336 should When a release candidate has just been committed
- Check: At once, generate all per-commit inputs, such as the list of included changes, with one script, and start every step whose own inputs exist: reports, package builds and quick checks. None of them waits for the long gate.
- Why: Inputs prepared only after the long check add their full time to the release.

### L-1337 should After you commit a new release candidate, while a long check still runs on the previous one
- Check: At once, stop the old run with its normal stop command, save its partial results and confirm that nothing from it is still running. Then start the check on the new commit.
- Why: A result for a replaced commit cannot release anything, and the old run keeps the computer busy.

### L-1338 should When two or more teams are about to merge separate work into the same release branch
- Check: Record on a shared board one coordinator and one merge order, most complete item first. Only the coordinator merges, one item at a time, and every waiting change is rebased and checked again after each merge.
- Why: Parallel merges make each other's test results out of date without anyone noticing.

### L-1339 should When a scan or review reports a defect and a new release candidate is proposed for that one fix
- Check: Finish all scans and one read-only sweep per kind of defect, then freeze the list, fix it in one round and build one candidate. Allow at most two fix rounds; a third needs the release owner's explicit approval with a reason.
- Why: A full gate, build and review for each finding repeats the whole cost every time and never converges.

### L-1340 should When several small finished fixes wait for a slow gate
- Check: Put the compatible fixes on one release branch, list them in the candidate record and run the gate once. Shorten it only with parallel parts whose test counts add up to the full test list.
- Why: One gate per fix multiplies the longest step on the way to users, and a dropped suite returns as an escaped defect.

### L-1341 should Before you start a full gate or another long test suite
- Check: Run one short command on the same source tree: tests of recorded lists, guard tests, lint, types, format, and every quick check the gate reaches only at its end. Do not start the long run without a pass for that exact tree.
- Why: A small slip, such as an outdated list, otherwise appears only at the end of the long run and costs the whole gate.

### L-1342 should Before you start a long suite or gate job on code that may already have passed it
- Check: Look up the content hash of the source tree in the record of passed jobs and run only the jobs without a pass for that tree. Refuse to repeat a passed job, and record each new pass with its evidence.
- Why: Repeats on unchanged code cost time and add no evidence.

### L-1343 should When you start or resume a release whose later steps have prerequisites nobody has checked
- Check: First run a script that marks every prerequisite of the later steps proven or missing: sign-ins, staging against production configuration, recovery rehearsal, named scripts. Resolve or escalate each gap at once.
- Why: Prerequisites that turn up missing one at a time each stop the whole release.

### L-1344 should Before you start a long gate when the release tool will check for reports or inputs afterwards
- Check: Run all refusal checks of the release tool in preview mode, using the same code as the real refusal. Start the gate only when the printed list is empty or each item has a job working on it.
- Why: A missing report found after the gate wastes the whole wait.
