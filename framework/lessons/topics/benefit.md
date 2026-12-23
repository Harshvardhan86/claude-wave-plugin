# benefit
Question: none; phase topic of UIA,BEN,BEN-CLOSE
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0001 must When a wave adds a component, handler, helper or flagged feature
- Check: Name the call path from the production entry point to each new part; declarations and flags are not callers. One test starts at the user's action, checks the final effect, and fails when the dispatch line is removed.
- Why: Isolated tests stay green for finished code that nothing ever calls.

### L-0002 must When a wave or fix starts from a reported defect or symptom
- Check: Before scoping, list every code path that can produce the same effect. Give each its own reproduction, criterion and test, and fix them all; do not narrow back to the one reported case.
- Why: Fixing only the likeliest cause leaves the others live and brings the same report back.

### L-0003 must When a wave rebuilds or replaces an existing product
- Check: List every capability and control of the old product and mark each have, partial or missing. Map each to a wave or to a recorded keep, drop or defer ruling, starting with those whose loss would do most harm.
- Why: Functions that nobody listed are lost silently, and users are the first to notice.

### L-0004 must When you add a setting, an input or a default that should change a result
- Check: Cite the line where the code reads the value, on each live path and configured variant. One test per input changes it at its real source in the running system and sees the result change; fed constants do not count.
- Why: The value can be stored and tested while the running code reads a similar field, a hardcoded copy or a constant.

### L-0005 must When a plan or estimate counts on existing code to cover part of the scope
- Check: Before estimating, class each part: wired (cite the call path from a production entry point), reached only by tests, inert once connected, absent, or impossible on the current base. Take impossible parts out of the public interface first.
- Why: Code that exists but does nothing when connected turns a task planned as simple wiring into a long build.

### L-0006 must When a wave answers a list of reported defects
- Check: Give each item its own benefit criterion in the reporter's own sentence, naming no symbol the fix introduces. See its test fail before any fix starts, and trace each test back to its sentence.
- Why: Tests and code written from the same rephrased brief can agree with each other while the original complaint is still true.

### L-0007 must When a wave ships a feature or a protection behind a switch or setting
- Check: Default it to on, or record the measurement or user ruling for off, and do a cold-start run with it active. If a protection needs a setting, set it in every deployed configuration in that wave; a test and a start-up check fail without it.
- Why: A feature that ships off is stored, not delivered, and a protection left off is wrongly believed to work.

### L-0008 must When a wave closes, or the next one is planned, on a product with feature switches
- Check: List each switch with its value per deployment and its live caller. Mark each row ready to switch on or never connected, and record one decision for it: switch on, schedule or remove.
- Why: Finished features pile up that no user can reach.

### L-0009 must When a feature serves many records, users or groups and you write its Benefit AC
- Check: Word it as 'for each one, the expected result exists'. The test compares expected and actual results per entity on recent real data, not one total.
- Why: A total can look right while single entities got no result.

### L-0010 should When a project rests on an unproven claim, such as one approach beating another
- Check: The plan states the claim as a measurable comparison with a baseline and gives the date of its evaluation, using an existing test harness where there is one. The evaluation comes before the large investment.
- Why: Every part of a design can be finished before anyone notices that its main benefit was never tested.

### L-0011 should When the benefit test has passed only on a built-in self-test or made-up data
- Check: The verdict states whether the decisive run used real data. If it did not, write UNDELIVERED and name the exact run still owed.
- Why: A self-test shows that the check works, not that users get the result.

### L-0012 should When you add a rule, lock or permission that several code paths must respect
- Check: List every place that applies it and every place that clears it, fallback paths included. Write one test per place that fails when only that place's guard is removed.
- Why: With only the obvious place covered, the suite is green while a fallback path breaks the rule.

### L-0013 should When a mechanism passes its reviews but the outcome test fails
- Check: Report expected and achieved outcomes per scenario, the settings tried to rule out tuning, and the cause found. Then offer the user a different approach; leave the test as it is.
- Why: A mechanism can be safe and well reviewed and still deliver only part of the outcome the user needs.

### L-0014 should Before building or releasing a change that promises a better measured figure
- Check: The benefit contract holds the measure and its query, today's value, the pass value and an alternative approach. Measure as soon as the build works and again on a named date after the deploy; the wave stays open until that reading.
- Why: Clean reviews, passing tests and merged code do not show that the figure moved.

### L-0015 should When a new request arrives and its wording and scope are not yet recorded or agreed
- Check: Open with the request in the requester's own words for them to confirm, with the reason and the explicit and implied asks. List each technical constraint apart, with its code reference and its effect on the request.
- Why: A paraphrase quietly changes the requirement, and the requester approves something they did not ask for.

### L-0016 should When a fix would make a check stricter, so that more requests are rejected or slowed
- Check: Show with data that the fix reduces the behaviour the user complains about, and provide an approved alternative before tightening the check. Without both, recommend not building the fix.
- Why: A stricter check adds friction, and users who meet too much of it look for ways around the check.

### L-0017 should When feedback asks for a removal or prescribes a specific fix
- Check: Before changing anything, run the flow with the named item present and absent and record both outcomes. List the other requests and existing tests that conflict with the removal.
- Why: Removing the named item can leave the error in place, break tests and go against other requests.

### L-0018 should When feedback faults one or two components out of a family of similar ones
- Check: Name the weakness they share and score every similar component against a fixed rubric before planning fixes. Settle the policy on one or two examples, then apply it to the rest.
- Why: Repairing only the reported items leaves the same weakness in the rest for users to find.
