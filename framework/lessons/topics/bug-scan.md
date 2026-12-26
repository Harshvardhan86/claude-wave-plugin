# bug-scan
Question: none; phase topic of BC
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0194 must When a change or release bundles several features or parts that were built or reviewed separately
- Check: List each feature with its commits, switch, default and whether it reaches the released build, and write one report per reachable feature. A fresh reviewer and the bug and silent-error scans then read the combined diff for interactions.
- Why: A defect between two parts is invisible to a review of one part, and a bundle read as one lump hides whole behaviour changes.

### L-0195 must When a product commit lands after a scan, audit or review has reported
- Check: Every report names the commit it covers. Before release, a table of scans against commits shows for each scan either the released commit or a repeat on the later difference and the code around it.
- Why: A report certifies only the commit it read, and a later fix can bring a serious defect that no scan has seen.

### L-0196 must When reviewing code behind a page, route or command, even if every test passes
- Check: A reviewer who did not write the change follows the calls from the entry point to the end effect and puts that call chain in the report. A green run is reported only as the suites that ran.
- Why: Reviews can approve a correct function that nothing calls while the faulty one stays in use.

### L-0197 must When a fix, a critical rule or a reviewed change claims test coverage
- Check: In a scratch copy, break the production line each change depends on and rerun its test. Record what was broken and which test turned red; a change with no red needs a stronger test.
- Why: A helper or side effect can set the asserted value, so the suite stays green while the real code is wrong.

### L-0198 must When a credential, licence key or private data turns up in a file, history, log or report
- Check: Report file, line and kind with the value masked, and remove the text. Raise rotation as a separate item with a named person, closed only when the new credential works, the old one is refused and its sessions are revoked.
- Why: Quoting the value makes another copy, and deleting the text leaves an exposed credential working.

### L-0199 must When two or more reviewers agree or disagree on a finding, its severity or a verdict
- Check: Settle it by evidence, not votes: agreement counts only if methods and sources differed, and both are recorded. Before acting, run the check that could disprove the majority view and open every input that no reviewer opened.
- Why: Reviewers who share a command, a premise or a framing repeat the same mistake, and it is taken as proof.

### L-0200 must When a change alters behaviour and also edits a test, comment or document that stated the old one
- Check: A reviewer compares each such edit with the original text and marks it justified update or weakened rule; a weakened one is restored. The report shows assertion and skip counts before and after.
- Why: An implementer can rewrite the very text that forbade the change, so code and prose agree on the mistake.

### L-0201 must When one of several parallel reviewers stops early or returns nothing readable
- Check: Keep a status per reviewer: complete, incomplete, no reply, unreadable or not run. Dispatch again until all are complete, and start a fix agent only with at least one listed finding.
- Why: The reviewer that did not finish may hold the serious findings, and a fix agent without findings invents work.

### L-0202 should When a count or an absence found by a search or an audit will be reported or acted on
- Check: Search for every form the item can take in each language used, and name the forms left uncovered. Print how many places were searched, fail on zero, and prove the search on one known example and one near-miss it must ignore.
- Why: A search that knows one form, or that runs over an empty set, gives a believable result that is wrong.

### L-0203 should When you set the severity of a defect that only some configuration values trigger
- Check: Name the configuration range in which the defect is live, with values on both sides of the threshold. Keep full severity when the current settings do not trigger it, and mark a setting nobody has checked as unknown, not safe.
- Why: A defect that the current configuration does not trigger is still in the build, and another configuration can trigger it.

### L-0204 should When code checks a condition now and acts on it later, or works between the check and the act
- Check: Repeat the check and re-read current values immediately before the act; never write back a value captured earlier. A test changes the state in the gap and expects the change to survive or the act to stop.
- Why: The state can change in the gap, and old values then overwrite newer ones or decide what is destroyed.

### L-0205 should When a bug scan is briefed for a change that adds or alters an entry point
- Check: For every new or changed entry point the report gives a verdict on bypassed sign-in or permission checks, access to another user's record by changing an identifier, and file paths that escape their folder.
- Why: A passing test suite says nothing about these defects, so they reach users unless someone looks for them by name.

### L-0206 should When a change ports or rewrites code that holds validation or permission conditions
- Check: Someone other than the implementer tabulates each original condition beside the new one: same or different, with the reason. A dropped or weakened condition is a top-severity finding even when all tests pass.
- Why: An implementer can bend a condition to satisfy a wrong test, and the suite stays green while the protection is gone.

### L-0207 should When an automated review or re-check of findings ends with errors, throttling or missing votes
- Check: Report the number of findings beside the number of completed verifications, and list each dismissed finding with its reason. A dismissal without a reason goes back to unverified and is checked again.
- Why: A tool can file a finding as dismissed although nobody disproved it, and a real defect disappears.

### L-0208 should When a high-risk change has had only one review before the decision to release it
- Check: Two reviewers from different model families work without seeing each other's results. A third tabulates what both or only one found, checks that every cited symbol and path exists, and keeps the findings of a single reviewer.
- Why: Each reviewer misses serious defects that the other finds, so a single review lets some of them through.

### L-0209 should When one user reports a fault that comes from shared logic
- Check: The defect report states three numbers: all records in the same state now, those of them active recently, and those that can reach that state next.
- Why: A fix for one person leaves the others affected and hides the real size of the defect.

### L-0210 should When a change request holds commits of another open request or work its description never mentions
- Check: Compare its commits with every open request. List the shared and the unannounced commits and the required merge order, ask for one request per purpose, and block the merge until the included request is settled.
- Why: Approving the outer request also approves whatever blocked the one inside it, along with work nobody reviewed.

### L-0211 should When a change makes a dormant path live, or deletes code described as dead
- Check: List the functions that become reachable and, for each deletion, its remaining readers. Review everything behind the change as new code, even where the diff does not touch it.
- Why: Defects in code that nothing reached could not show before, and the repair can do more harm than the first fault.

### L-0212 should Before a defect is ranked low because it seems rare
- Check: Cite how the input can arise and answer 'reachable by default?', including default and blank values. Rank a state higher when the interface produces it without a user mistake.
- Why: Guessed frequency is not evidence, and a finding ranked low by guesswork can block users after one ordinary click.

### L-0213 should When a second defect of a known class turns up by chance, or a user reports several of one family
- Check: Stop fixing singly. One read-only audit counts sound and defective items per file, with a sample checked by hand; then fix the class through a shared helper and an automatic check.
- Why: Finding the same fault one case at a time leaves an open risk of unknown size.

### L-0214 should When repeated runs of one suite fail or hang at different places
- Check: Record each run's failure point; if it moves, investigate a race before leaked state, which tends to fail in one place. High load on the test host or a passing rerun does not close the matter.
- Why: Reruns under lighter load keep hiding a real deadlock.

### L-0215 should When a feature is ready for review and nobody has read its code yet
- Check: Open the review with a table: the released configuration value that enables the feature, whether real data contains each setting it needs, and whether each called interface accepts the values sent.
- Why: Correct code can be switched off by its own default configuration, or send values the other side does not understand.

### L-0216 should When you write or review a stop, cancel or abort path
- Check: List every task, timer and request that can be running when stop is called. For each kind, one test starts it, calls stop and checks that nothing on the list is still running.
- Why: Something keeps running after the user believes that it has ended.

### L-0217 should When a row that should appear in a data report or query result is missing
- Check: Before changing the query logic, run the unchanged query with fewer and wider filters, the time range included, and put the result in the defect record. Change the logic only if the row is still missing.
- Why: Correct logic is replaced by wrong logic to cure a narrow filter, and results that were right become wrong.

### L-0218 should Before a fix is built on a cause that a report, an earlier session or a code comment states
- Check: Show that the blamed lines run in the failing case and lead to the symptom, or run an experiment that could disprove the cause. Until then the defect record calls it a suspicion.
- Why: A plausible wrong cause steers the fix to the wrong place while the real fault stays.

### L-0219 should When people name different causes for one failure, or several parts changed together before it
- Check: Run the same suite with only the suspected factor changed; when several parts changed, run every combination. Record each combination with its failure count before naming a cause.
- Why: An experiment that moves one part of a two-part cause gives a repeatable but wrong answer.

### L-0220 should When a user reports a defect and the code already seems to explain it
- Check: Follow the reporter's own path in the running product, keep screenshots and request bodies, and state whether they match the theory. List every trigger found and widen the fix to all of them.
- Why: Reading code finds one possible trigger and can miss the worse one that the user really hit.

### L-0221 should Before you read the diff of a change or branch that you were asked to review
- Check: Run every required gate on the branch and on its base; failures only on the branch are findings. Open the review with each overlap with open, closed or draft changes, or say that none was found and what was searched.
- Why: Reading the diff alone shows neither failing tests nor that the change replaces work already done and tested.

### L-0222 should When a field mapping or configuration change is said to work, or is blamed for a fault
- Check: Follow the field from its input to its last write in the running code, and name that writer. Compare the stored value of real records from before and after the change.
- Why: A later step can overwrite the value, so the change has no effect and is still blamed for the fault.

### L-0223 should When a scan, audit or review returns a list of findings to sort or to fix
- Check: Someone other than the author tries to disprove each finding on the current code and real configuration. Keep one row each: path that reaches it or check that blocks it, verdict, reason, root cause, severity; only confirmed ones are fixed.
- Why: Findings from reading alone are often wrong or already repaired, and one rejected without a reason comes back.

### L-0224 should When a request is rejected, or a configured rule has no effect, and the reason is unclear
- Check: Before you propose a fix, a change or a restart, quote the condition in the code that decides, by file and symbol, and the live value it judges.
- Why: A chain of plausible guesses costs hours when one lookup would have disproved the theory.

### L-0225 should When a report lists findings or counts of affected paths that come only from reading code
- Check: Give every finding an evidence field, traced or executed, and treat traced as unproven. When execution disagrees, correct the counts and every document that repeated the claim.
- Why: Readers take a finding from reading alone for a reproduced defect and plan work on it.

### L-0226 should When code removes an item and then reads a neighbour or the new first or last item
- Check: Check that the collection is not empty before reading. Each removal path has three tests: remove the first, the last and the only item.
- Why: The code works with several items, then fails when the removed item was the only one.

### L-0227 should When a build or configuration fault is found in one of several similar packages
- Check: Search every sibling package for the same wrong or missing setting and fix all of them in one change. State the number of packages reported and the number found.
- Why: The fault stays in the packages nobody mentioned and comes back later as a new defect.

### L-0228 should When a task passes the tests its own author wrote
- Check: A separate reviewer looks for races, error paths, null values, type breaks in callers and platform differences, and records for each find whether it repeats in sibling components.
- Why: Tests written by the author share the author's blind spots.

### L-0229 should When a change adds or edits tests
- Check: Scan those tests beside the product code and fix findings in the same round. Look for clean-up only in set-up, time limits beside parallel tests, clocks started before the measured step, and checks without a harmless case.
- Why: A fragile test blocks a release as surely as a product defect and wastes whole test runs later.

### L-0230 should When several request handlers are mounted on the same path prefix
- Check: List every prefix mounted more than once, then put the blocking check on single routes, mount the handler without it first, or merge the two. A test calls a later handler's route as a refused caller and reaches that route's code.
- Why: A request is refused by an unrelated check, and the later handler never runs.

### L-0231 should When you review a change that someone else must correct
- Check: Give each finding a concrete fix, the tests that would prove it, and the label blocking or follow-up. The number of fix entries equals the number of findings.
- Why: A finding without a way forward costs another round and can hold up a release.

### L-0232 should When many tests fail after one commit or a small range of commits
- Check: Count the failures per first error message. If one message dominates, compare configuration, container and environment files with the last good run, and fix the shared cause before studying single tests.
- Why: One line of shared configuration can explain most of a large set of failures.
