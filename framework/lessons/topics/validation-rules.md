# validation-rules
Question: Does the wave check or refuse input, files or messages, or touch anything that only some users may see or do?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0861 must When a changed rule has a separate code branch for records created earlier
- Check: For each changed rule, one test sends a record in the old shape and asserts that it is treated no more strictly than a new one. The design states how many stored records take the older branch.
- Why: The older branch keeps the strict check, so existing records end up worse off and no test of the new behaviour notices.

### L-0862 must When a new rule passes only after an existing fixture was edited
- Check: Restore the original fixture and run the tests again. List each failure with the real case the fixture stood for, and record whether it is an intended change or a defect before the rule is accepted.
- Why: The fixture may stand for real records that the rule now forbids, so the edit hides a refusal of the normal case.

### L-0863 must When a filter is meant to keep only certain groups, categories or roles
- Check: Name the permitted values instead of listing the excluded ones. A test adds an unknown value and asserts that the filter leaves it out.
- Why: A value created later passes through a list of exclusions that nobody updated.

### L-0864 must Before deleting or emptying a group, role or rule that restricts who can see something
- Check: Count the items that would be left with no restriction and reassign them first. Afterwards, sign in as a user without access and confirm that those items are still hidden.
- Why: In many systems an item without a restriction is visible to everyone, so a clean-up exposes it.

### L-0865 must When an action gets an off switch, or can start from several places such as a screen or an import
- Check: Put the guards and the off switch inside the one function that performs the action. Test it by calling that function directly with the switch off, and run every guard once for each source.
- Why: One missed or future caller bypasses a guard that is repeated at each caller.

### L-0866 must When an account can be deactivated or locked, or its password or role can change
- Check: Revoke its existing sessions and tokens at once instead of waiting for expiry. For each event, a test sends a request with a token issued before it and expects a refusal.
- Why: A stolen or outdated token otherwise keeps its access for its full lifetime.

### L-0867 must When a file path is built from a request value or from stored data
- Check: Pass the path through one shared function that normalises it and confirms it is inside the base folder. Test each such place with parent-folder sequences and other values that would leave that folder; all are refused.
- Why: A crafted name can reach files outside the intended folder, and functional tests never send one.

### L-0868 must When an endpoint takes a user identifier or serves data that belongs to one user
- Check: On every method, check that the caller is that user or holds a role that allows access. List all such routes and methods; one test per row signs in as another ordinary user and expects a refusal.
- Why: Anyone who changes the identifier in the address can otherwise reach another person's data.

### L-0869 must When a validation or permission function returns early for some input shapes
- Check: Write a table of every accepted input shape against the checks it really reaches, and add one refusal test per row.
- Why: Checks below the return never apply to that shape, so an authorization bypass can sit under a fully green suite.

### L-0870 must When a validation or selection rule is added or tightened, or an optional value becomes required
- Check: Run the rule read-only over real stored data and state failing and total counts; plan a backfill if any fail. Run samples from every producer (services, callers, settings, seeds, test helpers, fixtures) through it and fix all failures.
- Why: The change's own tests pass while stored records are silently skipped and existing producers still send values that are now refused.

### L-0871 should When the same rule or limit is written in more than one place, such as client and server
- Check: Every place (control visibility, finish action, save, server) calls one function or passes one shared case table with untouched added rows and copied records. A changed limit is tested at each; an old copy put back must fail a test.
- Why: One copy keeps the old rule, so the user is blocked at a later step or the screen disagrees with the data.

### L-0872 should When a guard depends on parsing a date, number or code that another system supplies
- Check: List the distinct real formats for every record state, with one test per format. Test an absent and an unreadable value as separate cases; the unreadable one logs a warning and the guard still holds.
- Why: One unsupported format switches the guard off without an error, and the action it should have stopped goes ahead.

### L-0873 should When code saves a value it has read or fetched, and that value can be missing or incomplete
- Check: Check completeness before saving. Tests with empty, partial and wrong-length input expect a visible warning and no stored value; no path fills a gap with zero.
- Why: A stored zero looks like a valid value, and later steps act on it.

### L-0874 should When a user request can make the server run a command, a method or an operation
- Check: Accept only actions and targets from a fixed list, and run commands as argument lists without a shell and with a time limit. Tests refuse an unknown action, an unknown target and an injected argument.
- Why: A method name, path or shell string built from the request lets that request run anything.

### L-0875 should When an endpoint returns a list or lookup data to any signed-in user
- Check: List the endpoints that require only sign-in and give each a permission check or a row filter based on the caller's own identity, not on a parameter the caller sends. Test each one with a user who has no roles.
- Why: Being signed in is not permission, so any account can read the whole list.

### L-0876 should When administrators can configure permissions
- Check: A test pairs each registered permission with a route that enforces it and fails on any without one. A second test switches one permission off and sees the access change.
- Why: Administrators change a switch that nothing reads and believe that access is restricted.

### L-0877 should When an action loads or prepares data and a guard then checks that this data is present
- Check: Evaluate the guard before the action loads or prepares anything, and list what writes the state it reads. A test from a clean default state asserts a refusal and no calls sent.
- Why: Preparation done by the action can create the very state that makes the guard pass, so the guard never refuses.

### L-0878 should When a destructive or privileged action asks for confirmation in the interface
- Check: List every destructive endpoint with its server-side confirmation check. A test sends a direct request without the confirmation to each one and expects a refusal.
- Why: A direct request skips anything that only the interface checks.

### L-0879 should When a validation rule, limit or required set is removed, lowered or loosened
- Check: Name the fault the old rule guarded and what now catches it, with a test that fails without that replacement. List every place that still encodes the stricter version, literal numbers included, and test a newly allowed value at each.
- Why: The original fault returns in silence, or a copy left behind keeps refusing what is now allowed and quotes a retired rule.

### L-0880 should When you add a format, range or safety check to a value that has defaults or short forms
- Check: Validate the effective value that results after defaults are applied, not the raw text. List every legal form with its source, and add one accepting test per form beside the refusing tests.
- Why: A check written for one form refuses a legal form its author did not think of, and a working setup can fail to start.

### L-0881 should When code parses an incoming message, an imported file or a response from another service
- Check: Before use, check list length, field types, allowed values and that numbers are finite. Tests send short lists, wrong types, null, unknown values and text in number fields; each gets a refusal that names the field.
- Why: Compile-time types check nothing at run time, so unexpected input crashes the process or corrupts totals.

### L-0882 should When you change which roles or owners may perform an action
- Check: Define who counts as owner, for example both creator and assignee. Test one table of roles and ownership relations against actions at the route guard, the handler and the interface.
- Why: People entitled to act are refused or see controls that do not work, or a layer that disagrees exposes data.

### L-0883 should Before you write a new validation rule into a requirement or a specification
- Check: Write down what the record is for and two or three ordinary real examples of it. Show the result of the proposed rule for each one, and change the rule if it refuses any of them.
- Why: A rule that only sounds tidy can forbid the everyday use of the feature, and the implementer will build it as told.

### L-0884 should When a scheduled job expires, archives or removes records by a date
- Check: Parse the date with an explicit format, act only if it is already past, and refuse and report unclear or malformed dates. Test past, today, future, malformed and ambiguous dates.
- Why: A future date or a misread format makes the job act on records that are still valid.

### L-0885 should When a rule limits what may be stored, or a field names another record
- Check: Table every write path (create, edit, duplicate, import, restore, manual tools) against each rule, and route all paths through one shared check. One test per cell sees the refusal and its message appear.
- Why: A state refused at creation enters through edit or restore and becomes a missing reference or an impossible record.

### L-0886 should When a rule or guard compares file paths
- Check: Reduce both sides to one canonical form before comparing. Test the same file with a leading dot segment, doubled separators and a symbolic link, and expect the same decision each time.
- Why: An unusual but valid spelling makes the comparison miss, so the guard does not apply when it should.

### L-0887 should When code refuses a value because two stored or reported copies of it agree or differ
- Check: List the cases in which both copies can be out of date or hold the same value. One test per case proves that the true value is still accepted.
- Why: When both copies are out of date in the same way, the correct input is refused.

### L-0888 should When a check refuses an input because it does not match stored or observed data
- Check: List every source that can show the true value and add one accepting test per source, plus one test that still refuses a wrong value. The refusal names a next step that is available to whoever sent the value.
- Why: If one source is left out, a caller who sends the correct value is refused and has no way forward.

### L-0889 should Before you change roles, permissions or data that decide who can use a service
- Check: Write down each guard's assumptions and keep a script that lists who is allowed. Run it before and after the change and before each deploy, and explain every difference.
- Why: Tidying one permission that looks unrelated can lock out most users.
