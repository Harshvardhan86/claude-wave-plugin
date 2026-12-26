# miss-capture
Question: Has a defect got past its check, has a mistake taught a reusable rule, or is a wave or session about to close?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-1345 must When you write down a rule or lesson that a hook, lint or test could check
- Check: In the same change add a hook, lint or test, wired into a gate and proven on one planted violation and one allowed case, and name it in the lesson. Mark the lesson unguarded until that check exists and can fail.
- Why: A written rule is not in view at the moment of the mistake, so the same error returns.

### L-1346 must When anything other than the wave's own failing-first tests finds a defect
- Check: In the shared defect log, name the case nobody modelled and list each sibling as covered, defect or out of scope, with evidence; pin or log open ones. Add the pattern and its search command to the checklist of the step that missed it.
- Why: Fixing one instance leaves its siblings in place, and a pattern missing from the checklists depends on someone noticing it again.

### L-1347 must Before you shorten an index, a rules file or a notes file that has grown too large
- Check: Copy the old text word for word into a dated archive and leave a pointer to it. Confirm with a script that no item existed only in the index and that each short line keeps its name, trigger and warnings.
- Why: Shortening the only copy destroys the rule, and a bare title no longer says when the rule applies.

### L-1348 must Before you write the acceptance criteria of a wave
- Check: Read the list of defect classes that earlier waves missed and pick each class this change could repeat. For each, list the sibling places in this change and the criterion or test that pins them.
- Why: Known kinds of defect come back next to the place that was fixed, because nobody lists the neighbours.

### L-1349 must When a defect is found in a file that was already handed over to users
- Check: The same day, check every release already handed over for that file and that class of defect, and record each as affected or not. Give each affected user one complete corrected release that names what it replaces.
- Why: One user gets the fix while another keeps the faulty copy and finds the same defect later.

### L-1350 must Before you close a fixed defect or a reported incident
- Check: In the same wave add an automated test shown to fail without the fix, and register defect, source and test. Do not close while a row has no test, or has one that no automated run executes.
- Why: A finding without a running test is written down but not guarded, so the defect can return unnoticed.

### L-1351 must When a lesson, diagnosis or hand-off explains why something happened
- Check: Each causal sentence names the test or code path that proves it, or says the cause is not proven. If the problem went away after several changes, credit none of them until the mechanism is confirmed.
- Why: A guessed cause becomes a false fact for every later reader, and a recipe built on the wrong change is repeated.

### L-1352 must When an incident ends with a temporary fix
- Check: Record when the stopgap ends, who owns the permanent fix and a due date before that end, and schedule a check before it. If the fix depends on someone else, confirm that the request was sent.
- Why: If nobody confirms that the permanent fix is under way, the same outage returns when the stopgap ends.

### L-1353 should When a correction, incident or failure teaches a reusable rule, or you have just written one
- Check: In the same turn, unasked, write the rule, its index line and a notes pointer, and fix any process step that caused the mistake. Check all running work against the rule: list each item as corrected, or why the rule does not apply.
- Why: A lesson not written down at once is lost, and running work often still has the problem that prompted it.

### L-1354 should Before you add a rule to a notes file or index that is read at the start of all work
- Check: Put one line with the name and trigger in the loaded file and the full text in a file read on demand. After each edit run a script that fails if either half is missing or if a line or the whole file is over its size limit.
- Why: A file without an enforced limit grows until it crowds out working context, and rules past the cut never apply.

### L-1355 should When a defect reaches a later step or a user although a rule or check for its kind exists
- Check: List each existing control with the reason it stayed silent: narrow trigger, exemption, blind spot or partial compliance. Repair it and show that it now catches this defect before you add a new control.
- Why: A new control on top leaves the old gaps open, and the same defect passes again.

### L-1356 should When a worker's report lists items as not run, not verified, deferred, out of scope or unassigned
- Check: Before you accept the report, turn each such item into a verification task with its result or a backlog entry with a named owner. The step stays open while any item has neither.
- Why: Faults survive where the author said nobody looked, and an accepted report is rarely read again.

### L-1357 should When the cause of a mistake is a tool or technique that other projects also use
- Check: Write the details in the project findings and a general rule in the shared rules, each linked to the other. At wave close every new lesson is marked project-specific or general.
- Why: A note kept in one project is not read in the others, so the next project repeats the mistake.

### L-1358 should When the user asks if the process is being followed, or a rule is broken again
- Check: Have an independent agent compare each rule with the logs, count kept and broken, and run a planted violation through every existing check. Add an automatic check for each break found; a check that stays silent is a defect.
- Why: Authors judge their own work too kindly, and a check that has silently stopped working enforces nothing.

### L-1359 should When a new lesson contradicts a template, a checklist or a default setting
- Check: Search for every place that gives the old instruction and rewrite it in the same change. Then produce a sample brief from the template and confirm that it follows the lesson.
- Why: New work is copied from the template and not from the lesson, so a known mistake is repeated.

### L-1360 should When a wave or a work session is about to close
- Check: Search user messages for words such as why, again, never and missing, and logs for blocked actions. Turn each hit, each admitted mistake, each trap that cost time and each practice that saved it into a rule for later work.
- Why: Memory keeps only the big lessons, so the small repeated ones are lost and the same corrections come back.
