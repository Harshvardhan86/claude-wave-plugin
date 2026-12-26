# test-fixtures
Question: Must the wave build or change a fake of another system, a captured reply or a golden file for its tests?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0626 must When a test needs a fake, a mock or hand-written data for another service or component
- Check: Copy names, nesting, value types and messages from a captured real response or the other side's source, and name that origin in the fixture. A test compares the fixture's fields and types with the capture.
- Why: A double that is tidier than the real system hides the very faults that its irregularities cause.

### L-0627 must When you build, change or review a program that imitates a real system
- Check: Table what the real system emits, accepts, refuses and ignores, each row citing its source or a captured exchange. Tests prove the imitation refuses the same inputs; reject a change justified only by what the caller expects.
- Why: An imitation shaped to its caller accepts what the real system refuses and hides the caller's faults.

### L-0628 must When test data holds two fields, identifiers or measures that could be mistaken for each other
- Check: Give each one a different, realistic, non-empty value in every fixture and seed. Where one is displayed or compared, assert that the right value is used and the other is not.
- Why: Equal or empty values make code that reads the wrong field look correct.

### L-0629 must When a page or client reads an interface, including one of your own
- Check: Feed recorded response bytes through the real request, decoding and reading code to the final output. Keep one fixture per answer branch, holding only the keys that branch really sends.
- Why: Hand-built objects skip the decoding step, so a client can crash or show a blank while every test is green.

### L-0630 must When the tests around a feature are green but the running application is broken
- Check: Name the test double that differs from the real component or skips part of its sequence, and repair it first. Show an existing test failing on the unchanged code, then add tests and fix the code.
- Why: New tests on the same faulty double pass over the same defect, so each fix round ends green over a broken product.

### L-0631 must When a captured reply or a copy of live data is about to become a test fixture
- Check: Keep raw captures outside every repository; commit only a copy with invented values that keeps format, order and equalities. Before the first commit, scan every added line for personal or confidential data; a hit blocks it.
- Why: A committed value stays in the history after later edits, and removing it means rewriting that history.

### L-0632 must When real values in test data have been replaced and the data is about to be committed or shared
- Check: Invent each value and gap independently; never scale or shift real ones. Someone who did not do the replacement tries to undo it by factor, offset, untouched related fields and leftovers; accept the data only if that fails.
- Why: One known pair of old and new values, or one preserved pattern, can be enough to recover every original.

### L-0633 must When a unit test replaces a third-party or custom user-interface component with a stub
- Check: Use one shared stub, not a bare one per page, that copies the shipped component's property setters, attribute behaviour and side effects. Show that a test using it turns red on the known defect.
- Why: A bare stub accepts any value, so a large suite stays green while the feature fails in real use.

### L-0634 must When a test covers an action with preconditions, or its helper meets them beforehand
- Check: List the helpers and fixtures that quietly meet its preconditions. Per action, add one cold-start end-to-end test that prepares nothing, enters new values, acts at once, and finds those values at their final destination.
- Why: When every fixture already meets the preconditions, a fault that users hit at once never appears in testing.

### L-0635 must When you write or change a tool that records real traffic for fixtures or evidence
- Check: Remove credentials by field name and inside free text before anything is written. A test puts one fake token in a named field and one inside a text string, and finds neither in the written file.
- Why: Sign-in replies are captured with everything else, so raw access tokens end up in stored files.

### L-0636 should When a fake or stub answers with a built-in default that tests can leave in place
- Check: List each default reply with the real capture it matches and the number of tests that rely on it. Correct any default without a matching capture before you trust the suite.
- Why: A few invented success replies can stand behind a large number of passing tests.

### L-0637 should When code waits for a value to settle, counts events before acting, or sets a flag only once
- Check: Start the test at the producer's very first output and replay its start-up sequence step by step. For every flag that is set once, state what the first outputs look like and assert that they do not set it.
- Why: A fixture that begins in the settled state hides interim values that the code may act on wrongly.

### L-0638 should When a check compares output with a golden file, a hash or a reference picture
- Check: Trace where each reference came from; if the checked step produced it, rebuild it from the input of that step. Label pure snapshots as change detectors only.
- Why: A reference made from the product's own output holds the same fault, so it proves the output unchanged, not correct.

### L-0639 should When a test or a manual check on a running system needs an external user or account
- Check: Create a synthetic account with a test mailbox, name both in the test plan, and list there every state change that cannot be undone. Never use the account of a real person or organisation.
- Why: Real people receive messages meant for a test, and their data can be changed for good.

### L-0640 should When a test expects a refusal, an empty result or a named state that relies on seeded data
- Check: Before the first behaviour assertion, assert through the product's own check that the seeded data exists and is in the intended state. The failure message names the fixture file.
- Why: A test whose setup failed passes for the wrong reason or steers the implementation to a false result.

### L-0641 should When a mock or a task description uses a class or method name recalled from memory
- Check: Look up the declaration first and cite its file. Type each double from the real interface so that a wrong name fails to compile, or test that each of its keys exists on the real object.
- Why: A double with an invented method name satisfies its own test and never matches the product.

### L-0642 should When a test waits for or asserts an event or state that another component creates
- Check: Let the fixture run the real code that creates the signal, and record one run in which it fires. Set the end state by hand only if a second test drives the real producer.
- Why: A fixture that can never produce the signal passes or fails for reasons unrelated to the code.

### L-0643 should Before regenerating a snapshot, golden file or fixture
- Check: Write an independent assertion on the expected new shape and see it fail against the old baseline; only then regenerate. Review refuses a regenerated baseline that has no such assertion.
- Why: A generator compared only with its own output approves itself, so any error in it is accepted as correct.

### L-0644 should When a race seen in the full system does not appear in the unit tests
- Check: List the components that produce the competing events and extend the harness so that each step advances every one of them. Record a run in which the test fails before the fix.
- Why: A harness that leaves out a producer can never show the race, so its green result means nothing.

### L-0645 should When a mock replaces a connection, stream or pool that opens real resources when first used
- Check: Make the double count its opens and closes and assert on those counts, or run the case against a local fake server.
- Why: An inert double passes even when the real resource would open far too many connections.

### L-0646 should When a test of a rule or limit sets the configuration and the values that should break it
- Check: Compare each starting state, including the loaded configuration, with what production really has. Never derive a test value from the limit under test, and insert one fault per rule that turns a test red.
- Why: A test that starts from an impossible state, or borrows its expected value from the code, passes and proves nothing.

### L-0647 should When a test set-up helper catches an error and carries on, or ignores a return code
- Check: The helper asserts its own result and stops the test with a clear error; it never swallows an error or ignores a return code. A deliberate set-up failure turns the test red.
- Why: Later assertions then check a state that was never created, and the test cannot fail for the right reason.

### L-0648 should When several tests cover one function
- Check: Choose inputs and expected outputs so that a version returning one hardcoded result fails at least one test. Assert every output field that depends on an argument.
- Why: An implementation that ignores its arguments passes every test that shares one fixture.

### L-0649 should When a fixture holds a date, an expiry or an age
- Check: Compute it from the same clock the code under test reads. A guard test refuses literal dates and direct real-time calls in clock-dependent fixtures and is shown red on a deliberate violation.
- Why: A fixed date, or a mix of real and pinned time, passes today and fails on a later day with no change to blame.

### L-0650 should When a fixture creates data with a field that must be unique
- Check: Derive unique values from a token made for each run, or allocate them from a range reserved for that test class. No two test classes use the same value in a unique field.
- Why: A fixed value collides with what another run left behind and breaks an unrelated test.

### L-0651 should When many failures share one fixture, model or configuration file
- Check: Compare the shared input with the revision the project records for it, rerun with the recorded one, and assign only the failures that remain. Report both revisions and the failure count before and after.
- Why: One stale input can fail most of a suite, and the failures are then blamed on code that is correct.

### L-0652 should When a shared test helper hard-codes a route, a default mode or a feature flag
- Check: Import such values, identifiers included, from the application instead of repeating them. A search or lint rule over the test helpers finds no literal that the application already defines.
- Why: One stale value in a shared helper breaks many tests at once when the application changes.
