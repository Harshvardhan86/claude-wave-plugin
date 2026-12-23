# criteria
Question: none; phase topic of AC,ACB
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0019 must When one build will run in several environments that differ in settings, data or versions
- Check: List each input (settings, absent keys, default-on switches, data, runtime state) with its value per environment, in code defaults, example file and tests; no empty cell. Test each environment's set, the defaults and each switch on and off.
- Why: Tests that use one environment's settings prove nothing about the defaults, so others find the fault after release.

### L-0020 must When a change builds or touches a list, table, picker or panel that loads or filters its data
- Check: Give loading, failed, empty, filtered to nothing and cut off by a row limit their own visible states, each with a test. Search query, endpoint and client for row limits, old ones too; test that the last item past each limit can be reached.
- Why: A blank or shortened list without a notice makes an outage, a missing call or a hidden item look like an absence of data.

### L-0021 must When a feature, change or message goes only to a subset of people or records
- Check: List every dimension the request implies, each with its allowed values or a written reason to omit it, and require all to match. Before the first run, print the set selected from live data and explain every outlier.
- Why: A filter raises no error about a dimension it leaves out, so people outside the intended group are included.

### L-0022 must Before several call sites are replaced by one shared function
- Check: Before the failing tests, write a table with one row per old call site and one column per effect besides its main job. One assertion per filled cell proves that the new function performs that effect.
- Why: The merged function silently loses an effect that a caller relied on, so a button can end up doing nothing.

### L-0023 must When a scenario involves several users or processes but its pass condition names only one of them
- Check: List every user or process the action touches. Assert for each a healthy final state and a bounded number of retries, and assert that work continues afterwards.
- Why: The one that is named can succeed while the others are stuck or retry without end, and the scenario still passes.

### L-0024 must Before a rule, size or limit worked out from a few examples is applied to all cases
- Check: Write beside the derived value how many of all cases you checked and which are exceptions. Mark it as assumed until all cases or a second independent source agree.
- Why: A chance match between a few cases looks like a pattern and is then wrong for a real share of the items.

### L-0025 must When you write a condition that means an operation has finished
- Check: Evaluate the condition at the moment the operation begins: it must be false. A test in which the operation never starts must end as a failure through the existing time limit.
- Why: A condition that is already true at the start reports success for work that never happened.

### L-0026 must When a criterion defines or changes a percentage or ratio on a screen or report
- Check: Name the numerator, the denominator and one worked example from real data in the criterion, all agreed with the person who uses the figure. A test reproduces the example.
- Why: A plausible but wrong denominator passes every technical check, and only the person who relies on the figure can notice it.

### L-0027 must When a run of several steps can resume or start from the middle
- Check: List which steps need the result of which earlier step. One test per such step resumes there without that result and expects a clear refusal or a repeat of the earlier step.
- Why: Later steps run without the preparation they need, and nobody is warned.

### L-0028 should When a value is entered on one surface and shown or used on others
- Check: List every screen, heading, other role's view and payload sent to another system that reads the value. Enter a unique value, make any placeholder differ from it, and assert the exact value on each.
- Why: A field can save and reload correctly on its own screen while other screens read a different, stale source.

### L-0029 should When criteria are turned into plans, briefs or decisions
- Check: Quote each criterion in full; the criteria file overrules any restatement. Before the wave closes, compare each plan, brief and decision with it clause by clause and list any dropped clause.
- Why: A restated or merely cited criterion loses clauses, and the lost clause ships as a defect.

### L-0030 should When a change makes work wait for a retry or a release, or puts a queue or gate in front of requests
- Check: For each waiting state, one end-to-end test clears the cause, uses the release the message names and sees the work finish; one covers an owner that never returns. Tests show that requests to cancel or restart work still pass.
- Why: A wait with no working way out blocks work for good or discards it, and the request that would clear it can be stuck behind it.

### L-0031 should When a user action on a screen deletes, overwrites, discards or stops something
- Check: Confirm in a dialog that names the exact item and puts the verb of the action on its button. Initial focus is on the safe choice, dismissal means refusal, and every call site has a test of each point.
- Why: A vague dialog is confirmed by habit, and the wrong item is destroyed without the user having seen its name.

### L-0032 should When a screen lets the user add a record, row or item
- Check: On the data-states line, state the outcome for a record just added and never edited. One test per add control adds the item through the interface, changes nothing, saves and checks that outcome.
- Why: A fresh record lacks values that only a later edit sets, so a screen proven on prepared records fails on the first real one.

### L-0033 should When the reply to a submitted form or action can get lost or arrive as a generic error page
- Check: Say that no answer arrived, whether the work is saved and which record it concerns; do not advise a retry. A test per submitting action returns a server error without the expected body and asserts this message.
- Why: Users repeat an action that already went through, or keep repeating one that can never work.

### L-0034 should When a status view, gate or report summarises what another component does with an item
- Check: Read the code that handles the item and list every throw, return or branch that ends processing. Give each its own label, wording and severity, and test one input per final outcome.
- Why: A delay that can be resolved is shown as a permanent failure, or a failed item as completed, and the wrong remedy is applied.

### L-0035 should When you add or repair a refusal, a lock or an automatic block
- Check: Write a table of every state it can be in, also after missing input and after a restart, each with a way out, a true message and a test of both. If a second repair fails, stop repairing and ask the user about removing it.
- Why: A protection with no way out can block users for good and do more harm than the risk it was added for.

### L-0036 should When a design resumes work after a restart, crash or outage
- Check: Write a matrix of every work stage against every component that can restart. Each cell says what storage holds, what the other side says its state is and which one wins, and has a test.
- Why: Recovery that trusts only the stored record can contradict the current state, and each stage then fails in its own way.

### L-0037 should When a job that runs unattended can disable or remove records
- Check: State in the criteria that missing or malformed input causes no action and a warning, and why inaction is safe. Tests feed both kinds of input and expect no record changed and a visible warning.
- Why: A job that takes an unreadable value as permission to act can harm many records at once.

### L-0038 should When more than one role can reach a page or endpoint
- Check: Put a role-by-page matrix in the criteria with an expected outcome per cell and test each cell. Walk the pages end to end signed in as the least-privileged role.
- Why: A read-only page that calls an endpoint asking for an edit right works for administrators and fails for everyone else.

### L-0039 should When a criterion sets a tolerance or budget for one item, request or row
- Check: Add a criterion for the total at realistic volume, compared with a measured reference, and test it. Tighten the per-item limit by the number of items that occur together.
- Why: Items that each pass alone add up to a result that is clearly wrong.

### L-0040 should When a plan, brief or criterion states counts, sizes or limits that drive the scope
- Check: Take each number from its source with a command and list the two together. Before tests are written, a worker who did not collect the numbers repeats each command and marks it match or stale; no stale row stays open.
- Why: Hand-written totals pass unchecked from one agent to the next, so the work is scoped on a false number.

### L-0041 should When a test or criterion is marked blocked because of an earlier note
- Check: Run the command that shows the blocker at the current commit, and keep the command, output and commit in the blocked row. If the blocker is gone, correct every copy of the claim together.
- Why: A blocker written down once is repeated as fact in every later hand-off, and evidence that was possible is never collected.

### L-0042 should When a button, gesture or command that users already know will do something different
- Check: Write criteria for the sequence users already know and for doing the action twice with nothing changed between. Run both on the new version and inspect the saved result for empty content.
- Why: The old sequence may now succeed quietly while producing nothing, or something harmful.

### L-0043 should Before you record a criterion as met because an existing test, scan or type check passes
- Check: Write beside the criterion what would have to go wrong for that check to fail, cause it once, and keep the output of the failing run.
- Why: A check that cannot see its subject always reports success.

### L-0044 should When a refusal, warning or command-line error tells the user what to do about it
- Check: For each named remedy, a test raises the message for real, does exactly what it says through the interface that user has, and asserts that the user can then continue. Any value it names can be selected there.
- Why: Users follow the advice, find that it is refused or changes nothing, and go round in a circle.

### L-0045 should When work is built from more than one source, such as a plan, criteria and a measurement
- Check: Write in the brief which source wins per kind of fact; criteria beat the plan unless the user rules otherwise. Compare their lists, counts and rules, record a ruling per conflict and correct the losing text in the same change.
- Why: One agent builds from the plan while another tests from the criteria, and both believe they are right.

### L-0046 should When a criterion names a field, method, setting, message, event or endpoint
- Check: Find each name in the source and list its location; for a message, event or endpoint, find the handler in the receiving part. If it is missing, amend the criterion or add a task to create it first.
- Why: Criteria written from memory rely on names or exchanges that do not exist, and the mistake appears only in late phases.

### L-0047 should When two criteria refer to each other or cover the same behaviour
- Check: List each overlapping pair as consistent or amended before tests are written. Where one says must and the other must not, merge them or name one as a special case of the other.
- Why: Code cannot satisfy two opposite criteria, and two readers build opposite behaviours that only late testing uncovers.

### L-0048 should When a numeric criterion is still unmet after repeated attempts
- Check: Compute the best value any solution could reach, for each limit and for all together. Repeat it with a second independent method, try both on known results, and return an impossible criterion to its author.
- Why: Criteria that look ordinary can be impossible alone or together, and nothing in their wording shows it.

### L-0049 should When the adversarial review of the criteria reports a blocker
- Check: Stop until the user has ruled on it. Record beside the criteria what is included and what is dropped, and derive the failing tests only from the revised criteria.
- Why: Tests built on disputed scope have to be rewritten.
