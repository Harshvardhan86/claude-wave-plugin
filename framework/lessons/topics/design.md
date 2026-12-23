# design
Question: none; phase topic of DR
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0050 must When a screen, handler or path to be changed also exists in an old, new or duplicate version
- Check: Record which component each touched route resolves to, from the route table and not the file name. Mark every version as changed or not live, with one test per live version and a walk on the live route.
- Why: Work on the wrong version, or on only one of them, passes its tests and leaves users of the other version with the defect.

### L-0051 must When an existing status, type or mode value gets a new source or meaning, or becomes common
- Check: Search all code and documents for every list, switch, label, colour and action keyed on the old and new values. Mark each in the design review as in, out, or out and it matters, and test each one that matters.
- Why: The value still looks valid, so neither the diff nor a search for missing names shows the places that reject it or rely on its old meaning.

### L-0052 must Before you review a change, merge or release, or design in files that others are changing too
- Check: Put an overlap list at the top of the design or review: open, merged and closed change requests, active branches and tickets on the same files or job. Mark each as duplicate, replaces, conflicts or unrelated, or state that there are none.
- Why: Two efforts build the same thing, or a change silently replaces an earlier tested design while the review lists only small bugs.

### L-0053 must Before you diagnose, patch or replace something already running, or plan from a claimed cause
- Check: Trace what runs to its exact commit, read and branch from there, and quote live settings or mark them unknown. Before a plan is written, a separate reviewer runs the smallest live experiment that could disprove the cause.
- Why: The default branch is often not what is running, and a plausible first explanation points the whole wave at the wrong code.

### L-0054 must When the same build runs in more than one environment or with different settings
- Check: List every environment that can receive the change: code present or not, active by default or not, its switch, backport needed or not. Mark an environment whose configuration has not been seen as unknown, never as safe.
- Why: A change made for one environment reaches others that never asked for it, or a fix misses one that needs it.

### L-0055 must When a message, endpoint, stored record, format, field or shared builder is about to change
- Check: List every producer, layer, reader, output and test it touches, with source locations, and whether the change survives, triggers an update or does harm there. For a format, add the count and an alternative that keeps it.
- Why: One layer drops the field, another ignores it, or a change that looks small overturns an invariant that the rest of the product relies on.

### L-0056 must When a wave adds, restricts or repairs a way to reach an action or a screen
- Check: For each control that starts the action or opens the screen, name in the design review the test or cold-start walk that begins there, main navigation first. A row with none is a finding; read empty-state wording again against the new rule.
- Why: Every test passes from one page while users who arrive another way still meet a dead end or the wrong screen.

### L-0057 must When a feature is dropped or postponed but its code still ships
- Check: Change its code default to off in the same release, with a test. If the default stays on, prove the switch is set in every environment that receives it and keep a test run with the feature on for the candidate commit.
- Why: Any environment without the explicit setting runs the feature that everyone believed was out of scope.

### L-0058 must When a design, audit or diagnosis depends on permissions, settings or an environment name
- Check: Trace the order of precedence in the loader and read the resolved values from each running target. Attach them to the design review and list every stored value that differs from the shipped default.
- Why: The files look clean while a stored grant removes a restriction, or a guard never runs because the live value differs.

### L-0059 must When planning documents disagree, or a ruling or brief contradicts a written criterion
- Check: Before the failing tests are briefed, log one numbered decision per conflict with both positions and the evidence that refutes the losing one. The test brief cites the number; workers report conflicts and never settle them.
- Why: Tests and code written from the same wrong brief pass together, and the losing requirement disappears unnoticed.

### L-0060 should When you add a value to an enumeration, mode list or set of states
- Check: List every switch, lookup, screen and validator that branches on it and give the new value an explicit branch. Use exhaustive matching where the language allows it; elsewhere the default branch fails loudly.
- Why: The new value falls silently into a default and takes on the look or meaning of another value.

### L-0061 should When code enables insecure, test-only, demonstration or destructive behaviour
- Check: Control it with one dedicated setting that is off by default, never with the build type or environment name. Tests cover absent, blank, misspelt and valid values, and only the one literal opt-in value enables it.
- Why: A live system can carry the wrong environment name or build type, and a guard keyed on it then never takes effect.

### L-0062 should When a review covers a release range or a branch with several work items
- Check: Split the range into features first. Table every feature at the top, each with its own full review and report or proof that it cannot reach production, and give no overall verdict until all reports are in.
- Why: One closely studied feature hides others in the same range that were only skimmed.

### L-0063 should Before you read the changed code in a review
- Check: Open the review with an input table: requirements, deployed configuration, data and assets, code of cooperating components, test reports. Each row has a source or the word missing; ask for missing ones up front.
- Why: Decisive faults often sit in configuration, assets or a cooperating component, where the changed code cannot show them.

### L-0064 should Before you rely on an earlier study, audit, list, handoff, design or decision note
- Check: State its base commit and the distance to the main branch. Number each claim the plan relies on, with its source; independent reviewers mark each confirmed, wrong, partly right or unverifiable against the current source.
- Why: Analyses age and reviewers judge the prose, so single wrong claims are copied into the plan and aim the work at the wrong thing.

### L-0065 should When a wave changes who can read stored files or records, or protects one route to them
- Check: List every other route and store that holds the same content, including direct web-server paths and lookups by identifier. Each has a test as an unauthorised user, or a recorded user decision for the gap.
- Why: A sibling route without the protection leaves the content open while the checked route looks safe.

### L-0066 should When state, model or service code behind an interface is about to change
- Check: In the design review, give each panel, menu and table that reads the state one row: the field, who writes it on each path, who reads it. Watch every listed screen in a live run and confirm that its values change.
- Why: A new path that skips the shared state leaves screens showing zeros or old values with no error.

### L-0067 should When a change alters behaviour that an earlier criterion or decision may have fixed
- Check: Compare the change with the decision log and earlier criteria, sibling variants included. List each contradicted item with the user's ruling on it; a missing ruling is a blocker, even if the code is correct.
- Why: Working code silently overturns an agreed contract, or leaves one variant on the new rule and its sibling on the old one.

### L-0068 should When a wave adds or changes a selectable strategy, option or plugin
- Check: In the design review, trace every option, existing ones included, from the user's input to the code that acts on it. Build the dispatch first, and for each option a test changes the setting and sees different behaviour.
- Why: Options can have code, tests and menu entries while the running system never calls them.

### L-0069 should When a design proves a result correct, but later steps convert, round or trim that result
- Check: List every later stage that transforms, truncates or drops part of the result. Name a test that measures the property on the final output that users or callers receive.
- Why: A later stage can discard part of the computed result, and then the proof no longer describes the final output.

### L-0070 should When you are about to advise dropping, refusing or reverting a behaviour
- Check: Put a table with the recommendation: each environment, its exact deployed revision, and whether the behaviour is present there. Where it is present, present the removal as a change to live behaviour.
- Why: Advice meant to avoid a change can remove something people already use.

### L-0071 should When several call paths are about to be folded into one new function
- Check: Make a side-effect matrix: one row per old call site, one column per effect, such as events, timers, resets and logs. Every cell is performed by the new function and tested, or its absence is explained.
- Why: A dropped side effect breaks no type check and no build; the user presses the button and nothing happens.

### L-0072 should When one global flag drives a decision, although there can be several of what it describes
- Check: List the distinct cases that the input can represent and state for each whether the code can tell it from the others. Record a design finding wherever it cannot, even if every sampled case happens to match.
- Why: Different cases look identical to the program, and the sampled ones do not reveal it.

### L-0073 should When a change is described as off by default or without effect on existing users
- Check: List each added, altered and deleted behaviour with the switch that controls it, reading the deleted lines separately. A test with the switch off shows the same behaviour as the released version.
- Why: An ungated deletion changes every environment at once, although the description promises no change.

### L-0074 should When a staged change retires one option and opens another
- Check: Make the new option available first. The step that removes the old one refuses to run unless the replacement exists, is visible and is open to the same users, and a test shows that refusal.
- Why: An interruption between the two steps leaves people with no valid choice while no alert fires.

### L-0075 should When you review a plan that lists items as already completed
- Check: Probe the live state of each completed item and record the probe, its result and the time. Return the plan as not ready while any such claim fails, and list the items that could not be measured.
- Why: Gaps stay open in production while the plan reports them as closed.

### L-0076 should When you design a check that judges the output of another component
- Check: Label each check as predicting or validating. A predicting check calls the producer's own rule; a validating check names a ground truth the producer does not own, and one that imports the producer's rule is a finding.
- Why: A check that borrows the producer's rule can never disagree with it, so both carry the same defect.

### L-0077 should When a security or admission check depends on a mode or an environment setting
- Check: Let the setting choose how the check is done but never switch it off, and refuse when it is missing. A test starts the service with the setting absent and expects the request to be refused.
- Why: A permissive default silently disables the check wherever the setting is missing.

### L-0078 should When delete or overwrite code is about to reuse a check written for display or saving
- Check: State in words the question each caller asks. If they differ, the destructive caller gets its own stricter check, and a test covers a case in which deletion must not happen.
- Why: A check written for display or saving can answer a different question and delete data that a user entered.

### L-0079 should When a component must wait for the decision of another component before it can continue
- Check: Table every state of the deciding component against every state of the waiting one, with the outcome in each cell. A test walks all cells and fails on one that does not decide, let the work continue or report an error.
- Why: A combination nobody considered leaves the first component waiting forever, and nothing reports it.

### L-0080 should Before you remove a component, export, repair job or workaround that seems unnecessary
- Check: Show its uses in source, tests, registration and published interfaces, and that no public name is lost. For a repair job or workaround, show that each condition it guards against is gone, with a live count of affected records.
- Why: A part called redundant can still have users, or still repair a state in which records then get stuck unnoticed.

### L-0081 should When a design, fix design or plan is ready and no test is written yet
- Check: Have several independent critics, each with a different lens, try to refute it: unhandled cases, criteria that cannot both be true, signals or functions not found in the source. Show a ruling and any accepted fix per finding before RED.
- Why: Designs fail on cases the author missed, and every worker who builds from the plan repeats its errors.

### L-0082 should When introducing a blocking check, an automatic repair or a stricter rule
- Check: Ship it first so that it only records what it would have done. Enforce in a separate, last change, after its records were compared with real cases and every client and active release branch was shown to pass.
- Why: A wrong check that acts causes harm, and a right one blocks clients and branches that never got the fix.

### L-0083 should When a design offers one operation as the undo of another
- Check: Confirm from the definition of both operations that the undo accepts exactly the state the first one leaves. Then run do and undo on the real system and compare the full state with the start.
- Why: Operations with matching names can belong to different pairs, so mocked tests pass while the undo fails on every real use.

### L-0084 should When a design relies on a tool, platform or integration that the project has never run before
- Check: Run a small trial with the real artefact on the installed version, runtime step included. The design quotes the output and version and lists what was not run and every item that depends on the result.
- Why: A half-true claim spreads through every dependent item and is found only after they are planned or built.

### L-0085 should When a hidden or disabled control is about to be made available again
- Check: List every handler and guard that the control reaches and test each one. Walk the flow in a real browser and change every input; seeing the control is not enough.
- Why: Other code changed while the feature was unreachable, so showing it again can expose several dormant defects at once.

### L-0086 should When a plan closes an endpoint, retires an account or cuts a permission from a shared role
- Check: Count the actual use from the logs over a stated window, per user and per client, with real clients separated from automated noise. Set the date only after each real user has a replacement.
- Why: A cut planned without usage data breaks work outside your view or has to be reversed.

### L-0087 should When a design adds a lock, a wait or a flag whose release depends on another condition
- Check: Table the new condition against every existing lock or flag on the same resource. For each pair that can meet, a test applies both at once with overlapping requests and shows that every request completes.
- Why: Two conditions that are each correct can block each other forever, and tests that let the state clear in between miss it.

### L-0088 should When you start a port, an embedded module or an integration into a new host
- Check: The first wave takes one trivial component through the real build and mounts it in the real host from a cold start, with data in, events out and the negative cases. Later waves wait until it passes.
- Why: Porting logic onto an unproven build and mount path puts all of that work at risk.

### L-0089 should When a new multi-step or batched operation is added beside ones the user can cancel
- Check: List every way to cancel and the function it calls; all of them go through one shared function that also cancels the new operation. A test per way cancels the new operation in the middle.
- Why: The new path does not inherit the cancellation checks of the old one, so a cancel request has no effect on it.

### L-0090 should When a code graph, search index or generated map supports a design or a review
- Check: Write beside each result the commit the index was built from, or that the branch is not indexed. Read every decisive location, and every file changed since that commit, in the source of the working branch.
- Why: A stale or missing index describes an older revision, and its answer is taken as true of the current code.

### L-0091 should When the same derived value could be calculated or shown in more than one place
- Check: The design names one function that owns each derived value; every other place calls it for the same resolved record or passes raw inputs. A test compares each place, and the end-to-end total, with a value worked out by hand.
- Why: Separate calculations drift apart or are added twice, and the product contradicts itself in front of the user.

### L-0092 should When you design a fix, a feature or the replacement of a part
- Check: Put a reuse table in the design review: each need, the existing mechanism found with file and symbol, reused or rejected, and why. Justify every new mechanism against the existing one it would stand beside.
- Why: A parallel version adds a second behaviour to maintain and drifts away from the one the rest of the system uses.

### L-0093 should When one shared rule, style or helper is about to replace several local copies
- Check: Write a coverage table: one row per consumer, the cases its local copy handled, and where the shared version handles them, with one assertion per row. Fill a gap in the shared version, never with a new local copy.
- Why: The consumer with the widest need loses a case while the test that it adopted the shared version stays green.

### L-0094 should When a change alters a meaning, a limit, a count or an on-screen sentence that tests pin
- Check: Search the whole repository, golden files included, for the old value itself. Table each hit as pinned with its new assertion or as history, then match every red of a full run to a row.
- Why: A search by design names misses tests that hard-code the old value, and they surface one at a time in long full runs.

### L-0095 should When a change renames, moves or removes a route, label, test id, selector, wire field or layout
- Check: Search all test trees, shared helpers and page objects for the old value, fix every hit in the same change and run those tests. Repeat the search before the commit: it finds nothing unexplained.
- Why: Each missed use costs a full gate run before the next one appears, or leaves the main branch red for unrelated work.

### L-0096 should When a wave adds a screen or changes its look, flow or animation, before its tests are written
- Check: Write a specification per screen: task, click counts, every data state, copy, accessibility, timing, after-build checklist. The user approves a mockup, wide and narrow, and again if the look changes; briefs cite both or a waiver.
- Why: Without an agreed specification and a current picture the builder invents the interface, and rejection comes after the build.

### L-0097 should When an approved prototype exists for a screen that is about to be designed or built
- Check: Follow the prototype and look in it before asking a question. List each deviation in navigation or screens with its reason (decision, technical limit or risk), both pictures side by side and the ruling; an undecided row is an OPEN item.
- Why: The structure is corrected in the middle of the wave, and people are asked questions that the prototype already answered.

### L-0098 should When a second design review round finds as many new blocking issues as the first
- Check: Stop producing variants. Record the blocking findings per round and what each attempt showed, then recommend one way out, with a simpler design that fails safely among the choices.
- Why: Growing complexity is itself the problem, so more rounds keep finding new holes in the same mechanism.
